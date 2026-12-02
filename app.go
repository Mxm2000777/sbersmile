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
	"github.com/gofiber/fiber/v3/middleware/logger"
	"github.com/gofiber/fiber/v3/middleware/recover"
	"github.com/gofiber/fiber/v3/middleware/static"

	"sbersmile/internal/achievement"
	"sbersmile/internal/admin"
	"sbersmile/internal/challenge"
	"sbersmile/internal/config"
	"sbersmile/internal/database"
	"sbersmile/internal/gamification"
	"sbersmile/internal/rating"
	"sbersmile/internal/reward"
	"sbersmile/internal/user"
	"sbersmile/models"
)

func main() {
	cfg := config.Load()
	db := database.Connect(cfg.Database)
	if err := models.Migrate(db); err != nil {
		log.Fatal(err)
	}

	// user (создание/листинг/профиль)
	userSvc := user.NewService(user.NewRepository(db))
	userH := user.NewHandler(userSvc)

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
		ErrorHandler: func(c fiber.Ctx, err error) error {
			code := fiber.StatusInternalServerError
			var e *fiber.Error
			if errors.As(err, &e) {
				code = e.Code
			}
			return c.Status(code).JSON(fiber.Map{"error": err.Error()})
		},
	})
	app.Use(recover.New())
	app.Use(logger.New())

	v1 := app.Group("/api/v1")
	userH.RegisterRoutes(v1)
	achH.RegisterRoutes(v1)
	chH.RegisterRoutes(v1)
	ratingH.RegisterRoutes(v1)
	gamH.RegisterRoutes(v1)
	adminH.RegisterRoutes(v1) // ← без /admin, те же /metrics, /achievements и т.д.

	app.Get("/*", static.New("./static/public", static.Config{
		NotFoundHandler: func(c fiber.Ctx) error {
			return c.Status(fiber.StatusNotFound).SendFile("./static/public/index.html")
		},
	}))

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	go func() {
		if err := app.Listen(cfg.Port, fiber.ListenConfig{EnablePrefork: cfg.Prefork}); err != nil {
			log.Printf("server stopped: %v", err)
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