package gameapi

import (
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gofiber/fiber/v3"
	"github.com/golang-jwt/jwt/v5"

	"sbersmile/internal/admin"
	"sbersmile/internal/session"
)

func TestGameRoutePermissions(t *testing.T) {
	const secret = "local-routing-test-session-secret"
	auth, err := session.New(nil, nil, secret, "", "")
	if err != nil {
		t.Fatal(err)
	}
	app := fiber.New()
	v1 := app.Group("/api/v1", auth.Authenticate, session.AuthorizeLegacy)
	game := v1.Group("/game")
	New(nil, nil, nil, nil).Register(game, nil, func(c fiber.Ctx) error {
		return c.SendStatus(fiber.StatusOK)
	})
	admin.NewHandler(nil).RegisterManagementRoutes(game.Group("/admin"), auth.CreateDemoUser)

	sign := func(role, subject string) string {
		t.Helper()
		token, err := jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.MapClaims{
			"role": role, "sub": subject, "iss": "sbersmile-api",
			"aud": "sbersmile-clients", "exp": time.Now().Add(time.Hour).Unix(),
		}).SignedString([]byte(secret))
		if err != nil {
			t.Fatal(err)
		}
		return token
	}
	admin := sign("admin", "admin")
	player := sign("user", "1")
	for _, check := range []struct {
		method, path, token string
		want                int
	}{
		{http.MethodGet, "/admin/config", admin, http.StatusOK},
		{http.MethodGet, "/admin/config", player, http.StatusForbidden},
		{http.MethodGet, "/admin/unknown", admin, http.StatusNotFound},
		{http.MethodPost, "/admin/users", admin, http.StatusBadRequest},
		{http.MethodPost, "/admin/users", player, http.StatusForbidden},
		{http.MethodPost, "/admin/achievements", player, http.StatusForbidden},
		{http.MethodGet, "/admin/teams", player, http.StatusForbidden},
		{http.MethodGet, "/admin/ratings/cities", player, http.StatusForbidden},
		{http.MethodGet, "/admin/ratings/city-users", player, http.StatusForbidden},
		{http.MethodGet, "/admin/metrics", "", http.StatusUnauthorized},
		{http.MethodGet, "/admin/metrics", admin, http.StatusOK},
		{http.MethodGet, "/admin/metrics", player, http.StatusForbidden},
		{http.MethodGet, "/profile", admin, http.StatusForbidden},
		{http.MethodPut, "/account/avatar", "", http.StatusUnauthorized},
		{http.MethodDelete, "/account/avatar", admin, http.StatusForbidden},
		{http.MethodPut, "/account/avatar", player, http.StatusBadRequest},
		{http.MethodGet, "/assistant", player, http.StatusOK},
		{http.MethodPost, "/assistant", "", http.StatusUnauthorized},
		{http.MethodPost, "/assistant", admin, http.StatusForbidden},
		{http.MethodGet, "/payment-results/next", "", http.StatusUnauthorized},
		{http.MethodPost, "/payment-results/1/seen", admin, http.StatusForbidden},
		{http.MethodDelete, "/uds/link", "", http.StatusUnauthorized},
		{http.MethodDelete, "/uds/link", admin, http.StatusForbidden},
		{http.MethodDelete, "/uds/link", player, http.StatusServiceUnavailable},
		{http.MethodPost, "/admin/confirmed-smile-payments", admin, http.StatusServiceUnavailable},
		{http.MethodPost, "/admin/confirmed-smile-payments", player, http.StatusForbidden},
	} {
		req := httptest.NewRequest(check.method, "/api/v1/game"+check.path, nil)
		if check.token != "" {
			req.Header.Set("Authorization", "Bearer "+check.token)
		}
		res, err := app.Test(req)
		if err != nil {
			t.Fatal(err)
		}
		res.Body.Close()
		if res.StatusCode != check.want {
			t.Errorf("%s %s returned %d, want %d", check.method, check.path, res.StatusCode, check.want)
		}
	}
}
