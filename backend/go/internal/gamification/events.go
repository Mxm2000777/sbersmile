package gamification

import "time"

const (
	CategorySmile        = "smile"
	CategoryPayment      = "payment"
	CategoryOtherPayment = "other_payment"
	CategoryAppActivity  = "app_activity"
	CategoryMission      = "mission"
	CategoryStreak       = "streak"
)

type Event struct {
	UserID        uint
	Category      string
	EventID       string // уникальный (webhook_id/uuid). Пусто = не проверять.
	AmountKopecks int64
	At            time.Time
}
