package session

import (
	"errors"
	"net/mail"
	"regexp"
	"slices"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/gofiber/fiber/v3"
	"github.com/gofiber/fiber/v3/middleware/limiter"
	"github.com/golang-jwt/jwt/v5"
	"gorm.io/gorm"

	"sbersmile/internal/password"
	"sbersmile/internal/user"
	"sbersmile/models"
)

const (
	issuer      = "sbersmile-api"
	audience    = "sbersmile-clients"
	identityKey = "sbersmile.identity"
)

type claims struct {
	Role string `json:"role"`
	jwt.RegisteredClaims
}

type Identity struct {
	UserID uint
	Admin  bool
}

func Current(c fiber.Ctx) Identity {
	identity, _ := c.Locals(identityKey).(Identity)
	return identity
}

type Handler struct {
	db          *gorm.DB
	users       *user.Service
	key         []byte
	adminLogin  string
	adminHash   string
	unknownHash string
}

func New(db *gorm.DB, users *user.Service, secret, adminLogin, adminHash string) (*Handler, error) {
	dummyHash, err := password.Hash("invalid-login-timing-placeholder")
	if err != nil {
		return nil, err
	}
	return &Handler{
		db: db, users: users, key: []byte(secret),
		adminLogin: strings.ToLower(strings.TrimSpace(adminLogin)),
		adminHash:  adminHash, unknownHash: dummyHash,
	}, nil
}

func (h *Handler) Register(r fiber.Router) {
	limited := limiter.New(limiter.Config{Max: 10, Expiration: time.Minute})
	r.Post("/game/auth/login", limited, h.login)
	r.Post("/game/auth/register", limited, h.register)
}

type credentials struct {
	Login    string `json:"login"`
	Password string `json:"password"`
	Name     string `json:"name"`
}

func (h *Handler) login(c fiber.Ctx) error {
	var input credentials
	if err := c.Bind().Body(&input); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "invalid credentials payload")
	}
	login := strings.ToLower(strings.TrimSpace(input.Login))
	if h.adminLogin != "" && login == h.adminLogin {
		if password.Verify(input.Password, h.adminHash) {
			return h.respond(c, "admin", "admin")
		}
	} else {
		var account models.User
		err := h.db.Where("external_id = ?", login).First(&account).Error
		if err != nil && !errors.Is(err, gorm.ErrRecordNotFound) {
			return err
		}
		hash := account.PasswordHash
		if !strings.HasPrefix(hash, "argon2id-") {
			hash = h.unknownHash
		}
		if verified := password.Verify(input.Password, hash); err == nil && hash != h.unknownHash && verified {
			return h.respond(c, strconv.FormatUint(uint64(account.ID), 10), "user")
		}
	}
	return fiber.NewError(fiber.StatusUnauthorized, "invalid login or password")
}

func (h *Handler) register(c fiber.Ctx) error {
	var input credentials
	if err := c.Bind().Body(&input); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "invalid account payload")
	}
	login := strings.ToLower(strings.TrimSpace(input.Login))
	name := strings.TrimSpace(input.Name)
	if !ValidEmail(login) || len(login) > 64 || login == h.adminLogin ||
		utf8.RuneCountInString(name) < 2 || utf8.RuneCountInString(name) > 80 ||
		len(input.Password) < 8 || len(input.Password) > 1024 {
		return fiber.NewError(fiber.StatusBadRequest, "invalid name, email or password")
	}
	account, err := h.users.Create(user.CreateInput{
		ExternalID: login, Email: login, Username: name, Password: input.Password,
	})
	if errors.Is(err, gorm.ErrDuplicatedKey) {
		return fiber.NewError(fiber.StatusConflict, "account already exists")
	}
	if err != nil {
		return err
	}
	return h.respond(c.Status(fiber.StatusCreated), strconv.FormatUint(uint64(account.ID), 10), "user")
}

var demoLoginPattern = regexp.MustCompile(`^[a-z0-9][a-z0-9._@+-]{0,63}$`)

