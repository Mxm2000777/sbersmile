package achievement

import (
	"strconv"

	"github.com/gofiber/fiber/v3"
)

type Handler struct{ svc *Service }

func NewHandler(svc *Service) *Handler { return &Handler{svc: svc} }

func (h *Handler) RegisterRoutes(r fiber.Router) {
	r.Get("/users/:user_id/achievements", h.List)
}

func (h *Handler) List(c fiber.Ctx) error {
	id, err := strconv.ParseUint(c.Params("user_id"), 10, 64)
	if err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "bad user_id")
	}
	list, err := h.svc.ListForUser(uint(id))
	if err != nil {
		return fiber.NewError(fiber.StatusInternalServerError, err.Error())
	}
	return c.JSON(list)
}