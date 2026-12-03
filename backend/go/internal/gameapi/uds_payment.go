package gameapi

import (
	"crypto/sha256"
	"errors"
	"fmt"
	"strings"

	"github.com/gofiber/fiber/v3"
	"github.com/google/uuid"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"sbersmile/internal/gamification"
	"sbersmile/internal/uds"
	"sbersmile/models"
)

type purchaseReceipt struct {
	Receipt string `json:"receipt_id"`
	UserID  uint   `json:"user_id"`
	Company string `json:"uds_company_id"`
	Amount  int64  `json:"amount_kopecks"`
}

func (h *Handler) demoGift(c fiber.Ctx, partner *uds.Client, event models.ProcessedEvent) (string, error) {
	if event.UDSGiftStatus != "" {
		return event.UDSGiftStatus, nil
	}
	var link models.UdsLink
	err := h.db.Where("user_id = ? AND company = ?", event.UserID, partner.CompanyID()).First(&link).Error
	status := "unknown"
	if errors.Is(err, gorm.ErrRecordNotFound) {
		status = "unlinked"
	} else if err != nil {
		return "", err
	}
	// UDS rewards have no nonce. Reserve delivery before the call, including across restarts.
	claim := h.db.Model(&event).Where("uds_gift_status = ''").Update("uds_gift_status", status)
	if claim.Error != nil {
		return "", claim.Error
	}
	if claim.RowsAffected == 0 {
		err = h.db.First(&event, event.ID).Error
		return event.UDSGiftStatus, err
	}
	if status == "unlinked" {
		return status, nil
	}
	err = partner.DemoGift(c.Context(), link.ParticipantID)
	if err == nil {
		status = "accepted"
	} else {
		var apiErr *uds.APIError
		if errors.As(err, &apiErr) && apiErr.StatusCode >= 400 && apiErr.StatusCode < 500 {
			status = "rejected"
		}
	}
	return status, h.db.Model(&event).Update("uds_gift_status", status).Error
}

// Called by the merchant's authenticated server after settlement.
func (h *Handler) confirmedSmilePayment(partner *uds.Client) fiber.Handler {
	return func(c fiber.Ctx) error {
		if partner == nil {
			return fiber.ErrServiceUnavailable
		}
		var in purchaseReceipt
		if c.Bind().Body(&in) != nil || strings.TrimSpace(in.Receipt) == "" || len(in.Receipt) > 128 || in.UserID == 0 || in.Company != partner.CompanyID() || in.Amount < 1 || in.Amount > 100000000 {
			return fiber.ErrBadRequest
		}
		if _, err := h.user(in.UserID); err != nil {
			return err
		}
		result, err := h.registerPurchase(c, partner, in)
		if err == nil {
			receiptKey := sha256.Sum256([]byte(in.Company + ":" + in.Receipt))
			err = h.events.Handle(gamification.Event{
				UserID: in.UserID, Category: gamification.CategoryPayment,
				EventID: fmt.Sprintf("uds:%x", receiptKey), AmountKopecks: in.Amount,
			})
		}
		return respond(c, result, err)
	}
}

func (h *Handler) registerPurchase(c fiber.Ctx, partner *uds.Client, in purchaseReceipt) (fiber.Map, error) {
	var link models.UdsLink
	err := h.db.Where("user_id = ? AND company = ?", in.UserID, in.Company).First(&link).Error
	if err != nil && !errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, err
	}
	entry := models.UdsPayment{Receipt: in.Receipt, Company: in.Company, UserID: in.UserID, Amount: in.Amount, UID: link.UID, Nonce: uuid.NewString()}
	if err = h.db.Clauses(clause.OnConflict{DoNothing: true}).Create(&entry).Error; err != nil {
		return nil, err
	}
	if err = h.db.Where("receipt = ?", in.Receipt).First(&entry).Error; err != nil {
		return nil, err
	}
	if entry.Amount != in.Amount || entry.UserID != in.UserID || entry.Company != in.Company {
		return nil, fiber.ErrConflict
	}
	if entry.UID == "" {
		return fiber.Map{"status": "unlinked"}, nil
	}
	if entry.OperationID == 0 {
		id, err := partner.Purchase(c.Context(), entry.UID, entry.Receipt, entry.Nonce, entry.Amount)
		if err != nil {
			return nil, fiber.ErrBadGateway
		}
		if err = h.db.Model(&entry).Update("operation_id", id).Error; err != nil {
			return nil, err
		}
		entry.OperationID = id
	}
	return fiber.Map{"status": "registered", "operation_id": entry.OperationID}, nil
}
