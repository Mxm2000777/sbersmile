package gamification

import (
	"crypto/rand"
	"errors"
	"time"

	"gorm.io/gorm"

	"sbersmile/models"
)

// Repository — доступ к хранилищу игрового слоя. Только здесь живут GORM-запросы.
type Repository struct {
	db *gorm.DB
}

func NewRepository(db *gorm.DB) *Repository {
	return &Repository{db: db}
}

// --- Пользователи ---

func (r *Repository) FindUserByID(id uint) (*models.User, error) {
	var u models.User
	if err := r.db.First(&u, id).Error; err != nil {
		return nil, err
	}
	return &u, nil
}

func (r *Repository) FindUserByExternalID(externalID string) (*models.User, error) {
	var u models.User
	err := r.db.Where("external_id = ?", externalID).First(&u).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, nil
	}
	return &u, err
}

func (r *Repository) SaveUser(u *models.User) error {
	return r.db.Save(u).Error
}

func (r *Repository) CreateUser(u *models.User) error {
	return r.db.Create(u).Error
}

// --- Достижения (каталог + прогресс) ---

func (r *Repository) FindAchievementByCode(code string) (*models.Achievement, error) {
	var a models.Achievement
	err := r.db.Where("code = ?", code).First(&a).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, nil
	}
	return &a, err
}

func (r *Repository) ListAchievements(category string) ([]models.Achievement, error) {
	var as []models.Achievement
	q := r.db.Order("id ASC")
	if category != "" {
		q = q.Where("category = ?", category)
	}
	err := q.Find(&as).Error
	return as, err
}

func (r *Repository) UpsertAchievement(a *models.Achievement) error {
	var existing models.Achievement
	err := r.db.Where("code = ?", a.Code).First(&existing).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return r.db.Create(a).Error
	}
	if err != nil {
		return err
	}
	a.ID = existing.ID
	return r.db.Model(&existing).Updates(map[string]interface{}{
		"category":     a.Category,
		"name":         a.Name,
		"description":  a.Description,
		"target_count": a.TargetCount,
		"xp_reward":    a.XPReward,
		"has_reward":   a.HasReward,
	}).Error
}

// GetOrCreateProgress возвращает строку прогресса по ачивке, создавая её при необходимости.
func (r *Repository) GetOrCreateAchievementProgress(userID, achID uint) (*models.UserAchievementProgress, error) {
	var p models.UserAchievementProgress
	err := r.db.Where("user_id = ? AND achievement_id = ?", userID, achID).First(&p).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		p = models.UserAchievementProgress{UserID: userID, AchievementID: achID}
		if err := r.db.Create(&p).Error; err != nil {
			return nil, err
		}
		return &p, nil
	}
	if err != nil {
		return nil, err
	}
	return &p, nil
}

func (r *Repository) SaveAchievementProgress(p *models.UserAchievementProgress) error {
	return r.db.Save(p).Error
}

func (r *Repository) ListAchievementProgress(userID uint) ([]models.UserAchievementProgress, error) {
	var ps []models.UserAchievementProgress
	err := r.db.Preload("Achievement").
		Where("user_id = ?", userID).
		Order("completed_at IS NULL DESC, id ASC").
		Find(&ps).Error
	return ps, err
}

// CountCompletedAchievements — сколько ачивок завершено (для награды за «серии» и т.п.).
func (r *Repository) CountCompletedAchievements(userID uint) (int64, error) {
	var n int64
	err := r.db.Model(&models.UserAchievementProgress{}).
		Where("user_id = ? AND completed_at IS NOT NULL", userID).
		Count(&n).Error
	return n, err
}

// --- Челленджи (каталог + прогресс) ---

func (r *Repository) FindChallengeByCode(code string) (*models.Challenge, error) {
	var c models.Challenge
	err := r.db.Where("code = ?", code).First(&c).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return nil, nil
	}
	return &c, err
}

func (r *Repository) ListChallenges(activeOnly bool, at time.Time) ([]models.Challenge, error) {
	var cs []models.Challenge
	q := r.db.Order("ends_at ASC")
	if activeOnly {
		q = q.Where("starts_at <= ? AND ends_at >= ?", at, at)
	}
	err := q.Find(&cs).Error
	return cs, err
}

func (r *Repository) UpsertChallenge(c *models.Challenge) error {
	var existing models.Challenge
	err := r.db.Where("code = ?", c.Code).First(&existing).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return r.db.Create(c).Error
	}
	if err != nil {
		return err
	}
	c.ID = existing.ID
	return r.db.Model(&existing).Updates(map[string]interface{}{
		"category":     c.Category,
		"name":         c.Name,
		"description":  c.Description,
		"target_count": c.TargetCount,
		"xp_reward":    c.XPReward,
		"has_reward":   c.HasReward,
		"is_team":      c.IsTeam,
		"starts_at":    c.StartsAt,
		"ends_at":      c.EndsAt,
	}).Error
}

