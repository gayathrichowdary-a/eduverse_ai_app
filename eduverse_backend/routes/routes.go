package routes

import (
	"net/http"

	"eduverse_backend/controllers"
	"eduverse_backend/middleware"

	"github.com/gin-gonic/gin"
)

func RegisterRoutes(r *gin.Engine) {
	r.GET("/", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{
			"status":  "healthy",
			"message": "Welcome to EduVerse Backend API",
		})
	})

	api := r.Group("/api/v1")

	// Public health check
	api.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{
			"status":  "healthy",
			"service": "EduVerse Go + Gin Backend",
		})
	})

	// Existing media endpoints
	media := api.Group("/media")
	{
		media.POST("/tts/mp3", controllers.GenerateAudioTTS)
		media.POST("/synthesize/video", controllers.SynthesizeVideoAnimation)
	}

	// Protected course endpoints
	courses := api.Group("/courses")
	courses.Use(middleware.AuthRequired())
	{
		courses.GET("", controllers.ListCourses)
		courses.POST("", middleware.RequireRoles("teacher", "admin"), controllers.CreateCourse)
	}

	// User Management APIs
	users := api.Group("/users")
	users.Use(middleware.AuthRequired())
	{
		// Current user's profile
		users.GET("/me", controllers.GetMyProfile)
		users.PUT("/me", controllers.UpdateMyProfile)

		// Admin-only user management
		adminUsers := users.Group("")
		adminUsers.Use(middleware.RequireRoles("admin"))
		{
			adminUsers.GET("", controllers.ListUsers)
			adminUsers.GET("/role/:role", controllers.ListUsersByRole)
			adminUsers.PATCH("/:id/status", controllers.SetUserStatus)
		}
	}

	// Institution Management APIs
	institutions := api.Group("/institutions")
	institutions.Use(middleware.AuthRequired())
	institutions.Use(middleware.RequireRoles("admin"))
	{
		institutions.POST("", controllers.CreateInstitution)
		institutions.GET("", controllers.ListInstitutions)
		institutions.GET("/:id", controllers.GetInstitution)
		institutions.PUT("/:id", controllers.UpdateInstitution)
		institutions.PATCH("/:id/status", controllers.SetInstitutionStatus)
	}

	// Batch Management APIs
	batches := api.Group("/batches")
	batches.Use(middleware.AuthRequired())
	batches.Use(middleware.RequireRoles("admin", "school"))
	{
		batches.POST("", controllers.CreateBatch)
		batches.GET("", controllers.ListBatches)
		batches.GET("/:id", controllers.GetBatch)
		batches.PUT("/:id", controllers.UpdateBatch)
		batches.POST("/:id/members", controllers.AddBatchMember)
		batches.DELETE("/:id/members/:user_id", controllers.RemoveBatchMember)
	}

}
