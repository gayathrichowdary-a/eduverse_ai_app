package controllers

import (
	"net/http"
	"strconv"
	"strings"
	"time"

	"eduverse_backend/config"
	"eduverse_backend/models"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

func GetMyProfile(c *gin.Context) {
	userID := c.GetString("user_id")

	var profile models.Profile
	err := config.DB.Select(
		"id", "full_name", "email", "phone",
		"role", "is_active", "created_at", "updated_at",
	).Where("id = ?", userID).First(&profile).Error

	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Profile not found"})
		return
	}

	c.JSON(http.StatusOK, profile)
}

func UpdateMyProfile(c *gin.Context) {
	userID := c.GetString("user_id")

	var input struct {
		FullName *string `json:"full_name"`
		Phone    *string `json:"phone"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request body"})
		return
	}

	updates := map[string]interface{}{}

	if input.FullName != nil {
		updates["full_name"] = strings.TrimSpace(*input.FullName)
	}
	if input.Phone != nil {
		updates["phone"] = strings.TrimSpace(*input.Phone)
	}

	if len(updates) == 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Provide full_name or phone"})
		return
	}

	updates["updated_at"] = time.Now()

	result := config.DB.Model(&models.Profile{}).
		Where("id = ?", userID).Updates(updates)

	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not update profile"})
		return
	}
	if result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Profile not found"})
		return
	}

	GetMyProfile(c)
}

func ListUsers(c *gin.Context) {
	limit, offset := pagination(c)

	var users []models.Profile
	err := config.DB.Select(
		"id", "full_name", "email", "phone",
		"role", "is_active", "created_at", "updated_at",
	).Order("created_at DESC").Limit(limit).Offset(offset).Find(&users).Error

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not retrieve users"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"users":  users,
		"limit":  limit,
		"offset": offset,
	})
}

func ListUsersByRole(c *gin.Context) {
	role := strings.ToLower(strings.TrimSpace(c.Param("role")))

	allowed := map[string]bool{
		"student": true,
		"teacher": true,
		"parent":  true,
		"school":  true,
		"admin":   true,
	}

	if !allowed[role] {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid role"})
		return
	}

	limit, offset := pagination(c)

	var users []models.Profile
	err := config.DB.Select(
		"id", "full_name", "email", "phone",
		"role", "is_active", "created_at", "updated_at",
	).Where("role = ?", role).
		Order("created_at DESC").Limit(limit).Offset(offset).Find(&users).Error

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not retrieve users"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"role":  role,
		"users": users,
	})
}

func SetUserStatus(c *gin.Context) {
	userID := c.Param("id")

	if _, err := uuid.Parse(userID); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid user ID"})
		return
	}

	if userID == c.GetString("user_id") {
		c.JSON(http.StatusBadRequest, gin.H{"error": "You cannot deactivate your own account"})
		return
	}

	var input struct {
		IsActive *bool `json:"is_active"`
	}

	if err := c.ShouldBindJSON(&input); err != nil || input.IsActive == nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Provide is_active as true or false"})
		return
	}

	result := config.DB.Model(&models.Profile{}).
		Where("id = ?", userID).
		Update("is_active", *input.IsActive)

	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not update user status"})
		return
	}
	if result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "User not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message":   "User status updated",
		"is_active": *input.IsActive,
	})
}

// SetUserRole allows an admin to change another user's role.
func SetUserRole(c *gin.Context) {
	userID := c.Param("id")

	if _, err := uuid.Parse(userID); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid user ID"})
		return
	}

	if userID == c.GetString("user_id") {
		c.JSON(http.StatusBadRequest, gin.H{"error": "You cannot change your own role"})
		return
	}

	var input struct {
		Role string `json:"role"`
	}

	if err := c.ShouldBindJSON(&input); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid request body"})
		return
	}

	role := strings.ToLower(strings.TrimSpace(input.Role))

	allowed := map[string]bool{
		"student": true,
		"teacher": true,
		"parent":  true,
		"school":  true,
		"admin":   true,
	}

	if !allowed[role] {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid role"})
		return
	}

	result := config.DB.Model(&models.Profile{}).
		Where("id = ?", userID).
		Updates(map[string]interface{}{
			"role":       role,
			"updated_at": time.Now(),
		})

	if result.Error != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Could not update user role"})
		return
	}

	if result.RowsAffected == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "User not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "User role updated",
		"role":    role,
	})
}

func pagination(c *gin.Context) (int, int) {
	limit, _ := strconv.Atoi(c.DefaultQuery("limit", "50"))
	page, _ := strconv.Atoi(c.DefaultQuery("page", "1"))

	if limit < 1 {
		limit = 50
	}
	if limit > 100 {
		limit = 100
	}
	if page < 1 {
		page = 1
	}

	return limit, (page - 1) * limit
}
