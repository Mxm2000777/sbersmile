package user

import (
	"strconv"

	"github.com/gofiber/fiber/v3"
)

type Handler struct{ svc *Service }

func NewHandler(svc *Service) *Handler { return &Handler{svc: svc} }

func (h *Handler) RegisterRoutes(r fiber.Router) {
	r.Get("/users", h.List)
	r.Post("/users", h.Create)
	r.Get("/users/:id", h.GetProfile)
}

func (h *Handler) List(c fiber.Ctx) error {
	limit, _ := strconv.Atoi(c.Query("limit"))
	list, err := h.svc.List(limit)
	if err != nil {
		return fiber.NewError(fiber.StatusInternalServerError, err.Error())
	}
	return c.JSON(list)
}

type createReq struct {
	ExternalID string `json:"external_id"`
	Username   string `json:"username"`
	Password   string `json:"password"`
	City       string `json:"city"`
	RefCode    string `json:"ref_code"`
}

func (h *Handler) Create(c fiber.Ctx) error {
	var req createReq
	if err := c.Bind().Body(&req); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, err.Error())
	}
	u, err := h.svc.Create(CreateInput{
		ExternalID: req.ExternalID,
		Username:   req.Username,
		Password:   req.Password,
		City:       req.City,
		RefCode:    req.RefCode,
	})
	if err != nil {
		return fiber.NewError(fiber.StatusBadRequest, err.Error())
	}
	return c.Status(fiber.StatusCreated).JSON(u)
}

func (h *Handler) GetProfile(c fiber.Ctx) error {
	id, err := strconv.ParseUint(c.Params("id"), 10, 64)
	if err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "bad id")
	}
	u, err := h.svc.Get(uint(id))
	if err != nil {
		return fiber.NewError(fiber.StatusNotFound, err.Error())
	}
	return c.JSON(u)
}