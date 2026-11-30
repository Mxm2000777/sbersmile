package models



import "time"


type User struct {
	ID         uint   `gorm:"primaryKey"`
	ExternalID string `gorm:"uniqueIndex;size:64"`
	Name   string `gorm:"size:100"`

	XP    int64 `gorm:"default:0;index"`
	Level int   `gorm:"default:1;index"`

	Streak         int        `gorm:"default:0;index"`
	MaxStreak      int        `gorm:"default:0"`
	LastStreakDate *time.Time `gorm:"index"`

	CreatedAt time.Time
	UpdatedAt time.Time

	Progress []UserTaskProgress `gorm:"foreignKey:UserID"`
}