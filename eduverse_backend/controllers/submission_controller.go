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

func submissionDB(c *gin.Context) bool {
	if config.DB == nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database connection is unavailable"})
		return false
	}
	return true
}

// POST /api/v1/submissions
func CreateSubmission(c *gin.Context) {
	if !submissionDB(c) {
		return
	}

	userID, role := currentUser(c)
	if role != "student" {
		c.JSON(http.StatusForbidden, gin.H{"error": "Only students can submit assignments"})
		return
	}

	var req struct {
		AssignmentID string  `json:"assignment_id" binding:"required"`
		Content      *string `json:"content"`
		FileURL      *string `json:"file_url"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	if uuid.Validate(req.AssignmentID) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid assignment_id"})
		return
	}

	if (req.Content == nil || strings.TrimSpace(*req.Content) == "") &&
		(req.FileURL == nil || strings.TrimSpace(*req.FileURL) == "") {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Provide content or file_url"})
		return
	}

	var assignment models.Assignment
	if err := config.DB.WithContext(c.Request.Context()).
		First(&assignment, "id = ?", req.AssignmentID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Assignment not found"})
		return
	}

	submission := models.Submission{
		ID:           uuid.New().String(),
		AssignmentID: req.AssignmentID,
		StudentID:    userID,
		Content:      req.Content,
		FileURL:      req.FileURL,
		SubmittedAt:  time.Now(),
	}

	if err := config.DB.WithContext(c.Request.Context()).Create(&submission).Error; err != nil {
		c.JSON(http.StatusConflict, gin.H{"error": "Unable to create submission. A submission may already exist for this assignment"})
		return
	}

	c.JSON(http.StatusCreated, gin.H{"status": "success", "data": submission})
}

// GET /api/v1/submissions/assignment/:assignment_id
func GetSubmissionsByAssignment(c *gin.Context) {
	if !submissionDB(c) {
		return
	}

	userID, role := currentUser(c)
	assignmentID := c.Param("assignment_id")

	if uuid.Validate(assignmentID) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid assignment ID"})
		return
	}

	var assignment models.Assignment
	if err := config.DB.WithContext(c.Request.Context()).
		First(&assignment, "id = ?", assignmentID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Assignment not found"})
		return
	}

	if role != "admin" && assignment.InstructorID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You cannot view submissions for this assignment"})
		return
	}

	var submissions []models.Submission
	if err := config.DB.WithContext(c.Request.Context()).
		Where("assignment_id = ?", assignmentID).
		Order("submitted_at DESC").
		Find(&submissions).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to retrieve submissions"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": submissions})
}

// GET /api/v1/submissions/student/:student_id
func GetSubmissionsByStudent(c *gin.Context) {
	if !submissionDB(c) {
		return
	}

	userID, role := currentUser(c)
	studentID := c.Param("student_id")

	if uuid.Validate(studentID) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid student ID"})
		return
	}

	if role != "admin" && studentID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You can view only your own submissions"})
		return
	}

	var submissions []models.Submission
	if err := config.DB.WithContext(c.Request.Context()).
		Where("student_id = ?", studentID).
		Order("submitted_at DESC").
		Find(&submissions).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to retrieve submissions"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": submissions})
}

// GET /api/v1/submissions/:id
func GetSubmissionByID(c *gin.Context) {
	if !submissionDB(c) {
		return
	}

	userID, role := currentUser(c)
	id := c.Param("id")

	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid submission ID"})
		return
	}

	var submission models.Submission
	if err := config.DB.WithContext(c.Request.Context()).
		First(&submission, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Submission not found"})
		return
	}

	allowed := role == "admin" ||
		(role == "student" && submission.StudentID == userID)

	if role == "teacher" {
		var assignment models.Assignment
		if err := config.DB.WithContext(c.Request.Context()).
			First(&assignment, "id = ?", submission.AssignmentID).Error; err == nil {
			allowed = assignment.InstructorID == userID
		}
	}

	if !allowed {
		c.JSON(http.StatusForbidden, gin.H{"error": "You cannot view this submission"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": submission})
}

// PUT /api/v1/submissions/:id
func UpdateSubmission(c *gin.Context) {
	if !submissionDB(c) {
		return
	}

	userID, role := currentUser(c)
	id := c.Param("id")

	if role != "student" || uuid.Validate(id) != nil {
		c.JSON(http.StatusForbidden, gin.H{"error": "Invalid request or role"})
		return
	}

	var submission models.Submission
	if err := config.DB.WithContext(c.Request.Context()).
		First(&submission, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Submission not found"})
		return
	}

	if submission.StudentID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You can update only your own submission"})
		return
	}

	if submission.Score != nil {
		c.JSON(http.StatusForbidden, gin.H{"error": "A graded submission cannot be updated"})
		return
	}

	var req struct {
		Content *string `json:"content"`
		FileURL *string `json:"file_url"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	updates := map[string]interface{}{}

	if req.Content != nil {
		updates["content"] = *req.Content
	}
	if req.FileURL != nil {
		updates["file_url"] = *req.FileURL
	}

	if len(updates) == 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Provide content or file_url"})
		return
	}

	if err := config.DB.WithContext(c.Request.Context()).
		Model(&submission).Updates(updates).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to update submission"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "message": "Submission updated"})
}

// PUT /api/v1/submissions/:id/grade
func GradeSubmission(c *gin.Context) {
	if !submissionDB(c) {
		return
	}

	userID, role := currentUser(c)
	if role != "teacher" && role != "admin" {
		c.JSON(http.StatusForbidden, gin.H{"error": "Only teachers and admins can grade submissions"})
		return
	}

	id := c.Param("id")
	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid submission ID"})
		return
	}

	var req struct {
		Score    int     `json:"score"`
		Feedback *string `json:"feedback"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	var submission models.Submission
	if err := config.DB.WithContext(c.Request.Context()).
		First(&submission, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Submission not found"})
		return
	}

	var assignment models.Assignment
	if err := config.DB.WithContext(c.Request.Context()).
		First(&assignment, "id = ?", submission.AssignmentID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Assignment not found"})
		return
	}

	if role != "admin" && assignment.InstructorID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You cannot grade this assignment"})
		return
	}

	if req.Score < 0 || req.Score > assignment.MaxScore {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Score must be between 0 and the assignment maximum score"})
		return
	}

	now := time.Now()
	updates := map[string]interface{}{
		"score":     req.Score,
		"feedback":  req.Feedback,
		"graded_at": now,
	}

	if err := config.DB.WithContext(c.Request.Context()).
		Model(&submission).Updates(updates).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to grade submission"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "message": "Submission graded"})
}

// DELETE /api/v1/submissions/:id
func DeleteSubmission(c *gin.Context) {
	if !submissionDB(c) {
		return
	}

	userID, role := currentUser(c)
	id := c.Param("id")

	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid submission ID"})
		return
	}

	var submission models.Submission
	if err := config.DB.WithContext(c.Request.Context()).
		First(&submission, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Submission not found"})
		return
	}

	allowed := role == "admin" ||
		(role == "student" && submission.StudentID == userID)

	if role == "teacher" {
		var assignment models.Assignment
		if err := config.DB.WithContext(c.Request.Context()).
			First(&assignment, "id = ?", submission.AssignmentID).Error; err == nil {
			allowed = assignment.InstructorID == userID
		}
	}

	if !allowed {
		c.JSON(http.StatusForbidden, gin.H{"error": "You cannot delete this submission"})
		return
	}

	if err := config.DB.WithContext(c.Request.Context()).
		Delete(&submission).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to delete submission"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "message": "Submission deleted"})
}
