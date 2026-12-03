package models

import "gorm.io/gorm"

func All() []interface{} {
	return []interface{}{
		&User{},
		&Achievement{},
		&Challenge{},
		&UserAchievementProgress{},
		&UserChallengeProgress{},
		&Friendship{},
		&ChallengeReward{},
		&ProcessedEvent{},
		&UdsLink{}, &UdsPayment{},
	}
}

func Migrate(db *gorm.DB) error {
	return db.AutoMigrate(All()...)
}
