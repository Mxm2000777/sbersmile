package gameapi

import (
	"crypto/rand"
	"errors"
	"log"
	"os"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/gofiber/fiber/v3"
	"gorm.io/gorm"
	"gorm.io/gorm/clause"

	"sbersmile/internal/achievement"
	"sbersmile/internal/challenge"
	"sbersmile/internal/gamification"
	"sbersmile/internal/session"
	"sbersmile/internal/uds"
	"sbersmile/models"
)

type Handler struct {
	db           *gorm.DB
	challenges   *challenge.Service
	achievements *achievement.Service
	events       *gamification.Processor
}

func New(db *gorm.DB, challenges *challenge.Service, achievements *achievement.Service, events *gamification.Processor) *Handler {
	return &Handler{db: db, challenges: challenges, achievements: achievements, events: events}
}

func (h *Handler) Register(r fiber.Router, partner *uds.Client, metrics fiber.Handler) {
	chat, err := gigaChatFromEnv()
	if err != nil {
		log.Printf("GigaChat disabled: %v", err)
	}
	registerAssistant(r, chat)

	admin := r.Group("/admin")
	admin.Get("/users", session.RequireAdmin, h.adminUsers)
	admin.Get("/metrics/:user_id?", session.RequireAdmin, metrics)
	admin.Post("/challenges", session.RequireAdmin, h.publishChallenge)
	demoUDS := os.Getenv("UDS_DEMO_GIFTS") == "true"
	admin.Post("/test-payments", session.RequireAdmin, func(c fiber.Ctx) error { return h.testPayment(c, partner, demoUDS) })
	admin.Post("/confirmed-smile-payments", session.RequireAdmin, h.confirmedSmilePayment(partner))

	r.Get("/profile", requirePlayer, h.profile)
	lookup := func(c fiber.Ctx) error {
		if partner == nil {
			return fiber.ErrServiceUnavailable
		}
		var input struct {
			Code string `json:"code"`
		}
		if err := c.Bind().Body(&input); err != nil || len(input.Code) != 6 || strings.Trim(input.Code, "0123456789") != "" {
			return fiber.ErrBadRequest
		}
		customer, err := partner.FindCustomerByCode(c.Context(), input.Code)
		if err != nil {
			var upstream *uds.APIError
			if errors.Is(err, uds.ErrNotParticipant) || (errors.As(err, &upstream) && upstream.StatusCode == 404) {
				return fiber.ErrUnprocessableEntity
			}
			return fiber.ErrBadGateway
		}
		settings, err := partner.Settings(c.Context())
		if err != nil {
			return fiber.ErrBadGateway
		}
		if c.Method() == fiber.MethodPut {
			if customer.UID == "" {
				return fiber.ErrBadGateway
			}
			link := models.UdsLink{UserID: session.Current(c).UserID, Company: partner.CompanyID(), UID: customer.UID, ParticipantID: customer.Participant.ID}
			result := h.db.Clauses(clause.OnConflict{DoNothing: true}).Create(&link)
			if result.Error != nil {
				return result.Error
			}
			if result.RowsAffected == 0 {
				var matches int64
				if err := h.db.Model(&models.UdsLink{}).Where(&link).Count(&matches).Error; err != nil {
					return err
				}
				if matches == 0 {
					return fiber.ErrConflict
				}
			}
		}
		return c.JSON(fiber.Map{"company": settings.Name, "points": customer.Participant.Points.String()})
	}
	r.Post("/uds/balance", requirePlayer, lookup)
	r.Put("/uds/link", requirePlayer, lookup)
	r.Delete("/uds/link", requirePlayer, func(c fiber.Ctx) error {
		if partner == nil {
			return fiber.ErrServiceUnavailable
		}
		if err := h.db.WithContext(c.Context()).
			Where("user_id = ? AND company = ?", session.Current(c).UserID, partner.CompanyID()).
			Delete(&models.UdsLink{}).Error; err != nil {
			return err
		}
		return c.SendStatus(fiber.StatusNoContent)
	})
	r.Get("/uds/link", requirePlayer, func(c fiber.Ctx) error {
		if partner == nil {
			return fiber.ErrServiceUnavailable
		}
		var count int64
		err := h.db.Model(&models.UdsLink{}).Where("user_id = ? AND company = ?", session.Current(c).UserID, partner.CompanyID()).Count(&count).Error
		return respond(c, fiber.Map{"linked": count > 0}, err)
	})
	r.Get("/streak", requirePlayer, h.streak)
	r.Get("/payment-results/next", requirePlayer, h.nextPaymentResult)
	r.Post("/payment-results/:id/seen", requirePlayer, h.markPaymentResultSeen)
	r.Get("/account", requirePlayer, h.account)
	r.Put("/account", requirePlayer, h.updateAccount)
	r.Put("/account/avatar", requirePlayer, h.setAvatar)
	r.Delete("/account/avatar", requirePlayer, h.deleteAvatar)
	r.Patch("/account/preferences", requirePlayer, h.preferences)
	r.Get("/account/overview", requirePlayer, h.overview)
	r.Get("/achievements", requirePlayer, h.listAchievements)
	r.Post("/achievements/:id/claim", requirePlayer, h.markAchievementSeen)
	r.Get("/challenges", requirePlayer, h.listChallenges)
	r.Post("/challenges/:id/join", requirePlayer, h.joinChallenge)
	r.Get("/rewards", requirePlayer, h.rewards)
	r.Get("/rewards/:id", requirePlayer, h.getReward)
	r.Post("/rewards/:id/claim", requirePlayer, h.claimReward)
	r.Get("/leaderboard", requirePlayer, h.leaderboard)
}

