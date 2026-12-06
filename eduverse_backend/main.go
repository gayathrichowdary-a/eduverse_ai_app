package main

import (
	"log"
	"os"

	"eduverse_backend/config"
	"eduverse_backend/middleware"
	"eduverse_backend/routes"

	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
)

func main() {
	if err := godotenv.Load(); err != nil {
		log.Println("Note: .env file not found, using default environment variables")
	}

	config.ConnectDB()

	r := gin.Default()
	r.Use(middleware.SetupCORS())

	routes.RegisterRoutes(r)

	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	log.Printf(" EduVerse Go+Gin Backend running on http://localhost:%s", port)
	if err := r.Run(":" + port); err != nil {
		log.Fatalf("Server failed to start: %v", err)
	}
}