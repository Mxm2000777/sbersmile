package admin

import (
	"errors"
	"time"

	"gorm.io/gorm"

	"sbersmile/internal/gamification"
	"sbersmile/models"
)

type Repository struct{ db *gorm.DB }

func NewRepository(db *gorm.DB) *Repository { return &Repository{db: db} }

// ==================== METRICS ====================

func (r *Repository) MAU() (int64, error) {
	var n int64
	err := r.db.Model(&models.ProcessedEvent{}).
		Where("created_at >= ?", time.Now().UTC().AddDate(0, 0, -30)).
		Where("category <> ?", gamification.CategoryOtherPayment).
		Distinct("user_id").Count(&n).Error
	return n, err
}

// RetentionDays measures return on day N across seven fully observed cohorts.
func (r *Repository) RetentionDays(days int) (*float64, error) {
	now := time.Now().UTC()
	var cohort, retained int64
	for d := days + 1; d <= days+7; d++ {
		dayStart := truncDay(now.AddDate(0, 0, -d))
		dayEnd := dayStart.AddDate(0, 0, 1)

		var c int64
		if err := r.db.Model(&models.User{}).
			Where("created_at >= ? AND created_at < ?", dayStart, dayEnd).
			Count(&c).Error; err != nil {
			return nil, err
		}
		if c == 0 {
			continue
		}
		cohort += c

		actStart := dayStart.AddDate(0, 0, days)
		actEnd := actStart.AddDate(0, 0, 1)
		var rtd int64
		if err := r.db.Model(&models.ProcessedEvent{}).
			Where("created_at >= ? AND created_at < ?", actStart, actEnd).
			Where("category <> ?", gamification.CategoryOtherPayment).
			Where("user_id IN (?)", r.db.Model(&models.User{}).
				Select("id").
				Where("created_at >= ? AND created_at < ?", dayStart, dayEnd)).
			Distinct("user_id").Count(&rtd).Error; err != nil {
			return nil, err
		}
		retained += rtd
	}
	return ratio(retained, cohort), nil
}

// SmileShare uses the amounts recorded by SberSmile, in kopecks.
func (r *Repository) SmileShare(userID uint) (*float64, error) {
	var volume struct{ Smile, Total int64 }
	query := r.db.Model(&models.ProcessedEvent{}).
		Where("category IN ? AND amount_kopecks > 0", []string{
			gamification.CategorySmile, gamification.CategoryPayment, gamification.CategoryOtherPayment,
		})
	if userID != 0 {
		query = query.Where("user_id = ?", userID)
	}
	err := query.Select(`COALESCE(SUM(CASE WHEN category <> ? THEN amount_kopecks ELSE 0 END), 0) AS smile,
		COALESCE(SUM(amount_kopecks), 0) AS total`, gamification.CategoryOtherPayment).Scan(&volume).Error
	return ratio(volume.Smile, volume.Total), err
}

// Engagement — доля пользователей с хотя бы одной завершённой ачивкой.
func (r *Repository) Engagement() (*float64, error) {
	var total, engaged int64
	if err := r.db.Model(&models.User{}).Count(&total).Error; err != nil {
		return nil, err
	}
	if total == 0 {
		return nil, nil
	}
	if err := r.db.Model(&models.UserAchievementProgress{}).
		Where("completed_at IS NOT NULL").
		Distinct("user_id").Count(&engaged).Error; err != nil {
		return nil, err
	}
	return ratio(engaged, total), nil
}

func ratio(numerator, denominator int64) *float64 {
	if denominator == 0 {
		return nil
	}
	value := float64(numerator) / float64(denominator)
	return &value
}

func (r *Repository) TotalUsers() (int64, error) {
	var n int64
	err := r.db.Model(&models.User{}).Count(&n).Error
	return n, err
}

func (r *Repository) TotalEvents() (int64, error) {
	var n int64
	err := r.db.Model(&models.ProcessedEvent{}).Count(&n).Error
	return n, err
}

