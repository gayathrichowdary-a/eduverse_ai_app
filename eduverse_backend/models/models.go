package models

import (
	"time"
)

type Profile struct {
	ID        string    `gorm:"type:uuid;primaryKey" json:"id"`
	FullName  string    `gorm:"type:varchar(255);not null" json:"full_name"`
	Role      string    `gorm:"type:varchar(50);not null" json:"role"` // student, teacher, parent, admin
	Email     string    `gorm:"type:varchar(255);unique;not null" json:"email"`
	CreatedAt time.Time `json:"created_at"`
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
