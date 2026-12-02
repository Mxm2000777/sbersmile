package gamification

import (
	"fmt"

	"sbersmile/models"
)

// SeedDefaults — идемпотентно наполняет каталог дефолтными достижениями и челленджами.
// Вызывается один раз при старте приложения (после миграций).
func (s *Service) SeedDefaults() error {
	now := s.now()

	achievements := []models.Achievement{
		// Первая улыбка.
		{Code: "first_smile", Category: "smile", Name: "Первая улыбка",
			Description: "Улыбнись впервые", TargetCount: 1, XPReward: 20},
		{Code: "smiles_50", Category: "smile", Name: "Лучик света",
			Description: "50 улыбок", TargetCount: 50, XPReward: 100},
		{Code: "smiles_365", Category: "smile", Name: "Улыбайся каждый день",
			Description: "365 улыбок", TargetCount: 365, XPReward: 500, HasReward: true},

		// Оплаты: 5 / 10 / серия.
		{Code: "payments_5", Category: "payment", Name: "Первые пять",
			Description: "Соверши 5 оплат", TargetCount: 5, XPReward: 50},
		{Code: "payments_10", Category: "payment", Name: "Десятка",
			Description: "Соверши 10 оплат", TargetCount: 10, XPReward: 100},
		{Code: "payments_200", Category: "payment", Name: "Мастер платежей",
			Description: "200 оплат", TargetCount: 200, XPReward: 500, HasReward: true},

		// Миссии.
		{Code: "missions_10", Category: "mission", Name: "Новичок миссий",
			Description: "Выполни 10 миссий", TargetCount: 10, XPReward: 150},
		{Code: "missions_50", Category: "mission", Name: "Миссия выполнена",
			Description: "Выполни 50 миссий", TargetCount: 50, XPReward: 400, HasReward: true},

		// Стрики (серии): награды за продолжение, без наказаний за пропуск.
		{Code: "streak_3", Category: "streak", Name: "Три дня подряд",
			Description: "Серия из 3 дней активности", TargetCount: 3, XPReward: 30},
		{Code: "streak_7", Category: "streak", Name: "Неделя силы",
			Description: "Серия из 7 дней активности", TargetCount: 7, XPReward: 70},
		{Code: "streak_30", Category: "streak", Name: "Месяц силы",
			Description: "Серия из 30 дней активности", TargetCount: 30, XPReward: 300, HasReward: true},
		{Code: "streak_100", Category: "streak", Name: "Легенда стрика",
			Description: "Серия из 100 дней активности", TargetCount: 100, XPReward: 1000, HasReward: true},

		// Серия оплат.
		{Code: "payment_streak_5", Category: "streak", Name: "Платёжная серия",
			Description: "Активные оплаты 5 дней подряд", TargetCount: 5, XPReward: 80},

		// Рефералка / дружба: прогресс инкрементит AddFriendByReferral.
		{Code: "friends_1", Category: "mission", Name: "Первый друг",
			Description: "Пригласи первого друга по реферальному коду", TargetCount: 1, XPReward: 30},
		{Code: "friends_5", Category: "mission", Name: "Команда растёт",
			Description: "5 друзей", TargetCount: 5, XPReward: 150, HasReward: true},
	}

	challenges := []models.Challenge{
		// Соло-челлендж на время: «чтобы не скучал, делая ачивки».
		{Code: "week_of_smiles", Category: "smile", Name: "Неделя улыбок",
			Description: "10 улыбок за неделю", TargetCount: 10, XPReward: 80,
			StartsAt: now.AddDate(0, 0, -1), EndsAt: now.AddDate(0, 0, 7)},
		{Code: "pay_3_days", Category: "payment", Name: "Три оплаты подряд",
			Description: "Оплати что-нибудь 3 раза за окно челленджа", TargetCount: 3, XPReward: 60,
			HasReward: true, StartsAt: now.AddDate(0, 0, -1), EndsAt: now.AddDate(0, 0, 14)},
		{Code: "mission_marathon", Category: "mission", Name: "Марафон миссий",
			Description: "15 миссий за 2 недели", TargetCount: 15, XPReward: 200,
			StartsAt: now.AddDate(0, 0, -1), EndsAt: now.AddDate(0, 0, 14)},

		// Командный челлендж: цель = TargetCount * TeamCoefficient(friends+1).
		// Больше друзей → легче цель, но коэффициент (и сложность для малых команд) выше.
		{Code: "team_payments_100", Category: "team", Name: "Командный платёжный спринт",
			Description: "100 совместных оплат; с друзьями цель снижается", TargetCount: 100,
			XPReward: 500, HasReward: true, IsTeam: true,
			StartsAt: now.AddDate(0, 0, -1), EndsAt: now.AddDate(0, 0, 30)},
		{Code: "team_smiles_50", Category: "team", Name: "Команда улыбается",
			Description: "50 улыбок вместе с друзьями", TargetCount: 50,
			XPReward: 250, IsTeam: true,
			StartsAt: now.AddDate(0, 0, -1), EndsAt: now.AddDate(0, 0, 21)},
	}

	for i := range achievements {
		if err := s.repo.UpsertAchievement(&achievements[i]); err != nil {
			return fmt.Errorf("seed achievement %s: %w", achievements[i].Code, err)
		}
	}
	for i := range challenges {
		if err := s.repo.UpsertChallenge(&challenges[i]); err != nil {
			return fmt.Errorf("seed challenge %s: %w", challenges[i].Code, err)
		}
	}
	return nil
}


