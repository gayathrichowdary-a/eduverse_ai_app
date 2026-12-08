package models

import "time"

type Profile struct {
	ID        string    `gorm:"type:uuid;primaryKey" json:"id"`
	FullName  string    `gorm:"column:full_name" json:"full_name"`
	Role      string    `gorm:"column:role;not null" json:"role"`
	Email     string    `gorm:"column:email" json:"email"`
	Phone     string    `gorm:"column:phone" json:"phone"`
	IsActive  bool      `gorm:"column:is_active;not null;default:true" json:"is_active"`
	CreatedAt time.Time `gorm:"column:created_at" json:"created_at"`
	UpdatedAt time.Time `gorm:"column:updated_at" json:"updated_at"`
}

type Course struct {
	ID           string    `gorm:"type:uuid;primaryKey" json:"id"`
	Title        string    `gorm:"type:varchar(255);not null" json:"title"`
	Description  string    `gorm:"type:text" json:"description"`
	InstructorID string    `gorm:"type:uuid;not null" json:"instructor_id"`
	CreatedAt    time.Time `json:"created_at"`
}

type Assignment struct {
	ID           string     `gorm:"type:uuid;primaryKey" json:"id"`
	CourseID     string     `gorm:"type:uuid;not null" json:"course_id"`
	InstructorID string     `gorm:"type:uuid;not null" json:"instructor_id"`
	Title        string     `gorm:"type:text;not null" json:"title"`
	Description  *string    `gorm:"type:text" json:"description"`
	DueAt        *time.Time `gorm:"column:due_at" json:"due_at"`
	MaxScore     int        `gorm:"not null;default:100" json:"max_score"`
	CreatedAt    time.Time  `json:"created_at"`
	UpdatedAt    time.Time  `json:"updated_at"`
}

type Institution struct {
	ID        string    `gorm:"type:uuid;primaryKey" json:"id"`
	Name      string    `gorm:"not null" json:"name"`
	Code      string    `gorm:"unique;not null" json:"code"`
	Email     string    `json:"email"`
	Phone     string    `json:"phone"`
	Address   string    `json:"address"`
	AdminID   *string   `gorm:"type:uuid" json:"admin_id"`
	IsActive  bool      `gorm:"not null;default:true" json:"is_active"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type Batch struct {
	ID            string     `gorm:"type:uuid;primaryKey" json:"id"`
	InstitutionID string     `gorm:"type:uuid;not null" json:"institution_id"`
	Name          string     `gorm:"not null" json:"name"`
	AcademicYear  string     `json:"academic_year"`
	StartDate     *time.Time `gorm:"type:date" json:"start_date"`
	EndDate       *time.Time `gorm:"type:date" json:"end_date"`
	IsActive      bool       `gorm:"not null;default:true" json:"is_active"`
	CreatedAt     time.Time  `json:"created_at"`
	UpdatedAt     time.Time  `json:"updated_at"`
}

type BatchMember struct {
	ID         string    `gorm:"type:uuid;primaryKey" json:"id"`
	BatchID    string    `gorm:"type:uuid;not null" json:"batch_id"`
	UserID     string    `gorm:"type:uuid;not null" json:"user_id"`
	MemberRole string    `gorm:"not null" json:"member_role"`
	CreatedAt  time.Time `json:"created_at"`
}

type Submission struct {
	ID           string     `gorm:"type:uuid;primaryKey" json:"id"`
	AssignmentID string     `gorm:"type:uuid;not null" json:"assignment_id"`
	StudentID    string     `gorm:"type:uuid;not null" json:"student_id"`
	Content      *string    `gorm:"type:text" json:"content"`
	FileURL      *string    `gorm:"column:file_url;type:text" json:"file_url"`
	Score        *int       `gorm:"type:int" json:"score"`
	Feedback     *string    `gorm:"type:text" json:"feedback"`
	SubmittedAt  time.Time  `gorm:"column:submitted_at" json:"submitted_at"`
	GradedAt     *time.Time `gorm:"column:graded_at" json:"graded_at"`
}

type QuizQuestion struct {
	ID            string    `gorm:"type:uuid;primaryKey" json:"id"`
	CourseID      string    `gorm:"type:uuid;not null" json:"course_id"`
	Question      string    `gorm:"type:text;not null" json:"question"`
	OptionA       string    `gorm:"type:text;not null" json:"option_a"`
	OptionB       string    `gorm:"type:text;not null" json:"option_b"`
	OptionC       string    `gorm:"type:text;not null" json:"option_c"`
	OptionD       string    `gorm:"type:text;not null" json:"option_d"`
	CorrectOption string    `gorm:"type:text;not null" json:"correct_option"`
	Marks         int       `gorm:"not null;default:1" json:"marks"`
	QuestionOrder int       `gorm:"not null" json:"question_order"`
	CreatedAt     time.Time `json:"created_at"`
}

func (QuizQuestion) TableName() string {
	return "quizzes_questions"
}

type ResultsProgress struct {
	ID                 string     `gorm:"type:uuid;primaryKey" json:"id"`
	StudentID          string     `gorm:"type:uuid;not null" json:"student_id"`
	CourseID           string     `gorm:"type:uuid;not null" json:"course_id"`
	Score              *int       `gorm:"type:int" json:"score"`
	ProgressPercentage float64    `gorm:"type:numeric;not null;default:0" json:"progress_percentage"`
	CompletedLessons   int        `gorm:"not null;default:0" json:"completed_lessons"`
	TotalLessons       int        `gorm:"not null;default:0" json:"total_lessons"`
	LastAccessedAt     *time.Time `gorm:"column:last_accessed_at" json:"last_accessed_at"`
	CompletedAt        *time.Time `gorm:"column:completed_at" json:"completed_at"`
	CreatedAt          time.Time  `json:"created_at"`
	UpdatedAt          time.Time  `json:"updated_at"`
}
