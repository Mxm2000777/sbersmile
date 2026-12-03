package gamification

import (
	"time"

	"gorm.io/gorm"

	"sbersmile/internal/achievement"
	"sbersmile/internal/challenge"
	"sbersmile/models"
)

type paymentResult struct {
	AmountKopecks int64              `json:"amount_kopecks"`
	PaidAt        time.Time          `json:"paid_at"`
	XPGained      int64              `json:"xp_gained"`
	XP            int64              `json:"xp"`
	Level         int                `json:"level"`
	XPToNextLevel int64              `json:"xp_to_next_level"`
	Streak        int                `json:"streak"`
	Highlights    []paymentHighlight `json:"highlights"`
}

type paymentHighlight struct {
	Kind   string `json:"kind"`
	Title  string `json:"title"`
	Detail string `json:"detail,omitempty"`
	XP     int    `json:"xp,omitempty"`
}

func summarizePayment(tx *gorm.DB, event Event, player models.User, streak int, gained int64, unlocked []achievement.Unlocked, completed []challenge.Completed) (paymentResult, error) {
	result := paymentResult{
		AmountKopecks: event.AmountKopecks, PaidAt: event.At,
		XPGained: gained, XP: player.XP, Level: player.Level,
		XPToNextLevel: int64(player.Level) * int64(player.Level) * 100,
		Streak:        streak, Highlights: make([]paymentHighlight, 0, len(unlocked)+len(completed)),
	}
	for _, entry := range unlocked {
		result.Highlights = append(result.Highlights, paymentHighlight{
			Kind: "achievement", Title: entry.Achievement.Name,
			Detail: entry.Achievement.Description, XP: entry.Achievement.XPReward,
		})
	}
	for _, entry := range completed {
		task := entry.Session.Challenge
		result.Highlights = append(result.Highlights, paymentHighlight{
			Kind: "challenge", Title: task.Name, XP: task.XPReward,
		})
		if task.HasReward {
			var count int64
			if err := tx.Model(&models.ChallengeReward{}).
				Where("session_id = ? AND user_id = ? AND promo_code IS NOT NULL", entry.Session.ID, event.UserID).
				Count(&count).Error; err != nil {
				return result, err
			}
			if count > 0 {
				result.Highlights = append(result.Highlights, paymentHighlight{Kind: "reward", Title: task.RewardTitle})
			}
		}
	}
	return result, nil
}
