package controllers

import (
	"net/http"
	"time"

	"eduverse_backend/config"
	"eduverse_backend/models"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"
)

// Check database connection
func progressDB(c *gin.Context) bool {
	if config.DB == nil {
		c.JSON(http.StatusInternalServerError, gin.H{
			"status": "error",
			"error":  "Database connection is unavailable",
		})
		return false
	}
	return true
}

// 1. Get progress for a student in a specific course
func GetCourseProgress(c *gin.Context) {
	if !progressDB(c) {
		return
	}

	courseID := c.Param("course_id")
	userID, role := currentUser(c)

	var progress models.ResultsProgress
	query := config.DB.WithContext(c.Request.Context()).
		Where("course_id = ?", courseID)

	if role == "student" {
		query = query.Where("student_id = ?", userID)
	} else if role == "admin" {
		studentID := c.Query("student_id")
		if studentID == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "student_id is required"})
			return
		}
		query = query.Where("student_id = ?", studentID)
	} else {
		c.JSON(http.StatusForbidden, gin.H{"error": "Access denied"})
		return
	}

	if err := query.First(&progress).Error; err != nil {
		if err == gorm.ErrRecordNotFound {
			c.JSON(http.StatusNotFound, gin.H{"error": "Progress not found"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve progress"})
		return
	}

	c.JSON(http.StatusOK, progress)
}

// 2. Get all progress records for a student
func GetStudentProgress(c *gin.Context) {
	if !progressDB(c) {
		return
	}

	userID, role := currentUser(c)
	studentID := userID

	if role == "admin" {
		studentID = c.Query("student_id")
		if studentID == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "student_id is required"})
			return
		}
	} else if role != "student" {
		c.JSON(http.StatusForbidden, gin.H{"error": "Access denied"})
		return
	}

	var progress []models.ResultsProgress
	if err := config.DB.WithContext(c.Request.Context()).
		Where("student_id = ?", studentID).
		Order("updated_at DESC").
		Find(&progress).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve progress"})
		return
	}

	c.JSON(http.StatusOK, progress)
}

// 3. Create initial progress for a course
func CreateCourseProgress(c *gin.Context) {
	if !progressDB(c) {
		return
	}

	userID, role := currentUser(c)
	if role != "student" && role != "admin" {
		c.JSON(http.StatusForbidden, gin.H{"error": "Only students or admins can create progress"})
		return
	}

	var request struct {
		StudentID    string `json:"student_id"`
		CourseID     string `json:"course_id" binding:"required"`
		TotalLessons int    `json:"total_lessons"`
	}

	if err := c.ShouldBindJSON(&request); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request data"})
		return
	}

	studentID := userID
	if role == "admin" {
		if request.StudentID == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "student_id is required"})
			return
		}
		studentID = request.StudentID
	}

	if request.TotalLessons < 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "total_lessons cannot be negative"})
		return
	}

	progress := models.ResultsProgress{
		StudentID:          studentID,
		CourseID:           request.CourseID,
		ProgressPercentage: 0,
		CompletedLessons:   0,
		TotalLessons:       request.TotalLessons,
	}

	if err := config.DB.WithContext(c.Request.Context()).Create(&progress).Error; err != nil {
		c.JSON(http.StatusConflict, gin.H{"error": "Could not create progress. It may already exist."})
		return
	}

	c.JSON(http.StatusCreated, progress)
}

