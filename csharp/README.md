# ARSA Face Recognition - .NET Client Library

Official .NET client library for the [ARSA Face Recognition API](https://faceapi.arsa.technology). Provides face recognition, face verification, face liveness detection, and face analytics.

## Installation

```bash
dotnet add package ARSAFaceRecognition
```

## Quick Start

```csharp
using ARSAFaceRecognition;

var client = new ARSAFaceClient("your-api-key");

// Recognize a face
var result = await client.RecognizeFaceAsync("photo.jpg");
Console.WriteLine(result["faces"]);

// Register a face
await client.RegisterFaceAsync("employee_001", "photo.jpg");

// Compare two faces
var match = await client.ValidateFacesAsync("face1.jpg", "face2.jpg");
Console.WriteLine(match["similarity_score"]);
```

## Configuration

```csharp
// Custom base URL and timeout
var client = new ARSAFaceClient(
    apiKey: "your-api-key",
    baseUrl: "https://your-custom-endpoint.com",
    timeoutSeconds: 60
);

// Use your own HttpClient
var httpClient = new HttpClient();
var client = new ARSAFaceClient("your-api-key", httpClient: httpClient);
```

## Image Input Types

All image parameters accept:
- **`string`** - File path (e.g., `"photo.jpg"`)
- **`byte[]`** - Raw image bytes
- **`Stream`** - Any readable stream

## Method Reference

### Face Recognition

| Method | Description |
|--------|-------------|
| `RegisterFaceAsync(faceUid, image, additionalImages?)` | Register a new face with a unique ID |
| `RecognizeFaceAsync(image)` | Recognize faces against your database |
| `DeleteFaceAsync(faceUid)` | Delete a registered face by UID |
| `ViewDatabaseAsync()` | List all registered face UIDs |
| `ResetDatabaseAsync()` | Delete all registered faces |
| `ValidateFacesAsync(image1, image2)` | Compare two faces (1:1 verification) |

### Face Analytics

| Method | Description |
|--------|-------------|
| `AnalyzeFaceAsync(image)` | Analyze face attributes (age, gender, etc.) |

### Liveness Detection

| Method | Description |
|--------|-------------|
| `CheckLivenessAsync(image)` | Passive liveness check (real vs spoof) |
| `RequestActiveLivenessAsync(difficulty?)` | Request active liveness challenge |
| `SubmitActiveLivenessAsync(jobUuid, video)` | Submit video for active liveness |

## Error Handling

```csharp
try
{
    var result = await client.RecognizeFaceAsync("photo.jpg");
}
catch (ARSAFaceException ex)
{
    Console.WriteLine($"API Error {ex.StatusCode}: {ex.Message}");
}
catch (FileNotFoundException ex)
{
    Console.WriteLine($"File error: {ex.Message}");
}
```

## License

MIT License. See [LICENSE](../LICENSE) for details.

## Links

- [API Documentation](https://faceapi.arsa.technology)
- [Dashboard / API Key](https://faceapi.arsa.technology/dashboard/api-key)
