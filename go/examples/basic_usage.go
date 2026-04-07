// Package main demonstrates basic usage of the ARSA Face Recognition Go client.
package main

import (
	"errors"
	"fmt"
	"log"
	"strings"
	"time"

	arsaface "github.com/ARSA-Technology/arsa-face-recognition-go"
)

func main() {
	// --- Initialize the client ---
	client := arsaface.NewClient("your-api-key")

	// With custom options:
	// client := arsaface.NewClient("your-api-key",
	// 	arsaface.WithBaseURL("https://custom-url.example.com"),
	// 	arsaface.WithTimeout(60*time.Second),
	// )
	_ = time.Second // keep import for the commented example

	// --- Register a face ---
	result, err := client.RegisterFace("employee_001", "person.jpg")
	if err != nil {
		log.Fatalf("RegisterFace: %v", err)
	}
	fmt.Printf("Register: %v\n", result["message"])

	// Register with additional images for better accuracy:
	// result, err = client.RegisterFace("employee_002", "front.jpg", "left.jpg", "right.jpg")

	// --- Recognize a face ---
	result, err = client.RecognizeFace("unknown.jpg")
	if err != nil {
		log.Fatalf("RecognizeFace: %v", err)
	}
	if faces, ok := result["faces"].([]interface{}); ok {
		for _, f := range faces {
			face := f.(map[string]interface{})
			fmt.Printf("Recognized: %v\n", face["recognition_uidresult"])
		}
	}

	// --- Recognize using an io.Reader ---
	reader := strings.NewReader("") // placeholder; use a real image reader
	_ = reader
	// result, err = client.RecognizeFace(reader)

	// --- Validate (compare) two faces ---
	result, err = client.ValidateFaces("photo_a.jpg", "photo_b.jpg")
	if err != nil {
		log.Fatalf("ValidateFaces: %v", err)
	}
	fmt.Printf("Match: %v (score: %v)\n", result["match_result"], result["similarity_score"])

	// --- Analyze a face ---
	result, err = client.AnalyzeFace("face.jpg")
	if err != nil {
		log.Fatalf("AnalyzeFace: %v", err)
	}
	if faces, ok := result["faces"].([]interface{}); ok {
		for _, f := range faces {
			face := f.(map[string]interface{})
			fmt.Printf("Age: %v, Gender: %v\n", face["age"], face["gender"])
		}
	}

	// --- Passive liveness check ---
	result, err = client.CheckLiveness("selfie.jpg")
	if err != nil {
		log.Fatalf("CheckLiveness: %v", err)
	}
	fmt.Printf("Liveness: %v\n", result)

	// --- Active liveness flow ---
	challenge, err := client.RequestActiveLiveness("easy")
	if err != nil {
		log.Fatalf("RequestActiveLiveness: %v", err)
	}
	jobUUID := challenge["job_uuid"].(string)
	fmt.Printf("Job UUID: %s, Instructions: %v\n", jobUUID, challenge["instructions"])

	// After recording the user's video response:
	result, err = client.SubmitActiveLiveness(jobUUID, "response.mp4")
	if err != nil {
		log.Fatalf("SubmitActiveLiveness: %v", err)
	}
	fmt.Printf("Liveness passed: %v\n", result["passed"])

	// --- View database ---
	result, err = client.ViewDatabase()
	if err != nil {
		log.Fatalf("ViewDatabase: %v", err)
	}
	fmt.Printf("Registered faces: %v\n", result["face_count"])

	// --- Delete a face ---
	result, err = client.DeleteFace("employee_001")
	if err != nil {
		log.Fatalf("DeleteFace: %v", err)
	}
	fmt.Printf("Delete: %v\n", result["message"])

	// --- Reset database (use with caution!) ---
	// result, err = client.ResetDatabase()

	// --- Error handling ---
	_, err = client.RecognizeFace("nonexistent.jpg")
	if err != nil {
		var apiErr *arsaface.ARSAFaceError
		if errors.As(err, &apiErr) {
			fmt.Printf("API error [%d]: %s\n", apiErr.StatusCode, apiErr.Message)
			fmt.Printf("Full response: %v\n", apiErr.Response)
		} else {
			fmt.Printf("Other error: %v\n", err)
		}
	}
}
