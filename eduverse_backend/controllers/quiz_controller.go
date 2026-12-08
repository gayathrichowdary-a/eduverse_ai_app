package controllers

import (
	"net/http"
	"strings"

	"eduverse_backend/config"
	"eduverse_backend/models"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

func quizDB(c *gin.Context) bool {
	if config.DB == nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Database connection is unavailable"})
		return false
	}
	return true
}

// Student response: never includes correct_option.
type studentQuizQuestion struct {
	ID            string `json:"id"`
	CourseID      string `json:"course_id"`
	Question      string `json:"question"`
	OptionA       string `json:"option_a"`
	OptionB       string `json:"option_b"`
	OptionC       string `json:"option_c"`
	OptionD       string `json:"option_d"`
	Marks         int    `json:"marks"`
	QuestionOrder int    `json:"question_order"`
	CreatedAt     string `json:"created_at"`
}

func toStudentQuestion(q models.QuizQuestion) studentQuizQuestion {
	return studentQuizQuestion{
		ID:            q.ID,
		CourseID:      q.CourseID,
		Question:      q.Question,
		OptionA:       q.OptionA,
		OptionB:       q.OptionB,
		OptionC:       q.OptionC,
		OptionD:       q.OptionD,
		Marks:         q.Marks,
		QuestionOrder: q.QuestionOrder,
		CreatedAt:     q.CreatedAt.Format("2006-01-02T15:04:05Z07:00"),
	}
}

// GET /api/v1/quizzes/course/:course_id/questions
func GetStudentQuizQuestions(c *gin.Context) {
	if !quizDB(c) {
		return
	}

	courseID := c.Param("course_id")
	if uuid.Validate(courseID) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid course ID"})
		return
	}

	var questions []models.QuizQuestion
	if err := config.DB.WithContext(c.Request.Context()).
		Where("course_id = ?", courseID).
		Order("question_order ASC").
		Find(&questions).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to retrieve questions"})
		return
	}

	result := make([]studentQuizQuestion, 0, len(questions))
	for _, q := range questions {
		result = append(result, toStudentQuestion(q))
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": result})
}

// GET /api/v1/quizzes/course/:course_id/teacher
func GetTeacherQuizQuestions(c *gin.Context) {
	if !quizDB(c) {
		return
	}

	userID, role := currentUser(c)
	courseID := c.Param("course_id")

	if uuid.Validate(courseID) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid course ID"})
		return
	}

	if role != "admin" {
		var course models.Course
		if err := config.DB.WithContext(c.Request.Context()).
			First(&course, "id = ?", courseID).Error; err != nil {
			c.JSON(http.StatusNotFound, gin.H{"error": "Course not found"})
			return
		}
		if course.InstructorID != userID {
			c.JSON(http.StatusForbidden, gin.H{"error": "You cannot view answers for this course"})
			return
		}
	}

	var questions []models.QuizQuestion
	if err := config.DB.WithContext(c.Request.Context()).
		Where("course_id = ?", courseID).
		Order("question_order ASC").
		Find(&questions).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to retrieve questions"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": questions})
}

// GET /api/v1/quizzes/questions/:id
func GetStudentQuizQuestionByID(c *gin.Context) {
	if !quizDB(c) {
		return
	}

	id := c.Param("id")
	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid question ID"})
		return
	}

	var question models.QuizQuestion
	if err := config.DB.WithContext(c.Request.Context()).
		First(&question, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Question not found"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": toStudentQuestion(question)})
}

// GET /api/v1/quizzes/questions/:id/teacher
func GetTeacherQuizQuestionByID(c *gin.Context) {
	if !quizDB(c) {
		return
	}

	userID, role := currentUser(c)
	id := c.Param("id")

	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid question ID"})
		return
	}

	var question models.QuizQuestion
	if err := config.DB.WithContext(c.Request.Context()).
		First(&question, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Question not found"})
		return
	}

	if role != "admin" {
		var course models.Course
		if err := config.DB.WithContext(c.Request.Context()).
			First(&course, "id = ?", question.CourseID).Error; err != nil {
			c.JSON(http.StatusNotFound, gin.H{"error": "Course not found"})
			return
		}
		if course.InstructorID != userID {
			c.JSON(http.StatusForbidden, gin.H{"error": "You cannot view the correct answer"})
			return
		}
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "data": question})
}

