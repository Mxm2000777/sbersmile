// Package config — загрузка конфигурации из переменных окружения.
package config

import (
	"errors"
	"net"
	"net/url"
	"os"
	"strings"
)

// Config — корневая конфигурация приложения.
type Config struct {
	Port              string // :3000
	Prefork           bool
	Database          DatabaseConfig
	JWTSecret         string
	AdminLogin        string
	AdminPasswordHash string
	CORSOrigins       []string
}

// DatabaseConfig — параметры подключения к Postgres.
type DatabaseConfig struct {
	Host        string
	Port        string
	User        string
	Password    string
	Name        string
	SSLMode     string
	AutoMigrate bool
}

// DSN собирает строку подключения для pgx/gorm.
func (d DatabaseConfig) DSN() string {
	query := url.Values{"sslmode": {d.SSLMode}}
	return (&url.URL{
		Scheme: "postgres", Host: net.JoinHostPort(d.Host, d.Port),
		User: url.UserPassword(d.User, d.Password), Path: "/" + d.Name, RawQuery: query.Encode(),
	}).String()
}

func Load() (Config, error) {
	migrations := getEnv("DB_AUTO_MIGRATE", "true")
	if migrations != "true" && migrations != "false" {
		return Config{}, errors.New("DB_AUTO_MIGRATE must be true or false")
	}
	origins, err := allowedOrigins(os.Getenv("APP_CORS_ORIGINS"))
	if err != nil {
		return Config{}, err
	}
	address := "127.0.0.1:3000"
	if port := os.Getenv("PORT"); port != "" {
		address = ":" + port
	}
	cfg := Config{
		Port:              getEnv("APP_PORT", address),
		Prefork:           getEnv("APP_PREFORK", "false") == "true",
		JWTSecret:         os.Getenv("JWT_SECRET"),
		AdminLogin:        os.Getenv("ADMIN_LOGIN"),
		AdminPasswordHash: os.Getenv("ADMIN_PASSWORD_HASH"),
		CORSOrigins:       origins,
		Database: DatabaseConfig{
			Host:        getEnv("DB_HOST", "127.0.0.1"),
			Port:        getEnv("DB_PORT", "5432"),
			User:        os.Getenv("DB_USER"),
			Password:    os.Getenv("DB_PASSWORD"),
			Name:        os.Getenv("DB_NAME"),
			SSLMode:     getEnv("DB_SSLMODE", "verify-full"),
			AutoMigrate: migrations == "true",
		},
	}
	if cfg.Database.User == "" || cfg.Database.Password == "" || cfg.Database.Name == "" {
		return Config{}, errors.New("DB_USER, DB_PASSWORD and DB_NAME are required")
	}
	if cfg.Database.SSLMode != "verify-full" &&
		!(cfg.Database.SSLMode == "disable" && (isLoopback(cfg.Database.Host) || isAmveraDatabase(cfg.Database.Host))) {
		return Config{}, errors.New("DB_SSLMODE must be verify-full, or disable for localhost or an internal Amvera database")
	}
	if len(cfg.JWTSecret) < 32 {
		return Config{}, errors.New("JWT_SECRET must contain at least 32 bytes")
	}
	if (cfg.AdminLogin == "") != (cfg.AdminPasswordHash == "") {
		return Config{}, errors.New("ADMIN_LOGIN and ADMIN_PASSWORD_HASH must be configured together")
	}
	return cfg, nil
}

func isAmveraDatabase(host string) bool {
	// Amvera exposes managed PostgreSQL through a single-label private DNS name.
	if strings.Contains(host, ".") || !strings.HasSuffix(host, "-rw") {
		return false
	}
	return strings.HasPrefix(host, "cnpg-") ||
		(strings.HasPrefix(host, "amvera-") && strings.Contains(host, "-cnpg-"))
}

func isLoopback(host string) bool {
	if strings.EqualFold(host, "localhost") {
		return true
	}
	ip := net.ParseIP(host)
	return ip != nil && ip.IsLoopback()
}

func allowedOrigins(value string) ([]string, error) {
	if strings.TrimSpace(value) == "" {
		return nil, nil
	}
	var origins []string
	for _, entry := range strings.Split(value, ",") {
		origin := strings.TrimSpace(entry)
		uri, err := url.Parse(origin)
		if err != nil || uri.Hostname() == "" || uri.User != nil ||
			uri.Path != "" || uri.RawQuery != "" || uri.ForceQuery || uri.Fragment != "" ||
			strings.Contains(origin, "*") ||
			(uri.Scheme != "https" && !(uri.Scheme == "http" && isLoopback(uri.Hostname()))) {
			return nil, errors.New("APP_CORS_ORIGINS must contain exact HTTPS origins or local HTTP origins")
		}
		origins = append(origins, origin)
	}
	return origins, nil
}

func getEnv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
