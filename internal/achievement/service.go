package achievement

import (
	"time"

	"gorm.io/gorm"

	"sbersmile/models"
)

type Service struct {
	repo  *Repository
	users UserXPAdder
}

type UserXPAdder interface {
	AddXPInTx(tx *gorm.DB, id uint, delta int64) (int, bool, error)
}

func NewService(repo *Repository, users UserXPAdder) *Service {
	return &Service{repo: repo, users: users}
}

type Unlocked struct {
	ProgressID  uint
	Achievement models.Achievement
}

func (s *Service) OnEvent(userID uint, category string, streak int) ([]Unlocked, error) {
	list, err := s.repo.ListByCategory(category)
	if err != nil {
		return nil, err
	}
	var unlocked []Unlocked
	err = s.repo.DB().Transaction(func(tx *gorm.DB) error {
		for _, a := range list {
			var pid uint
			var doneAt *time.Time
			if category == "streak" {
				pid, doneAt, err = s.repo.UpsertStreak(tx, userID, a.ID, streak, a.TargetCount)
			} else {
				pid, doneAt, err = s.repo.UpsertIncrement(tx, userID, a.ID, a.TargetCount)
			}
			if err != nil {
				return err
			}
			if doneAt == nil {
				continue
			}
			if a.XPReward > 0 {
				if _, _, err := s.users.AddXPInTx(tx, userID, int64(a.XPReward)); err != nil {
					return err
				}
			}
			unlocked = append(unlocked, Unlocked{ProgressID: pid, Achievement: a})
		}
		return nil
	})
	return unlocked, err
}

func (s *Service) ListForUser(userID uint) ([]AchievementWithProgress, error) {
	return s.repo.ListByUser(userID)
}