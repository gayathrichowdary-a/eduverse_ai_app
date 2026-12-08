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

func CreateInstitution(c *gin.Context) {
	var input struct {
		Name    string  `json:"name"`
		Code    string  `json:"code"`
		Email   string  `json:"email"`
		Phone   string  `json:"phone"`
		Address string  `json:"address"`
		AdminID *string `json:"admin_id"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request"})
		return
	}

	input.Name = strings.TrimSpace(input.Name)
	input.Code = strings.TrimSpace(input.Code)

	if input.Name == "" || input.Code == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Name and code are required"})
		return
	}

	if input.AdminID != nil {
		if _, err := uuid.Parse(*input.AdminID); err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid admin_id"})
			return
		}
	}

	institution := models.Institution{
		ID: uuid.NewString(), Name: input.Name, Code: input.Code,
		Email: input.Email, Phone: input.Phone, Address: input.Address,
		AdminID: input.AdminID, IsActive: true,
	}

	if err := config.DB.Create(&institution).Error; err != nil {
		c.JSON(http.StatusConflict, gin.H{"error": "Could not create institution; check duplicate code and admin ID"})
		return
	}

	c.JSON(http.StatusCreated, institution)
}

func ListInstitutions(c *gin.Context) {
	var institutions []models.Institution

	if err := config.DB.Order("created_at DESC").Find(&institutions).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not retrieve institutions"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"institutions": institutions})
}

func GetInstitution(c *gin.Context) {
	id := c.Param("id")

	if _, err := uuid.Parse(id); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid institution ID"})
		return
	}

	var institution models.Institution
	if err := config.DB.First(&institution, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Institution not found"})
		return
	}

	c.JSON(http.StatusOK, institution)
}

func UpdateInstitution(c *gin.Context) {
	id := c.Param("id")

	if _, err := uuid.Parse(id); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid institution ID"})
		return
	}

	var input struct {
		Name    *string `json:"name"`
		Email   *string `json:"email"`
		Phone   *string `json:"phone"`
		Address *string `json:"address"`
		AdminID *string `json:"admin_id"`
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
	if input.Email != nil {
		updates["email"] = *input.Email
	}
	if input.Phone != nil {
		updates["phone"] = *input.Phone
	}
	if input.Address != nil {
		updates["address"] = *input.Address
	}
	if input.AdminID != nil {
		if *input.AdminID != "" {
			if _, err := uuid.Parse(*input.AdminID); err != nil {
				c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid admin_id"})
				return
			}
			updates["admin_id"] = *input.AdminID
		} else {
			updates["admin_id"] = nil
		}
	}

	if len(updates) == 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "No fields provided"})
		return
	}

	updates["updated_at"] = time.Now()

	result := config.DB.Model(&models.Institution{}).Where("id = ?", id).Updates(updates)
	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not update institution"})
		return
	}
	if result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Institution not found"})
		return
	}

	GetInstitution(c)
}

func SetInstitutionStatus(c *gin.Context) {
	id := c.Param("id")

	if _, err := uuid.Parse(id); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid institution ID"})
		return
	}

	var input struct {
		IsActive *bool `json:"is_active"`
	}

	if err := c.ShouldBindJSON(&input); err != nil || input.IsActive == nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Provide is_active"})
		return
	}

	result := config.DB.Model(&models.Institution{}).
		Where("id = ?", id).
		Updates(map[string]interface{}{
			"is_active":  *input.IsActive,
			"updated_at": time.Now(),
		})

	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not update status"})
		return
	}
	if result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Institution not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"message": "Institution status updated", "is_active": *input.IsActive})
}
