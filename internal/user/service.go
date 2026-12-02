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
	// Ленивая генерация реферального кода: сразу даём новому пользователю
	// код, по которому друзья смогут его добавить (фича «приглашения»).
	code := referralCodeFor(externalID)
	u.ReferralCode = &code

	if err := s.repo.Create(u); err != nil {
		return nil, err
	}
	return u, nil
}

// referralCodeFor — детерминированный короткий код приглашения из внешнего ID.
func referralCodeFor(externalID string) string {
const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
var h uint64 = 1469598103934665603 // FNV-1a offset (32-bit-ish seed)
for i := 0; i < len(externalID); i++ {
h ^= uint64(externalID[i])
h *= 1099511628211
}
out := make([]byte, 6)
for i := range out {
out[i] = alphabet[h%uint64(len(alphabet))]
h /= uint64(len(alphabet))
}
return "SM" + string(out)
}
