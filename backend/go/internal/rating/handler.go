package rating

import (
	"strconv"

	"github.com/gofiber/fiber/v3"
)

type Handler struct{ svc *Service }

func NewHandler(svc *Service) *Handler { return &Handler{svc: svc} }

func (h *Handler) RegisterRoutes(r fiber.Router) {
	r.Get("/rating/level", h.ByLevel)
	r.Get("/rating/streak", h.ByStreak)
}

func (h *Handler) ByLevel(c fiber.Ctx) error {
	list, err := h.svc.ByLevel(parseLimit(c.Query("limit")))
	if err != nil {
		return fiber.NewError(fiber.StatusInternalServerError, err.Error())
	}
	return c.JSON(list)
}

func (h *Handler) ByStreak(c fiber.Ctx) error {
	list, err := h.svc.ByStreak(parseLimit(c.Query("limit")))
	if err != nil {
		return fiber.NewError(fiber.StatusInternalServerError, err.Error())
	}
	return c.JSON(list)
}

func parseLimit(s string) int {
	n, err := strconv.Atoi(s)
	if err != nil || n <= 0 || n > 100 {
		return 20
	}
	return n
}