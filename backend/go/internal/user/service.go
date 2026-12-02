package user

import (
	"time"

	"gorm.io/gorm"

	"sbersmile/models"
)

type Service struct{ repo *Repository }

func NewService(repo *Repository) *Service { return &Service{repo: repo} }

func (s *Service) Get(id uint) (*models.User, error)           { return s.repo.FindByID(id) }
func (s *Service) List(limit int) ([]models.User, error)       { return s.repo.List(limit) }
func (s *Service) Create(in CreateInput) (*models.User, error) { return s.repo.Create(in) }

func (s *Service) AddXP(id uint, delta int64) (int, bool, error) { return s.repo.AddXP(id, delta) }
func (s *Service) AddXPInTx(tx *gorm.DB, id uint, delta int64) (int, bool, error) {
	return s.repo.AddXPInTx(tx, id, delta)
}
func (s *Service) UpdateStreak(id uint, at time.Time) (int, error) {
	return s.repo.UpdateStreak(id, at)
}
func (s *Service) UpdateStreakInTx(tx *gorm.DB, id uint, at time.Time) (int, error) {
	return s.repo.UpdateStreakInTx(tx, id, at)
}
func (s *Service) TeamIDs(creatorID uint) ([]uint, error) { return s.repo.TeamIDs(creatorID) }
