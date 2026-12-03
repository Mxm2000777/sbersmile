package main

import (
	"os"
	"path/filepath"

	"github.com/gofiber/fiber/v3"
	"github.com/gofiber/fiber/v3/middleware/static"
)

func registerWeb(app *fiber.App) {
	root := os.Getenv("WEB_ROOT")
	if root == "" {
		root = "public"
	}
	landing := filepath.Join(root, "landing")
	admin := filepath.Join(root, "admin")
	app.Get("/", func(c fiber.Ctx) error { return c.SendFile(filepath.Join(landing, "index.html")) })
	app.Get("/landing/*", static.New(landing))
	app.Get("/sbersmile.apk", func(c fiber.Ctx) error {
		apk := filepath.Join(landing, "sbersmile.apk")
		if _, err := os.Stat(apk); os.IsNotExist(err) {
			return fiber.ErrNotFound
		} else if err != nil {
			return err
		}
		c.Set(fiber.HeaderContentType, "application/vnd.android.package-archive")
		return c.Download(apk, "sbersmile.apk")
	})
	app.Get("/admin", func(c fiber.Ctx) error {
		if c.Path() == "/admin" {
			return c.Redirect().To("/admin/")
		}
		return c.SendFile(filepath.Join(admin, "index.html"))
	})
	app.Get("/admin/*", static.New(admin))
}
