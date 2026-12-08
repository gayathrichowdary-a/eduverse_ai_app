package controllers

import (
	"net/http"
	"time"

	"eduverse_backend/config"
	"eduverse_backend/models"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

// GET /api/v1/courses
func ListCourses(c *gin.Context) {
	if config.DB == nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"error": "Database connection is unavailable",
		})
		return
	}

	userID, exists := c.Get("user_id")
	if !exists {
		c.JSON(http.StatusUnauthorized, gin.H{
			"error": "Authentication required",
		})
		return
	}

	roleValue, exists := c.Get("user_role")
	if !exists {
		c.JSON(http.StatusUnauthorized, gin.H{
			"error": "User role not found",
		})
		return
	}

	role, ok := roleValue.(string)
	if !ok {
		c.JSON(http.StatusForbidden, gin.H{
			"error": "Invalid user role",
		})
		return
	}

	var courses []models.Course
	query := config.DB.WithContext(c.Request.Context())

	switch role {
	case "teacher":
		query = query.Where("instructor_id = ?", userID)
	case "admin":
		// Admin can view all courses.
	default:
		c.JSON(http.StatusForbidden, gin.H{
			"error": "You are not allowed to view this course list",
		})
		return
	}

	result := query.Find(&courses)
	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"error": "Unable to retrieve courses",
		})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"status": "success",
		"data":   courses,
	})
}

// POST /api/v1/courses
func CreateCourse(c *gin.Context) {
	if config.DB == nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database connection is unavailable"})
		return
	}

	userID, exists := c.Get("user_id")
	if !exists {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Authentication required"})
		return
	}

	instructorID, ok := userID.(string)
	if !ok || uuid.Validate(instructorID) != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "Invalid authenticated user"})
		return
	}

	var req struct {
		Title       string `json:"title" binding:"required"`
		Description string `json:"description"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	course := models.Course{
		ID:           uuid.New().String(),
		Title:        req.Title,
		Description:  req.Description,
		InstructorID: instructorID,
		CreatedAt:    time.Now(),
	}

	result := config.DB.WithContext(c.Request.Context()).Create(&course)
	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to create course"})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"status": "success",
		"course": course,
	})
}
