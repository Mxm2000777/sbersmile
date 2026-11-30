package models

type TaskType string

const (
	TaskTypeAchievement TaskType = "achievement" // соло, без дедлайна
	TaskTypeChallenge   TaskType = "challenge"   // соло или команда, с дедлайном
)

type FriendStatus string

const (
	FriendStatusPending  FriendStatus = "pending"
	FriendStatusAccepted FriendStatus = "accepted"
)