package models

import "time"

// UserChallengeProgress — прогресс по челленджу (соло или команда).
//
// Соло (IsTeam=false): одна строка на (user, challenge), EffectiveTarget = nil.
// Команда (IsTeam=true): одна строка на сессию, UserID = создатель,
// Progress = суммарный вклад всех участников,
// EffectiveTarget = TargetCount * TeamCoefficient(TeamSizeAtStart).
type UserChallengeProgress struct {
	ID          uint `gorm:"primaryKey"`
	UserID      uint `gorm:"uniqueIndex:idx_user_challenge"` // создатель (для команды) или сам игрок
	ChallengeID uint `gorm:"uniqueIndex:idx_user_challenge"`

	Progress    int        `gorm:"default:0"`
	CompletedAt *time.Time
	PromoCode   *string `gorm:"size:100;index"`

	IsTeam          bool `gorm:"default:false;index"`
	TeamSizeAtStart *int // nil для соло
	EffectiveTarget *int // nil для соло

	CreatedAt time.Time
	UpdatedAt time.Time

	Challenge Challenge `gorm:"foreignKey:ChallengeID"`
	User      User      `gorm:"foreignKey:UserID"`
}