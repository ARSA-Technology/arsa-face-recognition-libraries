# ARSA Face Recognition — PHP Client

[![PHP](https://img.shields.io/badge/PHP-8.0+-purple.svg)](https://www.php.net/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](../LICENSE)

Official PHP client for the **[ARSA Face Recognition API](https://faceapi.arsa.technology)** — face detection, recognition, verification, liveness detection, and age/gender estimation.

> **Get your free API key** at [faceapi.arsa.technology](https://faceapi.arsa.technology/auth/register) — 100 API calls/month included.

## Installation

```bash
composer require arsa/face-recognition
```

**Requirements:** PHP 8.0+, ext-curl, ext-json.

## Quick Start

```php
<?php

require_once 'vendor/autoload.php';

use ARSA\FaceRecognition\ARSAFaceClient;

$client = new ARSAFaceClient('your-api-key');

// Recognize a face
$result = $client->recognizeFace('photo.jpg');
echo $result['faces'][0]['recognition_uidresult'];

// Analyze age & gender
$result = $client->analyzeFace('photo.jpg');
echo "Age: {$result['faces'][0]['age']}, Gender: {$result['faces'][0]['gender']}";

// Verify two faces match
$result = $client->validateFaces('selfie.jpg', 'id_photo.jpg');
echo "Match: " . ($result['match_result'] ? 'Yes' : 'No') . ", Score: {$result['similarity_score']}";
```

## Method Reference

### Constructor

```php
$client = new ARSAFaceClient(
    apiKey: 'your-api-key',
    baseUrl: 'https://faceapi.arsa.technology', // optional
    timeout: 120,                                // optional, seconds
);
```

### Face Recognition

| Method | Description |
|--------|-------------|
| `registerFace(string $faceUid, string $image, array $additionalImages = [])` | Register a face with a unique ID. Up to 3 additional images for better accuracy. |
| `recognizeFace(string $image)` | Recognize faces against your registered database (1:N search). |
| `deleteFace(string $faceUid)` | Delete a registered face by UID. |
| `viewDatabase()` | List all registered face UIDs. |
| `resetDatabase()` | Delete **all** registered faces (cannot be undone). |
| `validateFaces(string $image1, string $image2)` | Compare two faces — 1:1 verification. |

### Face Analytics

| Method | Description |
|--------|-------------|
| `analyzeFace(string $image)` | Estimate age, gender, and liveness for all faces in the image. |

### Liveness Detection

| Method | Description |
|--------|-------------|
| `checkLiveness(string $image)` | Passive liveness — detect spoofs (photos, screens, masks). |
| `requestActiveLiveness(string $difficulty = 'easy')` | Request an active liveness challenge. Difficulty: `easy`, `medium`, or `hard`. |
| `submitActiveLiveness(string $jobUuid, string $video)` | Submit a video response for active liveness verification. |

### Image Input

All image parameters accept either:

- **File path** (string) — path to an image file on disk (e.g., `'photo.jpg'`)
- **Raw bytes** (string) — binary image content (e.g., from `file_get_contents()`)

```php
// From file path
$result = $client->recognizeFace('/path/to/photo.jpg');

// From raw bytes
$imageBytes = file_get_contents('https://example.com/photo.jpg');
$result = $client->recognizeFace($imageBytes);
```

## Error Handling

All methods throw `ARSAFaceException` on API errors:

```php
use ARSA\FaceRecognition\ARSAFaceException;

try {
    $result = $client->recognizeFace('photo.jpg');
} catch (ARSAFaceException $e) {
    echo $e->getStatusCode(); // HTTP status code (e.g., 401, 422)
    echo $e->getMessage();    // "[401] Invalid API key"
    print_r($e->getResponse()); // Full response body as array
}
```

### Common Error Codes

| Code | Meaning |
|------|---------|
| 401  | Invalid or missing API key |
| 404  | Face UID not found |
| 422  | Invalid input (no face detected, bad file format) |
| 429  | Rate limit exceeded |
| 500  | Server error |

## Active Liveness Example

```php
// Step 1: Request a challenge
$challenge = $client->requestActiveLiveness('medium');
echo "Job UUID: {$challenge['job_uuid']}\n";
echo "Instructions: " . implode(', ', $challenge['instructions']) . "\n";

// Step 2: Record video following the instructions, then submit
$result = $client->submitActiveLiveness($challenge['job_uuid'], 'response.mp4');
echo "Passed: " . ($result['passed'] ? 'Yes' : 'No') . "\n";
```

## Links

- [API Documentation](https://faceapi.arsa.technology/docs) — Full endpoint reference
- [Dashboard](https://faceapi.arsa.technology/dashboard) — Manage your API key and usage
- [Pricing](https://faceapi.arsa.technology/pricing) — Free tier + paid plans
- [All Client Libraries](https://github.com/ARSA-Technology/arsa-face-recognition-libraries) — Python, JavaScript, PHP, Go, Java, C#, Ruby, Dart

## License

MIT — see [LICENSE](../LICENSE) for details.

---

Built by **[ARSA Technology](https://arsa.technology)** — Face Recognition, Liveness Detection, and Biometric AI.