func (h *Handler) CreateDemoUser(c fiber.Ctx) error {
	var input struct {
		ExternalID string `json:"external_id"`
		Username   string `json:"username"`
		Password   string `json:"password"`
		City       string `json:"city"`
		RefCode    string `json:"ref_code"`
	}
	if err := c.Bind().Body(&input); err != nil {
		return fiber.ErrBadRequest
	}
	login := strings.ToLower(strings.TrimSpace(input.ExternalID))
	name := strings.TrimSpace(input.Username)
	city := strings.TrimSpace(input.City)
	ref := strings.TrimSpace(input.RefCode)
	if !demoLoginPattern.MatchString(login) || login == h.adminLogin ||
		utf8.RuneCountInString(name) < 2 || utf8.RuneCountInString(name) > 50 ||
		len(input.Password) < 8 || len(input.Password) > 1024 ||
		!slices.Contains(user.DemoCities(), city) || len(ref) > 16 {
		return fiber.ErrBadRequest
	}
	email := ""
	if ValidEmail(login) {
		email = login
	}
	account, err := h.users.Create(user.CreateInput{
		ExternalID: login, Email: email, Username: name, Password: input.Password,
		City: city, RefCode: ref,
	})
	switch {
	case errors.Is(err, gorm.ErrDuplicatedKey):
		return fiber.ErrConflict
	case errors.Is(err, user.ErrReferralCodeNotFound):
		return c.Status(fiber.StatusUnprocessableEntity).JSON(fiber.Map{
			"error": "referral code not found", "code": "referral_code_not_found",
		})
	case err != nil:
		return err
	}
	return c.Status(fiber.StatusCreated).JSON(fiber.Map{
		"id":   strconv.FormatUint(uint64(account.ID), 10),
		"name": account.Username, "city": account.City, "referral_code": account.ReferralCode,
	})
}

func ValidEmail(value string) bool {
	address, err := mail.ParseAddress(value)
	return len(value) <= 254 && err == nil && address.Address == value
}

func (h *Handler) respond(c fiber.Ctx, subject, role string) error {
	now := time.Now()
	token, err := jwt.NewWithClaims(jwt.SigningMethodHS256, claims{
		Role: role,
		RegisteredClaims: jwt.RegisteredClaims{
			Subject: subject, Issuer: issuer, Audience: jwt.ClaimStrings{audience},
			IssuedAt: jwt.NewNumericDate(now), ExpiresAt: jwt.NewNumericDate(now.Add(2 * time.Hour)),
		},
	}).SignedString(h.key)
	if err != nil {
		return err
	}
	c.Set("Cache-Control", "no-store")
	return c.JSON(fiber.Map{"access_token": token, "role": role})
}

func (h *Handler) Authenticate(c fiber.Ctx) error {
	value := strings.Fields(c.Get("Authorization"))
	if len(value) != 2 || !strings.EqualFold(value[0], "Bearer") {
		return fiber.NewError(fiber.StatusUnauthorized, "authentication required")
	}
	var decoded claims
	token, err := jwt.ParseWithClaims(value[1], &decoded, func(*jwt.Token) (any, error) {
		return h.key, nil
	}, jwt.WithValidMethods([]string{"HS256"}), jwt.WithIssuer(issuer),
		jwt.WithAudience(audience), jwt.WithExpirationRequired(), jwt.WithIssuedAt())
	if err != nil || !token.Valid {
		return fiber.NewError(fiber.StatusUnauthorized, "invalid or expired session")
	}
	if decoded.Role == "admin" && decoded.Subject == "admin" {
		c.Locals(identityKey, Identity{Admin: true})
		return c.Next()
	}
	id, err := strconv.ParseUint(decoded.Subject, 10, strconv.IntSize)
	if decoded.Role != "user" || err != nil || id == 0 {
		return fiber.NewError(fiber.StatusUnauthorized, "invalid session")
	}
	c.Locals(identityKey, Identity{UserID: uint(id)})
	return c.Next()
}

func RequireAdmin(c fiber.Ctx) error {
	if !Current(c).Admin {
		return fiber.NewError(fiber.StatusForbidden, "administrator required")
	}
	return c.Next()
}

func AuthorizeLegacy(c fiber.Ctx) error {
	identity := Current(c)
	if identity.Admin {
		return c.Next()
	}
	path := strings.ToLower(strings.TrimRight(c.Path(), "/"))
	if path == "/api/v1/game" || strings.HasPrefix(path, "/api/v1/game/") {
		return c.Next()
	}
	parts := strings.Split(strings.TrimPrefix(path, "/api/v1/"), "/")
	if len(parts) >= 2 && parts[0] == "users" {
		id, err := strconv.ParseUint(parts[1], 10, strconv.IntSize)
		if err == nil && uint(id) == identity.UserID {
			return c.Next()
		}
	}
	return fiber.NewError(fiber.StatusForbidden, "access denied")
}
