// Package arsaface provides an official Go client for the ARSA Face Recognition API.
//
// The client supports face registration, recognition, validation, analytics,
// and liveness detection. All methods accept image inputs as file paths (string)
// or io.Reader values.
//
// Usage:
//
//	client := arsaface.NewClient("your-api-key")
//	result, err := client.RecognizeFace("photo.jpg")
package arsaface

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"mime/multipart"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"time"
)

const defaultBaseURL = "https://faceapi.arsa.technology"
const defaultTimeout = 120 * time.Second

// Client is the ARSA Face Recognition API client.
type Client struct {
	apiKey     string
	baseURL    string
	httpClient *http.Client
}

// Option configures the Client.
type Option func(*Client)

// WithBaseURL sets a custom API base URL.
func WithBaseURL(baseURL string) Option {
	return func(c *Client) {
		c.baseURL = baseURL
	}
}

// WithTimeout sets the HTTP client timeout.
func WithTimeout(timeout time.Duration) Option {
	return func(c *Client) {
		c.httpClient.Timeout = timeout
	}
}

// WithHTTPClient sets a custom *http.Client.
func WithHTTPClient(httpClient *http.Client) Option {
	return func(c *Client) {
		c.httpClient = httpClient
	}
}

// NewClient creates a new ARSA Face Recognition API client.
//
// The apiKey is required and can be obtained from
// https://faceapi.arsa.technology/dashboard/api-key.
func NewClient(apiKey string, options ...Option) *Client {
	c := &Client{
		apiKey:  apiKey,
		baseURL: defaultBaseURL,
		httpClient: &http.Client{
			Timeout: defaultTimeout,
		},
	}
	for _, opt := range options {
		opt(c)
	}
	return c
}

// ARSAFaceError is returned when the API responds with an error status code.
type ARSAFaceError struct {
	// StatusCode is the HTTP status code returned by the API.
	StatusCode int
	// Message is the human-readable error message.
	Message string
	// Response is the full parsed JSON response body.
	Response map[string]interface{}
}

func (e *ARSAFaceError) Error() string {
	return fmt.Sprintf("[%d] %s", e.StatusCode, e.Message)
}

// ---------- internal helpers ----------

func (c *Client) apiURL(path string) string {
	return c.baseURL + "/api/v1" + path
}

// imageInput represents an image that can be either a file path or an io.Reader.
type imageInput struct {
	reader   io.Reader
	filename string
}

// resolveImage converts a string (file path) or io.Reader into an imageInput.
// It opens files and returns a reader; callers are responsible for closing any
// files via the returned cleanup function.
func resolveImage(image interface{}) (*imageInput, func(), error) {
	switch v := image.(type) {
	case string:
		f, err := os.Open(v)
		if err != nil {
			return nil, nil, fmt.Errorf("open image file: %w", err)
		}
		return &imageInput{reader: f, filename: filepath.Base(v)}, func() { f.Close() }, nil
	case io.Reader:
		name := "image.jpg"
		if named, ok := v.(interface{ Name() string }); ok {
			name = filepath.Base(named.Name())
		}
		return &imageInput{reader: v, filename: name}, func() {}, nil
	default:
		return nil, nil, fmt.Errorf("unsupported image type %T: use a file path (string) or io.Reader", image)
	}
}

// addFileField writes a file part to a multipart writer.
func addFileField(w *multipart.Writer, fieldName string, img *imageInput) error {
	part, err := w.CreateFormFile(fieldName, img.filename)
	if err != nil {
		return err
	}
	_, err = io.Copy(part, img.reader)
	return err
}

// doRequest performs an HTTP request and returns the parsed JSON body.
func (c *Client) doRequest(method, path string, body io.Reader, contentType string, extraHeaders map[string]string, query url.Values) (map[string]interface{}, error) {
	fullURL := c.apiURL(path)
	if len(query) > 0 {
		fullURL += "?" + query.Encode()
	}

	req, err := http.NewRequest(method, fullURL, body)
	if err != nil {
		return nil, err
	}
	req.Header.Set("x-key-secret", c.apiKey)
	if contentType != "" {
		req.Header.Set("Content-Type", contentType)
	}
	for k, v := range extraHeaders {
		req.Header.Set(k, v)
	}

	resp, err := c.httpClient.Do(req)
	if err != nil {
		return nil, fmt.Errorf("request failed: %w", err)
	}
	defer resp.Body.Close()

	var data map[string]interface{}
	if err := json.NewDecoder(resp.Body).Decode(&data); err != nil {
		return nil, fmt.Errorf("decode response: %w", err)
	}

	if resp.StatusCode >= 400 {
		msg := ""
		if m, ok := data["message"].(string); ok {
			msg = m
		} else if m, ok := data["detail"].(string); ok {
			msg = m
		}
		return nil, &ARSAFaceError{
			StatusCode: resp.StatusCode,
			Message:    msg,
			Response:   data,
		}
	}

	return data, nil
}

// doMultipart builds a multipart request, calls fn to populate fields, then sends it.
func (c *Client) doMultipart(method, path string, extraHeaders map[string]string, query url.Values, fn func(w *multipart.Writer) error) (map[string]interface{}, error) {
	var buf bytes.Buffer
	w := multipart.NewWriter(&buf)
	if err := fn(w); err != nil {
		return nil, err
	}
	if err := w.Close(); err != nil {
		return nil, err
	}
	return c.doRequest(method, path, &buf, w.FormDataContentType(), extraHeaders, query)
}

// ---------- Face Recognition ----------

