package models

import "time"

// User — профиль и агрегированные игровые метрики.
type User struct {
	ID         uint   `gorm:"primaryKey"`
	ExternalID string `gorm:"uniqueIndex;size:64"` // sber_id / phone
	Username   string `gorm:"size:100"`

	XP    int64 `gorm:"default:0;index"` // рейтинг по опыту
	Level int   `gorm:"default:1;index"` // рейтинг по уровню

	Streak         int        `gorm:"default:0;index"` // текущая серия дней
	MaxStreak      int        `gorm:"default:0"`       // рекорд серии (не сбрасывается)
	LastStreakDate *time.Time `gorm:"index"`           // дата последней засчитанной активности

	// Код для приглашения друзей. Лениво генерится при первом запросе.
	ReferralCode *string `gorm:"uniqueIndex;size:16"`

	// Кто пригласил (заполняется один раз при регистрации по коду/ссылке).
	ReferredByID *uint `gorm:"index"`

	CreatedAt time.Time
	UpdatedAt time.Time

	Achievements []UserAchievementProgress `gorm:"foreignKey:UserID"`
	Challenges   []UserChallengeProgress   `gorm:"foreignKey:UserID"`
}