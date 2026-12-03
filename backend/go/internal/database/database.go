// Package database — подключение к Postgres через GORM и миграции.
package database

import (
	"log"
	"os"
	"time"

	"gorm.io/driver/postgres"
	"gorm.io/gorm"
	gormlogger "gorm.io/gorm/logger"

	"sbersmile/internal/config"
)

// Connect открывает пул соединений с PostgreSQL.
// При ошибке — fatal: без БД приложение бессмысленно.
func Connect(cfg config.DatabaseConfig) *gorm.DB {
	db, err := gorm.Open(postgres.Open(cfg.DSN()), &gorm.Config{
		TranslateError: true,
		Logger: gormlogger.New(log.New(os.Stderr, "", log.LstdFlags), gormlogger.Config{
			SlowThreshold: time.Second, LogLevel: gormlogger.Warn, ParameterizedQueries: true,
		}),
	})
	if err != nil {
		log.Fatal("database: connection failed; check DB_* configuration")
	}

	log.Println("database: connected")
	return db
}
