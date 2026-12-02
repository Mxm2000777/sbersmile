package achievement

import (
	"time"

	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"sbersmile/models"
)

type Repository struct{ db *gorm.DB }

func NewRepository(db *gorm.DB) *Repository { return &Repository{db: db} }

func (r *Repository) DB() *gorm.DB { return r.db }

func (r *Repository) ListByCategory(category string) ([]models.Achievement, error) {
	var list []models.Achievement
	err := r.db.Where("category = ?", category).Find(&list).Error
	return list, err
}

type AchievementWithProgress struct {
	models.Achievement
	Progress    int        `gorm:"column:progress"`
	CompletedAt *time.Time `gorm:"column:completed_at"`
	SeenAt      *time.Time `gorm:"column:seen_at"`
}
func (r *Repository) ListByUser(userID uint) ([]AchievementWithProgress, error) {
	out := make([]AchievementWithProgress, 0)
	err := r.db.Table("achievements a").
		Select(`a.*, COALESCE(p.progress,0) as progress, p.completed_at, p.seen_at`).
		Joins("LEFT JOIN user_achievement_progresses p ON p.achievement_id = a.id AND p.user_id = ?", userID).
		Scan(&out).Error
	return out, err
}

// UpsertIncrement: +1 если ещё не завершено. Возвращает (progressID, completedAt|null).
func (r *Repository) UpsertIncrement(tx *gorm.DB, userID, achievementID uint, target int) (uint, *time.Time, error) {
	err := tx.Clauses(clause.OnConflict{
		Columns: []clause.Column{{Name: "user_id"}, {Name: "achievement_id"}},
		DoUpdates: clause.Assignments(map[string]interface{}{
			"progress": gorm.Expr(
				`CASE WHEN user_achievement_progresses.completed_at IS NULL ` +
					`THEN user_achievement_progresses.progress + 1 ` +
					`ELSE user_achievement_progresses.progress END`,
			),
			"updated_at": gorm.Expr("NOW()"),
		}),
	}).Create(&models.UserAchievementProgress{
		UserID: userID, AchievementID: achievementID, Progress: 1,
	}).Error
	if err != nil {
		return 0, nil, err
	}
	var row models.UserAchievementProgress
	if err := tx.Where("user_id = ? AND achievement_id = ?", userID, achievementID).First(&row).Error; err != nil {
		return 0, nil, err
	}
	if row.CompletedAt != nil || row.Progress < target {
		return row.ID, nil, nil
	}
	res := tx.Model(&models.UserAchievementProgress{}).
		Where("id = ? AND completed_at IS NULL", row.ID).
		Update("completed_at", time.Now())
	if res.Error != nil {
		return 0, nil, res.Error
	}
	if res.RowsAffected == 0 {
		return row.ID, nil, nil
	}
	now := time.Now()
	return row.ID, &now, nil
}

func (r *Repository) UpsertStreak(tx *gorm.DB, userID, achievementID uint, streak, target int) (uint, *time.Time, error) {
	err := tx.Clauses(clause.OnConflict{
		Columns: []clause.Column{{Name: "user_id"}, {Name: "achievement_id"}},
		DoUpdates: clause.Assignments(map[string]interface{}{
			"progress":   streak,
			"updated_at": gorm.Expr("NOW()"),
		}),
	}).Create(&models.UserAchievementProgress{
		UserID: userID, AchievementID: achievementID, Progress: streak,
	}).Error
	if err != nil {
		return 0, nil, err
	}
	var row models.UserAchievementProgress
	if err := tx.Where("user_id = ? AND achievement_id = ?", userID, achievementID).First(&row).Error; err != nil {
		return 0, nil, err
	}
	if row.CompletedAt != nil || row.Progress < target {
		return row.ID, nil, nil
	}
	res := tx.Model(&models.UserAchievementProgress{}).
		Where("id = ? AND completed_at IS NULL", row.ID).
		Update("completed_at", time.Now())
	if res.Error != nil {
		return 0, nil, res.Error
	}
	if res.RowsAffected == 0 {
		return row.ID, nil, nil
	}
	now := time.Now()
	return row.ID, &now, nil
}