// RegisterFace registers a new face with the given unique identifier.
//
// The image parameter accepts a file path (string) or an io.Reader.
// Up to 3 additionalImages may be provided for improved accuracy.
func (c *Client) RegisterFace(faceUID string, image interface{}, additionalImages ...interface{}) (map[string]interface{}, error) {
	primary, cleanup, err := resolveImage(image)
	if err != nil {
		return nil, err
	}
	defer cleanup()

	type resolved struct {
		img     *imageInput
		cleanup func()
	}
	extras := make([]resolved, 0, 3)
	for i, ai := range additionalImages {
		if i >= 3 {
			break
		}
		img, cl, err := resolveImage(ai)
		if err != nil {
			// clean up already resolved
			for _, r := range extras {
				r.cleanup()
			}
			return nil, fmt.Errorf("additional image %d: %w", i, err)
		}
		extras = append(extras, resolved{img, cl})
	}
	defer func() {
		for _, r := range extras {
			r.cleanup()
		}
	}()

	headers := map[string]string{"x-face-uid": faceUID}
	return c.doMultipart("POST", "/face_recognition/register_face", headers, nil, func(w *multipart.Writer) error {
		if err := addFileField(w, "face_image", primary); err != nil {
			return err
		}
		for i, r := range extras {
			if err := addFileField(w, fmt.Sprintf("additional_face_image_%d", i), r.img); err != nil {
				return err
			}
		}
		return nil
	})
}

// RecognizeFace recognizes faces in the given image against the registered database.
//
// The image parameter accepts a file path (string) or an io.Reader.
func (c *Client) RecognizeFace(image interface{}) (map[string]interface{}, error) {
	img, cleanup, err := resolveImage(image)
	if err != nil {
		return nil, err
	}
	defer cleanup()

	return c.doMultipart("POST", "/face_recognition/recognize_face", nil, nil, func(w *multipart.Writer) error {
		return addFileField(w, "face_image", img)
	})
}

// DeleteFace deletes a registered face by its UID.
func (c *Client) DeleteFace(faceUID string) (map[string]interface{}, error) {
	headers := map[string]string{"x-face-uid": faceUID}
	return c.doRequest("DELETE", "/face_recognition/delete_face", nil, "", headers, nil)
}

// ViewDatabase lists all registered face UIDs in your database.
func (c *Client) ViewDatabase() (map[string]interface{}, error) {
	return c.doRequest("GET", "/face_recognition/view_db", nil, "", nil, nil)
}

// ResetDatabase deletes ALL registered faces. This action cannot be undone.
func (c *Client) ResetDatabase() (map[string]interface{}, error) {
	return c.doRequest("DELETE", "/face_recognition/reset_db", nil, "", nil, nil)
}

// ValidateFaces compares two face images for 1:1 verification.
//
// Both image1 and image2 accept a file path (string) or an io.Reader.
func (c *Client) ValidateFaces(image1, image2 interface{}) (map[string]interface{}, error) {
	img1, cl1, err := resolveImage(image1)
	if err != nil {
		return nil, fmt.Errorf("image1: %w", err)
	}
	defer cl1()

	img2, cl2, err := resolveImage(image2)
	if err != nil {
		return nil, fmt.Errorf("image2: %w", err)
	}
	defer cl2()

	return c.doMultipart("POST", "/face_recognition/validate_faces", nil, nil, func(w *multipart.Writer) error {
		if err := addFileField(w, "image1", img1); err != nil {
			return err
		}
		return addFileField(w, "image2", img2)
	})
}

// ---------- Face Analytics ----------

// AnalyzeFace analyzes faces in the image for attributes such as age and gender.
//
// The image parameter accepts a file path (string) or an io.Reader.
func (c *Client) AnalyzeFace(image interface{}) (map[string]interface{}, error) {
	img, cleanup, err := resolveImage(image)
	if err != nil {
		return nil, err
	}
	defer cleanup()

	return c.doMultipart("POST", "/face_analytics", nil, nil, func(w *multipart.Writer) error {
		return addFileField(w, "face_image", img)
	})
}

// ---------- Liveness Detection ----------

// CheckLiveness checks whether a face is real or a spoof (passive liveness).
//
// The image parameter accepts a file path (string) or an io.Reader.
func (c *Client) CheckLiveness(image interface{}) (map[string]interface{}, error) {
	img, cleanup, err := resolveImage(image)
	if err != nil {
		return nil, err
	}
	defer cleanup()

	return c.doMultipart("POST", "/face_liveness", nil, nil, func(w *multipart.Writer) error {
		return addFileField(w, "face_image", img)
	})
}

// RequestActiveLiveness requests an active liveness challenge with head movement instructions.
//
// The difficulty parameter should be "easy" (1 movement), "medium" (2 movements),
// or "hard" (3-4 movements).
func (c *Client) RequestActiveLiveness(difficulty string) (map[string]interface{}, error) {
	q := url.Values{"difficulty": {difficulty}}
	return c.doRequest("POST", "/face_liveness_active/request", nil, "", nil, q)
}

// SubmitActiveLiveness submits a video for active liveness verification.
//
// The jobUUID should be obtained from RequestActiveLiveness. The video parameter
// accepts a file path (string) or an io.Reader.
func (c *Client) SubmitActiveLiveness(jobUUID string, video interface{}) (map[string]interface{}, error) {
	vid, cleanup, err := resolveImage(video)
	if err != nil {
		return nil, err
	}
	defer cleanup()
	// Override default filename for video
	if vid.filename == "image.jpg" {
		vid.filename = "video.mp4"
	}

	q := url.Values{"job_uuid": {jobUUID}}
	return c.doMultipart("POST", "/face_liveness_active/submit", nil, q, func(w *multipart.Writer) error {
		return addFileField(w, "video", vid)
	})
}
