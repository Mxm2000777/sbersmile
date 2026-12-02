// Package uds provides server-side access to the UDS Business Partner API.
package uds

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"strconv"
	"strings"
	"time"
)

const (
	partnerURL       = "https://api.uds.app/partner/v2"
	maxResponseBytes = 1 << 20
)

var (
	ErrUnavailable    = errors.New("UDS API unavailable")
	ErrInvalidReply   = errors.New("invalid UDS API response")
	ErrNotParticipant = errors.New("customer has no membership in the UDS company")
)

type APIError struct {
	StatusCode int
	Code       string
	RequestID  string
}

func (e *APIError) Error() string {
	return fmt.Sprintf("UDS API returned HTTP %d (request %s)", e.StatusCode, e.RequestID)
}

type Client struct {
	baseURL   string
	companyID string
	apiKey    string
	http      *http.Client
}

// FromEnv returns a nil client when both credentials are unset.
func FromEnv() (*Client, error) {
	companyID := os.Getenv("UDS_COMPANY_ID")
	apiKey := os.Getenv("UDS_API_KEY")
	if strings.TrimSpace(companyID) == "" && strings.TrimSpace(apiKey) == "" {
		return nil, nil
	}
	return New(companyID, apiKey)
}

func New(companyID, apiKey string) (*Client, error) {
	companyID = strings.TrimSpace(companyID)
	apiKey = strings.TrimSpace(apiKey)
	id, err := strconv.ParseInt(companyID, 10, 64)
	if err != nil || id <= 0 {
		return nil, errors.New("UDS_COMPANY_ID must be a positive company ID")
	}
	if apiKey == "" {
		return nil, errors.New("UDS_API_KEY is required")
	}

	return &Client{
		baseURL:   partnerURL,
		companyID: strconv.FormatInt(id, 10),
		apiKey:    apiKey,
		http: &http.Client{
			Timeout: 5 * time.Second,
			CheckRedirect: func(*http.Request, []*http.Request) error {
				return http.ErrUseLastResponse
			},
		},
	}, nil
}

type CompanySettings struct {
	ID       int64  `json:"id"`
	Name     string `json:"name"`
	Currency string `json:"currency"`
}

type Customer struct {
	UID         string       `json:"uid"`
	Participant *Participant `json:"participant"`
}

type Participant struct {
	ID     int64       `json:"id"`
	Points json.Number `json:"points"`
}

func (c *Client) Settings(ctx context.Context) (CompanySettings, error) {
	var settings CompanySettings
	if err := c.get(ctx, "/settings", nil, &settings); err != nil {
		return CompanySettings{}, err
	}
	if strconv.FormatInt(settings.ID, 10) != c.companyID || settings.Currency == "" {
		return CompanySettings{}, ErrInvalidReply
	}
	return settings, nil
}

// FindCustomerByCode looks up a checkout code without requesting a replacement code.
func (c *Client) FindCustomerByCode(ctx context.Context, code string) (Customer, error) {
	code = strings.TrimSpace(code)
	if code == "" {
		return Customer{}, errors.New("UDS checkout code is required")
	}
	var result struct {
		User *Customer `json:"user"`
	}
	if err := c.get(ctx, "/customers/find", url.Values{"code": {code}}, &result); err != nil {
		return Customer{}, err
	}
	if result.User == nil {
		return Customer{}, ErrNotParticipant
	}
	return companyCustomer(*result.User)
}

// Customer returns loyalty data using the company-scoped participant ID.
func (c *Client) Customer(ctx context.Context, participantID int64) (Customer, error) {
	if participantID <= 0 {
		return Customer{}, errors.New("UDS participant ID must be positive")
	}
	var customer Customer
	if err := c.get(ctx, "/customers/"+strconv.FormatInt(participantID, 10), nil, &customer); err != nil {
		return Customer{}, err
	}
	if customer.Participant != nil && customer.Participant.ID != participantID {
		return Customer{}, ErrInvalidReply
	}
	return companyCustomer(customer)
}

func companyCustomer(customer Customer) (Customer, error) {
	if customer.Participant == nil {
		return Customer{}, ErrNotParticipant
	}
	if customer.Participant.ID <= 0 || customer.Participant.Points == "" {
		return Customer{}, ErrInvalidReply
	}
	return customer, nil
}

