package models

import "time"

// Achievement — постоянное соло-достижение. Без дедлайна, без команды.
// Награда: только XP (промокоды — за челленджи).
type Achievement struct {
	ID          uint   `gorm:"primaryKey"`
	Code        string `gorm:"uniqueIndex;size:64"`
	Category    string `gorm:"size:50;index"`
	Name        string `gorm:"size:200"`
	Description string `gorm:"size:1000"`

	TargetCount int `gorm:"default:1"`
	XPReward    int `gorm:"default:0"`

	CreatedAt time.Time
	UpdatedAt time.Time
}