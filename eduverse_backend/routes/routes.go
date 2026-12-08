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
	// Assignment APIs
	assignments := api.Group("/assignments")
	assignments.Use(middleware.AuthRequired())
	{
		assignments.GET("", middleware.RequireRoles("student", "teacher", "admin"), controllers.GetAssignments)
		assignments.GET("/:id", middleware.RequireRoles("student", "teacher", "admin"), controllers.GetAssignmentByID)

		assignments.POST("", middleware.RequireRoles("teacher", "admin"), controllers.CreateAssignment)
		assignments.PUT("/:id", middleware.RequireRoles("teacher", "admin"), controllers.UpdateAssignment)
		assignments.DELETE("/:id", middleware.RequireRoles("teacher", "admin"), controllers.DeleteAssignment)

		assignments.GET("/instructor/:instructor_id", middleware.RequireRoles("teacher", "admin"), controllers.GetInstructorAssignments)
	}

	// Submission APIs
	submissions := api.Group("/submissions")
	submissions.Use(middleware.AuthRequired())
	{
		submissions.POST("", middleware.RequireRoles("student"), controllers.CreateSubmission)

		submissions.GET("/assignment/:assignment_id",
			middleware.RequireRoles("teacher", "admin"),
			controllers.GetSubmissionsByAssignment)

		submissions.GET("/student/:student_id",
			middleware.RequireRoles("student", "admin"),
			controllers.GetSubmissionsByStudent)

		submissions.GET("/:id",
			middleware.RequireRoles("student", "teacher", "admin"),
			controllers.GetSubmissionByID)

		submissions.PUT("/:id",
			middleware.RequireRoles("student"),
			controllers.UpdateSubmission)

		submissions.PUT("/:id/grade",
			middleware.RequireRoles("teacher", "admin"),
			controllers.GradeSubmission)

		submissions.DELETE("/:id",
			middleware.RequireRoles("student", "teacher", "admin"),
			controllers.DeleteSubmission)
	}

	// Quiz APIs
	quizzes := api.Group("/quizzes")
	quizzes.Use(middleware.AuthRequired())
	{
		// Student routes - correct answers are hidden
		quizzes.GET("/course/:course_id/questions",
			middleware.RequireRoles("student"),
			controllers.GetStudentQuizQuestions)

		quizzes.GET("/questions/:id",
			middleware.RequireRoles("student"),
			controllers.GetStudentQuizQuestionByID)

		// Teacher routes - correct answers are included
		quizzes.GET("/course/:course_id/teacher",
			middleware.RequireRoles("teacher", "admin"),
			controllers.GetTeacherQuizQuestions)

		quizzes.GET("/questions/:id/teacher",
			middleware.RequireRoles("teacher", "admin"),
			controllers.GetTeacherQuizQuestionByID)

		quizzes.POST("/questions",
			middleware.RequireRoles("teacher", "admin"),
			controllers.CreateQuizQuestion)

		quizzes.PUT("/questions/:id",
			middleware.RequireRoles("teacher", "admin"),
			controllers.UpdateQuizQuestion)

		quizzes.DELETE("/questions/:id",
			middleware.RequireRoles("teacher", "admin"),
			controllers.DeleteQuizQuestion)
	}

	// Progress and Results APIs
	progress := api.Group("/progress")
	progress.Use(middleware.AuthRequired())
	{
		// Get progress for a course
		progress.GET("/course/:course_id",
			middleware.RequireRoles("student", "admin"),
			controllers.GetCourseProgress)

		// Get all progress for a student
		progress.GET("/student",
			middleware.RequireRoles("student", "admin"),
			controllers.GetStudentProgress)

		// Create initial course progress
		progress.POST("/",
			middleware.RequireRoles("student", "admin"),
			controllers.CreateCourseProgress)

		// Update course progress
		progress.PUT("/course/:course_id",
			middleware.RequireRoles("student", "admin"),
			controllers.UpdateCourseProgress)

		// Save quiz result
		progress.POST("/result",
			middleware.RequireRoles("student", "admin"),
			controllers.SaveQuizResult)

		// Get quiz result for a course
		progress.GET("/result/:course_id",
			middleware.RequireRoles("student", "admin"),
			controllers.GetStudentResult)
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
			adminUsers.PATCH("/:id/role", controllers.SetUserRole)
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
