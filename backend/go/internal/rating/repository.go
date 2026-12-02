package rating

import (
	"gorm.io/gorm"

	"sbersmile/models"
)

type Repository struct{ db *gorm.DB }

func NewRepository(db *gorm.DB) *Repository { return &Repository{db: db} }

func (r *Repository) TopByLevel(limit int) ([]models.User, error) {
	list := make([]models.User, 0)
	err := r.db.Order("level DESC, xp DESC").Limit(limit).Find(&list).Error
	return list, err
}

func (r *Repository) TopByStreak(limit int) ([]models.User, error) {
	list := make([]models.User, 0)
	err := r.db.Order("max_streak DESC, streak DESC").Limit(limit).Find(&list).Error
	return list, err
}