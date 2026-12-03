package main

import (
	"context"
	"errors"
	"log"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/gofiber/fiber/v3"
	"github.com/gofiber/fiber/v3/middleware/cors"
	"github.com/gofiber/fiber/v3/middleware/limiter"
	"github.com/gofiber/fiber/v3/middleware/logger"
	"github.com/gofiber/fiber/v3/middleware/recover"

	"sbersmile/internal/achievement"
	"sbersmile/internal/admin"
	"sbersmile/internal/challenge"
	"sbersmile/internal/config"
	"sbersmile/internal/database"
	"sbersmile/internal/gameapi"
	"sbersmile/internal/gamification"
	"sbersmile/internal/rating"
	"sbersmile/internal/reward"
	"sbersmile/internal/session"
	"sbersmile/internal/uds"
	"sbersmile/internal/user"
	"sbersmile/models"
)

func main() {
	cfg, err := config.Load()
	if err != nil {
		log.Fatal(err)
	}
	db := database.Connect(cfg.Database)
	migrateOnly := len(os.Args) == 2 && os.Args[1] == "migrate"
	if cfg.Database.AutoMigrate || migrateOnly {
		if err := models.Migrate(db); err != nil {
			log.Fatal("database: migration failed")
		}
		if err := gameapi.SeedAchievements(db); err != nil {
			log.Fatal("database: could not initialize achievements")
		}
	}
	if migrateOnly {
		return
	}

	// user (создание/листинг/профиль)
	userSvc := user.NewService(user.NewRepository(db))
	userH := user.NewHandler(userSvc)
	auth, err := session.New(db, userSvc, cfg.JWTSecret, cfg.AdminLogin, cfg.AdminPasswordHash)
	if err != nil {
		log.Fatal(err)
	}

	// reward (только челленджи)
	rewardSvc := reward.NewService(db)

	// achievement (XP)
	achSvc := achievement.NewService(achievement.NewRepository(db), userSvc)
	achH := achievement.NewHandler(achSvc)

	// challenge (XP + промокод команде)
	chSvc := challenge.NewService(challenge.NewRepository(db), userSvc, rewardSvc)
	chH := challenge.NewHandler(chSvc)

	// rating
	ratingH := rating.NewHandler(rating.NewService(rating.NewRepository(db)))

	// gamification (оркестратор)
	proc := gamification.NewProcessor(db, userSvc, achSvc, chSvc)
	gamH := gamification.NewHandler(proc)

	// admin (метрики/управление ачивками и челленджами/команды/рейтинги)
	adminH := admin.NewHandler(admin.NewService(admin.NewRepository(db)))

	app := fiber.New(fiber.Config{
		BodyLimit:    16 * 1024,
		ReadTimeout:  15 * time.Second,
		WriteTimeout: 20 * time.Second,
		IdleTimeout:  30 * time.Second,
		ErrorHandler: func(c fiber.Ctx, err error) error {
			code := fiber.StatusInternalServerError
			var e *fiber.Error
			if errors.As(err, &e) {
				code = e.Code
			}
			if code >= 500 {
				log.Printf("request failed: %T", err)
				return c.Status(code).JSON(fiber.Map{"error": "internal server error"})
			}
			return c.Status(code).JSON(fiber.Map{"error": err.Error()})
		},
	})
	app.Use(recover.New())
	app.Use(logger.New())
	app.Use("/api/v1", func(c fiber.Ctx) error {
		c.Set("Cache-Control", "no-store")
		c.Set("X-Content-Type-Options", "nosniff")
		c.Set("Referrer-Policy", "no-referrer")
		return c.Next()
	})
	if len(cfg.CORSOrigins) != 0 {
		app.Use(cors.New(cors.Config{
			AllowOrigins: cfg.CORSOrigins,
			AllowMethods: []string{"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"},
			AllowHeaders: []string{"Authorization", "Content-Type"},
		}))
	}
	app.Use("/api/v1", limiter.New(limiter.Config{
		Max:        60,
		Expiration: time.Minute,
		Next: func(c fiber.Ctx) bool {
			return c.Method() == fiber.MethodGet || c.Method() == fiber.MethodHead || c.Method() == fiber.MethodOptions
		},
	}))

	auth.Register(app.Group("/api/v1"))
	v1 := app.Group("/api/v1", auth.Authenticate, session.AuthorizeLegacy)
	partner, err := uds.FromEnv()
	if err != nil {
		log.Fatal(err)
	}
	game := v1.Group("/game")
	gameapi.New(db, chSvc, achSvc, proc).Register(game, partner, adminH.Metrics)
	adminH.RegisterManagementRoutes(game.Group("/admin"), auth.CreateDemoUser)
	userH.RegisterRoutes(v1)
	achH.RegisterRoutes(v1)
	chH.RegisterRoutes(v1)
	ratingH.RegisterRoutes(v1)
	gamH.RegisterRoutes(v1)
	adminH.RegisterRoutes(v1) // ← без /admin, те же /metrics, /achievements и т.д.

	registerWeb(app)

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	go func() {
		if err := app.Listen(cfg.Port, fiber.ListenConfig{EnablePrefork: cfg.Prefork}); err != nil {
			log.Fatalf("server stopped: %v", err)
		}
	}()

	<-ctx.Done()
	stop()
	log.Println("shutting down...")

	shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := app.ShutdownWithContext(shutdownCtx); err != nil {
		log.Printf("shutdown error: %v", err)
		os.Exit(1)
	}
	log.Println("server stopped gracefully")
}
