package user

import (
	"errors"

	"github.com/gofiber/fiber/v3"
)

// Handler — HTTP-транспорт. Только парсинг запроса и формирование ответа.
type Handler struct {
	svc *Service
}

func NewHandler(svc *Service) *Handler {
	return &Handler{svc: svc}
}

// RegisterRoutes вешает эндпоинты модуля на переданную группу.
func (h *Handler) RegisterRoutes(r fiber.Router) {
	r.Get("/users", h.List)
	r.Post("/users", h.Create)
}

type createRequest struct {
	ExternalID string `json:"external_id" form:"external_id"`
	Username   string `json:"username"      form:"username"`
}

// List — GET /users
func (h *Handler) List(c fiber.Ctx) error {
	users, err := h.svc.List()
	if err != nil {
		return c.Status(fiber.StatusInternalServerError).JSON(fiber.Map{
			"success": false, "error": "failed to list users",
		})
	}
	return c.JSON(fiber.Map{"success": true, "users": users})
}

// Create — POST /users
func (h *Handler) Create(c fiber.Ctx) error {
	var req createRequest
	if err := c.Bind().Body(&req); err != nil {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{
			"success": false, "error": "invalid request body",
		})
	}

	u, err := h.svc.Register(req.ExternalID, req.Username)
	if errors.Is(err, ErrUsernameRequired) {
		return c.Status(fiber.StatusBadRequest).JSON(fiber.Map{
			"success": false, "error": err.Error(),
		})
	}
	if err != nil {
		return c.Status(fiber.StatusInternalServerError).JSON(fiber.Map{
			"success": false, "error": "failed to create user",
		})
	}
	return c.Status(fiber.StatusCreated).JSON(fiber.Map{"success": true, "user": u})
}
