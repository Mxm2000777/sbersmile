package gamification

import (
	"encoding/json"
	"errors"
	"time"

	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"sbersmile/internal/achievement"
	"sbersmile/internal/challenge"
	"sbersmile/models"
)

var ErrEventConflict = errors.New("event identifier already used for a different payment amount")

type UserHandler interface {
	UpdateStreakInTx(tx *gorm.DB, id uint, at time.Time) (int, error)
}

type AchievementHandler interface {
	OnEventInTx(tx *gorm.DB, userID uint, category string, streak int) ([]achievement.Unlocked, error)
}

type ChallengeHandler interface {
	OnEventInTx(tx *gorm.DB, userID uint, category string, at time.Time) ([]challenge.Completed, error)
}

type Processor struct {
	db           *gorm.DB
	users        UserHandler
	achievements AchievementHandler
	challenges   ChallengeHandler
}

func NewProcessor(db *gorm.DB, u UserHandler, a AchievementHandler, c ChallengeHandler) *Processor {
	return &Processor{db: db, users: u, achievements: a, challenges: c}
}

func (p *Processor) Handle(e Event) error {
	if e.At.IsZero() {
		e.At = time.Now()
	}
	return p.db.Transaction(func(tx *gorm.DB) error {
		if duplicate, err := markIfNew(tx, e); err != nil || duplicate {
			return err
		}
		streak, err := p.users.UpdateStreakInTx(tx, e.UserID, e.At)
		if err != nil {
			return err
		}
		var before models.User
		if err := tx.Select("xp").First(&before, e.UserID).Error; err != nil {
			return err
		}
		unlocked, err := p.achievements.OnEventInTx(tx, e.UserID, e.Category, streak)
		if err != nil {
			return err
		}
		if e.Category == CategoryPayment {
			streakAchievements, err := p.achievements.OnEventInTx(tx, e.UserID, CategoryStreak, streak)
			if err != nil {
				return err
			}
			unlocked = append(unlocked, streakAchievements...)
		}
		completed, err := p.challenges.OnEventInTx(tx, e.UserID, e.Category, e.At)
		if err != nil {
			return err
		}
		if e.EventID == "" {
			return nil
		}
		var after models.User
		if err := tx.Select("xp", "level").First(&after, e.UserID).Error; err != nil {
			return err
		}
		gained := after.XP - before.XP
		fields := map[string]any{"xp_gained": gained}
		if e.Category == CategoryPayment && e.AmountKopecks > 0 {
			result, err := summarizePayment(tx, e, after, streak, gained, unlocked, completed)
			if err != nil {
				return err
			}
			fields["payment_result"], err = json.Marshal(result)
			if err != nil {
				return err
			}
		}
		return tx.Model(&models.ProcessedEvent{}).
			Where("event_id = ? AND category = ? AND user_id = ?", e.EventID, e.Category, e.UserID).
			Updates(fields).Error
	})
}

func markIfNew(tx *gorm.DB, e Event) (bool, error) {
	if e.EventID == "" {
		return false, nil
	}
	res := tx.Clauses(clause.OnConflict{DoNothing: true}).Create(&models.ProcessedEvent{
		EventID: e.EventID, Category: e.Category, UserID: e.UserID, AmountKopecks: e.AmountKopecks, CreatedAt: e.At,
	})
	if res.Error != nil {
		return false, res.Error
	}
	if res.RowsAffected != 0 {
		return false, nil
	}
	var previous models.ProcessedEvent
	if err := tx.Where("event_id = ? AND category = ? AND user_id = ?", e.EventID, e.Category, e.UserID).
		First(&previous).Error; err != nil {
		return false, err
	}
	if previous.AmountKopecks != e.AmountKopecks {
		return false, ErrEventConflict
	}
	return true, nil
}
