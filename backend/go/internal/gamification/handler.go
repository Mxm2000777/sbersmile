package gamification

import (
	"github.com/gofiber/fiber/v3"
)

type Handler struct{ proc *Processor }

func NewHandler(proc *Processor) *Handler { return &Handler{proc: proc} }

func (h *Handler) RegisterRoutes(r fiber.Router) {
	r.Post("/events", h.Webhook)
}

type eventReq struct {
	UserID   uint   `json:"user_id"`
	Category string `json:"category"`
	EventID  string `json:"event_id"`
}

// Webhook — единственная точка входа для событий (оплата, улыбка, миссия).
func (h *Handler) Webhook(c fiber.Ctx) error {
	var req eventReq
	if err := c.Bind().Body(&req); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, err.Error())
	}
	if req.UserID == 0 || req.Category == "" {
		return fiber.NewError(fiber.StatusBadRequest, "user_id and category required")
	}
	if err := h.proc.Handle(Event{
		UserID:   req.UserID,
		Category: req.Category,
		EventID:  req.EventID,
	}); err != nil {
		return fiber.NewError(fiber.StatusInternalServerError, err.Error())
	}
	return c.JSON(fiber.Map{"ok": true})
}