// 4. Update lesson progress
func UpdateCourseProgress(c *gin.Context) {
	if !progressDB(c) {
		return
	}

	userID, role := currentUser(c)

	var request struct {
		CompletedLessons int `json:"completed_lessons"`
		TotalLessons     int `json:"total_lessons"`
	}

	if err := c.ShouldBindJSON(&request); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request data"})
		return
	}

	if request.CompletedLessons < 0 || request.TotalLessons < 0 ||
		request.CompletedLessons > request.TotalLessons {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid lesson counts"})
		return
	}

	var progress models.ResultsProgress
	query := config.DB.WithContext(c.Request.Context()).
		Where("course_id = ?", c.Param("course_id"))

	if role == "student" {
		query = query.Where("student_id = ?", userID)
	} else if role == "admin" {
		studentID := c.Query("student_id")
		if studentID == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "student_id is required"})
			return
		}
		query = query.Where("student_id = ?", studentID)
	} else {
		c.JSON(http.StatusForbidden, gin.H{"error": "Access denied"})
		return
	}

	if err := query.First(&progress).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Progress not found"})
		return
	}

	now := time.Now()
	progress.CompletedLessons = request.CompletedLessons
	progress.TotalLessons = request.TotalLessons
	progress.ProgressPercentage = 0

	if request.TotalLessons > 0 {
		progress.ProgressPercentage = float64(request.CompletedLessons) /
			float64(request.TotalLessons) * 100
	}

	progress.LastAccessedAt = &now
	progress.CompletedAt = nil

	if request.TotalLessons > 0 &&
		request.CompletedLessons == request.TotalLessons {
		progress.CompletedAt = &now
	}

	progress.UpdatedAt = now

	if err := config.DB.WithContext(c.Request.Context()).Save(&progress).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update progress"})
		return
	}

	c.JSON(http.StatusOK, progress)
}

// 5. Save the latest quiz score for a course
func SaveQuizResult(c *gin.Context) {
	if !progressDB(c) {
		return
	}

	userID, role := currentUser(c)
	if role != "student" && role != "admin" {
		c.JSON(http.StatusForbidden, gin.H{"error": "Access denied"})
		return
	}

	var request struct {
		StudentID string `json:"student_id"`
		CourseID  string `json:"course_id" binding:"required"`
		Score     int    `json:"score"`
	}

	if err := c.ShouldBindJSON(&request); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request data"})
		return
	}

	if request.Score < 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Score cannot be negative"})
		return
	}

	studentID := userID
	if role == "admin" {
		if request.StudentID == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "student_id is required"})
			return
		}
		studentID = request.StudentID
	}

	var progress models.ResultsProgress
	err := config.DB.WithContext(c.Request.Context()).
		Where("student_id = ? AND course_id = ?", studentID, request.CourseID).
		First(&progress).Error

	now := time.Now()

	if err == gorm.ErrRecordNotFound {
		progress = models.ResultsProgress{
			StudentID:      studentID,
			CourseID:       request.CourseID,
			Score:          &request.Score,
			LastAccessedAt: &now,
		}
		if err := config.DB.WithContext(c.Request.Context()).Create(&progress).Error; err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to save quiz result"})
			return
		}
	} else if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve progress"})
		return
	} else {
		progress.Score = &request.Score
		progress.LastAccessedAt = &now
		progress.UpdatedAt = now

		if err := config.DB.WithContext(c.Request.Context()).Save(&progress).Error; err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to update quiz result"})
			return
		}
	}

	c.JSON(http.StatusOK, progress)
}

// 6. Get a student's result for a course
func GetStudentResult(c *gin.Context) {
	if !progressDB(c) {
		return
	}

	userID, role := currentUser(c)
	var progress models.ResultsProgress

	query := config.DB.WithContext(c.Request.Context()).
		Select("id", "student_id", "course_id", "score",
			"progress_percentage", "completed_lessons",
			"total_lessons", "completed_at").
		Where("course_id = ?", c.Param("course_id"))

	if role == "student" {
		query = query.Where("student_id = ?", userID)
	} else if role == "admin" {
		studentID := c.Query("student_id")
		if studentID == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "student_id is required"})
			return
		}
		query = query.Where("student_id = ?", studentID)
	} else {
		c.JSON(http.StatusForbidden, gin.H{"error": "Access denied"})
		return
	}

	if err := query.First(&progress).Error; err != nil {
		if err == gorm.ErrRecordNotFound {
			c.JSON(http.StatusNotFound, gin.H{"error": "Result not found"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to retrieve result"})
		return
	}

	c.JSON(http.StatusOK, progress)
}