func requirePlayer(c fiber.Ctx) error {
	if session.Current(c).UserID == 0 {
		return fiber.NewError(fiber.StatusForbidden, "player session required")
	}
	return c.Next()
}

func (h *Handler) user(id uint) (models.User, error) {
	var player models.User
	err := h.db.First(&player, id).Error
	if errors.Is(err, gorm.ErrRecordNotFound) {
		err = fiber.NewError(fiber.StatusNotFound, "user not found")
	}
	return player, err
}

func respond(c fiber.Ctx, data any, err error) error {
	if err != nil {
		return err
	}
	return c.JSON(data)
}

func idString(id uint) string { return strconv.FormatUint(uint64(id), 10) }

func parseID(value string) (uint, error) {
	id, err := strconv.ParseUint(value, 10, strconv.IntSize)
	if err != nil || id == 0 {
		return 0, fiber.NewError(fiber.StatusBadRequest, "invalid id")
	}
	return uint(id), nil
}

func (h *Handler) profileData(player models.User) (fiber.Map, error) {
	var count int64
	err := h.db.Model(&models.ProcessedEvent{}).Where("user_id = ? AND category = ?", player.ID, gamification.CategoryPayment).Count(&count).Error
	return fiber.Map{
		"id": idString(player.ID), "name": player.Username, "level": player.Level,
		"xp": player.XP, "xp_to_next_level": int64(player.Level) * int64(player.Level) * 100,
		"total_payments": count, "pending_payment_xp": 0,
		"avatar": player.Avatar,
	}, err
}

func (h *Handler) profile(c fiber.Ctx) error {
	player, err := h.user(session.Current(c).UserID)
	if err != nil {
		return err
	}
	data, err := h.profileData(player)
	if err == nil {
		now := time.Now().UTC()
		if activityErr := h.db.WithContext(c.Context()).Clauses(clause.OnConflict{DoNothing: true}).
			Create(&models.ProcessedEvent{
				UserID: player.ID, Category: gamification.CategoryAppActivity,
				EventID: now.Format(time.DateOnly), CreatedAt: now,
			}).Error; activityErr != nil {
			log.Printf("record app activity: %T", activityErr)
		}
	}
	return respond(c, data, err)
}

func accountData(player models.User) fiber.Map {
	return fiber.Map{
		"name": player.Username, "email": player.Email, "city": player.City,
		"notifications_enabled": player.NotificationsEnabled, "profile_visible": player.ProfileVisible,
	}
}

