package models

import "time"


type Friendship struct {
	ID       uint `gorm:"primaryKey"`
	UserID   uint `gorm:"uniqueIndex:idx_pair"`
	FriendID uint `gorm:"uniqueIndex:idx_pair"`

	Status    FriendStatus `gorm:"size:20;default:'accepted';index"`
	CreatedAt time.Time

	User   User `gorm:"foreignKey:UserID"`
	Friend User `gorm:"foreignKey:FriendID"`
}