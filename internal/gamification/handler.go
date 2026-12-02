package gamification

import (
	"errors"
	"strconv"
	"time"

	"github.com/gofiber/fiber/v3"

	"sbersmile/models"
)

// Handler — HTTP-транспорт модуля. Только парсинг запроса и формирование ответа.
type Handler struct {
	svc *Service
}

func NewHandler(svc *Service) *Handler {
	return &Handler{svc: svc}
}

// RegisterRoutes вешает эндпоинты модуля на переданную группу.
func (h *Handler) RegisterRoutes(r fiber.Router) {
	g := r.Group("/gamification")

	// События пользователя (улыбка / оплата / миссия).
	g.Post("/events", h.LogEvent)

	// Профиль: XP, уровень, прогресс до следующего, стрик, места в рейтингах.
	g.Get("/profile/:user", h.Profile)
	g.Post("/profile/:user/referral-code", h.ReferralCode)

	// Достижения.
	g.Get("/achievements", h.ListAchievements)
	g.Get("/users/:user/achievements", h.UserAchievements)

	// Челленджи.
	g.Get("/challenges", h.ListChallenges)
	g.Get("/users/:user/challenges", h.UserChallenges)

	// Друзья / рефералка.
	g.Get("/users/:user/friends", h.Friends)
	g.Post("/users/:user/friends", h.AddFriend)

	// Рейтинги.
	g.Get("/leaderboard", h.Leaderboard)

	// Админ: управление каталогом.
	admin := g.Group("/admin")
	admin.Post("/achievements", h.UpsertAchievement)
	admin.Post("/challenges", h.UpsertChallenge)
}

// fail — единый формат ошибок.
func fail(c fiber.Ctx, status int, msg string) error {
	return c.Status(status).JSON(fiber.Map{"success": false, "error": msg})
}

// mapErr — маппинг бизнес-ошибок в HTTP-коды.
func (h *Handler) mapErr(c fiber.Ctx, err error) error {
	switch {
	case errors.Is(err, ErrUserNotFound):
		return fail(c, fiber.StatusNotFound, err.Error())
	case errors.Is(err, ErrChallengeNotFound), errors.Is(err, ErrAchievementNotFound):
		return fail(c, fiber.StatusNotFound, err.Error())
	case errors.Is(err, ErrChallengeNotActive):
		return fail(c, fiber.StatusUnprocessableEntity, err.Error())
	case errors.Is(err, ErrCannotBefriendSelf), errors.Is(err, ErrReferralCodeRequired):
		return fail(c, fiber.StatusBadRequest, err.Error())
	default:
		return fail(c, fiber.StatusInternalServerError, "internal error")
	}
}

type eventRequest struct {
	UserKey  string `json:"user_key" form:"user_key"` // id или external_id
	Category string `json:"category" form:"category"` // smile | payment | mission
}

// LogEvent — POST /gamification/events
func (h *Handler) LogEvent(c fiber.Ctx) error {
	var req eventRequest
	if err := c.Bind().Body(&req); err != nil {
		return fail(c, fiber.StatusBadRequest, "invalid request body")
	}
	if req.UserKey == "" {
		return fail(c, fiber.StatusBadRequest, "user_key is required")
	}
	res, err := h.svc.LogEvent(req.UserKey, req.Category)
	if err != nil {
		return h.mapErr(c, err)
	}
	return c.JSON(fiber.Map{"success": true, "result": res})
}

// Profile — GET /gamification/profile/:user
func (h *Handler) Profile(c fiber.Ctx) error {
	p, err := h.svc.Profile(c.Params("user"))
	if err != nil {
		return h.mapErr(c, err)
	}
	return c.JSON(fiber.Map{"success": true, "profile": p})
}

// ReferralCode — POST /gamification/profile/:user/referral-code
func (h *Handler) ReferralCode(c fiber.Ctx) error {
	code, err := h.svc.EnsureReferralCode(c.Params("user"))
	if err != nil {
		return h.mapErr(c, err)
	}
	return c.JSON(fiber.Map{"success": true, "referral_code": code})
}

// ListAchievements — GET /gamification/achievements?category=
func (h *Handler) ListAchievements(c fiber.Ctx) error {
	as, err := h.svc.ListAchievements(c.Query("category"))
	if err != nil {
		return fail(c, fiber.StatusInternalServerError, "failed to list achievements")
	}
	return c.JSON(fiber.Map{"success": true, "achievements": as})
}

// UserAchievements — GET /gamification/users/:user/achievements
func (h *Handler) UserAchievements(c fiber.Ctx) error {
	vs, err := h.svc.UserAchievements(c.Params("user"))
	if err != nil {
		return h.mapErr(c, err)
	}
	return c.JSON(fiber.Map{"success": true, "achievements": vs})
}

// ListChallenges — GET /gamification/challenges?active=true
func (h *Handler) ListChallenges(c fiber.Ctx) error {
	activeOnly := c.Query("active") == "true"
	cs, err := h.svc.ListChallenges(activeOnly)
	if err != nil {
		return fail(c, fiber.StatusInternalServerError, "failed to list challenges")
	}
	return c.JSON(fiber.Map{"success": true, "challenges": cs})
}

