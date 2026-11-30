package models

import "time"


type UserTaskProgress struct {
	ID     uint `gorm:"primaryKey"`
	UserID uint `gorm:"uniqueIndex:idx_user_task"`
	TaskID uint `gorm:"uniqueIndex:idx_user_task"`

	Progress    int        `gorm:"default:0"`
	CompletedAt *time.Time
	PromoCode   *string `gorm:"size:100;index"`


	IsTeam bool `gorm:"default:false;index"`

	TeamSizeAtStart *int

	EffectiveTarget *int

	CreatedAt time.Time
	UpdatedAt time.Time

	Task Task `gorm:"foreignKey:TaskID"`
	User User `gorm:"foreignKey:UserID"`
}