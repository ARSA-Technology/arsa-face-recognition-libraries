# ARSA Face Recognition - Go Client

Official Go client library for the [ARSA Face Recognition API](https://faceapi.arsa.technology).

## Installation

```bash
go get github.com/ARSA-Technology/arsa-face-recognition-go
```

Requires Go 1.21 or later.

## Quick Start

```go
package main

import (
    "fmt"
    "log"

    arsaface "github.com/ARSA-Technology/arsa-face-recognition-go"
)

func main() {
    client := arsaface.NewClient("your-api-key")

    // Recognize a face
    result, err := client.RecognizeFace("photo.jpg")
    if err != nil {
        log.Fatal(err)
    }
    fmt.Println(result)
}
```

## Client Options

```go
// Custom base URL
client := arsaface.NewClient("your-api-key",
    arsaface.WithBaseURL("https://custom-url.example.com"),
)

// Custom timeout
client := arsaface.NewClient("your-api-key",
    arsaface.WithTimeout(60 * time.Second),
)

// Custom HTTP client
client := arsaface.NewClient("your-api-key",
    arsaface.WithHTTPClient(&http.Client{
        Transport: customTransport,
    }),
)
```

## Image Input

All methods that accept images support two input types:

- **File path** (`string`): path to an image file on disk
- **`io.Reader`**: any reader, such as `*os.File`, `*bytes.Reader`, or an HTTP response body

```go
// From file path
result, err := client.RecognizeFace("photo.jpg")

// From io.Reader
f, _ := os.Open("photo.jpg")
defer f.Close()
result, err := client.RecognizeFace(f)
```

## Method Reference

### Face Recognition

| Method | Description |
|--------|-------------|
| `RegisterFace(faceUID, image, ...additionalImages)` | Register a face with a unique ID. Up to 3 additional images for better accuracy. |
| `RecognizeFace(image)` | Identify faces against the registered database. |
| `DeleteFace(faceUID)` | Remove a registered face by UID. |
| `ViewDatabase()` | List all registered face UIDs. |
| `ResetDatabase()` | Delete ALL registered faces (irreversible). |
| `ValidateFaces(image1, image2)` | Compare two faces 1:1 and get a similarity score. |

### Face Analytics

| Method | Description |
|--------|-------------|
| `AnalyzeFace(image)` | Analyze faces for age, gender, and other attributes. |

### Liveness Detection

| Method | Description |
|--------|-------------|
| `CheckLiveness(image)` | Passive liveness check (real vs. spoof). |
| `RequestActiveLiveness(difficulty)` | Request an active liveness challenge ("easy", "medium", "hard"). |
| `SubmitActiveLiveness(jobUUID, video)` | Submit a video response for active liveness verification. |

## Error Handling

API errors are returned as `*arsaface.ARSAFaceError`, which includes the HTTP status code, message, and full response body.

```go
import "errors"

result, err := client.RecognizeFace("photo.jpg")
if err != nil {
    var apiErr *arsaface.ARSAFaceError
    if errors.As(err, &apiErr) {
        fmt.Printf("Status %d: %s\n", apiErr.StatusCode, apiErr.Message)
        fmt.Printf("Response: %v\n", apiErr.Response)
    } else {
        // Network error, file not found, etc.
        fmt.Printf("Error: %v\n", err)
    }
}
```

## Links

- [API Documentation](https://faceapi.arsa.technology/documentation)
- [Dashboard & API Keys](https://faceapi.arsa.technology/dashboard/api-key)
- [ARSA Technology](https://arsa.technology)

## License

See [LICENSE](LICENSE) for details.