func (h *Handler) account(c fiber.Ctx) error {
	player, err := h.user(session.Current(c).UserID)
	if err != nil {
		return err
	}
	if player.Email == "" {
		return fiber.NewError(fiber.StatusNotFound, "account is empty")
	}
	return c.JSON(accountData(player))
}

func (h *Handler) updateAccount(c fiber.Ctx) error {
	var req struct {
		Name  string `json:"name"`
		Email string `json:"email"`
	}
	if err := c.Bind().Body(&req); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "invalid account")
	}
	name := strings.TrimSpace(req.Name)
	email := strings.TrimSpace(req.Email)
	if utf8.RuneCountInString(name) < 2 || utf8.RuneCountInString(name) > 80 || !session.ValidEmail(email) {
		return fiber.NewError(fiber.StatusBadRequest, "invalid name or email")
	}
	id := session.Current(c).UserID
	if err := h.db.Model(&models.User{}).Where("id = ?", id).Updates(map[string]any{"username": name, "email": email}).Error; err != nil {
		return err
	}
	return h.account(c)
}

func (h *Handler) preferences(c fiber.Ctx) error {
	var req struct {
		Notifications *bool `json:"notifications_enabled"`
		Visible       *bool `json:"profile_visible"`
	}
	if err := c.Bind().Body(&req); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "invalid preferences")
	}
	fields := map[string]any{}
	if req.Notifications != nil {
		fields["notifications_enabled"] = *req.Notifications
	}
	if req.Visible != nil {
		fields["profile_visible"] = *req.Visible
	}
	if len(fields) != 0 {
		if err := h.db.Model(&models.User{}).Where("id = ?", session.Current(c).UserID).Updates(fields).Error; err != nil {
			return err
		}
	}
	return h.account(c)
}

func streakData(player models.User, now time.Time) fiber.Map {
	today := time.Date(now.Year(), now.Month(), now.Day(), 0, 0, 0, 0, now.Location())
	current, paidToday := player.Streak, false
	var expires any
	dates := []string{}
	if player.LastStreakDate != nil {
		last := player.LastStreakDate.In(now.Location())
		paidToday = last.Format(time.DateOnly) == today.Format(time.DateOnly)
		dates = append(dates, last.Format(time.DateOnly))
		switch {
		case paidToday:
			expires = today.AddDate(0, 0, 2)
		case last.Format(time.DateOnly) == today.AddDate(0, 0, -1).Format(time.DateOnly):
			expires = today.AddDate(0, 0, 1)
		default:
			current = 0
		}
	} else {
		current = 0
	}
	return fiber.Map{"current_streak": current, "longest_streak": player.MaxStreak, "paid_today": paidToday,
		"reward_available": false, "today": today.Format(time.DateOnly), "expires_at": expires, "payment_dates": dates}
}

func (h *Handler) streak(c fiber.Ctx) error {
	player, err := h.user(session.Current(c).UserID)
	if err != nil {
		return err
	}
	now := time.Now()
	start := time.Date(now.Year()-1, now.Month(), 1, 0, 0, 0, 0, now.Location())
	var history []time.Time
	if err := h.db.WithContext(c.Context()).Model(&models.ProcessedEvent{}).
		Where("user_id = ? AND category = ? AND created_at >= ? AND created_at <= ?", player.ID, gamification.CategoryPayment, start, now).
		Order("created_at ASC").Pluck("created_at", &history).Error; err != nil {
		return err
	}
	data := streakData(player, now)
	data["payment_dates"] = paymentDays(history, now.Location())
	return c.JSON(data)
}

func paymentDays(history []time.Time, location *time.Location) []string {
	dates := make([]string, 0)
	for _, occurred := range history {
		day := occurred.In(location).Format(time.DateOnly)
		if len(dates) == 0 || dates[len(dates)-1] != day {
			dates = append(dates, day)
		}
	}
	return dates
}