// UserChallenges — GET /gamification/users/:user/challenges?active=true
func (h *Handler) UserChallenges(c fiber.Ctx) error {
	activeOnly := c.Query("active") == "true"
	vs, err := h.svc.UserChallenges(c.Params("user"), activeOnly)
	if err != nil {
		return h.mapErr(c, err)
	}
	return c.JSON(fiber.Map{"success": true, "challenges": vs})
}

// Friends — GET /gamification/users/:user/friends
func (h *Handler) Friends(c fiber.Ctx) error {
	fs, err := h.svc.Friends(c.Params("user"))
	if err != nil {
		return h.mapErr(c, err)
	}
	return c.JSON(fiber.Map{"success": true, "friends": fs})
}

type addFriendRequest struct {
	ReferralCode string `json:"referral_code" form:"referral_code"`
}

// AddFriend — POST /gamification/users/:user/friends {referral_code}
func (h *Handler) AddFriend(c fiber.Ctx) error {
	userID, err := strconv.ParseUint(c.Params("user"), 10, 64)
	if err != nil {
		return fail(c, fiber.StatusBadRequest, "user param must be numeric id")
	}
	var req addFriendRequest
	if err := c.Bind().Body(&req); err != nil {
		return fail(c, fiber.StatusBadRequest, "invalid request body")
	}
	if err := h.svc.AddFriendByReferral(uint(userID), req.ReferralCode); err != nil {
		return h.mapErr(c, err)
	}
	return c.Status(fiber.StatusCreated).JSON(fiber.Map{"success": true})
}

// Leaderboard — GET /gamification/leaderboard?by=xp|level|streak&limit=&offset=
func (h *Handler) Leaderboard(c fiber.Ctx) error {
	by := c.Query("by", "xp")
	limit, _ := strconv.Atoi(c.Query("limit", "20"))
	offset, _ := strconv.Atoi(c.Query("offset", "0"))
	entries, total, err := h.svc.Leaderboard(by, limit, offset)
	if err != nil {
		return fail(c, fiber.StatusInternalServerError, "failed to build leaderboard")
	}
	return c.JSON(fiber.Map{
		"success": true, "by": by, "total": total, "entries": entries,
	})
}

type upsertAchievementRequest struct {
	Code        string `json:"code"`
	Category    string `json:"category"`
	Name        string `json:"name"`
	Description string `json:"description"`
	TargetCount int    `json:"target_count"`
	XPReward    int    `json:"xp_reward"`
	HasReward   bool   `json:"has_reward"`
}

// UpsertAchievement — POST /gamification/admin/achievements
func (h *Handler) UpsertAchievement(c fiber.Ctx) error {
	var req upsertAchievementRequest
	if err := c.Bind().Body(&req); err != nil {
		return fail(c, fiber.StatusBadRequest, "invalid request body")
	}
	if req.Code == "" || req.Name == "" {
		return fail(c, fiber.StatusBadRequest, "code and name are required")
	}
	a := &models.Achievement{
		Code: req.Code, Category: req.Category, Name: req.Name, Description: req.Description,
		TargetCount: req.TargetCount, XPReward: req.XPReward, HasReward: req.HasReward,
	}
	if err := h.svc.UpsertAchievement(a); err != nil {
		return fail(c, fiber.StatusInternalServerError, "failed to upsert achievement")
	}
	return c.Status(fiber.StatusCreated).JSON(fiber.Map{"success": true, "achievement": a})
}

type upsertChallengeRequest struct {
	Code        string     `json:"code"`
	Category    string     `json:"category"`
	Name        string     `json:"name"`
	Description string     `json:"description"`
	TargetCount int        `json:"target_count"`
	XPReward    int        `json:"xp_reward"`
	HasReward   bool       `json:"has_reward"`
	IsTeam      bool       `json:"is_team"`
	StartsAt    *time.Time `json:"starts_at"`
	EndsAt      *time.Time `json:"ends_at"`
}

// UpsertChallenge — POST /gamification/admin/challenges
func (h *Handler) UpsertChallenge(c fiber.Ctx) error {
	var req upsertChallengeRequest
	if err := c.Bind().Body(&req); err != nil {
		return fail(c, fiber.StatusBadRequest, "invalid request body")
	}
	if req.Code == "" || req.Name == "" {
		return fail(c, fiber.StatusBadRequest, "code and name are required")
	}
	now := time.Now()
	starts := now
	if req.StartsAt != nil {
		starts = *req.StartsAt
	}
	ends := now.Add(14 * 24 * time.Hour)
	if req.EndsAt != nil {
		ends = *req.EndsAt
	}
	ch := &models.Challenge{
		Code: req.Code, Category: req.Category, Name: req.Name, Description: req.Description,
		TargetCount: req.TargetCount, XPReward: req.XPReward, HasReward: req.HasReward,
		IsTeam: req.IsTeam, StartsAt: starts, EndsAt: ends,
	}
	if err := h.svc.UpsertChallenge(ch); err != nil {
		return fail(c, fiber.StatusInternalServerError, "failed to upsert challenge")
	}
	return c.Status(fiber.StatusCreated).JSON(fiber.Map{"success": true, "challenge": ch})
}
