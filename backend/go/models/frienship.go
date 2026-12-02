package models

import "time"

// Friendship — ненаправленная дружба (= рефералка: перешёл по коду → друг).
// Храним с UserID < FriendID, уникальный индекс на пару.
type Friendship struct {
	ID       uint `gorm:"primaryKey"`
	UserID   uint `gorm:"uniqueIndex:idx_pair"` // меньший ID
	FriendID uint `gorm:"uniqueIndex:idx_pair"` // больший ID

	CreatedAt time.Time

	User   User `gorm:"foreignKey:UserID"`
	Friend User `gorm:"foreignKey:FriendID"`
}

// NewFriendship создаёт пару с гарантией UserID < FriendID.
func NewFriendship(a, b uint) Friendship {
	if a > b {
		a, b = b, a
	}
	return Friendship{UserID: a, FriendID: b}
}