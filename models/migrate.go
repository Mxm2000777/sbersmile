package models

import "gorm.io/gorm"

// All — список всех моделей для AutoMigrate.
// Новую модель добавляем сюда один раз, чтобы не забыть мигрировать.
func All() []interface{} {
	return []interface{}{
		&User{},
		&Achievement{},
		&Challenge{},
		&UserAchievementProgress{},
		&UserChallengeProgress{},
		&Friendship{},
	}
}

func Migrate(db *gorm.DB) error {
	return db.AutoMigrate(All()...)
}