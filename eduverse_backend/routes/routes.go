package routes

import (
	"net/http"

	"eduverse_backend/controllers"

	"github.com/gin-gonic/gin"
)

func RegisterRoutes(r *gin.Engine) {
	api := r.Group("/api/v1")
	{
		// 1. Health
		api.GET("/health", func(c *gin.Context) {
			c.JSON(http.StatusOK, gin.H{
				"status":  "healthy",
				"service": "EduVerse Go + Gin Backend",
			})
		})

		// 2. Media, AI Audio & Video APIs (Step 5)
		media := api.Group("/media")
		{
			media.POST("/tts/mp3", controllers.GenerateAudioTTS)
			media.POST("/synthesize/video", controllers.SynthesizeVideoAnimation)
		}

		// 3. Educational Content APIs (Step 5)
		courses := api.Group("/courses")
		{
			courses.GET("", controllers.ListCourses)
			courses.POST("", controllers.CreateCourse)
		}
	}
}
