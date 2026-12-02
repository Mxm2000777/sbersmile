package gamification

import "time"

const (
	CategorySmile   = "smile"
	CategoryPayment = "payment"
	CategoryMission = "mission"
	CategoryStreak  = "streak"
)

type Event struct {
	UserID   uint
	Category string
	EventID  string // уникальный (webhook_id/uuid). Пусто = не проверять.
	At       time.Time
}