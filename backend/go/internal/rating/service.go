package rating

import "sbersmile/models"

type Service struct{ repo *Repository }

func NewService(repo *Repository) *Service { return &Service{repo: repo} }

func (s *Service) ByLevel(limit int) ([]models.User, error)  { return s.repo.TopByLevel(limit) }
func (s *Service) ByStreak(limit int) ([]models.User, error) { return s.repo.TopByStreak(limit) }