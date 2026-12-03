package uds

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"regexp"
	"strings"
	"testing"
	"time"
)

func TestPurchaseByLinkedUID(t *testing.T) {
	var calls []string
	client := fixtureClient(t, func(w http.ResponseWriter, r *http.Request) {
		var in struct {
			Participant struct{ UID string }
			Receipt     struct {
				Total, Cash, Points float64
				Number              string
			}
			Nonce string
		}
		if err := json.NewDecoder(r.Body).Decode(&in); err != nil {
			t.Error(err)
		}
		if r.Method != "POST" || in.Participant.UID != "member" || in.Receipt.Total != 19.95 || in.Receipt.Points != 0 {
			t.Error("wrong purchase input")
		}
		calls = append(calls, r.URL.Path)
		switch r.URL.Path {
		case "/partner/v2/operations/calc":
			fmt.Fprint(w, `{"purchase":{"cash":19.95}}`)
		case "/partner/v2/operations":
			if in.Nonce != "saved-nonce" || in.Receipt.Number != "receipt" || in.Receipt.Cash != 19.95 {
				t.Error("wrong receipt")
			}
			fmt.Fprint(w, `{"id":123}`)
		default:
			t.Error("unexpected route")
		}
	})
	id, err := client.Purchase(context.Background(), "member", "receipt", "saved-nonce", 1995)
	if err != nil || id != 123 || len(calls) != 2 {
		t.Fatalf("purchase id=%d err=%v calls=%v", id, err, calls)
	}
}

func TestFromEnv(t *testing.T) {
	t.Setenv("UDS_COMPANY_ID", "")
	t.Setenv("UDS_API_KEY", "")
	if client, err := FromEnv(); client != nil || err != nil {
		t.Fatalf("unset credentials: client=%t error=%v", client != nil, err)
	}

	t.Setenv("UDS_COMPANY_ID", "42")
	if _, err := FromEnv(); err == nil {
		t.Fatal("expected missing key error")
	}

	t.Setenv("UDS_API_KEY", "fixture-key")
	if client, err := FromEnv(); client == nil || err != nil {
		t.Fatalf("configured credentials: client=%t error=%v", client != nil, err)
	}
}

func TestReadOnlyRequests(t *testing.T) {
	requestID := regexp.MustCompile(`^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$`)
	client := fixtureClient(t, func(w http.ResponseWriter, r *http.Request) {
		id, key, ok := r.BasicAuth()
		if !ok || id != "42" || key != "fixture-key" {
			t.Error("expected company Basic Auth")
		}
		if !requestID.MatchString(r.Header.Get("X-Origin-Request-Id")) {
			t.Error("expected UUID v4 request ID")
		}
		if _, err := time.Parse(time.RFC3339, r.Header.Get("X-Timestamp")); err != nil {
			t.Error("expected RFC 3339 timestamp")
		}
		if r.Method != http.MethodGet || r.Header.Get("Accept") != "application/json" {
			t.Error("expected JSON GET")
		}
		switch r.URL.Path {
		case "/partner/v2/settings":
			fmt.Fprint(w, `{"id":42,"name":"Демо","currency":"RUB"}`)
		case "/partner/v2/customers/find":
			if q := r.URL.Query(); q.Get("code") != "12+34" || q.Has("exchangeCode") {
				t.Error("lookup did not preserve the code or requested a replacement")
			}
			fmt.Fprint(w, `{"user":{"uid":"uds-id","participant":{"id":7,"points":125.50}}}`)
		case "/partner/v2/customers/7":
			fmt.Fprint(w, `{"uid":"uds-id","participant":{"id":7,"points":125.50}}`)
		default:
			http.NotFound(w, r)
		}
	})
	ctx := context.Background()

	settings, err := client.Settings(ctx)
	if err != nil || settings.ID != 42 || settings.Currency != "RUB" {
		t.Fatalf("settings=%+v error=%v", settings, err)
	}
	found, err := client.FindCustomerByCode(ctx, " 12+34 ")
	if err != nil || found.Participant.ID != 7 || found.Participant.Points.String() != "125.50" {
		t.Fatalf("lookup=%+v error=%v", found, err)
	}
	read, err := client.Customer(ctx, 7)
	if err != nil || read.UID != found.UID || *read.Participant != *found.Participant {
		t.Fatalf("customer=%+v error=%v", read, err)
	}
}

func TestAPIErrorsDoNotExposeCheckoutCode(t *testing.T) {
	client := fixtureClient(t, func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusNotFound)
		fmt.Fprint(w, `{"errorCode":"notFound","message":"checkout code confidential"}`)
	})
	_, err := client.FindCustomerByCode(context.Background(), "confidential")
	var apiError *APIError
	if !errors.As(err, &apiError) || apiError.StatusCode != 404 || apiError.Code != "notFound" || apiError.RequestID == "" {
		t.Fatalf("expected typed UDS error, got %v", err)
	}
	if strings.Contains(err.Error(), "confidential") {
		t.Fatal("error exposed the checkout code")
	}
}

func TestMissingMembershipAndInvalidReply(t *testing.T) {
	client := fixtureClient(t, func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/partner/v2/customers/find":
			fmt.Fprint(w, `{"user":{"uid":"anonymous","participant":null}}`)
		default:
			fmt.Fprint(w, `{"participant":{"id":8,"points":25}}`)
		}
	})
	_, err := client.FindCustomerByCode(context.Background(), "123456")
	if !errors.Is(err, ErrNotParticipant) {
		t.Fatalf("expected missing membership, got %v", err)
	}
	_, err = client.Customer(context.Background(), 7)
	if !errors.Is(err, ErrInvalidReply) {
		t.Fatalf("expected invalid participant ID in response, got %v", err)
	}
}

func TestRefusesRedirectAndHonorsCancellation(t *testing.T) {
	client := fixtureClient(t, func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/partner/v2/settings" {
			t.Error("client followed redirect")
		}
		http.Redirect(w, r, "/unexpected", http.StatusFound)
	})
	ctx := context.Background()
	_, err := client.Settings(ctx)
	var apiError *APIError
	if !errors.As(err, &apiError) || apiError.StatusCode != http.StatusFound {
		t.Fatalf("expected redirect status, got %v", err)
	}
	ctx, cancel := context.WithCancel(ctx)
	cancel()
	if _, err := client.Settings(ctx); !errors.Is(err, context.Canceled) {
		t.Fatalf("expected canceled request, got %v", err)
	}
}

func fixtureClient(t *testing.T, handler http.HandlerFunc) *Client {
	t.Helper()
	server := httptest.NewServer(handler)
	t.Cleanup(server.Close)
	client, err := New("42", "fixture-key")
	if err != nil {
		t.Fatal(err)
	}
	client.baseURL = server.URL + "/partner/v2"
	t.Cleanup(client.http.CloseIdleConnections)
	return client
}
func TestDemoGift(t *testing.T) {
	client := fixtureClient(t, func(w http.ResponseWriter, r *http.Request) {
		if r.Method != "POST" || r.URL.Path != "/partner/v2/operations/reward" {
			t.Error("wrong reward endpoint")
		}
		var gift struct {
			Points       int
			Participants []int64
			Comment      string
		}
		if json.NewDecoder(r.Body).Decode(&gift) != nil || gift.Points != 50 || len(gift.Participants) != 1 || gift.Participants[0] != 37 || gift.Comment == "" {
			t.Error("wrong reward body")
		}
		w.WriteHeader(202)
		fmt.Fprint(w, `{"accepted":1}`)
	})
	if err := client.DemoGift(context.Background(), 37); err != nil {
		t.Fatal(err)
	}
}