// POST /api/v1/quizzes/questions
func CreateQuizQuestion(c *gin.Context) {
	if !quizDB(c) {
		return
	}

	userID, role := currentUser(c)

	var req struct {
		CourseID      string `json:"course_id" binding:"required"`
		Question      string `json:"question" binding:"required"`
		OptionA       string `json:"option_a" binding:"required"`
		OptionB       string `json:"option_b" binding:"required"`
		OptionC       string `json:"option_c" binding:"required"`
		OptionD       string `json:"option_d" binding:"required"`
		CorrectOption string `json:"correct_option" binding:"required"`
		Marks         int    `json:"marks"`
		QuestionOrder int    `json:"question_order" binding:"required"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	req.Question = strings.TrimSpace(req.Question)
	req.CorrectOption = strings.ToUpper(strings.TrimSpace(req.CorrectOption))

	if uuid.Validate(req.CourseID) != nil ||
		req.Question == "" ||
		strings.TrimSpace(req.OptionA) == "" ||
		strings.TrimSpace(req.OptionB) == "" ||
		strings.TrimSpace(req.OptionC) == "" ||
		strings.TrimSpace(req.OptionD) == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Valid course_id, question and all four options are required"})
		return
	}

	if req.CorrectOption != "A" && req.CorrectOption != "B" &&
		req.CorrectOption != "C" && req.CorrectOption != "D" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "correct_option must be A, B, C or D"})
		return
	}

	if req.Marks == 0 {
		req.Marks = 1
	}
	if req.Marks < 1 || req.QuestionOrder < 1 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "marks and question_order must be positive"})
		return
	}

	var course models.Course
	if err := config.DB.WithContext(c.Request.Context()).
		First(&course, "id = ?", req.CourseID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Course not found"})
		return
	}

	if role != "admin" && course.InstructorID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You can add questions only to your own courses"})
		return
	}

	question := models.QuizQuestion{
		ID:            uuid.New().String(),
		CourseID:      req.CourseID,
		Question:      req.Question,
		OptionA:       strings.TrimSpace(req.OptionA),
		OptionB:       strings.TrimSpace(req.OptionB),
		OptionC:       strings.TrimSpace(req.OptionC),
		OptionD:       strings.TrimSpace(req.OptionD),
		CorrectOption: req.CorrectOption,
		Marks:         req.Marks,
		QuestionOrder: req.QuestionOrder,
	}

	if err := config.DB.WithContext(c.Request.Context()).Create(&question).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to create question"})
		return
	}

	c.JSON(http.StatusCreated, gin.H{"status": "success", "data": question})
}

// PUT /api/v1/quizzes/questions/:id
func UpdateQuizQuestion(c *gin.Context) {
	if !quizDB(c) {
		return
	}

	userID, role := currentUser(c)
	id := c.Param("id")

	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid question ID"})
		return
	}

	var question models.QuizQuestion
	if err := config.DB.WithContext(c.Request.Context()).
		First(&question, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Question not found"})
		return
	}

	var course models.Course
	if err := config.DB.WithContext(c.Request.Context()).
		First(&course, "id = ?", question.CourseID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Course not found"})
		return
	}

	if role != "admin" && course.InstructorID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You cannot update this question"})
		return
	}

	var req struct {
		Question      *string `json:"question"`
		OptionA       *string `json:"option_a"`
		OptionB       *string `json:"option_b"`
		OptionC       *string `json:"option_c"`
		OptionD       *string `json:"option_d"`
		CorrectOption *string `json:"correct_option"`
		Marks         *int    `json:"marks"`
		QuestionOrder *int    `json:"question_order"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	updates := map[string]interface{}{}

	if req.Question != nil {
		value := strings.TrimSpace(*req.Question)
		if value == "" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "Question cannot be empty"})
			return
		}
		updates["question"] = value
	}

	optionFields := []struct {
		value *string
		key   string
	}{
		{req.OptionA, "option_a"},
		{req.OptionB, "option_b"},
		{req.OptionC, "option_c"},
		{req.OptionD, "option_d"},
	}

	for _, field := range optionFields {
		if field.value != nil {
			value := strings.TrimSpace(*field.value)
			if value == "" {
				c.JSON(http.StatusBadRequest, gin.H{"error": field.key + " cannot be empty"})
				return
			}
			updates[field.key] = value
		}
	}

	if req.CorrectOption != nil {
		value := strings.ToUpper(strings.TrimSpace(*req.CorrectOption))
		if value != "A" && value != "B" && value != "C" && value != "D" {
			c.JSON(http.StatusBadRequest, gin.H{"error": "correct_option must be A, B, C or D"})
			return
		}
		updates["correct_option"] = value
	}

	if req.Marks != nil {
		if *req.Marks < 1 {
			c.JSON(http.StatusBadRequest, gin.H{"error": "marks must be positive"})
			return
		}
		updates["marks"] = *req.Marks
	}

	if req.QuestionOrder != nil {
		if *req.QuestionOrder < 1 {
			c.JSON(http.StatusBadRequest, gin.H{"error": "question_order must be positive"})
			return
		}
		updates["question_order"] = *req.QuestionOrder
	}

	if len(updates) == 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "At least one field must be provided"})
		return
	}

	if err := config.DB.WithContext(c.Request.Context()).
		Model(&question).Updates(updates).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to update question"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "message": "Question updated"})
}

// DELETE /api/v1/quizzes/questions/:id
func DeleteQuizQuestion(c *gin.Context) {
	if !quizDB(c) {
		return
	}

	userID, role := currentUser(c)
	id := c.Param("id")

	if uuid.Validate(id) != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid question ID"})
		return
	}

	var question models.QuizQuestion
	if err := config.DB.WithContext(c.Request.Context()).
		First(&question, "id = ?", id).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Question not found"})
		return
	}

	var course models.Course
	if err := config.DB.WithContext(c.Request.Context()).
		First(&course, "id = ?", question.CourseID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Course not found"})
		return
	}

	if role != "admin" && course.InstructorID != userID {
		c.JSON(http.StatusForbidden, gin.H{"error": "You cannot delete this question"})
		return
	}

	if err := config.DB.WithContext(c.Request.Context()).
		Delete(&question).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Unable to delete question"})
		return
	}

	c.JSON(http.StatusOK, gin.H{"status": "success", "message": "Question deleted"})
}
