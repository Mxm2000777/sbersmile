package admin

import (
	"sbersmile/models"
)

type Service struct{ repo *Repository }

func NewService(repo *Repository) *Service { return &Service{repo: repo} }

type Metrics struct {
	MAU                   int64    `json:"mau"`
	RetentionD7           *float64 `json:"retention_d7"`
	RetentionD30          *float64 `json:"retention_d30"`
	SmileShare            *float64 `json:"smile_share"`
	Engagement            *float64 `json:"engagement"`
	TotalUsers            int64    `json:"total_users"`
	TotalEvents           int64    `json:"total_events"`
	CompletedAchievements int64    `json:"completed_achievements"`
}

func (s *Service) Metrics(userID uint) (Metrics, error) {
	var m Metrics
	var err error
	if m.MAU, err = s.repo.MAU(); err != nil {
		return m, err
	}
	if m.RetentionD7, err = s.repo.RetentionDays(7); err != nil {
		return m, err
	}
	if m.RetentionD30, err = s.repo.RetentionDays(30); err != nil {
		return m, err
	}
	if m.SmileShare, err = s.repo.SmileShare(userID); err != nil {
		return m, err
	}
	if m.Engagement, err = s.repo.Engagement(); err != nil {
		return m, err
	}
	if m.TotalUsers, err = s.repo.TotalUsers(); err != nil {
		return m, err
	}
	if m.TotalEvents, err = s.repo.TotalEvents(); err != nil {
		return m, err
	}
	if m.CompletedAchievements, err = s.repo.CompletedAchievements(); err != nil {
		return m, err
	}
	return m, nil
}

func (s *Service) ListAchievements() ([]models.Achievement, error) { return s.repo.ListAchievements() }
func (s *Service) CreateAchievement(a *models.Achievement) error   { return s.repo.CreateAchievement(a) }
func (s *Service) ListChallenges() ([]models.Challenge, error)     { return s.repo.ListChallenges() }
func (s *Service) CreateChallenge(c *models.Challenge) error       { return s.repo.CreateChallenge(c) }
func (s *Service) ListTeams() ([]TeamView, error)                  { return s.repo.ListTeams() }
func (s *Service) RatingsByCity() ([]CityRating, error)            { return s.repo.RatingsByCity() }
func (s *Service) CityLeaders(city string) ([]CityLeader, error)   { return s.repo.CityLeaders(city) }
