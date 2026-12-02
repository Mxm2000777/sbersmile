package gamification

import (
	"time"

	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"sbersmile/internal/achievement"
	"sbersmile/internal/challenge"
	"sbersmile/models"
)

type UserHandler interface {
	UpdateStreak(id uint, at time.Time) (int, error)
}

type AchievementHandler interface {
	OnEvent(userID uint, category string, streak int) ([]achievement.Unlocked, error)
}

type ChallengeHandler interface {
	OnEvent(userID uint, category string, at time.Time) ([]challenge.Completed, error)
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
	if dup, err := p.markIfNew(e); err != nil || dup {
		return err
	}
	streak, err := p.users.UpdateStreak(e.UserID, e.At)
	if err != nil {
		return err
	}
	if _, err := p.achievements.OnEvent(e.UserID, e.Category, streak); err != nil {
		return err
	}
	if _, err := p.challenges.OnEvent(e.UserID, e.Category, e.At); err != nil {
		return err
	}
	return nil
}

func (p *Processor) markIfNew(e Event) (bool, error) {
	if e.EventID == "" {
		return false, nil
	}
	res := p.db.Clauses(clause.OnConflict{DoNothing: true}).Create(&models.ProcessedEvent{
		EventID: e.EventID, Category: e.Category, UserID: e.UserID,
	})
	if res.Error != nil {
		return false, res.Error
	}
	return res.RowsAffected == 0, nil
}