// Package config — загрузка конфигурации из переменных окружения.
package config

import (
	"fmt"
	"os"
)

// Config — корневая конфигурация приложения.
type Config struct {
	Port     string // :3000
	Prefork  bool
	Database DatabaseConfig
}

// DatabaseConfig — параметры подключения к Postgres.
type DatabaseConfig struct {
	Host     string
	Port     string
	User     string
	Password string
	Name     string
	SSLMode  string
}

// DSN собирает строку подключения для pgx/gorm.
func (d DatabaseConfig) DSN() string {
	return fmt.Sprintf(
		"host=%s port=%s user=%s password=%s dbname=%s sslmode=%s",
		d.Host, d.Port, d.User, d.Password, d.Name, d.SSLMode,
	)
}

// Load читает env с дефолтами, удобными для локальной разработки.
func Load() Config {
	return Config{
		Port:    getEnv("APP_PORT", ":3000"),
		Prefork: getEnv("APP_PREFORK", "false") == "true",
		Database: DatabaseConfig{
			Host:     getEnv("DB_HOST", "ep-small-king-bimc30xy-pooler.c-5.ap-southeast-1.aws.neon.tech"),
			Port:     getEnv("DB_PORT", "5432"),
			User:     getEnv("DB_USER", "neondb_owner"),
			Password: getEnv("DB_PASSWORD", "npg_pVvPmDNCE58j"),
			Name:     getEnv("DB_NAME", "neondb"),
			SSLMode:  getEnv("DB_SSLMODE", "require"),
	

		},
	}
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
