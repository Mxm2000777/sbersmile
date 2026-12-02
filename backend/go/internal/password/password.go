package password

import (
	"crypto/rand"
	"crypto/subtle"
	"encoding/base64"
	"errors"
	"strings"

	"golang.org/x/crypto/argon2"
)

const parameters = "argon2id-19456-2-1"

func Hash(value string) (string, error) {
	if len(value) < 8 || len(value) > 1024 {
		return "", errors.New("password must be between 8 and 1024 bytes")
	}
	salt := make([]byte, 16)
	if _, err := rand.Read(salt); err != nil {
		return "", err
	}
	encoding := base64.RawStdEncoding
	return parameters + ":" + encoding.EncodeToString(salt) + ":" +
		encoding.EncodeToString(derive(value, salt)), nil
}

func Verify(value, encoded string) bool {
	if len(value) < 8 || len(value) > 1024 || len(encoded) > 128 {
		return false
	}
	parts := strings.Split(encoded, ":")
	if len(parts) != 3 || parts[0] != parameters {
		return false
	}
	salt, saltErr := base64.RawStdEncoding.DecodeString(parts[1])
	key, keyErr := base64.RawStdEncoding.DecodeString(parts[2])
	return saltErr == nil && keyErr == nil && len(salt) == 16 && len(key) == 32 &&
		subtle.ConstantTimeCompare(derive(value, salt), key) == 1
}

func derive(value string, salt []byte) []byte {
	return argon2.IDKey([]byte(value), salt, 2, 19*1024, 1, 32)
}
