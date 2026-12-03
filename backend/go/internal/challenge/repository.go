package challenge

import (
	"math"
	"time"

	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"sbersmile/models"
)

type Repository struct{ db *gorm.DB }

func NewRepository(db *gorm.DB) *Repository { return &Repository{db: db} }

func (r *Repository) DB() *gorm.DB { return r.db }

func (r *Repository) ActiveByCategory(tx *gorm.DB, category string, at time.Time) ([]models.Challenge, error) {
	list := make([]models.Challenge, 0)
	err := tx.Where("category = ? AND starts_at <= ? AND ends_at >= ?", category, at, at).
		Find(&list).Error
	return list, err
}

// FindUserSession — без шумных логов: используем Find + RowsAffected.
func (r *Repository) FindUserSession(tx *gorm.DB, userID, challengeID uint) (*models.UserChallengeProgress, error) {
	var own models.UserChallengeProgress
	res := tx.Where("user_id = ? AND challenge_id = ?", userID, challengeID).Limit(1).Find(&own)
	if res.Error != nil {
		return nil, res.Error
	}
	if res.RowsAffected > 0 {
		return &own, nil
	}

	var u models.User
	res = tx.Limit(1).Find(&u, userID)
	if res.Error != nil {
		return nil, res.Error
	}
	if res.RowsAffected == 0 || u.ReferredByID == nil {
		return nil, nil
	}

	var session models.UserChallengeProgress
	res = tx.Where("user_id = ? AND challenge_id = ?", *u.ReferredByID, challengeID).Limit(1).Find(&session)
	if res.Error != nil {
		return nil, res.Error
	}
	if res.RowsAffected == 0 {
		return nil, nil
	}
	return &session, nil
}

func (r *Repository) IncrementProgress(tx *gorm.DB, sessionID uint) (bool, error) {
	res := tx.Model(&models.UserChallengeProgress{}).
		Where("id = ? AND completed_at IS NULL", sessionID).
		Update("progress", gorm.Expr("progress + 1"))
	if res.Error != nil {
		return false, res.Error
	}
	var s models.UserChallengeProgress
	if err := tx.First(&s, sessionID).Error; err != nil {
		return false, err
	}
	if s.EffectiveTarget == nil || s.Progress < *s.EffectiveTarget {
		return false, nil
	}
	res2 := tx.Model(&models.UserChallengeProgress{}).
		Where("id = ? AND completed_at IS NULL", sessionID).
		Update("completed_at", time.Now())
	if res2.Error != nil {
		return false, res2.Error
	}
	return res2.RowsAffected > 0, nil
}

func (r *Repository) CreateSession(tx *gorm.DB, creatorID uint, ch models.Challenge, teamSize int) (*models.UserChallengeProgress, error) {
	eff := int(math.Round(float64(ch.TargetCount) * TeamCoefficient(teamSize)))
	s := models.UserChallengeProgress{
		UserID:          creatorID,
		ChallengeID:     ch.ID,
		IsTeam:          teamSize > 1,
		TeamSizeAtStart: &teamSize,
		EffectiveTarget: &eff,
	}
	if err := tx.Create(&s).Error; err != nil {
		return nil, err
	}
	return &s, nil
}

func (r *Repository) TryInsertReward(tx *gorm.DB, sessionID, userID uint, xp int64) (bool, uint, error) {
	row := models.ChallengeReward{SessionID: sessionID, UserID: userID, XP: xp}
	res := tx.Clauses(clause.OnConflict{DoNothing: true}).Create(&row)
	if res.Error != nil {
		return false, 0, res.Error
	}
	return res.RowsAffected > 0, row.ID, nil
}

func (r *Repository) SetRewardPromo(tx *gorm.DB, rewardID uint, code string) error {
	return tx.Model(&models.ChallengeReward{}).
		Where("id = ?", rewardID).
		Update("promo_code", code).Error
}

func TeamCoefficient(n int) float64 {
	if n <= 1 {
		return 1.0
	}
	return math.Pow(float64(n), 1.3)
}