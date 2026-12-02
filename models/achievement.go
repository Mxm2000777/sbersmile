package models

import "time"

// Achievement — постоянное соло-достижение. Без дедлайна, без команды.
type Achievement struct {
	ID          uint   `gorm:"primaryKey"`
	Code        string `gorm:"uniqueIndex;size:64"` // "first_smile", "payments_200"
	Category    string `gorm:"size:50;index"`       // smile | payment | mission | streak
	Name        string `gorm:"size:200"`
	Description string `gorm:"size:1000"`

	TargetCount int  `gorm:"default:1"`
	XPReward    int  `gorm:"default:0"`
	HasReward   bool `gorm:"default:false"` // true → сгенерить промокод при завершении

	CreatedAt time.Time
	UpdatedAt time.Time
}