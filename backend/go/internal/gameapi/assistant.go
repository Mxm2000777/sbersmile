package gameapi

import (
	"bytes"
	"context"
	"crypto/tls"
	"crypto/x509"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"strings"
	"sync"
	"time"
	"unicode/utf8"

	"github.com/gofiber/fiber/v3"
	"github.com/gofiber/fiber/v3/middleware/limiter"
	"github.com/google/uuid"

	"sbersmile/internal/session"
)

const (
	gigaOAuthURL = "https://ngw.devices.sberbank.ru:9443/api/v2/oauth"
	gigaChatURL  = "https://api.giga.chat/v1/chat/completions"
)

type chatMessage struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

type gigaChat struct {
	client  *http.Client
	key     string
	scope   string
	tokenMu sync.Mutex
	token   string
	expires time.Time
}

func gigaChatFromEnv() (*gigaChat, error) {
	key := strings.TrimSpace(os.Getenv("GIGACHAT_AUTH_KEY"))
	if key == "" {
		return nil, nil
	}
	scope := strings.TrimSpace(os.Getenv("GIGACHAT_SCOPE"))
	if scope == "" {
		scope = "GIGACHAT_API_PERS"
	}
	switch scope {
	case "GIGACHAT_API_PERS", "GIGACHAT_API_B2B", "GIGACHAT_API_CORP":
	default:
		return nil, errors.New("invalid GIGACHAT_SCOPE")
	}
	transport := http.DefaultTransport.(*http.Transport).Clone()
	if pem := strings.TrimSpace(os.Getenv("GIGACHAT_CA_PEM")); pem != "" {
		certificates := []byte(pem)
		if encoded, ok := strings.CutPrefix(pem, "base64:"); ok {
			decoded, err := base64.StdEncoding.DecodeString(encoded)
			if err != nil {
				return nil, errors.New("invalid base64 in GIGACHAT_CA_PEM")
			}
			certificates = decoded
		}
		pool, err := x509.SystemCertPool()
		if err != nil {
			return nil, errors.New("could not load system CA certificates")
		}
		if !pool.AppendCertsFromPEM(certificates) {
			return nil, errors.New("invalid GIGACHAT_CA_PEM")
		}
		transport.TLSClientConfig = &tls.Config{RootCAs: pool, MinVersion: tls.VersionTLS12}
	}
	client := &http.Client{
		Transport: transport,
		Timeout:   18 * time.Second,
		CheckRedirect: func(_ *http.Request, _ []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
	return &gigaChat{client: client, key: key, scope: scope}, nil
}

func registerAssistant(r fiber.Router, chat *gigaChat) {
	perPlayer := limiter.New(limiter.Config{
		Max:        5,
		Expiration: time.Minute,
		KeyGenerator: func(c fiber.Ctx) string {
			return idString(session.Current(c).UserID)
		},
	})
	r.Get("/assistant", requirePlayer, func(c fiber.Ctx) error {
		return c.JSON(fiber.Map{"enabled": chat != nil})
	})
	r.Post("/assistant", requirePlayer, perPlayer, func(c fiber.Ctx) error {
		if chat == nil {
			return fiber.ErrServiceUnavailable
		}
		var input struct {
			Messages []chatMessage `json:"messages"`
		}
		if err := c.Bind().JSON(&input); err != nil || len(input.Messages) == 0 || len(input.Messages) > 5 || len(input.Messages)%2 == 0 {
			return fiber.ErrBadRequest
		}
		for i, message := range input.Messages {
			role := "user"
			if i%2 == 1 {
				role = "assistant"
			}
			content := strings.TrimSpace(message.Content)
			if message.Role != role || content == "" || utf8.RuneCountInString(content) > 700 {
				return fiber.ErrBadRequest
			}
			input.Messages[i].Content = content
		}
		ctx, cancel := context.WithTimeout(c.Context(), 18*time.Second)
		defer cancel()
		reply, err := chat.reply(ctx, input.Messages)
		if errors.Is(err, context.DeadlineExceeded) {
			return fiber.ErrGatewayTimeout
		}
		if err != nil {
			return fiber.ErrBadGateway
		}
		return c.JSON(fiber.Map{"reply": reply})
	})
}

func (g *gigaChat) accessToken(ctx context.Context) (string, error) {
	g.tokenMu.Lock()
	defer g.tokenMu.Unlock()
	if g.token != "" && time.Until(g.expires) > time.Minute {
		return g.token, nil
	}
	form := url.Values{"scope": {g.scope}}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, gigaOAuthURL, strings.NewReader(form.Encode()))
	if err != nil {
		return "", err
	}
	req.Header.Set("Authorization", "Basic "+g.key)
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	req.Header.Set("RqUID", uuid.NewString())
	var token struct {
		Value     string `json:"access_token"`
		ExpiresAt int64  `json:"expires_at"`
	}
	if err := g.readJSON(req, &token); err != nil {
		return "", err
	}
	if token.Value == "" {
		return "", errors.New("empty GigaChat access token")
	}
	expires := time.UnixMilli(token.ExpiresAt)
	if token.ExpiresAt > 0 && token.ExpiresAt < 1_000_000_000_000 {
		expires = time.Unix(token.ExpiresAt, 0)
	}
	g.token, g.expires = token.Value, expires
	return g.token, nil
}

func (g *gigaChat) reply(ctx context.Context, history []chatMessage) (string, error) {
	token, err := g.accessToken(ctx)
	if err != nil {
		return "", err
	}
	system := chatMessage{"system", "Ты GigaChat в приложении СберУлыбка. Отвечай кратко и ясно на языке пользователя. Если вопрос об игре, используй только известные факты: в приложении есть опыт, уровни, стрик, достижения, челленджи и рейтинг. Не выдумывай правила, сведения о платежах или данные профиля."}
	body, err := json.Marshal(struct {
		Model     string        `json:"model"`
		Messages  []chatMessage `json:"messages"`
		MaxTokens int           `json:"max_tokens"`
	}{
		Model: "GigaChat-2", Messages: append([]chatMessage{system}, history...), MaxTokens: 220,
	})
	if err != nil {
		return "", err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, gigaChatURL, bytes.NewReader(body))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+token)
	var response struct {
		Choices []struct {
			Message chatMessage `json:"message"`
		} `json:"choices"`
	}
	if err := g.readJSON(req, &response); err != nil {
		return "", err
	}
	if len(response.Choices) == 0 {
		return "", errors.New("missing GigaChat reply")
	}
	reply := strings.TrimSpace(response.Choices[0].Message.Content)
	if reply == "" {
		return "", errors.New("empty GigaChat reply")
	}
	runes := []rune(reply)
	return string(runes[:min(len(runes), 700)]), nil
}

func (g *gigaChat) readJSON(req *http.Request, out any) error {
	req.Header.Set("Accept", "application/json")
	resp, err := g.client.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return fmt.Errorf("GigaChat returned HTTP %d", resp.StatusCode)
	}
	return json.NewDecoder(io.LimitReader(resp.Body, 64*1024)).Decode(out)
}
