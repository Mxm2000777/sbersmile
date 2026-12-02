package challenge

import (
	"errors"
	"time"

	"gorm.io/gorm"

	"sbersmile/models"
)

var ErrAlreadyStarted = errors.New("session already exists")
var ErrNotActive = errors.New("challenge not active")

type Service struct {
	repo    *Repository
	users   UserReader
	rewards RewardIssuer
}

type UserReader interface {
	TeamIDs(creatorID uint) ([]uint, error)
	AddXPInTx(tx *gorm.DB, id uint, delta int64) (int, bool, error)
}

type RewardIssuer interface {
	IssueForChallenge(tx *gorm.DB, sessionID, uid, cid uint) (*string, error)
}

func NewService(repo *Repository, users UserReader, rewards RewardIssuer) *Service {
	return &Service{repo: repo, users: users, rewards: rewards}
}

type Completed struct {
	Session models.UserChallengeProgress
}

func (s *Service) OnEvent(userID uint, category string, at time.Time) ([]Completed, error) {
	var out []Completed
	err := s.repo.DB().Transaction(func(tx *gorm.DB) error {
		var err error
		out, err = s.OnEventInTx(tx, userID, category, at)
		return err
	})
	return out, err
}

func (s *Service) OnEventInTx(tx *gorm.DB, userID uint, category string, at time.Time) ([]Completed, error) {
	var out []Completed
	list, err := s.repo.ActiveByCategory(tx, category, at)
	if err != nil {
		return nil, err
	}
	for _, ch := range list {
		session, err := s.repo.FindUserSession(tx, userID, ch.ID)
		if err != nil {
			return nil, err
		}
		if session == nil || session.CompletedAt != nil {
			continue
		}
		done, err := s.repo.IncrementProgress(tx, session.ID)
		if err != nil {
			return nil, err
		}
		if !done {
			continue
		}
		var fresh models.UserChallengeProgress
		if err := tx.Preload("Challenge").First(&fresh, session.ID).Error; err != nil {
			return nil, err
		}
		if err := s.grantToTeam(tx, &fresh); err != nil {
			return nil, err
		}
		out = append(out, Completed{Session: fresh})
	}
	return out, nil
}

// grantToTeam — XP + промокод каждому участнику (создатель + все текущие рефералы).
// Порядок: вставили маркер → в том же tx выдали награды. Упадём — откатится всё.
func (s *Service) grantToTeam(tx *gorm.DB, session *models.UserChallengeProgress) error {
	ids, err := s.users.TeamIDs(session.UserID)
	if err != nil {
		return err
	}
	xp := int64(session.Challenge.XPReward)
	for _, uid := range ids {
		inserted, rewardID, err := s.repo.TryInsertReward(tx, session.ID, uid, xp)
		if err != nil {
			return err
		}
		if !inserted {
			continue
		}
		if xp > 0 {
			if _, _, err := s.users.AddXPInTx(tx, uid, xp); err != nil {
				return err
			}
		}
		if session.Challenge.HasReward {
			code, err := s.rewards.IssueForChallenge(tx, session.ID, uid, session.ChallengeID)
			if err != nil {
				return err
			}
			if code != nil {
				if err := s.repo.SetRewardPromo(tx, rewardID, *code); err != nil {
					return err
				}
			}
		}
	}
	return nil
}

func (s *Service) Start(challengeID, userID uint, at time.Time) (*models.UserChallengeProgress, error) {
	var session *models.UserChallengeProgress
	err := s.repo.DB().Transaction(func(tx *gorm.DB) error {
		var ch models.Challenge
		if err := tx.First(&ch, challengeID).Error; err != nil {
			return err
		}
		if !ch.Active(at) {
			return ErrNotActive
		}
		existing, err := s.repo.FindUserSession(tx, userID, ch.ID)
		if err != nil {
			return err
		}
		if existing != nil {
			return ErrAlreadyStarted
		}
		teamSize := 1
		if ch.IsTeam {
			ids, err := s.users.TeamIDs(userID)
			if err != nil {
				return err
			}
			teamSize = len(ids)
		}
		session, err = s.repo.CreateSession(tx, userID, ch, teamSize)
		return err
	})
	return session, err
}
