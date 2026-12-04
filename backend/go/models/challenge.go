package models

import "time"

// Challenge — задание с дедлайном. Соло или командное.
type Challenge struct {
	ID          uint   `gorm:"primaryKey"`
	Code        string `gorm:"uniqueIndex;size:64"`
	Category    string `gorm:"size:50;index"` // smile | payment | mission | streak | team
	Name        string `gorm:"size:200"`
	Description string `gorm:"size:1000"`
	Icon        string `gorm:"size:16;not null;default:''"`
	IconColor   string `gorm:"size:16;not null;default:''"`

	// Базовая цель. Для командных умножается на TeamCoefficient(teamSizeAtStart).
	TargetCount int    `gorm:"default:1"`
	XPReward    int    `gorm:"default:0"`
	HasReward   bool   `gorm:"default:false"`
	RewardTitle string `gorm:"size:200"`

	IsTeam bool `gorm:"default:false;index"` // false = соло-челлендж

	StartsAt time.Time `gorm:"index"` // NOT NULL — у челленджа всегда есть окно
	EndsAt   time.Time `gorm:"index"`

	CreatedAt time.Time
	UpdatedAt time.Time
}

func ValidChallengeIconColor(color string) bool {
	switch color {
	case "", "blue", "green", "purple", "orange":
		return true
	default:
		return false
	}
}

// Active — идёт ли челлендж в момент at.
func (c Challenge) Active(at time.Time) bool {
	return !at.Before(c.StartsAt) && !at.After(c.EndsAt)
}