func (r *Repository) CompletedAchievements() (int64, error) {
	var n int64
	err := r.db.Model(&models.UserAchievementProgress{}).
		Where("completed_at IS NOT NULL").Count(&n).Error
	return n, err
}

func (r *Repository) ListUsers(limit int) ([]models.User, error) {
	if limit <= 0 || limit > 500 {
		limit = 200
	}
	out := make([]models.User, 0)
	err := r.db.Order("id DESC").Limit(limit).Find(&out).Error
	return out, err
}

// ==================== ACHIEVEMENTS ====================

func (r *Repository) ListAchievements() ([]models.Achievement, error) {
	out := make([]models.Achievement, 0)
	err := r.db.Order("id DESC").Find(&out).Error
	return out, err
}

func (r *Repository) CreateAchievement(a *models.Achievement) error {
	return r.db.Create(a).Error
}

// ==================== CHALLENGES ====================

func (r *Repository) ListChallenges() ([]models.Challenge, error) {
	out := make([]models.Challenge, 0)
	err := r.db.Order("id DESC").Find(&out).Error
	return out, err
}

func (r *Repository) CreateChallenge(c *models.Challenge) error {
	return r.db.Create(c).Error
}

// ==================== TEAMS ====================

type TeamView struct {
	Creator models.User   `json:"Creator"`
	Members []models.User `json:"Members"`
}

func (r *Repository) ListTeams() ([]TeamView, error) {
	var creatorIDs []uint
	if err := r.db.Model(&models.User{}).
		Where("referred_by_id IS NOT NULL").
		Distinct("referred_by_id").
		Pluck("referred_by_id", &creatorIDs).Error; err != nil {
		return nil, err
	}
	out := make([]TeamView, 0, len(creatorIDs))
	for _, id := range creatorIDs {
		var creator models.User
		if err := r.db.First(&creator, id).Error; err != nil {
			if errors.Is(err, gorm.ErrRecordNotFound) {
				continue
			}
			return nil, err
		}
		members := make([]models.User, 0)
		if err := r.db.Where("referred_by_id = ?", id).Order("id").Find(&members).Error; err != nil {
			return nil, err
		}
		out = append(out, TeamView{Creator: creator, Members: members})
	}
	return out, nil
}

// ==================== RATINGS BY CITY ====================

type CityRating struct {
	City      string  `json:"City"`
	Users     int64   `json:"Users"`
	AvgLevel  float64 `json:"AvgLevel"`
	AvgXP     float64 `json:"AvgXP"`
	MaxStreak int64   `json:"MaxStreak"`
	TotalXP   int64   `json:"TotalXP"`
}

func (r *Repository) RatingsByCity() ([]CityRating, error) {
	out := make([]CityRating, 0)
	err := r.db.Model(&models.User{}).
		Select(`COALESCE(NULLIF(BTRIM(city), ''), '—') AS city,
			COUNT(*) AS users,
			COALESCE(AVG(level), 0) AS avg_level,
			COALESCE(AVG(xp), 0) AS avg_xp,
			COALESCE(MAX(max_streak), 0) AS max_streak,
			COALESCE(SUM(xp), 0) AS total_xp`).
		Group("COALESCE(NULLIF(BTRIM(city), ''), '—')").
		Order("total_xp DESC, city ASC").
		Scan(&out).Error
	return out, err
}

type CityLeader struct {
	Username  string `json:"username"`
	XP        int64  `json:"xp"`
	Level     int    `json:"level"`
	MaxStreak int    `json:"max_streak"`
}

func (r *Repository) CityLeaders(city string) ([]CityLeader, error) {
	out := make([]CityLeader, 0)
	err := r.db.Model(&models.User{}).
		Select("username", "xp", "level", "max_streak").
		Where("COALESCE(NULLIF(BTRIM(city), ''), '—') = ?", city).
		Order("xp DESC, max_streak DESC, id ASC").
		Limit(50).
		Scan(&out).Error
	return out, err
}

// ==================== helpers ====================

func truncDay(t time.Time) time.Time {
	return time.Date(t.Year(), t.Month(), t.Day(), 0, 0, 0, 0, t.Location())
}
