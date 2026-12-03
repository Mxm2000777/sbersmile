package gameapi

import (
	"reflect"
	"testing"
	"time"
)

func TestPaymentDaysDeduplicatesUsingStreakTimezone(t *testing.T) {
	location := time.FixedZone("Yakutsk", 9*60*60)
	history := []time.Time{
		time.Date(2026, 12, 3, 14, 59, 0, 0, time.UTC),
		time.Date(2026, 12, 3, 15, 0, 0, 0, time.UTC),
		time.Date(2026, 12, 4, 0, 0, 0, 0, time.UTC),
	}
	if got, want := paymentDays(history, location), []string{"2026-12-03", "2026-12-04"}; !reflect.DeepEqual(got, want) {
		t.Fatalf("got %v, want %v", got, want)
	}
}
