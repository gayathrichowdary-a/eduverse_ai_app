package controllers

import (
	"net/http"
	"strings"
	"time"

	"eduverse_backend/config"
	"eduverse_backend/models"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

func assignmentDB(c *gin.Context) bool {
	if config.DB == nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database connection is unavailable"})
		return false
	}
	return true
}

func currentUser(c *gin.Context) (string, string) {
	id, _ := c.Get("user_id")
	role, _ := c.Get("user_role")
	return id.(string), role.(string)
}

// GET /api/v1/assignments?course_id=UUID
func GetAssignments(c *gin.Context) {
	if !assignmentDB(c) {
		return
	}

	courseID := c.Query("course_id")
	if uuid.Validate(courseID) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Valid course_id is required"})
		return
	}

	var assignments []models.Assignment
	err := config.DB.WithContext(c.Request.Context()).
		Where("course_id = ?", courseID).
		Order("created_at DESC").
		Find(&assignments).Error

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to retrieve assignments"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": assignments})
}

// GET /api/v1/assignments/:id
func GetAssignmentByID(c *gin.Context) {
	if !assignmentDB(c) {
		return
	}

	id := c.Param("id")
	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid assignment ID"})
		return
	}

	var assignment models.Assignment
	err := config.DB.WithContext(c.Request.Context()).First(&assignment, "id = ?", id).Error
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Assignment not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": assignment})
}

// POST /api/v1/assignments
func CreateAssignment(c *gin.Context) {
	if !assignmentDB(c) {
		return
	}

	userID, role := currentUser(c)

	var req struct {
		CourseID    string     `json:"course_id" binding:"required"`
		Title       string     `json:"title" binding:"required"`
		Description *string    `json:"description"`
		DueAt       *time.Time `json:"due_at"`
		MaxScore    int        `json:"max_score"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	req.Title = strings.TrimSpace(req.Title)
	if uuid.Validate(req.CourseID) != nil || req.Title == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Valid course_id and non-empty title are required"})
		return
	}

	if req.MaxScore == 0 {
		req.MaxScore = 100
	}
	if req.MaxScore < 1 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "max_score must be positive"})
		return
	}

	var course models.Course
	if err := config.DB.WithContext(c.Request.Context()).First(&course, "id = ?", req.CourseID).Error; err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Course not found"})
		return
	}

	if role != "admin" && course.InstructorID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You can create assignments only for your own courses"})
		return
	}

	assignment := models.Assignment{
		ID:           uuid.New().String(),
		CourseID:     req.CourseID,
		InstructorID: course.InstructorID,
		Title:        req.Title,
		Description:  req.Description,
		DueAt:        req.DueAt,
		MaxScore:     req.MaxScore,
		CreatedAt:    time.Now(),
		UpdatedAt:    time.Now(),
	}

	if err := config.DB.WithContext(c.Request.Context()).Create(&assignment).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to create assignment"})
		return
	}

	c.JSON(http.StatusCreated, gin.H{"status": "success", "data": assignment})
}

// PUT /api/v1/assignments/:id
func UpdateAssignment(c *gin.Context) {
	if !assignmentDB(c) {
		return
	}

	userID, role := currentUser(c)
	id := c.Param("id")
	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid assignment ID"})
		return
	}

	var assignment models.Assignment
	if err := config.DB.WithContext(c.Request.Context()).First(&assignment, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Assignment not found"})
		return
	}

	if role != "admin" && assignment.InstructorID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You cannot update this assignment"})
		return
	}

	var req struct {
		Title       *string    `json:"title"`
		Description *string    `json:"description"`
		DueAt       *time.Time `json:"due_at"`
		MaxScore    *int       `json:"max_score"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	updates := map[string]interface{}{}
	if req.Title != nil {
		title := strings.TrimSpace(*req.Title)
		if title == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "Title cannot be empty"})
			return
		}
		updates["title"] = title
	}
	if req.Description != nil {
		updates["description"] = *req.Description
	}
	if req.DueAt != nil {
		updates["due_at"] = *req.DueAt
	}
	if req.MaxScore != nil {
		if *req.MaxScore < 1 {
			c.JSON(http.StatusBadRequest, gin.H{"error": "max_score must be positive"})
			return
		}
		updates["max_score"] = *req.MaxScore
	}

	if len(updates) == 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "At least one field must be provided"})
		return
	}

	updates["updated_at"] = time.Now()

	if err := config.DB.WithContext(c.Request.Context()).Model(&assignment).Updates(updates).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to update assignment"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "message": "Assignment updated"})
}

// DELETE /api/v1/assignments/:id
func DeleteAssignment(c *gin.Context) {
	if !assignmentDB(c) {
		return
	}

	userID, role := currentUser(c)
	id := c.Param("id")
	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid assignment ID"})
		return
	}

	var assignment models.Assignment
	if err := config.DB.WithContext(c.Request.Context()).First(&assignment, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Assignment not found"})
		return
	}

	if role != "admin" && assignment.InstructorID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You cannot delete this assignment"})
		return
	}

	if err := config.DB.WithContext(c.Request.Context()).Delete(&assignment).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to delete assignment"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "message": "Assignment deleted"})
}

// GET /api/v1/assignments/instructor/:instructor_id
func GetInstructorAssignments(c *gin.Context) {
	if !assignmentDB(c) {
		return
	}

	userID, role := currentUser(c)
	instructorID := c.Param("instructor_id")

	if uuid.Validate(instructorID) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid instructor ID"})
		return
	}

	if role != "admin" && instructorID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You can view only your own assignments"})
		return
	}

	var assignments []models.Assignment
	err := config.DB.WithContext(c.Request.Context()).
		Where("instructor_id = ?", instructorID).
		Order("created_at DESC").
		Find(&assignments).Error

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to retrieve instructor assignments"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": assignments})
}
