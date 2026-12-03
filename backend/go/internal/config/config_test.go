package config

import (
	"reflect"
	"strings"
	"testing"
)

func TestDatabaseTransportAndMigrationSettings(t *testing.T) {
	t.Setenv("DB_USER", "demo")
	t.Setenv("DB_PASSWORD", "test-only-password")
	t.Setenv("DB_NAME", "demo")
	t.Setenv("JWT_SECRET", strings.Repeat("x", 32))
	t.Setenv("ADMIN_LOGIN", "")
	t.Setenv("ADMIN_PASSWORD_HASH", "")
	t.Setenv("APP_CORS_ORIGINS", "")
	t.Setenv("DB_AUTO_MIGRATE", "false")
	t.Setenv("DB_HOST", "db.example.test")
	t.Setenv("DB_SSLMODE", "disable")
	if _, err := Load(); err == nil {
		t.Fatal("remote database accepted without TLS verification")
	}
	t.Setenv("DB_SSLMODE", "")
	cfg, err := Load()
	if err != nil || cfg.Database.SSLMode != "verify-full" || cfg.Database.AutoMigrate {
		t.Fatalf("unexpected secure defaults: %v", err)
	}
	t.Setenv("DB_HOST", "127.0.0.1")
	t.Setenv("DB_SSLMODE", "disable")
	if _, err := Load(); err != nil {
		t.Fatalf("local development connection was blocked: %v", err)
	}
	t.Setenv("DB_HOST", "cnpg-sbersmile-rw")
	if _, err := Load(); err != nil {
		t.Fatalf("internal Amvera database was blocked: %v", err)
	}
}

func TestAllowedOrigins(t *testing.T) {
	want := []string{"http://127.0.0.1:5175", "https://admin.example.test"}
	origins, err := allowedOrigins(strings.Join(want, ", "))
	if err != nil || !reflect.DeepEqual(origins, want) {
		t.Fatalf("exact origins were rejected: %v", err)
	}
	for _, invalid := range []string{"*", "https://*.example.test", "http://admin.example.test", "https://admin.example.test/path"} {
		if _, err := allowedOrigins(invalid); err == nil {
			t.Errorf("accepted insecure or invalid origin %q", invalid)
		}
	}
}
