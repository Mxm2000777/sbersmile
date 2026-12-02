package models

import "time"

// UserAchievementProgress — прогресс по ачивке. Одна строка на пару (user, achievement).
// Награда (XP) начисляется в тот же tx, что и CompletedAt.
type UserAchievementProgress struct {
	ID            uint `gorm:"primaryKey"`
	UserID        uint `gorm:"uniqueIndex:idx_user_achievement"`
	AchievementID uint `gorm:"uniqueIndex:idx_user_achievement"`

	Progress    int        `gorm:"default:0"`
	CompletedAt *time.Time // nil = не завершено
	SeenAt      *time.Time `gorm:"index"` // nil = юзер не видел баннер «получено!»

	CreatedAt time.Time
	UpdatedAt time.Time

	Achievement Achievement `gorm:"foreignKey:AchievementID"`
	User        User        `gorm:"foreignKey:UserID"`
}