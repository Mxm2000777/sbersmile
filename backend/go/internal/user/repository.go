package user

import (
	"crypto/rand"
	"encoding/hex"
	"errors"
	"math"
	"time"

	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"sbersmile/internal/password"
	"sbersmile/models"
)

var ErrNotFound = errors.New("user not found")
var ErrReferralCodeNotFound = errors.New("referral code not found")

func DemoCities() []string {
	return []string{"Якутск", "Владивосток", "Екатеринбург", "Иркутск", "Казань", "Москва", "Новосибирск", "Санкт-Петербург", "Хабаровск"}
}

type Repository struct{ db *gorm.DB }

func NewRepository(db *gorm.DB) *Repository { return &Repository{db: db} }

func (r *Repository) DB() *gorm.DB { return r.db }

func LevelFromXP(xp int64) int {
	if xp <= 0 {
		return 1
	}
	return int(math.Sqrt(float64(xp)/100.0)) + 1
}

func (r *Repository) FindByID(id uint) (*models.User, error) {
	var u models.User
	res := r.db.Limit(1).Find(&u, id)
	if res.Error != nil {
		return nil, res.Error
	}
	if res.RowsAffected == 0 {
		return nil, ErrNotFound
	}
	return &u, nil
}

// CreateInput — все поля, которые может задать админ.
type CreateInput struct {
	ExternalID string
	Username   string
	Password   string
	City       string
	RefCode    string
	Email      string
}

func (r *Repository) Create(in CreateInput) (*models.User, error) {
	if in.ExternalID == "" || in.Username == "" {
		return nil, errors.New("external_id and username required")
	}
	u := models.User{
		ExternalID: in.ExternalID,
		Username:   in.Username,
		City:       in.City,
		Email:      in.Email,
		Level:      1,
	}
	if in.Password != "" {
		hash, err := password.Hash(in.Password)
		if err != nil {
			return nil, err
		}
		u.PasswordHash = hash
	}
	if in.RefCode != "" {
		var ref models.User
		res := r.db.Limit(1).Where("referral_code = ?", in.RefCode).Find(&ref)
		if res.Error != nil {
			return nil, res.Error
		}
		if res.RowsAffected == 0 {
			return nil, ErrReferralCodeNotFound
		}
		u.ReferredByID = &ref.ID
	}
	own := "SM" + randHex(3)
	u.ReferralCode = &own
	if err := r.db.Create(&u).Error; err != nil {
		return nil, err
	}
	return &u, nil
}

func (r *Repository) List(limit int) ([]models.User, error) {
	if limit <= 0 || limit > 500 {
		limit = 200
	}
	out := make([]models.User, 0)
	err := r.db.Order("id DESC").Limit(limit).Find(&out).Error
	return out, err
}

func (r *Repository) AddXP(id uint, delta int64) (int, bool, error) {
	var lvl int
	var up bool
	err := r.db.Transaction(func(tx *gorm.DB) error {
		var err error
		lvl, up, err = r.AddXPInTx(tx, id, delta)
		return err
	})
	return lvl, up, err
}

func (r *Repository) AddXPInTx(tx *gorm.DB, id uint, delta int64) (int, bool, error) {
	if delta <= 0 {
		var u models.User
		if err := tx.First(&u, id).Error; err != nil {
			return 0, false, err
		}
		return u.Level, false, nil
	}
	var u models.User
	if err := tx.Clauses(clause.Locking{Strength: "UPDATE"}).First(&u, id).Error; err != nil {
		return 0, false, err
	}
	old := u.Level
	u.XP += delta
	u.Level = LevelFromXP(u.XP)
	if err := tx.Save(&u).Error; err != nil {
		return 0, false, err
	}
	return u.Level, u.Level > old, nil
}

func (r *Repository) UpdateStreak(id uint, at time.Time) (int, error) {
	var streak int
	err := r.db.Transaction(func(tx *gorm.DB) error {
		var err error
		streak, err = r.UpdateStreakInTx(tx, id, at)
		return err
	})
	return streak, err
}

func (r *Repository) UpdateStreakInTx(tx *gorm.DB, id uint, at time.Time) (int, error) {
	var u models.User
	if err := tx.Clauses(clause.Locking{Strength: "UPDATE"}).First(&u, id).Error; err != nil {
		return 0, err
	}
	today := truncateDay(at)
	switch {
	case u.LastStreakDate == nil:
		u.Streak = 1
	case !truncateDay(u.LastStreakDate.In(at.Location())).Before(today):
		return u.Streak, nil
	case truncateDay(u.LastStreakDate.In(at.Location())).Equal(today.AddDate(0, 0, -1)):
		u.Streak++
	default:
		u.Streak = 1
	}
	u.MaxStreak = max(u.MaxStreak, u.Streak)
	u.LastStreakDate = &today
	return u.Streak, tx.Save(&u).Error
}

func (r *Repository) TeamIDs(creatorID uint) ([]uint, error) {
	ids := make([]uint, 0)
	err := r.db.Model(&models.User{}).
		Where("id = ? OR referred_by_id = ?", creatorID, creatorID).
		Pluck("id", &ids).Error
	return ids, err
}

func truncateDay(t time.Time) time.Time {
	return time.Date(t.Year(), t.Month(), t.Day(), 0, 0, 0, 0, t.Location())
}

func randHex(n int) string {
	b := make([]byte, n)
	_, _ = rand.Read(b)
	return hex.EncodeToString(b)
}
