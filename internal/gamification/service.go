package gamification

import (
	"errors"
	"fmt"
	"time"

	"gorm.io/gorm"

	"sbersmile/models"
)

// Бизнес-ошибки модуля.
var (
	ErrUserNotFound         = errors.New("user not found")
	ErrAchievementNotFound  = errors.New("achievement not found")
	ErrChallengeNotFound    = errors.New("challenge not found")
	ErrChallengeNotActive   = errors.New("challenge is not active")
	ErrCannotBefriendSelf   = errors.New("cannot befriend yourself")
	ErrReferralCodeRequired = errors.New("referral code is required")
)

// Service — бизнес-логика игрового слоя. Не знает ни про Fiber, ни про GORM напрямую.
type Service struct {
	repo *Repository
	now  func() time.Time
}

func NewService(repo *Repository) *Service {
	return &Service{repo: repo, now: time.Now}
}

// --- События (улыбка / оплата / миссия) → ачивки + челленджи + стрик ---

// EventResult — что произошло по итогам события.
type EventResult struct {
	Event            string             `json:"event"`
	Streak           int                `json:"streak"`
	MaxStreak        int                `json:"max_streak"`
	XP               int64              `json:"xp"`
	Level            int                `json:"level"`
	LevelUp          bool               `json:"level_up"`
	Achievements   []CompletionInfo     `json:"achievements_completed"`
	Challenges     []CompletionInfo     `json:"challenges_completed"`
	StreakRewards    []CompletionInfo   `json:"streak_rewards"`
}

type CompletionInfo struct {
	Code      string `json:"code"`
	Name      string `json:"name"`
	XPReward  int    `json:"xp_reward"`
	PromoCode string `json:"promo_code,omitempty"`
}

// LogEvent — главное «входящее» событие приложения: улыбка, оплата или выполненная миссия.
// Обновляет стрик, прогресс всех подходящих ачивок и активных челленджей, выдаёт XP и промокоды.
func (s *Service) LogEvent(userKey string, category string) (*EventResult, error) {
	if category == "" {
		category = "smile"
	}
	if category != "smile" && category != "payment" && category != "mission" {
		return nil, fmt.Errorf("unknown event category %q", category)
	}

	res := &EventResult{Event: category}
	err := s.repo.Transaction(func(tx *Repository) error {
		u, err := tx.findUser(userKey)
		if err != nil {
			return err
		}

		prevLevel := u.Level

		// 1. Стрик: без наказаний — пропуск просто не увеличивает серию,
		//    накопленный MaxStreak никогда не сбрасывается.
		s.touchStreak(u)

		// 2. XP за само действие.
		actionXP := map[string]int{"smile": 5, "payment": 10, "mission": 20}[category]
		s.addXP(u, int64(actionXP))

		// 3. Достижения по категории + стриковые ачивки.
		achDone := []CompletionInfo{}
		achs, err := tx.ListAchievements("")
		if err != nil {
			return err
		}
		for i := range achs {
			a := achs[i]
			matches := a.Category == category ||
				(a.Category == "streak" && u.Streak > 0)
			if !matches {
				continue
			}
			info, err := s.bumpAchievement(tx, &u, &a, category)
			if err != nil {
				return err
			}
			if info != nil {
				achDone = append(achDone, *info)
			}
		}

		// 4. Активные челленджи (соло и командные).
		chDone := []CompletionInfo{}
		chs, err := tx.ListChallenges(true, s.now())
		if err != nil {
			return err
		}
		for i := range chs {
			c := chs[i]
			if c.Category != category && c.Category != "team" {
				continue
			}
			info, err := s.bumpChallenge(tx, &u, &c)
			if err != nil {
				return err
			}
			if info != nil {
				chDone = append(chDone, *info)
			}
		}

		// 5. Награды за продолжение стрика (ачивки категории streak уже обработаны выше,
		//    сюда складываем те из них, что завершились именно сейчас).
		streakRewards := []CompletionInfo{}
		for _, info := range achDone {
			for j := range achs {
				if achs[j].Code == info.Code && achs[j].Category == "streak" {
					streakRewards = append(streakRewards, info)
				}
			}
		}

		if err := tx.SaveUser(&u); err != nil {
			return err
		}

		res.Streak = u.Streak
		res.MaxStreak = u.MaxStreak
		res.XP = u.XP
		res.Level = u.Level
		res.LevelUp = u.Level > prevLevel
		res.Achievements = achDone
		res.Challenges = chDone
		res.StreakRewards = streakRewards
		return nil
	})
	if err != nil {
		return nil, err
	}
	return res, nil
}

