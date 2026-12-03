package main

import (
	"io"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/gofiber/fiber/v3"
)

func TestWebRoutes(t *testing.T) {
	root := t.TempDir()
	t.Setenv("WEB_ROOT", root)
	for path, body := range map[string]string{
		"landing/index.html": "landing", "landing/main.js": "landing script",
		"admin/index.html": "admin", "admin/flutter_bootstrap.js": "admin script",
	} {
		full := filepath.Join(root, path)
		if err := os.MkdirAll(filepath.Dir(full), 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(full, []byte(body), 0600); err != nil {
			t.Fatal(err)
		}
	}
	app := fiber.New()
	app.Get("/api/example", func(c fiber.Ctx) error { return c.JSON(fiber.Map{"ok": true}) })
	registerWeb(app)
	for _, tt := range []struct {
		method, path string
		status       int
		body         string
	}{
		{"GET", "/", 200, "landing"},
		{"GET", "/landing/main.js", 200, "landing script"},
		{"GET", "/admin", 303, ""},
		{"GET", "/admin/", 200, "admin"},
		{"GET", "/admin/flutter_bootstrap.js", 200, "admin script"},
		{"GET", "/api/example", 200, `{"ok":true}`},
		{"GET", "/api/missing", 404, ""},
		{"HEAD", "/sbersmile.apk", 404, ""},
	} {
		resp, err := app.Test(httptest.NewRequest(tt.method, tt.path, nil))
		if err != nil {
			t.Fatal(err)
		}
		body, err := io.ReadAll(resp.Body)
		resp.Body.Close()
		if err != nil || resp.StatusCode != tt.status || (tt.body != "" && string(body) != tt.body) {
			t.Errorf("%s %s: got %d %q, want %d %q", tt.method, tt.path, resp.StatusCode, body, tt.status, tt.body)
		}
	}
	if err := os.WriteFile(filepath.Join(root, "landing", "sbersmile.apk"), []byte("fixture"), 0600); err != nil {
		t.Fatal(err)
	}
	resp, err := app.Test(httptest.NewRequest("HEAD", "/sbersmile.apk", nil))
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	if resp.StatusCode != 200 || !strings.Contains(resp.Header.Get("Content-Disposition"), "attachment") {
		t.Fatalf("APK HEAD: status=%d disposition=%s", resp.StatusCode, resp.Header.Get("Content-Disposition"))
	}
}