func (c *Client) get(ctx context.Context, path string, query url.Values, target any) error {
	return c.request(ctx, http.MethodGet, path, query, nil, target)
}

func (c *Client) CompanyID() string { return c.companyID }

// DemoGift requests an asynchronous reward for a single company participant.
func (c *Client) DemoGift(ctx context.Context, participant int64) error {
	if participant <= 0 {
		return ErrNotParticipant
	}
	var reply struct{ Accepted int }
	err := c.request(ctx, http.MethodPost, "/operations/reward", nil, map[string]any{
		"points": 50, "participants": []int64{participant}, "comment": "За участие в демонстрации СберУлыбки",
	}, &reply)
	if err != nil {
		return err
	}
	if reply.Accepted != 1 {
		return ErrInvalidReply
	}
	return nil
}

func (c *Client) Purchase(ctx context.Context, uid, receiptID, nonce string, kopecks int64) (int64, error) {
	total := json.Number(fmt.Sprintf("%d.%02d", kopecks/100, kopecks%100))
	receipt := map[string]any{"total": total, "points": 0}
	input := map[string]any{"participant": map[string]string{"uid": uid}, "receipt": receipt}
	var calc struct{ Purchase struct{ Cash *float64 } }
	if err := c.request(ctx, http.MethodPost, "/operations/calc", nil, input, &calc); err != nil {
		return 0, err
	}
	if calc.Purchase.Cash == nil || *calc.Purchase.Cash != float64(kopecks)/100 {
		return 0, errors.New("UDS settlement amount mismatch")
	}
	input["nonce"] = nonce
	receipt["number"] = receiptID
	receipt["cash"] = calc.Purchase.Cash
	var op struct{ ID int64 }
	if err := c.request(ctx, http.MethodPost, "/operations", nil, input, &op); err != nil {
		return 0, err
	}
	if op.ID <= 0 {
		return 0, ErrInvalidReply
	}
	return op.ID, nil
}

func (c *Client) request(ctx context.Context, method, path string, query url.Values, input, target any) error {
	requestID, err := newRequestID()
	if err != nil {
		return err
	}
	endpoint := c.baseURL + path
	if len(query) != 0 {
		endpoint += "?" + query.Encode()
	}
	var bodyReader io.Reader
	if input != nil {
		payload, err := json.Marshal(input)
		if err != nil {
			return err
		}
		bodyReader = bytes.NewReader(payload)
	}
	req, err := http.NewRequestWithContext(ctx, method, endpoint, bodyReader)
	if err != nil {
		return ErrUnavailable
	}
	req.SetBasicAuth(c.companyID, c.apiKey)
	if input != nil {
		req.Header.Set("Content-Type", "application/json")
	}
	req.Header.Set("Accept", "application/json")
	req.Header.Set("X-Origin-Request-Id", requestID)
	req.Header.Set("X-Timestamp", time.Now().UTC().Format(time.RFC3339))

	resp, err := c.http.Do(req)
	if err != nil {
		if ctx.Err() != nil {
			return ctx.Err()
		}
		if errors.Is(err, context.DeadlineExceeded) {
			return context.DeadlineExceeded
		}
		return ErrUnavailable
	}
	defer resp.Body.Close()

	body, err := io.ReadAll(io.LimitReader(resp.Body, maxResponseBytes+1))
	if err != nil {
		if ctx.Err() != nil {
			return ctx.Err()
		}
		if errors.Is(err, context.DeadlineExceeded) {
			return context.DeadlineExceeded
		}
		return ErrUnavailable
	}
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		var reply struct {
			Code string `json:"errorCode"`
		}
		_ = json.Unmarshal(body, &reply)
		return &APIError{StatusCode: resp.StatusCode, Code: reply.Code, RequestID: requestID}
	}
	if len(body) > maxResponseBytes || json.Unmarshal(body, target) != nil {
		return ErrInvalidReply
	}
	return nil
}

func newRequestID() (string, error) {
	var id [16]byte
	if _, err := rand.Read(id[:]); err != nil {
		return "", fmt.Errorf("generate UDS request ID: %w", err)
	}
	id[6] = (id[6] & 0x0f) | 0x40
	id[8] = (id[8] & 0x3f) | 0x80
	return fmt.Sprintf("%x-%x-%x-%x-%x", id[:4], id[4:6], id[6:8], id[8:10], id[10:]), nil
}
