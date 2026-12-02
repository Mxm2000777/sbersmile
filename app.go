package main

import (
	"log"

	"github.com/gofiber/fiber/v3"
	"github.com/gofiber/fiber/v3/middleware/logger"
	"github.com/gofiber/fiber/v3/middleware/recover"
	"github.com/gofiber/fiber/v3/middleware/static"

	"sbersmile/internal/config"
	"sbersmile/internal/database"
	"sbersmile/internal/gamification"
	"sbersmile/internal/user"
)

func main() {
	cfg := config.Load()

	// Infrastructure: подключение к Postgres + миграции.
	db := database.Connect(cfg.Database)

	// Feature-модули: собираем цепочку repository → service → handler.
	userHandler := user.NewHandler(user.NewService(user.NewRepository(db)))

	gameSvc := gamification.NewService(gamification.NewRepository(db))
	// Каталог достижений/челленджей по умолчанию (идемпотентно).
	if err := gameSvc.SeedDefaults(); err != nil {
		log.Printf("gamification: seed: %v", err)
	}
	gameHandler := gamification.NewHandler(gameSvc)

	// HTTP-приложение.
	app := fiber.New()
	app.Use(recover.New())
	app.Use(logger.New())

	v1 := app.Group("/api/v1")
	userHandler.RegisterRoutes(v1)
	gameHandler.RegisterRoutes(v1)

	app.Get("/*", static.New("./static/public"))
	app.Use(notFound)

	log.Fatal(app.Listen(cfg.Port, fiber.ListenConfig{EnablePrefork: cfg.Prefork}))
}

// notFound — кастомная 404-страница.
func notFound(c fiber.Ctx) error {
	return c.Status(fiber.StatusNotFound).SendFile("./static/private/404.html")
}