func achievementData(entry achievement.AchievementWithProgress) fiber.Map {
	target := max(1, entry.TargetCount)
	progress := min(entry.Progress, target)
	if entry.CompletedAt != nil {
		progress = target
	}
	category := entry.Category
	switch {
	case entry.Code == "fifty-payments":
		category = "crown"
	case entry.Code == "gourmet":
		category = "cart"
	case category == "streak":
		category = "fire"
	}
	return fiber.Map{"id": idString(entry.ID), "title": entry.Name, "description": entry.Description,
		"category": category, "target": target, "current": progress, "progress": float64(progress) / float64(target),
		"xp_reward": entry.XPReward, "unlocked": entry.CompletedAt != nil, "claimed_at": entry.CompletedAt,
		"celebration_pending": entry.CompletedAt != nil && entry.SeenAt == nil}
}

func (h *Handler) listAchievements(c fiber.Ctx) error {
	items, err := h.achievements.ListForUser(session.Current(c).UserID)
	if err != nil {
		return err
	}
	out := make([]fiber.Map, 0, len(items))
	for _, entry := range items {
		out = append(out, achievementData(entry))
	}
	return c.JSON(out)
}

func (h *Handler) markAchievementSeen(c fiber.Ctx) error {
	userID := session.Current(c).UserID
	items, err := h.achievements.ListForUser(userID)
	if err != nil {
		return err
	}
	for _, entry := range items {
		if idString(entry.ID) == c.Params("id") {
			if entry.CompletedAt == nil {
				return c.SendStatus(fiber.StatusNoContent)
			}
			if entry.SeenAt == nil {
				now := time.Now()
				if err := h.db.Model(&models.UserAchievementProgress{}).
					Where("user_id = ? AND achievement_id = ? AND completed_at IS NOT NULL AND seen_at IS NULL", userID, entry.ID).
					Update("seen_at", now).Error; err != nil {
					return err
				}
				entry.SeenAt = &now
			}
			return c.JSON(achievementData(entry))
		}
	}
	return fiber.NewError(fiber.StatusNotFound, "achievement not found")
}

func (h *Handler) overview(c fiber.Ctx) error {
	player, err := h.user(session.Current(c).UserID)
	if err != nil {
		return err
	}
	profile, err := h.profileData(player)
	if err != nil {
		return err
	}
	achievements, err := h.achievements.ListForUser(player.ID)
	if err != nil {
		return err
	}
	claimed := 0
	for _, item := range achievements {
		if item.CompletedAt != nil {
			claimed++
		}
	}
	var events []models.ProcessedEvent
	if err := h.db.Where("user_id = ? AND category = ?", player.ID, gamification.CategoryPayment).
		Order("created_at DESC, id DESC").Limit(20).Find(&events).Error; err != nil {
		return err
	}
	activity := make([]fiber.Map, 0, len(events))
	for _, event := range events {
		activity = append(activity, fiber.Map{"kind": "smile_payment", "at": event.CreatedAt, "xp": event.XPGained})
	}
	return c.JSON(fiber.Map{"profile": profile, "streak_days": streakData(player, time.Now())["current_streak"],
		"claimed_achievements": claimed, "total_achievements": len(achievements),
		"activity": activity, "can_collect_payment_xp": false})
}

func rewardTitle(ch models.Challenge) string {
	if ch.RewardTitle != "" {
		return ch.RewardTitle
	}
	if ch.HasReward {
		return "Промокод за челлендж"
	}
	return ""
}

