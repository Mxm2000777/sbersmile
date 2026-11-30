package models

import "time"


type Task struct {
	ID          uint     `gorm:"primaryKey"`
	Code        string   `gorm:"uniqueIndex;size:64"`
	Type        TaskType `gorm:"size:20;index"`
	Category    string   `gorm:"size:50;index"` // smile | payment | mission | streak | team
	Name        string   `gorm:"size:200"`
	Description string   `gorm:"size:1000"`

	TargetCount int  `gorm:"default:1"` // базовая цель (соло; для команды — до коэффициента)
	XPReward    int  `gorm:"default:0"`
	HasReward   bool `gorm:"default:false"` // true → сгенерить промокод при завершении

	IsTeam bool `gorm:"default:false;index"` // true → командный челлендж

	StartsAt *time.Time `gorm:"index"`
	EndsAt   *time.Time `gorm:"index"`

	CreatedAt time.Time
	UpdatedAt time.Time
}

// Active — доступна ли задача в момент at.
func (t Task) Active(at time.Time) bool {
	if t.Type == TaskTypeAchievement {
		return true
	}
	if t.StartsAt != nil && at.Before(*t.StartsAt) {
		return false
	}
	if t.EndsAt != nil && at.After(*t.EndsAt) {
		return false
	}
	return true
}