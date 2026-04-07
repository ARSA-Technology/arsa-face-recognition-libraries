# ARSA Face Recognition API — Official Client Libraries

[![Python](https://img.shields.io/badge/Python-3.7+-blue.svg)](./python)
[![JavaScript](https://img.shields.io/badge/JavaScript-TypeScript-yellow.svg)](./javascript)
[![PHP](https://img.shields.io/badge/PHP-8.0+-purple.svg)](./php)
[![Go](https://img.shields.io/badge/Go-1.21+-cyan.svg)](./go)
[![Java](https://img.shields.io/badge/Java-11+-red.svg)](./java)
[![C#](https://img.shields.io/badge/C%23-.NET%206+-green.svg)](./csharp)
[![Ruby](https://img.shields.io/badge/Ruby-3.0+-red.svg)](./ruby)
[![Dart](https://img.shields.io/badge/Dart-Flutter-blue.svg)](./dart)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)

Official client libraries for the **[ARSA Face Recognition API](https://faceapi.arsa.technology)** — a production-grade REST API for face detection, face recognition, face verification, liveness detection, and age/gender estimation.

> **Get your free API key** at [faceapi.arsa.technology](https://faceapi.arsa.technology/auth/register) — 100 API calls/month included.

## Features

| Feature | Endpoint | Description |
|---------|----------|-------------|
| **Face Recognition (1:N)** | `POST /face_recognition/recognize_face` | Search a face against your registered database |
| **Face Verification (1:1)** | `POST /face_recognition/validate_faces` | Compare two faces to check if they match |
| **Face Registration** | `POST /face_recognition/register_face` | Register a face with a unique ID |
| **Face Analytics** | `POST /face_analytics` | Estimate age, gender, and liveness |
| **Passive Liveness** | `POST /face_liveness` | Detect spoofs (photos, screens, masks) |
| **Active Liveness** | `POST /face_liveness_active/request` | Challenge-response head movement verification |
| **Database Management** | `GET /view_db`, `DELETE /delete_face`, `DELETE /reset_db` | Manage registered faces |

## Quick Start

### Python

```bash
pip install arsa-face-recognition
```

```python
from arsa_face_recognition import ARSAFaceClient

client = ARSAFaceClient("your-api-key")

# Recognize a face
result = client.recognize_face("photo.jpg")
print(result["faces"][0]["recognition_uidresult"])

# Analyze age & gender
result = client.analyze_face("photo.jpg")
print(f"Age: {result['faces'][0]['age']}, Gender: {result['faces'][0]['gender']}")

# Verify two faces match
result = client.validate_faces("selfie.jpg", "id_photo.jpg")
print(f"Match: {result['match_result']}, Score: {result['similarity_score']}")
```

### JavaScript / TypeScript

```bash
npm install arsa-face-recognition
```

```javascript
const { ARSAFaceClient } = require("arsa-face-recognition");

const client = new ARSAFaceClient("your-api-key");

// Recognize a face
const result = await client.recognizeFace("photo.jpg");
console.log(result.faces[0].recognition_uidresult);

// Analyze age & gender
const analytics = await client.analyzeFace("photo.jpg");
console.log(`Age: ${analytics.faces[0].age}, Gender: ${analytics.faces[0].gender}`);
```

### PHP

```bash
composer require arsa/face-recognition
```

```php
use ARSA\FaceRecognition\ARSAFaceClient;

$client = new ARSAFaceClient("your-api-key");

$result = $client->recognizeFace("photo.jpg");
echo $result["faces"][0]["recognition_uidresult"];
```

### Go

```bash
go get github.com/ARSA-Technology/arsa-face-recognition-go
```

```go
client := arsaface.NewClient("your-api-key")
result, _ := client.RecognizeFace("photo.jpg")
fmt.Println(result["faces"])
```

### Java

```xml
<dependency>
    <groupId>technology.arsa</groupId>
    <artifactId>arsa-face-recognition</artifactId>
    <version>1.0.0</version>
</dependency>
```

```java
ARSAFaceClient client = new ARSAFaceClient("your-api-key");
Map<String, Object> result = client.recognizeFace("photo.jpg");
```

### C# / .NET

```bash
dotnet add package ARSAFaceRecognition
```

```csharp
var client = new ARSAFaceClient("your-api-key");
var result = await client.RecognizeFaceAsync("photo.jpg");
```

### Ruby

```bash
gem install arsa-face-recognition
```

```ruby
client = ARSAFaceRecognition::Client.new("your-api-key")
result = client.recognize_face("photo.jpg")
```

### Dart / Flutter

```yaml
dependencies:
  arsa_face_recognition: ^1.0.0
```

```dart
final client = ARSAFaceClient("your-api-key");
final result = await client.recognizeFace("photo.jpg");
```

## API Reference

All libraries provide the same methods:

| Method | Description |
|--------|-------------|
| `register_face(uid, image)` | Register a face with a unique ID |
| `recognize_face(image)` | Recognize faces against your database (1:N) |
| `delete_face(uid)` | Delete a registered face |
| `view_database()` | List all registered face IDs |
| `reset_database()` | Delete all registered faces |
| `validate_faces(image1, image2)` | Compare two faces (1:1 verification) |
| `analyze_face(image)` | Get age, gender, and liveness analysis |
| `check_liveness(image)` | Passive liveness detection (anti-spoofing) |
| `request_active_liveness(difficulty)` | Get head movement challenge instructions |
| `submit_active_liveness(job_uuid, video)` | Submit video for active liveness check |

## Example Projects

| Project | Language | Description |
|---------|----------|-------------|
| [Attendance System](./examples/attendance-system/) | Python | Register employees, recognize at check-in |
| [KYC Verification](./examples/kyc-verification/) | Node.js | ID + selfie verification with liveness |
| [Face Login](./examples/face-login/) | JavaScript | Webcam-based face recognition login |

## Authentication

All API calls require an API key passed in the `x-key-secret` header. Get your free key at:

**[faceapi.arsa.technology/auth/register](https://faceapi.arsa.technology/auth/register)**

## Resources

- **[API Documentation](https://faceapi.arsa.technology/docs)** — Full endpoint reference
- **[Pricing](https://faceapi.arsa.technology/pricing)** — Free tier + paid plans
- **[Blog](https://faceapi.arsa.technology/blog)** — Tutorials, use cases, and guides
- **[Dashboard](https://faceapi.arsa.technology/dashboard)** — Manage your API key and usage

## License

MIT — see [LICENSE](./LICENSE) for details.

---

Built by **[ARSA Technology](https://arsa.technology)** — Face Recognition, Liveness Detection, and Biometric AI.