func (h *Handler) listChallenges(c fiber.Ctx) error {
	now := time.Now()
	var catalog []models.Challenge
	if err := h.db.Where("starts_at <= ?", now).Order("starts_at DESC, id DESC").Find(&catalog).Error; err != nil {
		return err
	}
	var sessions []models.UserChallengeProgress
	if err := h.db.Where("user_id = ?", session.Current(c).UserID).Find(&sessions).Error; err != nil {
		return err
	}
	byChallenge := make(map[uint]models.UserChallengeProgress, len(sessions))
	for _, item := range sessions {
		byChallenge[item.ChallengeID] = item
	}
	out := make([]fiber.Map, 0, len(catalog))
	for _, ch := range catalog {
		entry, joined := byChallenge[ch.ID]
		target := max(1, ch.TargetCount)
		if entry.EffectiveTarget != nil {
			target = max(1, *entry.EffectiveTarget)
		}
		completed := entry.CompletedAt != nil
		out = append(out, fiber.Map{"id": idString(ch.ID), "title": ch.Name, "description": ch.Description, "icon": ch.Icon,
			"icon_color": ch.IconColor,
			"progress":   float64(min(entry.Progress, target)) / float64(target), "joined": joined, "completed": completed,
			"expired": !completed && now.After(ch.EndsAt), "expires_at": ch.EndsAt, "payment_target": target,
			"xp_reward": ch.XPReward, "reward_title": rewardTitle(ch)})
	}
	return c.JSON(out)
}

func (h *Handler) joinChallenge(c fiber.Ctx) error {
	cid, err := parseID(c.Params("id"))
	if err != nil {
		return err
	}
	_, err = h.challenges.Start(cid, session.Current(c).UserID, time.Now())
	if errors.Is(err, challenge.ErrNotActive) {
		return fiber.NewError(fiber.StatusConflict, "challenge is not active")
	}
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return fiber.NewError(fiber.StatusNotFound, "challenge not found")
	}
	if err != nil && !errors.Is(err, challenge.ErrAlreadyStarted) {
		return err
	}
	return c.SendStatus(fiber.StatusNoContent)
}

type issuedReward struct {
	models.ChallengeReward
	Title string
}

func (h *Handler) rewardQuery(uid uint) *gorm.DB {
	return h.db.Table("challenge_rewards AS r").
		Select("r.*, COALESCE(NULLIF(ch.reward_title, ''), 'Промокод за челлендж') AS title").
		Joins("JOIN user_challenge_progresses s ON s.id = r.session_id AND s.completed_at IS NOT NULL").
		Joins("JOIN challenges ch ON ch.id = s.challenge_id").
		Where("r.user_id = ? AND r.promo_code IS NOT NULL AND ch.has_reward = TRUE", uid)
}

func rewardData(entry issuedReward) fiber.Map {
	data := fiber.Map{"id": idString(entry.ID), "title": entry.Title, "brand": "СберУлыбка",
		"description": "Награда за завершённый челлендж", "claimed": entry.RevealedAt != nil}
	if entry.RevealedAt != nil {
		data["promocode"] = entry.PromoCode
	}
	return data
}

func (h *Handler) rewards(c fiber.Ctx) error {
	var items []issuedReward
	if err := h.rewardQuery(session.Current(c).UserID).Order("r.id DESC").Scan(&items).Error; err != nil {
		return err
	}
	out := make([]fiber.Map, 0, len(items))
	for _, entry := range items {
		out = append(out, rewardData(entry))
	}
	return c.JSON(out)
}

func (h *Handler) findReward(c fiber.Ctx) (issuedReward, error) {
	var entry issuedReward
	id, err := parseID(c.Params("id"))
	if err != nil {
		return entry, err
	}
	result := h.rewardQuery(session.Current(c).UserID).Where("r.id = ?", id).Scan(&entry)
	if result.Error != nil {
		return entry, result.Error
	}
	if result.RowsAffected == 0 {
		return entry, fiber.NewError(fiber.StatusNotFound, "reward not found")
	}
	return entry, nil
}

func (h *Handler) getReward(c fiber.Ctx) error {
	entry, err := h.findReward(c)
	return respond(c, rewardData(entry), err)
}

func (h *Handler) claimReward(c fiber.Ctx) error {
	entry, err := h.findReward(c)
	if err != nil {
		return err
	}
	if err := h.db.Model(&models.ChallengeReward{}).Where("id = ? AND user_id = ? AND revealed_at IS NULL", entry.ID, entry.UserID).
		Update("revealed_at", time.Now()).Error; err != nil {
		return err
	}
	return c.JSON(fiber.Map{"promocode": entry.PromoCode})
}

