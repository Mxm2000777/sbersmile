package models

import "time"

type User struct {
	ID         uint   `gorm:"primaryKey"`
	ExternalID string `gorm:"uniqueIndex;size:64"`
	Username   string `gorm:"size:100"`

	PasswordHash         string `gorm:"size:128" json:"-"`
	Email                string `gorm:"size:254"`
	NotificationsEnabled bool   `gorm:"default:true"`
	ProfileVisible       bool   `gorm:"default:true"`
	City                 string `gorm:"size:100;index"`
	Avatar               []byte `json:"-"`

	XP    int64 `gorm:"default:0;index"`
	Level int   `gorm:"default:1;index"`

	Streak         int        `gorm:"default:0;index"`
	MaxStreak      int        `gorm:"default:0"`
	LastStreakDate *time.Time `gorm:"index"`

	ReferralCode *string `gorm:"uniqueIndex;size:16"`
	ReferredByID *uint   `gorm:"index"`

	CreatedAt time.Time
	UpdatedAt time.Time

	Achievements []UserAchievementProgress `gorm:"foreignKey:UserID"`
	Challenges   []UserChallengeProgress   `gorm:"foreignKey:UserID"`
}
