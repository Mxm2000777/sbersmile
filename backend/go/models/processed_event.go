package models

import "time"

// ProcessedEvent — идемпотентность входящих событий (вебхуки, повторы).
type ProcessedEvent struct {
	ID            uint   `gorm:"primaryKey"`
	EventID       string `gorm:"uniqueIndex:idx_event_key;size:128"`
	Category      string `gorm:"uniqueIndex:idx_event_key;size:50"`
	UserID        uint   `gorm:"uniqueIndex:idx_event_key"`
	AmountKopecks int64
	XPGained      int64
	UDSGiftStatus string `gorm:"size:16;not null;default:''"`
	PaymentResult []byte
	ResultSeenAt  *time.Time
	CreatedAt     time.Time
}