func (h *Handler) leaderboard(c fiber.Ctx) error {
	player, err := h.user(session.Current(c).UserID)
	if err != nil {
		return err
	}
	levels := []string{"Новичок", "Любитель", "Исследователь", "Знаток", "Мастер улыбок"}
	entry := func(u models.User, rank int) fiber.Map {
		return fiber.Map{"rank": rank, "name": u.Username, "score": u.XP,
			"level_title": levels[max(0, min(u.Level-1, len(levels)-1))], "is_current_user": u.ID == player.ID,
			"avatar": u.Avatar}
	}
	var top []models.User
	if err := h.db.Select("id", "username", "xp", "level", "avatar").Where("profile_visible = ?", true).Order("xp DESC, id ASC").Limit(20).Find(&top).Error; err != nil {
		return err
	}
	items := make([]fiber.Map, 0, len(top))
	var current fiber.Map
	for index, u := range top {
		item := entry(u, index+1)
		items = append(items, item)
		if u.ID == player.ID {
			current = item
		}
	}
	if current == nil && player.ProfileVisible {
		var above int64
		if err := h.db.Model(&models.User{}).Where("profile_visible AND (xp > ? OR (xp = ? AND id < ?))", player.XP, player.XP, player.ID).Count(&above).Error; err != nil {
			return err
		}
		current = entry(player, int(above)+1)
	}
	return c.JSON(fiber.Map{"entries": items, "current_user": current, "profile_visible": player.ProfileVisible})
}

func (h *Handler) adminUsers(c fiber.Ctx) error {
	var users []models.User
	if err := h.db.Select("id", "username", "external_id", "level", "xp").Order("id DESC").Limit(100).Find(&users).Error; err != nil {
		return err
	}
	result := make([]fiber.Map, 0, len(users))
	for _, u := range users {
		result = append(result, fiber.Map{"id": idString(u.ID), "name": u.Username,
			"external_id": u.ExternalID, "level": u.Level, "xp": u.XP})
	}
	return c.JSON(result)
}

func (h *Handler) publishChallenge(c fiber.Ctx) error {
	var req struct {
		Title       string    `json:"title"`
		Description string    `json:"description"`
		Icon        string    `json:"icon"`
		IconColor   string    `json:"icon_color"`
		Reward      string    `json:"reward_title"`
		Target      int       `json:"payment_target"`
		XP          int       `json:"xp_reward"`
		Expires     time.Time `json:"expires_at"`
	}
	if err := c.Bind().Body(&req); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "invalid challenge")
	}
	switch req.Icon {
	case "", "calendar", "fire", "cart", "bolt", "rocket", "clock", "star", "medal":
	default:
		return fiber.NewError(fiber.StatusBadRequest, "invalid challenge icon")
	}
	if !models.ValidChallengeIconColor(req.IconColor) {
		return fiber.NewError(fiber.StatusBadRequest, "invalid challenge icon color")
	}
	now := time.Now()
	name := strings.TrimSpace(req.Title)
	reward := strings.TrimSpace(req.Reward)
	if name == "" || utf8.RuneCountInString(name) > 100 || utf8.RuneCountInString(reward) > 100 ||
		utf8.RuneCountInString(req.Description) > 500 || req.Target < 1 || req.Target > 100 ||
		req.XP < 0 || req.XP > 1000 || !req.Expires.After(now) {
		return fiber.NewError(fiber.StatusBadRequest, "invalid challenge")
	}
	ch := models.Challenge{Code: rand.Text(), Name: name, Description: req.Description, Icon: req.Icon, IconColor: req.IconColor, Category: gamification.CategoryPayment,
		RewardTitle: reward, HasReward: reward != "", XPReward: req.XP, TargetCount: req.Target, StartsAt: now, EndsAt: req.Expires}
	if err := h.db.Create(&ch).Error; err != nil {
		return err
	}
	return c.Status(fiber.StatusCreated).JSON(fiber.Map{"id": idString(ch.ID)})
}

