package admin

import (
	"errors"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/gofiber/fiber/v3"
	"gorm.io/gorm"

	"sbersmile/internal/session"
	"sbersmile/internal/user"
	"sbersmile/models"
)

type Handler struct{ svc *Service }

func NewHandler(svc *Service) *Handler { return &Handler{svc: svc} }

// Регистрируем только те маршруты, которых НЕТ в других модулях.
// Пользователи — в user.Handler.
func (h *Handler) RegisterRoutes(r fiber.Router) {
	r.Get("/metrics", h.Metrics)

	r.Get("/achievements", h.ListAchievements)
	r.Post("/achievements", h.CreateAchievement)

	r.Get("/challenges", h.ListChallenges)
	r.Post("/challenges", h.CreateChallenge)

	r.Get("/teams", h.ListTeams)
	r.Get("/ratings/cities", h.RatingsByCity)
}

func (h *Handler) RegisterManagementRoutes(r fiber.Router, createDemoUser fiber.Handler) {
	r.Get("/config", session.RequireAdmin, func(c fiber.Ctx) error {
		return c.JSON(fiber.Map{"cities": user.DemoCities()})
	})
	r.Post("/users", session.RequireAdmin, createDemoUser)
	r.Post("/achievements", session.RequireAdmin, h.CreateAchievement)
	r.Get("/teams", session.RequireAdmin, h.ListTeams)
	r.Get("/ratings/cities", session.RequireAdmin, h.RatingsByCity)
	r.Get("/ratings/city-users", session.RequireAdmin, h.CityLeaders)
}

func (h *Handler) Metrics(c fiber.Ctx) error {
	var userID uint64
	if id := c.Params("user_id"); id != "" {
		var err error
		userID, err = strconv.ParseUint(id, 10, strconv.IntSize)
		if err != nil || userID == 0 {
			return fiber.ErrBadRequest
		}
	}
	m, err := h.svc.Metrics(uint(userID))
	if err != nil {
		return err
	}
	return c.JSON(m)
}

func (h *Handler) ListAchievements(c fiber.Ctx) error {
	list, err := h.svc.ListAchievements()
	if err != nil {
		return fiber.NewError(fiber.StatusInternalServerError, err.Error())
	}
	return c.JSON(list)
}

type createAchievementReq struct {
	Code        string `json:"code"`
	Category    string `json:"category"`
	Name        string `json:"name"`
	Description string `json:"description"`
	TargetCount int    `json:"target_count"`
	XPReward    int    `json:"xp_reward"`
}

func (h *Handler) CreateAchievement(c fiber.Ctx) error {
	var req createAchievementReq
	if err := c.Bind().Body(&req); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, err.Error())
	}
	req.Code = strings.TrimSpace(req.Code)
	req.Category = strings.TrimSpace(req.Category)
	req.Name = strings.TrimSpace(req.Name)
	if req.Code == "" || len(req.Code) > 64 || req.Category == "" || len(req.Category) > 50 ||
		req.Name == "" || utf8.RuneCountInString(req.Name) > 200 ||
		utf8.RuneCountInString(req.Description) > 1000 || req.TargetCount > 10000 ||
		req.XPReward < 0 || req.XPReward > 1000 {
		return fiber.ErrBadRequest
	}
	if req.TargetCount <= 0 {
		req.TargetCount = 1
	}
	a := &models.Achievement{
		Code:        req.Code,
		Category:    req.Category,
		Name:        req.Name,
		Description: req.Description,
		TargetCount: req.TargetCount,
		XPReward:    req.XPReward,
	}
	if err := h.svc.CreateAchievement(a); err != nil {
		if errors.Is(err, gorm.ErrDuplicatedKey) {
			return fiber.ErrConflict
		}
		return err
	}
	return c.Status(fiber.StatusCreated).JSON(a)
}

func (h *Handler) ListChallenges(c fiber.Ctx) error {
	list, err := h.svc.ListChallenges()
	if err != nil {
		return fiber.NewError(fiber.StatusInternalServerError, err.Error())
	}
	return c.JSON(list)
}

type createChallengeReq struct {
	Code        string `json:"code"`
	Category    string `json:"category"`
	Name        string `json:"name"`
	Description string `json:"description"`
	IconColor   string `json:"icon_color"`
	TargetCount int    `json:"target_count"`
	XPReward    int    `json:"xp_reward"`
	HasReward   bool   `json:"has_reward"`
	IsTeam      bool   `json:"is_team"`
	StartsAt    string `json:"starts_at"`
	EndsAt      string `json:"ends_at"`
}

func (h *Handler) CreateChallenge(c fiber.Ctx) error {
	var req createChallengeReq
	if err := c.Bind().Body(&req); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, err.Error())
	}
	if req.Code == "" || req.Category == "" || req.Name == "" {
		return fiber.NewError(fiber.StatusBadRequest, "code, category, name required")
	}
	if !models.ValidChallengeIconColor(req.IconColor) {
		return fiber.NewError(fiber.StatusBadRequest, "invalid challenge icon color")
	}
	starts, err := time.Parse(time.RFC3339, req.StartsAt)
	if err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "bad starts_at (RFC3339)")
	}
	ends, err := time.Parse(time.RFC3339, req.EndsAt)
	if err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "bad ends_at (RFC3339)")
	}
	if req.TargetCount <= 0 {
		req.TargetCount = 1
	}
	ch := &models.Challenge{
		Code:        req.Code,
		Category:    req.Category,
		Name:        req.Name,
		Description: req.Description,
		IconColor:   req.IconColor,
		TargetCount: req.TargetCount,
		XPReward:    req.XPReward,
		HasReward:   req.HasReward,
		IsTeam:      req.IsTeam,
		StartsAt:    starts,
		EndsAt:      ends,
	}
	if err := h.svc.CreateChallenge(ch); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, err.Error())
	}
	return c.Status(fiber.StatusCreated).JSON(ch)
}

func (h *Handler) ListTeams(c fiber.Ctx) error {
	list, err := h.svc.ListTeams()
	if err != nil {
		return fiber.NewError(fiber.StatusInternalServerError, err.Error())
	}
	return c.JSON(list)
}

func (h *Handler) RatingsByCity(c fiber.Ctx) error {
	list, err := h.svc.RatingsByCity()
	if err != nil {
		return fiber.NewError(fiber.StatusInternalServerError, err.Error())
	}
	return c.JSON(list)
}

func (h *Handler) CityLeaders(c fiber.Ctx) error {
	city := strings.TrimSpace(c.Query("city"))
	if city == "" || utf8.RuneCountInString(city) > 100 {
		return fiber.ErrBadRequest
	}
	list, err := h.svc.CityLeaders(city)
	if err != nil {
		return err
	}
	return c.JSON(list)
}