func (r *Repository) findUser(key string) (models.User, error) {
	var u models.User
	if len(key) > 0 && key[0] >= '0' && key[0] <= '9' {
		var id uint
		if _, err := fmt.Sscanf(key, "%d", &id); err == nil {
			if err := r.db.First(&u, id).Error; err == nil {
				return u, nil
			} else if !errors.Is(err, gorm.ErrRecordNotFound) {
				return u, err
			}
		}
	}
	err := r.db.Where("external_id = ?", key).First(&u).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return u, ErrUserNotFound
	}
	return u, err
}

// touchStreak — обновляет серию дней. Наказаний нет: при разрыве текущий стрик
// просто начинается заново с 1, рекорд (MaxStreak) сохраняется.
func (s *Service) touchStreak(u *models.User) {
	today := startOfDay(s.now())
	switch {
	case u.LastStreakDate == nil:
		u.Streak = 1
	case startOfDay(*u.LastStreakDate).Equal(today):
		// уже засчитано сегодня — серию не трогаем
		return
	case startOfDay(*u.LastStreakDate).Equal(today.AddDate(0, 0, -1)):
		u.Streak++
	default:
		u.Streak = 1
	}
	if u.Streak > u.MaxStreak {
		u.MaxStreak = u.Streak
	}
	u.LastStreakDate = &today
}

func (s *Service) addXP(u *models.User, xp int64) {
	u.XP += xp
	u.Level = models.LevelFromXP(u.XP)
}

func startOfDay(t time.Time) time.Time {
	y, m, d := t.Date()
	return time.Date(y, m, d, 0, 0, 0, 0, t.Location())
}

// bumpAchievement — инкремент прогресса; при достижении цели — XP и, опционально, промокод.
// Возвращает nil, если в этом событии ничего не изменилось (например, ачивка уже закрыта).
func (s *Service) bumpAchievement(tx *Repository, u *models.User, a *models.Achievement, eventCategory string) (*CompletionInfo, error) {
	p, err := tx.GetOrCreateAchievementProgress(u.ID, a.ID)
	if err != nil {
		return nil, err
	}
	if p.CompletedAt != nil {
		return nil, nil // уже получена — постоянные ачивки не переоткрываем
	}

	step := 1
	if a.Category == "streak" {
		p.Progress = u.Streak // прогресс стрика = текущая серия
	} else {
		p.Progress += step
	}

	info := &CompletionInfo{Code: a.Code, Name: a.Name}
	if p.Progress >= a.TargetCount {
		now := s.now()
		p.CompletedAt = &now
		s.addXP(u, int64(a.XPReward))
		info.XPReward = a.XPReward
		if a.HasReward && p.PromoCode == nil {
			code, err := GeneratePromoCode()
			if err != nil {
				return nil, err
			}
			p.PromoCode = &code
			info.PromoCode = code
		}
	} else {
		// ещё не завершена — возвращаем прогресс, но не как «завершение»
		return nil, nil
	}

	if err := tx.SaveAchievementProgress(p); err != nil {
		return nil, err
	}
	return info, nil
}

// bumpChallenge — прогресс по активному челленджу (соло или командная сессия).
func (s *Service) bumpChallenge(tx *Repository, u *models.User, c *models.Challenge) (*CompletionInfo, error) {
	p, err := tx.GetOrCreateChallengeProgress(u.ID, c.ID)
	if err != nil {
		return nil, err
	}
	if p.CompletedAt != nil {
		return nil, nil
	}

	if c.IsTeam && p.TeamSizeAtStart == nil {
		// Фиксируем размер команды на старте участия: больше друзей → легче цель,
		// но коэффициент растёт (см. models.TeamCoefficient).
		n, err := tx.CountFriends(u.ID)
		if err != nil {
			return nil, err
		}
		size := int(n) + 1 // сам участник
		target := models.EffectiveTeamTarget(c.TargetCount, size)
		p.IsTeam = true
		p.TeamSizeAtStart = &size
		p.EffectiveTarget = &target
	}

	p.Progress++

	target := c.TargetCount
	if p.EffectiveTarget != nil {
		target = *p.EffectiveTarget
	}
	if p.Progress < target {
		return nil, nil
	}

	now := s.now()
	p.CompletedAt = &now
	s.addXP(u, int64(c.XPReward))
	info := &CompletionInfo{Code: c.Code, Name: c.Name, XPReward: c.XPReward}
	if c.HasReward && p.PromoCode == nil {
		code, err := GeneratePromoCode()
		if err != nil {
			return nil, err
		}
		p.PromoCode = &code
		info.PromoCode = code
	}
	if err := tx.SaveChallengeProgress(p); err != nil {
		return nil, err
	}
	return info, nil
}

