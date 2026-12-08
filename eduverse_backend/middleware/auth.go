package middleware

import (
	"crypto/ecdsa"
	"crypto/elliptic"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"math/big"
	"net/http"
	"os"
	"strings"
	"sync"
	"time"

	"eduverse_backend/config"
	"eduverse_backend/models"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
)

type jwksKey struct {
	Kid string `json:"kid"`
	Kty string `json:"kty"`
	Crv string `json:"crv"`
	Alg string `json:"alg"`
	Use string `json:"use"`
	X   string `json:"x"`
	Y   string `json:"y"`
}

type jwksResponse struct {
	Keys []jwksKey `json:"keys"`
}

var (
	jwksMu      sync.Mutex
	jwksKeys    map[string]*ecdsa.PublicKey
	jwksExpires time.Time
)

func getES256Key(kid string) (*ecdsa.PublicKey, error) {
	jwksMu.Lock()
	defer jwksMu.Unlock()

	if time.Now().Before(jwksExpires) {
		if key, ok := jwksKeys[kid]; ok {
			return key, nil
		}
	}

	supabaseURL := strings.TrimRight(os.Getenv("SUPABASE_URL"), "/")
	if supabaseURL == "" {
		return nil, errors.New("SUPABASE_URL is missing")
	}

	url := supabaseURL + "/auth/v1/.well-known/jwks.json"

	client := &http.Client{Timeout: 5 * time.Second}

	resp, err := client.Get(url)
	if err != nil {
		return nil, fmt.Errorf("failed to retrieve Supabase JWKS: %w", err)
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("Supabase JWKS returned HTTP %d", resp.StatusCode)
	}

	var data jwksResponse
	if err := json.NewDecoder(resp.Body).Decode(&data); err != nil {
		return nil, fmt.Errorf("invalid JWKS response: %w", err)
	}

	keys := make(map[string]*ecdsa.PublicKey)

	for _, item := range data.Keys {
		if item.Kty != "EC" || item.Crv != "P-256" {
			continue
		}

		if item.Alg != "" && item.Alg != "ES256" {
			continue
		}

		if item.Use != "" && item.Use != "sig" {
			continue
		}

		xBytes, err := base64.RawURLEncoding.DecodeString(item.X)
		if err != nil {
			continue
		}

		yBytes, err := base64.RawURLEncoding.DecodeString(item.Y)
		if err != nil {
			continue
		}

		x := new(big.Int).SetBytes(xBytes)
		y := new(big.Int).SetBytes(yBytes)

		if !elliptic.P256().IsOnCurve(x, y) {
			continue
		}

		if item.Kid == "" {
			continue
		}

		keys[item.Kid] = &ecdsa.PublicKey{
			Curve: elliptic.P256(),
			X:     x,
			Y:     y,
		}
	}

	jwksKeys = keys
	jwksExpires = time.Now().Add(10 * time.Minute)

	key, ok := keys[kid]
	if !ok {
		return nil, errors.New("signing key ID not found in Supabase JWKS")
	}

	return key, nil
}

func AuthRequired() gin.HandlerFunc {
	return func(c *gin.Context) {
		supabaseURL := strings.TrimRight(os.Getenv("SUPABASE_URL"), "/")
		legacySecret := os.Getenv("SUPABASE_JWT_SECRET")

		if supabaseURL == "" {
			c.JSON(http.StatusInternalServerError, gin.H{
				"error": "Authentication configuration is missing",
			})
			c.Abort()
			return
		}

		authHeader := c.GetHeader("Authorization")
		parts := strings.SplitN(authHeader, " ", 2)

		if len(parts) != 2 ||
			!strings.EqualFold(parts[0], "Bearer") ||
			strings.TrimSpace(parts[1]) == "" {

			c.JSON(http.StatusUnauthorized, gin.H{
				"error": "Missing or invalid Authorization header",
			})
			c.Abort()
			return
		}

		claims := jwt.MapClaims{}

		token, err := jwt.ParseWithClaims(
			strings.TrimSpace(parts[1]),
			claims,
			func(token *jwt.Token) (interface{}, error) {

				switch token.Method.Alg() {

				case jwt.SigningMethodES256.Alg():
					kid, ok := token.Header["kid"].(string)
					if !ok || kid == "" {
						return nil, errors.New("missing JWT key ID")
					}

					return getES256Key(kid)

				case jwt.SigningMethodHS256.Alg():
					if legacySecret == "" {
						return nil, errors.New("legacy HS256 verification is not configured")
					}

					return []byte(legacySecret), nil

				default:
					return nil, errors.New("unsupported JWT signing algorithm")
				}
			},
			jwt.WithValidMethods([]string{"ES256", "HS256"}),
			jwt.WithIssuer(supabaseURL+"/auth/v1"),
			jwt.WithAudience("authenticated"),
			jwt.WithExpirationRequired(),
			jwt.WithLeeway(30*time.Second),
		)

		if err != nil || token == nil || !token.Valid {
			c.JSON(http.StatusUnauthorized, gin.H{
				"error": "Invalid or expired access token",
			})
			c.Abort()
			return
		}

		userID, ok := claims["sub"].(string)
		if !ok || uuid.Validate(userID) != nil {
			c.JSON(http.StatusUnauthorized, gin.H{
				"error": "Invalid user identity in token",
			})
			c.Abort()
			return
		}

		if config.DB == nil {
			c.JSON(http.StatusInternalServerError, gin.H{
				"error": "Database connection unavailable",
			})
			c.Abort()
			return
		}

		var profile models.Profile

		err = config.DB.
			Select("id", "role").
			Where("id = ?", userID).
			First(&profile).Error

		if err != nil {
			c.JSON(http.StatusForbidden, gin.H{
				"error": "User profile not found",
			})
			c.Abort()
			return
		}

		role := strings.ToLower(strings.TrimSpace(profile.Role))

		switch role {
		case "student", "teacher", "parent", "school", "admin":
		default:
			c.JSON(http.StatusForbidden, gin.H{
				"error": "User role is not authorized",
			})
			c.Abort()
			return
		}

		c.Set("user_id", userID)
		c.Set("user_role", role)

		c.Next()
	}
}

func RequireRoles(allowedRoles ...string) gin.HandlerFunc {
	return func(c *gin.Context) {
		value, exists := c.Get("user_role")

		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{
				"error": "Authentication required",
			})
			c.Abort()
			return
		}

		userRole, ok := value.(string)

		if !ok {
			c.JSON(http.StatusForbidden, gin.H{
				"error": "Invalid user role",
			})
			c.Abort()
			return
		}

		for _, role := range allowedRoles {
			if userRole == strings.ToLower(strings.TrimSpace(role)) {
				c.Next()
				return
			}
		}

		c.JSON(http.StatusForbidden, gin.H{
			"error": "You do not have permission to access this resource",
		})
		c.Abort()
	}
}
