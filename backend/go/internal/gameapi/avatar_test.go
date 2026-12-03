package gameapi

import (
	"bytes"
	"encoding/base64"
	"image"
	"image/png"
	"testing"
)

func TestNormalizeAvatar(t *testing.T) {
	encode := func(width, height int) string {
		t.Helper()
		var imageBytes bytes.Buffer
		if err := png.Encode(&imageBytes, image.NewRGBA(image.Rect(0, 0, width, height))); err != nil {
			t.Fatal(err)
		}
		return base64.StdEncoding.EncodeToString(imageBytes.Bytes())
	}

	cleaned, err := normalizeAvatar(encode(160, 160))
	if err != nil {
		t.Fatal(err)
	}
	config, err := png.DecodeConfig(bytes.NewReader(cleaned))
	if err != nil || config.Width != 160 || config.Height != 160 {
		t.Fatalf("unexpected normalized avatar: %+v, %v", config, err)
	}
	for _, invalid := range []string{
		"", "not an image", base64.StdEncoding.EncodeToString(make([]byte, maxAvatarBytes+1)),
		encode(160, 159), encode(161, 161),
	} {
		if _, err := normalizeAvatar(invalid); err == nil {
			t.Fatal("accepted invalid avatar")
		}
	}
}