// --- Профиль / уровни ---

// ProfileView — всё, что видит пользователь о своём игровом статусе.
type ProfileView struct {
	UserID       uint   `json:"user_id"`
	Username     string `json:"username"`
	ExternalID   string `json:"external_id"`
	XP           int64  `json:"xp"`
	Level        int    `json:"level"`
	NextLevelXP  int64  `json:"next_level_xp"`
	ToNextLevel  int64  `json:"xp_to_next_level"`
	Streak       int    `json:"streak"`
	MaxStreak    int    `json:"max_streak"`
	Friends      int64  `json:"friends"`
	ReferralCode string `json:"referral_code"`
	RankByXP     int64  `json:"rank_by_xp"`
	RankByLevel  int64  `json:"rank_by_level"`
	RankByStreak int64  `json:"rank_by_streak"`
}

func (s *Service) Profile(userKey string) (*ProfileView, error) {
	u, err := s.repo.findUser(userKey)
	if err != nil {
		return nil, err
	}
	friends, err := s.repo.CountFriends(u.ID)
	if err != nil {
		return nil, err
	}
	rankXP, err := s.repo.UserRank(u.ID, "xp")
	if err != nil {
		return nil, err
	}
	rankLevel, err := s.repo.UserRank(u.ID, "level")
	if err != nil {
		return nil, err
	}
	rankStreak, err := s.repo.UserRank(u.ID, "streak")
	if err != nil {
		return nil, err
	}

	ref := ""
	if u.ReferralCode != nil {
		ref = *u.ReferralCode
	}
	next := models.XPForLevelNext(u.Level)
	return &ProfileView{
		UserID:       u.ID,
		Username:     u.Username,
		ExternalID:   u.ExternalID,
		XP:           u.XP,
		Level:        u.Level,
		NextLevelXP:  next,
		ToNextLevel:  next - u.XP,
		Streak:       u.Streak,
		MaxStreak:    u.MaxStreak,
		Friends:      friends,
		ReferralCode: ref,
		RankByXP:     rankXP,
		RankByLevel:  rankLevel,
		RankByStreak: rankStreak,
	}, nil
}

// --- Списки достижений / челленджей ---

// AchievementView — каталожная ачивка + прогресс конкретного пользователя.
type AchievementView struct {
	Code      string `json:"code"`
	Category  string `json:"category"`
	Name      string `json:"name"`
	Description string `json:"description"`
	TargetCount int  `json:"target_count"`
	XPReward  int    `json:"xp_reward"`
	HasReward bool   `json:"has_reward"`
	Progress  int    `json:"progress"`
	Completed bool   `json:"completed"`
	PromoCode string `json:"promo_code,omitempty"`
}

func (s *Service) UserAchievements(userKey string) ([]AchievementView, error) {
	u, err := s.repo.findUser(userKey)
	if err != nil {
		return nil, err
	}
	progress, err := s.repo.ListAchievementProgress(u.ID)
	if err != nil {
		return nil, err
	}
	byID := map[uint]models.UserAchievementProgress{}
	for _, p := range progress {
		byID[p.AchievementID] = p
	}

	catalog, err := s.repo.ListAchievements("")
	if err != nil {
		return nil, err
	}
	views := make([]AchievementView, 0, len(catalog))
	for _, a := range catalog {
		v := AchievementView{
			Code: a.Code, Category: a.Category, Name: a.Name, Description: a.Description,
			TargetCount: a.TargetCount, XPReward: a.XPReward, HasReward: a.HasReward,
		}
		if p, ok := byID[a.ID]; ok {
			v.Progress = p.Progress
			v.Completed = p.CompletedAt != nil
			if p.PromoCode != nil {
				v.PromoCode = *p.PromoCode
			}
		}
		views = append(views, v)
	}
	return views, nil
}

