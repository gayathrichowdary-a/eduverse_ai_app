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
	ID        string    `gorm:"type:uuid;primaryKey" json:"id"`
	CourseID  string    `gorm:"type:uuid;not null" json:"course_id"`
	Title     string    `gorm:"type:varchar(255);not null" json:"title"`
	DueDate   time.Time `json:"due_date"`
	CreatedAt time.Time `json:"created_at"`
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
