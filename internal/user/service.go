package user

import (
	"errors"

	"sbersmile/models"
)

// ErrUsernameRequired — бизнес-ошибка валидации.
var ErrUsernameRequired = errors.New("username is required")

// Service — бизнес-логика пользователей. Не знает ни про Fiber, ни про GORM.
type Service struct {
	repo *Repository
}

func NewService(repo *Repository) *Service {
	return &Service{repo: repo}
}

// List — список пользователей (по убыванию XP — готовый рейтинг).
func (s *Service) List() ([]models.User, error) {
	return s.repo.FindAll()
}

// Register — регистрация по внешнему ID (sber_id / phone).
// Идемпотентна: повторный вызов с тем же ExternalID вернёт существующего.
func (s *Service) Register(externalID, username string) (*models.User, error) {
	if username == "" {
		return nil, ErrUsernameRequired
	}

	if existing, err := s.repo.FindByExternalID(externalID); err != nil {
		return nil, err
	} else if existing != nil {
		return existing, nil
	}

	u := &models.User{ExternalID: externalID, Username: username}
	if err := s.repo.Create(u); err != nil {
		return nil, err
	}
	return u, nil
}
