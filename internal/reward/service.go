package reward

import (
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"time"

	"gorm.io/gorm"

	"sbersmile/models"
)

type Service struct{ db *gorm.DB }

func NewService(db *gorm.DB) *Service { return &Service{db: db} }

// IssueForChallenge — единственный публичный метод. Промокоды только за челленджи.
func (s *Service) IssueForChallenge(tx *gorm.DB, sessionID, uid, challengeID uint) (*string, error) {
	var existing models.ChallengeReward
	err := tx.Where("session_id = ? AND user_id = ?", sessionID, uid).First(&existing).Error
	if err == nil {
		return existing.PromoCode, nil // уже выдан
	}
	if err != gorm.ErrRecordNotFound {
		return nil, err
	}
	code := fmt.Sprintf("CH-%d-%d-%s", challengeID, uid, randHex(6))
	if err := tx.Model(&models.ChallengeReward{}).
		Where("session_id = ? AND user_id = ?", sessionID, uid).
		Update("promo_code", code).Error; err != nil {
		return nil, err
	}
	return &code, nil
}

func randHex(n int) string {
	b := make([]byte, n)
	_, _ = rand.Read(b)
	return hex.EncodeToString(b)
}

var _ = time.Now