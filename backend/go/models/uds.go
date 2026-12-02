package models

type UdsLink struct {
	UserID        uint   `gorm:"primaryKey;autoIncrement:false"`
	Company       string `gorm:"uniqueIndex:uds_member"`
	UID           string `gorm:"uniqueIndex:uds_member"`
	ParticipantID int64
}

// UdsPayment snapshots the recipient before contacting the partner.
type UdsPayment struct {
	Receipt     string `gorm:"primaryKey;size:128"`
	UserID      uint
	Company     string
	UID         string
	Amount      int64
	Nonce       string
	OperationID int64
}
