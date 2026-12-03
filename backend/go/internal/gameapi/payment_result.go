package gameapi

import (
	"encoding/json"
	"errors"
	"time"

	"github.com/gofiber/fiber/v3"
	"gorm.io/gorm"

	"sbersmile/internal/gamification"
	"sbersmile/internal/session"
	"sbersmile/models"
)

func (h *Handler) nextPaymentResult(c fiber.Ctx) error {
	var event models.ProcessedEvent
	err := h.db.WithContext(c.Context()).Select("id", "payment_result").
		Where("user_id = ? AND category = ? AND payment_result IS NOT NULL AND result_seen_at IS NULL", session.Current(c).UserID, gamification.CategoryPayment).
		Order("id ASC").First(&event).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return c.SendStatus(fiber.StatusNoContent)
	}
	if err != nil {
		return err
	}
	return c.JSON(fiber.Map{"id": idString(event.ID), "summary": json.RawMessage(event.PaymentResult)})
}

func (h *Handler) markPaymentResultSeen(c fiber.Ctx) error {
	id, err := parseID(c.Params("id"))
	if err != nil {
		return err
	}
	if err := h.db.WithContext(c.Context()).Model(&models.ProcessedEvent{}).
		Where("id = ? AND user_id = ? AND category = ? AND payment_result IS NOT NULL AND result_seen_at IS NULL", id, session.Current(c).UserID, gamification.CategoryPayment).
		UpdateColumn("result_seen_at", time.Now()).Error; err != nil {
		return err
	}
	return c.SendStatus(fiber.StatusNoContent)
}
