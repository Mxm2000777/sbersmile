// Package database — подключение к Postgres через GORM и миграции.
package database

import (
	"log"

	"gorm.io/driver/postgres"
	"gorm.io/gorm"
	gormlogger "gorm.io/gorm/logger"

	"sbersmile/internal/config"
	"sbersmile/models"
)

// Connect открывает пул соединений и прогоняет AutoMigrate всех моделей.
// При ошибке — fatal: без БД приложение бессмысленно.
func Connect(cfg config.DatabaseConfig) *gorm.DB {
	db, err := gorm.Open(postgres.Open(cfg.DSN()), &gorm.Config{
		Logger: gormlogger.Default.LogMode(gormlogger.Warn),
	})
	if err != nil {
		log.Fatalf("database: connect: %v", err)
	}

	if err := models.Migrate(db); err != nil {
		log.Fatalf("database: migrate: %v", err)
	}

	log.Println("database: connected and migrated")
	return db
}