func (r *Repository) GetOrCreateChallengeProgress(userID, chID uint) (*models.UserChallengeProgress, error) {
	var p models.UserChallengeProgress
	err := r.db.Where("user_id = ? AND challenge_id = ?", userID, chID).First(&p).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		p = models.UserChallengeProgress{UserID: userID, ChallengeID: chID}
		if err := r.db.Create(&p).Error; err != nil {
			return nil, err
		}
		return &p, nil
	}
	if err != nil {
		return nil, err
	}
	return &p, nil
}

func (r *Repository) SaveChallengeProgress(p *models.UserChallengeProgress) error {
	return r.db.Save(p).Error
}

func (r *Repository) ListChallengeProgress(userID uint) ([]models.UserChallengeProgress, error) {
	var ps []models.UserChallengeProgress
	err := r.db.Preload("Challenge").
		Where("user_id = ?", userID).
		Order("id ASC").
		Find(&ps).Error
	return ps, err
}

// --- Друзья / рефералы ---

func (r *Repository) FriendshipExists(a, b uint) (bool, error) {
	f := models.NewFriendship(a, b)
	var n int64
	err := r.db.Model(&models.Friendship{}).
		Where("user_id = ? AND friend_id = ?", f.UserID, f.FriendID).
		Count(&n).Error
	return n > 0, err
}

func (r *Repository) CreateFriendship(a, b uint) error {
	f := models.NewFriendship(a, b)
	err := r.db.Create(&f).Error
	if errors.Is(err, gorm.ErrDuplicatedKey) {
		return nil // уже друзья — идемпотентно
	}
	return err
}

func (r *Repository) ListFriends(userID uint) ([]models.User, error) {
	var friends []models.User
	err := r.db.Raw(`
		SELECT u.* FROM users u
		JOIN friendships f ON (f.user_id = u.id OR f.friend_id = u.id)
		WHERE (f.user_id = ? OR f.friend_id = ?) AND u.id <> ?
		ORDER BY u.xp DESC`, userID, userID, userID).Scan(&friends).Error
	return friends, err
}

func (r *Repository) CountFriends(userID uint) (int64, error) {
	var n int64
	err := r.db.Model(&models.Friendship{}).
		Where("user_id = ? OR friend_id = ?", userID, userID).
		Count(&n).Error
	return n, err
}

// --- Рейтинги ---

func (r *Repository) RankUsers(orderBy string, limit, offset int) ([]models.User, int64, error) {
	dir := "xp DESC"
	switch orderBy {
	case "streak":
		dir = "streak DESC, max_streak DESC, xp DESC"
	case "level":
		dir = "level DESC, xp DESC"
	case "max_streak":
		dir = "max_streak DESC, streak DESC, xp DESC"
	}

	var total int64
	if err := r.db.Model(&models.User{}).Count(&total).Error; err != nil {
		return nil, 0, err
	}

	var users []models.User
	err := r.db.Order(dir).Limit(limit).Offset(offset).Find(&users).Error
	return users, total, err
}

func (r *Repository) UserRank(userID uint, orderBy string) (int64, error) {
	var self models.User
	if err := r.db.First(&self, userID).Error; err != nil {
		return 0, err
	}
	q := r.db.Model(&models.User{})
	switch orderBy {
	case "streak":
		q = q.Where("streak > ? OR (streak = ? AND max_streak > ?) OR (streak = ? AND max_streak = ? AND xp > ?)",
			self.Streak, self.Streak, self.MaxStreak, self.Streak, self.MaxStreak, self.XP)
	case "max_streak":
		q = q.Where("max_streak > ? OR (max_streak = ? AND streak > ?) OR (max_streak = ? AND streak = ? AND xp > ?)",
			self.MaxStreak, self.MaxStreak, self.Streak, self.MaxStreak, self.Streak, self.XP)
	default: // level / xp
		q = q.Where("level > ? OR (level = ? AND xp > ?)", self.Level, self.Level, self.XP)
	}
	var better int64
	if err := q.Count(&better).Error; err != nil {
		return 0, err
	}
	return better + 1, nil
}

// --- Транзакции ---

func (r *Repository) Transaction(fn func(tx *Repository) error) error {
	return r.db.Transaction(func(gtx *gorm.DB) error {
		return fn(&Repository{db: gtx})
	})
}

// PromoCode — сгенерировать код награды экосистемы Сбера (SBER-XXXX-XXXX-XXXX).
func GeneratePromoCode() (string, error) {
	buf := make([]byte, 6)
	if _, err := rand.Read(buf); err != nil {
		return "", err
	}
	up := []byte("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
	out := make([]byte, 0, 17)
	out = append(out, "SBER-"...)
	for i, b := range buf {
		if i == 4 || i == 8 {
			out = append(out, '-')
		}
		out = append(out, up[int(b)%len(up)])
	}
	return string(out), nil
}
