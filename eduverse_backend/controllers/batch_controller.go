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

func CreateBatch(c *gin.Context) {
	var input struct {
		InstitutionID string `json:"institution_id"`
		Name          string `json:"name"`
		AcademicYear  string `json:"academic_year"`
		StartDate     string `json:"start_date"`
		EndDate       string `json:"end_date"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request"})
		return
	}

	if _, err := uuid.Parse(input.InstitutionID); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid institution_id"})
		return
	}

	input.Name = strings.TrimSpace(input.Name)
	if input.Name == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Batch name is required"})
		return
	}

	var institution models.Institution
	if err := config.DB.First(&institution, "id = ?", input.InstitutionID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Institution not found"})
		return
	}
	if !institution.IsActive {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Institution is inactive"})
		return
	}

	var startDate, endDate *time.Time
	if input.StartDate != "" {
		parsed, err := time.Parse("2006-01-02", input.StartDate)
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "start_date must be YYYY-MM-DD"})
			return
		}
		startDate = &parsed
	}
	if input.EndDate != "" {
		parsed, err := time.Parse("2006-01-02", input.EndDate)
		if err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "end_date must be YYYY-MM-DD"})
			return
		}
		endDate = &parsed
	}
	if startDate != nil && endDate != nil && endDate.Before(*startDate) {
		c.JSON(http.StatusBadRequest, gin.H{"error": "end_date cannot be before start_date"})
		return
	}

	batch := models.Batch{
		ID: uuid.NewString(), InstitutionID: input.InstitutionID,
		Name: input.Name, AcademicYear: input.AcademicYear,
		StartDate: startDate, EndDate: endDate, IsActive: true,
	}

	if err := config.DB.Create(&batch).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not create batch"})
		return
	}

	c.JSON(http.StatusCreated, batch)
}

func ListBatches(c *gin.Context) {
	var batches []models.Batch
	query := config.DB.Order("created_at DESC")

	if institutionID := c.Query("institution_id"); institutionID != "" {
		if _, err := uuid.Parse(institutionID); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid institution_id"})
			return
		}
		query = query.Where("institution_id = ?", institutionID)
	}

	if err := query.Find(&batches).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not retrieve batches"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"batches": batches})
}

func GetBatch(c *gin.Context) {
	id := c.Param("id")
	if _, err := uuid.Parse(id); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid batch ID"})
		return
	}

	var batch models.Batch
	if err := config.DB.First(&batch, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Batch not found"})
		return
	}

	var members []models.BatchMember
	if err := config.DB.Where("batch_id = ?", id).Find(&members).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not retrieve batch members"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"batch": batch, "members": members})
}

func UpdateBatch(c *gin.Context) {
	id := c.Param("id")
	if _, err := uuid.Parse(id); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid batch ID"})
		return
	}

	var input struct {
		Name         *string `json:"name"`
		AcademicYear *string `json:"academic_year"`
		IsActive     *bool   `json:"is_active"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request"})
		return
	}

	updates := map[string]interface{}{}
	if input.Name != nil {
		name := strings.TrimSpace(*input.Name)
		if name == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "Name cannot be empty"})
			return
		}
		updates["name"] = name
	}
	if input.AcademicYear != nil {
		updates["academic_year"] = *input.AcademicYear
	}
	if input.IsActive != nil {
		updates["is_active"] = *input.IsActive
	}

	if len(updates) == 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "No fields provided"})
		return
	}
	updates["updated_at"] = time.Now()

	result := config.DB.Model(&models.Batch{}).Where("id = ?", id).Updates(updates)
	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not update batch"})
		return
	}
	if result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Batch not found"})
		return
	}

	GetBatch(c)
}

func AddBatchMember(c *gin.Context) {
	batchID := c.Param("id")

	if _, err := uuid.Parse(batchID); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid batch ID"})
		return
	}

	var input struct {
		UserID     string `json:"user_id"`
		MemberRole string `json:"member_role"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request"})
		return
	}
	if _, err := uuid.Parse(input.UserID); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid user_id"})
		return
	}
	if input.MemberRole != "student" && input.MemberRole != "teacher" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Role must be student or teacher"})
		return
	}

	var batch models.Batch
	if err := config.DB.First(&batch, "id = ?", batchID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Batch not found"})
		return
	}
	if !batch.IsActive {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Batch is inactive"})
		return
	}

	var user models.Profile
	if err := config.DB.First(&user, "id = ?", input.UserID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "User not found"})
		return
	}
	if !user.IsActive || user.Role != input.MemberRole {
		c.JSON(http.StatusBadRequest, gin.H{"error": "User is inactive or role does not match"})
		return
	}

	member := models.BatchMember{
		ID: uuid.NewString(), BatchID: batchID,
		UserID: input.UserID, MemberRole: input.MemberRole,
	}

	if err := config.DB.Create(&member).Error; err != nil {
		c.JSON(http.StatusConflict, gin.H{"error": "Could not add member; check whether already assigned"})
		return
	}

	c.JSON(http.StatusCreated, member)
}

func RemoveBatchMember(c *gin.Context) {
	batchID := c.Param("id")
	userID := c.Param("user_id")

	if _, err := uuid.Parse(batchID); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid batch ID"})
		return
	}
	if _, err := uuid.Parse(userID); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid user ID"})
		return
	}

	result := config.DB.Where("batch_id = ? AND user_id = ?", batchID, userID).
		Delete(&models.BatchMember{})

	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not remove member"})
		return
	}
	if result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Batch member not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Member removed from batch"})
}
