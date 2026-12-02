package session

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gofiber/fiber/v3"
	"github.com/golang-jwt/jwt/v5"

	"sbersmile/internal/password"
	"sbersmile/models"
)

func TestJWTAccessAndPasswordProtection(t *testing.T) {
	hash, err := password.Hash("A-local-test-password")
	if err != nil {
		t.Fatal(err)
	}
	otherHash, err := password.Hash("A-local-test-password")
	if err != nil {
		t.Fatal(err)
	}
	if hash == otherHash || !password.Verify("A-local-test-password", hash) || password.Verify("wrong-test-password", hash) {
		t.Fatal("password hashes must have unique salt and validate the actual password")
	}
	data, err := json.Marshal(models.User{PasswordHash: hash})
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(data), hash) || strings.Contains(string(data), "PasswordHash") {
		t.Fatal("password hash exposed in a user response")
	}

	handler, err := New(nil, nil, strings.Repeat("x", 32), "admin@example.test", hash)
	if err != nil {
		t.Fatal(err)
	}
	app := fiber.New()
	handler.Register(app.Group("/api/v1"))
	authorized := app.Group("/api/v1", handler.Authenticate, AuthorizeLegacy)
	authorized.Get("/users/:id", func(c fiber.Ctx) error { return c.SendStatus(fiber.StatusOK) })
	authorized.Get("/game/admin/users", RequireAdmin, func(c fiber.Ctx) error { return c.SendStatus(fiber.StatusOK) })

	request := httptest.NewRequest(http.MethodPost, "/api/v1/game/auth/login",
		strings.NewReader(`{"login":"admin@example.test","password":"A-local-test-password"}`))
	request.Header.Set("Content-Type", "application/json")
	response, err := app.Test(request)
	if err != nil {
		t.Fatal(err)
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		t.Fatalf("login status: %d", response.StatusCode)
	}
	var login struct {
		Token string `json:"access_token"`
		Role  string `json:"role"`
	}
	if err := json.NewDecoder(response.Body).Decode(&login); err != nil {
		t.Fatal(err)
	}
	if login.Role != "admin" || login.Token == "" {
		t.Fatal("missing administrator session")
	}

	sign := func(expiration time.Time) string {
		t.Helper()
		token, err := jwt.NewWithClaims(jwt.SigningMethodHS256, claims{
			Role: "user", RegisteredClaims: jwt.RegisteredClaims{
				Subject: "1", Issuer: issuer, Audience: jwt.ClaimStrings{audience},
				ExpiresAt: jwt.NewNumericDate(expiration),
			},
		}).SignedString(handler.key)
		if err != nil {
			t.Fatal(err)
		}
		return token
	}

	user := sign(time.Now().Add(time.Hour))
	expired := sign(time.Now().Add(-time.Hour))
	for _, check := range []struct {
		path, token string
		status      int
	}{
		{"/api/v1/game/admin/users", "", http.StatusUnauthorized},
		{"/api/v1/game/admin/users", login.Token, http.StatusOK},
		{"/api/v1/game/admin/users", user, http.StatusForbidden},
		{"/api/v1/users/1", user, http.StatusOK},
		{"/api/v1/users/2", user, http.StatusForbidden},
		{"/api/v1/users/1", expired, http.StatusUnauthorized},
	} {
		req := httptest.NewRequest(http.MethodGet, check.path, nil)
		if check.token != "" {
			req.Header.Set("Authorization", "Bearer "+check.token)
		}
		res, err := app.Test(req)
		if err != nil {
			t.Fatal(err)
		}
		res.Body.Close()
		if res.StatusCode != check.status {
			t.Errorf("%s returned %d, want %d", check.path, res.StatusCode, check.status)
		}
	}
}
