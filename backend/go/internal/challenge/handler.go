package challenge

import (
	"strconv"
	"time"

	"github.com/gofiber/fiber/v3"
)

type Handler struct{ svc *Service }

func NewHandler(svc *Service) *Handler { return &Handler{svc: svc} }

func (h *Handler) RegisterRoutes(r fiber.Router) {
	r.Post("/users/:user_id/challenges/:challenge_id/start", h.Start)
}

func (h *Handler) Start(c fiber.Ctx) error {
	uid, err1 := strconv.ParseUint(c.Params("user_id"), 10, 64)
	cid, err2 := strconv.ParseUint(c.Params("challenge_id"), 10, 64)
	if err1 != nil || err2 != nil {
		return fiber.NewError(fiber.StatusBadRequest, "bad params")
	}
	s, err := h.svc.Start(uint(cid), uint(uid), time.Now())
	if err != nil {
		return fiber.NewError(fiber.StatusBadRequest, err.Error())
	}
	return c.JSON(s)
}