// ChallengeView — активный/прошедший челлендж + прогресс пользователя.
type ChallengeView struct {
	Code            string     `json:"code"`
	Category        string     `json:"category"`
	Name            string     `json:"name"`
	Description     string     `json:"description"`
	TargetCount     int        `json:"target_count"`
	EffectiveTarget int        `json:"effective_target"`
	XPReward        int        `json:"xp_reward"`
	HasReward       bool       `json:"has_reward"`
	IsTeam          bool       `json:"is_team"`
	TeamSize        *int       `json:"team_size_at_start,omitempty"`
	TeamCoefficient float64    `json:"team_coefficient"`
	StartsAt        time.Time  `json:"starts_at"`
	EndsAt          time.Time  `json:"ends_at"`
	Active          bool       `json:"active"`
	Progress        int        `json:"progress"`
	Completed       bool       `json:"completed"`
	PromoCode       string     `json:"promo_code,omitempty"`
}

func (s *Service) UserChallenges(userKey string, activeOnly bool) ([]ChallengeView, error) {
	u, err := s.repo.findUser(userKey)
	if err != nil {
		return nil, err
	}
	progress, err := s.repo.ListChallengeProgress(u.ID)
	if err != nil {
		return nil, err
	}
	byID := map[uint]models.UserChallengeProgress{}
	for _, p := range progress {
		byID[p.ChallengeID] = p
	}

	catalog, err := s.repo.ListChallenges(activeOnly, s.now())
	if err != nil {
		return nil, err
	}
	friends, err := s.repo.CountFriends(u.ID)
	if err != nil {
		return nil, err
	}

	views := make([]ChallengeView, 0, len(catalog))
	for _, c := range catalog {
		teamSize := int(friends) + 1
		v := ChallengeView{
			Code: c.Code, Category: c.Category, Name: c.Name, Description: c.Description,
			TargetCount: c.TargetCount, XPReward: c.XPReward, HasReward: c.HasReward,
			IsTeam: c.IsTeam, StartsAt: c.StartsAt, EndsAt: c.EndsAt,
			Active: c.Active(s.now()),
		}
		if c.IsTeam {
			v.TeamSize = &teamSize
			v.TeamCoefficient = models.TeamCoefficient(teamSize)
			v.EffectiveTarget = models.EffectiveTeamTarget(c.TargetCount, teamSize)
		} else {
			v.EffectiveTarget = c.TargetCount
		}
		if p, ok := byID[c.ID]; ok {
			v.Progress = p.Progress
			v.Completed = p.CompletedAt != nil
			if p.TeamSizeAtStart != nil {
				v.TeamSize = p.TeamSizeAtStart
				v.TeamCoefficient = models.TeamCoefficient(*p.TeamSizeAtStart)
				if p.EffectiveTarget != nil {
					v.EffectiveTarget = *p.EffectiveTarget
				}
			}
			if p.PromoCode != nil {
				v.PromoCode = *p.PromoCode
			}
		}
		views = append(views, v)
	}
	return views, nil
}

// --- Рефералки / друзья ---

// AddFriendByReferral — «перешёл по коду друга»: создаёт дружбу, заполняет
// ReferredByID (однократно) и выдаёт обеим сторонам реферальные награды.
func (s *Service) AddFriendByReferral(userID uint, referralCode string) error {
	if referralCode == "" {
		return ErrReferralCodeRequired
	}
	return s.repo.Transaction(func(tx *Repository) error {
		var inviter models.User
		err := tx.db.Where("referral_code = ?", referralCode).First(&inviter).Error
		if errors.Is(err, gorm.ErrRecordNotFound) {
			return ErrUserNotFound
		}
		if err != nil {
			return err
		}
		if inviter.ID == userID {
			return ErrCannotBefriendSelf
		}

		u, err := tx.FindUserByID(userID)
		if err != nil {
			if errors.Is(err, gorm.ErrRecordNotFound) {
				return ErrUserNotFound
			}
			return err
		}

		exists, err := tx.FriendshipExists(u.ID, inviter.ID)
		if err != nil {
			return err
		}
		if exists {
			return nil // уже друзья
		}
		if err := tx.CreateFriendship(u.ID, inviter.ID); err != nil {
			return err
		}

		// Реферальная связь заполняется один раз.
		if u.ReferredByID == nil {
			u.ReferredByID = &inviter.ID
		}

		// Награда пригласившему: XP за каждого друга + пересчёт уровня.
		s.addXP(u, 15)
		s.addXP(&inviter, 25)

		if err := tx.SaveUser(u); err != nil {
			return err
		}
		if err := tx.SaveUser(&inviter); err != nil {
			return err
		}

		// Прогресс по реферальным достижениям пригласившего (friends_1, friends_5):
		// считаются по реальному числу друзей; синхронизируем после сохранения
		// профиля, чтобы addXP внутри sync не перезаписал строку пользователя.
		return s.syncFriendAchievements(tx, inviter.ID)
	})
}

