// Package user — feature-модуль «пользователь»: handler → service → repository.
package user

import (
	"errors"

	"gorm.io/gorm"

	"sbersmile/models"
)

// Repository — доступ к хранилищу пользователей. Только здесь живут GORM-запросы.
type Repository struct {
	db *gorm.DB
}

func NewRepository(db *gorm.DB) *Repository {
	return &Repository{db: db}
}

func (r *Repository) FindAll() ([]models.User, error) {
	var users []models.User
	err := r.db.Order("xp DESC").Find(&users).Error
	return users, err
}

func (r *Repository) FindByID(id uint) (*models.User, error) {
	var u models.User
	if err := r.db.First(&u, id).Error; err != nil {
		return nil, err
	}
	return &u, nil
}

func (r *Repository) FindByExternalID(externalID string) (*models.User, error) {
	var u models.User
	err := r.db.Where("external_id = ?", externalID).First(&u).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, nil
	}
	return &u, err
}

func (r *Repository) Create(u *models.User) error {
	return r.db.Create(u).Error
}
