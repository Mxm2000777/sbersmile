package models

import "time"

// ChallengeReward — факт выдачи награды участнику сессии челленджа.
// Уникальность (session_id, user_id) гарантирует «один раз на человека».
type ChallengeReward struct {
	ID         uint    `gorm:"primaryKey"`
	SessionID  uint    `gorm:"uniqueIndex:idx_reward_session_user"`
	UserID     uint    `gorm:"uniqueIndex:idx_reward_session_user;index"`
	XP         int64   `gorm:"default:0"`
	PromoCode  *string `gorm:"size:100"`
	RevealedAt *time.Time
	CreatedAt  time.Time
}