// syncFriendAchievements — выставляет прогресс ачивок категории mission с префиксом
// friends_N по реальному числу друзей пользователя.
func (s *Service) syncFriendAchievements(tx *Repository, userID uint) error {
	count, err := tx.CountFriends(userID)
	if err != nil {
		return err
	}
	achs, err := tx.ListAchievements("mission")
	if err != nil {
		return err
	}
	for i := range achs {
		a := achs[i]
		isFriendAch := false
		if len(a.Code) >= 8 && a.Code[:8] == "friends_" {
			isFriendAch = true
		}
		if !isFriendAch {
			continue
		}
		p, err := tx.GetOrCreateAchievementProgress(userID, a.ID)
		if err != nil {
			return err
		}
		if int64(p.Progress) >= count {
			continue
		}
		p.Progress = int(count)
		if p.CompletedAt == nil && p.Progress >= a.TargetCount {
			now := s.now()
			p.CompletedAt = &now
			var u models.User
			if err := tx.db.First(&u, userID).Error; err != nil {
				return err
			}
			s.addXP(&u, int64(a.XPReward))
			if a.HasReward && p.PromoCode == nil {
				code, err := GeneratePromoCode()
				if err != nil {
					return err
				}
				p.PromoCode = &code
			}
			if err := tx.SaveUser(&u); err != nil {
				return err
			}
		}
		if err := tx.SaveAchievementProgress(p); err != nil {
			return err
		}
	}
	return nil
}

func (s *Service) Friends(userKey string) ([]models.User, error) {
	u, err := s.repo.findUser(userKey)
	if err != nil {
		return nil, err
	}
	return s.repo.ListFriends(u.ID)
}

// EnsureReferralCode — ленивая генерация кода приглашения.
func (s *Service) EnsureReferralCode(userKey string) (string, error) {
	u, err := s.repo.findUser(userKey)
	if err != nil {
		return "", err
	}
	if u.ReferralCode != nil && *u.ReferralCode != "" {
		return *u.ReferralCode, nil
	}
	for attempt := 0; attempt < 5; attempt++ {
		code, err := GeneratePromoCode()
		if err != nil {
			return "", err
		}
		// Короткий читаемый код: SBER-XXXX → берём последние 4 символа с префиксом SM.
		short := "SM" + code[len(code)-4:]
		conflict, err := s.repo.db.Where("referral_code = ?", short).First(&models.User{}).Error
		if conflict == nil {
			continue // занят — пробуем другой
		}
		if !errors.Is(conflict, gorm.ErrRecordNotFound) {
			return "", conflict
		}
		u.ReferralCode = &short
		if err := s.repo.SaveUser(u); err != nil {
			return "", err
		}
		return short, nil
	}
	return "", errors.New("failed to generate unique referral code")
}

// --- Рейтинги ---

type LeaderboardEntry struct {
	Rank     int64  `json:"rank"`
	UserID   uint   `json:"user_id"`
	Username string `json:"username"`
	XP       int64  `json:"xp"`
	Level    int    `json:"level"`
	Streak   int    `json:"streak"`
	MaxStreak int   `json:"max_streak"`
}

func (s *Service) Leaderboard(orderBy string, limit, offset int) ([]LeaderboardEntry, int64, error) {
	if limit <= 0 || limit > 100 {
		limit = 20
	}
	if offset < 0 {
		offset = 0
	}
	users, total, err := s.repo.RankUsers(orderBy, limit, offset)
	if err != nil {
		return nil, 0, err
	}
	entries := make([]LeaderboardEntry, 0, len(users))
	for i, u := range users {
		entries = append(entries, LeaderboardEntry{
			Rank:     int64(offset + i + 1),
			UserID:   u.ID,
			Username: u.Username,
			XP:       u.XP,
			Level:    u.Level,
			Streak:   u.Streak,
			MaxStreak: u.MaxStreak,
		})
	}
	return entries, total, nil
}

// --- Админ: каталог ---

func (s *Service) UpsertAchievement(a *models.Achievement) error {
	return s.repo.UpsertAchievement(a)
}

func (s *Service) UpsertChallenge(c *models.Challenge) error {
	return s.repo.UpsertChallenge(c)
}

func (s *Service) ListAchievements(category string) ([]models.Achievement, error) {
	return s.repo.ListAchievements(category)
}

func (s *Service) ListChallenges(activeOnly bool) ([]models.Challenge, error) {
	return s.repo.ListChallenges(activeOnly, s.now())
}
