package gameapi

import (
	"bytes"
	"encoding/base64"
	"image/png"

	"github.com/gofiber/fiber/v3"

	"sbersmile/internal/session"
	"sbersmile/models"
)

// Keep the base64 payload and JSON envelope within Fiber's 16 KiB limit.
const maxAvatarBytes = 11 * 1024
const maxAvatarSide = 160

func normalizeAvatar(encoded string) ([]byte, error) {
	invalid := fiber.NewError(fiber.StatusBadRequest, "invalid avatar image")
	data, err := base64.StdEncoding.DecodeString(encoded)
	if err != nil || len(data) == 0 || len(data) > maxAvatarBytes {
		return nil, invalid
	}
	config, err := png.DecodeConfig(bytes.NewReader(data))
	if err != nil || config.Width < 1 || config.Width != config.Height || config.Width > maxAvatarSide {
		return nil, invalid
	}
	image, err := png.Decode(bytes.NewReader(data))
	if err != nil {
		return nil, invalid
	}
	var cleaned bytes.Buffer
	if err := png.Encode(&cleaned, image); err != nil {
		return nil, err
	}
	return cleaned.Bytes(), nil
}

func (h *Handler) setAvatar(c fiber.Ctx) error {
	var input struct {
		Avatar string `json:"avatar"`
	}
	if err := c.Bind().JSON(&input); err != nil {
		return fiber.ErrBadRequest
	}
	avatar, err := normalizeAvatar(input.Avatar)
	if err != nil {
		return err
	}
	if err := h.updateAvatar(c, avatar); err != nil {
		return err
	}
	return c.JSON(fiber.Map{"avatar": avatar})
}

func (h *Handler) deleteAvatar(c fiber.Ctx) error {
	if err := h.updateAvatar(c, nil); err != nil {
		return err
	}
	return c.SendStatus(fiber.StatusNoContent)
}

func (h *Handler) updateAvatar(c fiber.Ctx, avatar []byte) error {
	result := h.db.WithContext(c.Context()).Model(&models.User{}).
		Where("id = ?", session.Current(c).UserID).
		UpdateColumn("avatar", avatar)
	if result.Error != nil {
		return result.Error
	}
	if result.RowsAffected == 0 {
		return fiber.ErrNotFound
	}
	return nil
}
