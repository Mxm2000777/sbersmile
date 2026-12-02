package models

import "time"

// UserAchievementProgress — прогресс по ачивке. Одна строка на пару (user, achievement).
type UserAchievementProgress struct {
	ID            uint `gorm:"primaryKey"`
	UserID        uint `gorm:"uniqueIndex:idx_user_achievement"`
	AchievementID uint `gorm:"uniqueIndex:idx_user_achievement"`

	Progress    int        `gorm:"default:0"`
	CompletedAt *time.Time // nil = не завершено
	PromoCode   *string    `gorm:"size:100;index"`

	CreatedAt time.Time
	UpdatedAt time.Time

	Achievement Achievement `gorm:"foreignKey:AchievementID"`
	User        User        `gorm:"foreignKey:UserID"`
}