func (h *Handler) testPayment(c fiber.Ctx, partner *uds.Client, demoUDS bool) error {
	var req struct {
		User         string `json:"user_id"`
		Event        string `json:"event_id"`
		Amount       int64  `json:"amount_kopecks"`
		SendGift     bool   `json:"send_uds_gift"`
		OtherPayment bool   `json:"other_payment"`
	}
	if err := c.Bind().Body(&req); err != nil {
		return fiber.NewError(fiber.StatusBadRequest, "invalid payment")
	}
	id, err := parseID(req.User)
	if err != nil {
		return err
	}
	if len(req.Event) < 8 || len(req.Event) > 128 || req.Amount <= 0 || req.Amount > 100000000 {
		return fiber.NewError(fiber.StatusBadRequest, "invalid payment")
	}
	if req.OtherPayment && req.SendGift {
		return fiber.NewError(fiber.StatusBadRequest, "UDS gift requires a smile payment")
	}
	if _, err := h.user(id); err != nil {
		return err
	}
	category := gamification.CategoryPayment
	if req.OtherPayment {
		category = gamification.CategoryOtherPayment
		err = h.db.Clauses(clause.OnConflict{DoNothing: true}).Create(&models.ProcessedEvent{
			UserID: id, Category: category, EventID: req.Event, AmountKopecks: req.Amount,
		}).Error
	} else {
		err = h.events.Handle(gamification.Event{UserID: id, Category: category, EventID: req.Event, AmountKopecks: req.Amount})
	}
	if errors.Is(err, gamification.ErrEventConflict) {
		return fiber.NewError(fiber.StatusConflict, "event already recorded with different payment amount")
	}
	if err != nil {
		return err
	}
	after, err := h.user(id)
	if err != nil {
		return err
	}
	data, err := h.profileData(after)
	if err != nil {
		return err
	}
	var event models.ProcessedEvent
	err = h.db.Where("event_id = ? AND category = ? AND user_id = ?", req.Event, category, id).
		First(&event).Error
	if err != nil {
		return err
	}
	if event.AmountKopecks != req.Amount {
		return fiber.NewError(fiber.StatusConflict, "event already recorded with different payment amount")
	}
	result := fiber.Map{"profile": data, "streak": streakData(after, time.Now()), "xp_gained": event.XPGained}
	if req.SendGift {
		result["uds_status"] = "disabled"
		if demoUDS && partner != nil {
			status, err := h.demoGift(c, partner, event)
			if err != nil {
				return err
			}
			result["uds_status"] = status
		}
	}
	return c.JSON(result)
}

func SeedAchievements(db *gorm.DB) error {
	entries := []models.Achievement{
		{Code: "first-smile", Category: "payment", Name: "Первая улыбка", Description: "Первая оплата улыбкой", TargetCount: 1, XPReward: 50},
		{Code: "first-five", Category: "payment", Name: "Первые пять", Description: "5 оплат улыбкой", TargetCount: 5, XPReward: 100},
		{Code: "ten-payments", Category: "payment", Name: "Десять улыбок", Description: "10 оплат улыбкой", TargetCount: 10, XPReward: 100},
		{Code: "fifty-payments", Category: "payment", Name: "Полтинник", Description: "50 оплат улыбкой", TargetCount: 50, XPReward: 300},
		{Code: "gourmet", Category: "cafe_payment", Name: "Гурман", Description: "3 оплаты в кафе за неделю", TargetCount: 3, XPReward: 100},
		{Code: "hundred-payments", Category: "payment", Name: "Сотня улыбок", Description: "100 оплат улыбкой", TargetCount: 100, XPReward: 300},
		{Code: "week-streak", Category: "streak", Name: "Серия", Description: "7 дней подряд", TargetCount: 7, XPReward: 200},
		{Code: "two-weeks", Category: "streak", Name: "Две недели подряд", Description: "14 дней без пропусков", TargetCount: 14, XPReward: 200},
	}
	return db.Clauses(clause.OnConflict{Columns: []clause.Column{{Name: "code"}}, DoNothing: true}).Create(&entries).Error
}
