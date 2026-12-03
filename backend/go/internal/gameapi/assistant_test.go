package gameapi

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"encoding/pem"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

type assistantTestTransport func(*http.Request) (*http.Response, error)

func TestGigaChatAcceptsSingleLineCA(t *testing.T) {
	server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusNoContent)
	}))
	defer server.Close()

	certificate := pem.EncodeToMemory(&pem.Block{
		Type:  "CERTIFICATE",
		Bytes: server.Certificate().Raw,
	})
	t.Setenv("GIGACHAT_AUTH_KEY", "test-key")
	t.Setenv("GIGACHAT_SCOPE", "GIGACHAT_API_PERS")
	t.Setenv("GIGACHAT_CA_PEM", "base64:"+base64.StdEncoding.EncodeToString(certificate))
	chat, err := gigaChatFromEnv()
	if err != nil {
		t.Fatal(err)
	}
	response, err := chat.client.Get(server.URL)
	if err != nil {
		t.Fatal(err)
	}
	response.Body.Close()
	if response.StatusCode != http.StatusNoContent {
		t.Fatalf("unexpected status: %d", response.StatusCode)
	}
}

func (transport assistantTestTransport) RoundTrip(req *http.Request) (*http.Response, error) {
	return transport(req)
}

func TestGigaChatReply(t *testing.T) {
	const question = "Что такое стрик?"
	var oauthCalls, completionCalls int
	chat := &gigaChat{
		key:   "test-key",
		scope: "GIGACHAT_API_PERS",
		client: &http.Client{Transport: assistantTestTransport(func(req *http.Request) (*http.Response, error) {
			var body string
			switch req.URL.String() {
			case gigaOAuthURL:
				oauthCalls++
				if err := req.ParseForm(); err != nil || req.Form.Get("scope") != "GIGACHAT_API_PERS" ||
					req.Header.Get("Authorization") != "Basic test-key" || req.Header.Get("RqUID") == "" {
					t.Fatal("invalid OAuth request")
				}
				body = fmt.Sprintf(`{"access_token":"test-token","expires_at":%d}`, time.Now().Add(30*time.Minute).Unix())
			case gigaChatURL:
				completionCalls++
				var input struct{ Messages []chatMessage }
				if err := json.NewDecoder(req.Body).Decode(&input); err != nil ||
					len(input.Messages) != 2 || input.Messages[0].Role != "system" ||
					input.Messages[1] != (chatMessage{"user", question}) ||
					req.Header.Get("Authorization") != "Bearer test-token" {
					t.Fatal("invalid completion request")
				}
				body = `{"choices":[{"message":{"content":"Это серия последовательных оплат."}}]}`
			default:
				t.Fatal("unexpected assistant endpoint")
			}
			return &http.Response{StatusCode: http.StatusOK, Body: io.NopCloser(strings.NewReader(body))}, nil
		})},
	}
	for range 2 {
		reply, err := chat.reply(context.Background(), []chatMessage{{"user", question}})
		if err != nil || reply != "Это серия последовательных оплат." {
			t.Fatalf("unexpected reply %q, error %v", reply, err)
		}
	}
	if oauthCalls != 1 || completionCalls != 2 {
		t.Fatalf("got %d OAuth and %d completion requests", oauthCalls, completionCalls)
	}
}
