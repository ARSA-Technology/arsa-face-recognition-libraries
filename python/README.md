# ARSA Face Recognition — Python Client

[![PyPI](https://img.shields.io/pypi/v/arsa-face-recognition.svg)](https://pypi.org/project/arsa-face-recognition/)
[![Python](https://img.shields.io/badge/Python-3.7+-blue.svg)](https://python.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](../LICENSE)

Official Python client for the **[ARSA Face Recognition API](https://faceapi.arsa.technology)** — face detection, recognition, verification, liveness detection, and age/gender estimation.

## Installation

```bash
pip install arsa-face-recognition
```

## Quick Start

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

## Image Input

All methods that accept images support multiple input types:

| Type | Example |
|------|---------|
| File path | `client.recognize_face("photo.jpg")` |
| Bytes | `client.recognize_face(image_bytes)` |
| File object | `client.recognize_face(open("photo.jpg", "rb"))` |

## API Reference

### Constructor

```python
client = ARSAFaceClient(
    api_key="your-api-key",
    base_url="https://faceapi.arsa.technology",  # optional
    timeout=120  # optional, seconds
)
```

### Methods

| Method | Description |
|--------|-------------|
| `register_face(face_uid, image, additional_images=[])` | Register a face with a unique ID |
| `recognize_face(image)` | Recognize faces against your database (1:N) |
| `delete_face(face_uid)` | Delete a registered face |
| `view_database()` | List all registered face IDs |
| `reset_database()` | Delete all registered faces |
| `validate_faces(image1, image2)` | Compare two faces (1:1 verification) |
| `analyze_face(image)` | Get age, gender, and liveness analysis |
| `check_liveness(image)` | Passive liveness detection (anti-spoofing) |
| `request_active_liveness(difficulty)` | Get head movement challenge |
| `submit_active_liveness(job_uuid, video)` | Submit video for active liveness |

### Face Recognition

```python
# Register a face
result = client.register_face("employee_001", "john.jpg")
# With additional images for better accuracy
result = client.register_face("employee_001", "john1.jpg", ["john2.jpg", "john3.jpg"])

# Recognize faces (1:N search)
result = client.recognize_face("unknown.jpg")
for face in result["faces"]:
    print(f"{face['recognition_uidresult']} ({face['recognition_confidence']})")

# Delete a face
client.delete_face("employee_001")

# View all registered faces
result = client.view_database()
print(result["face_ids"])

# Reset entire database
client.reset_database()
```

### Face Verification

```python
result = client.validate_faces("selfie.jpg", "id_photo.jpg")
print(f"Match: {result['match_result']}")
print(f"Score: {result['similarity_score']}")
```

### Face Analytics

```python
result = client.analyze_face("photo.jpg")
for face in result["faces"]:
    print(f"Age: {face['age']}, Gender: {face['gender']}")
    print(f"Real face: {face['passive_liveness']['is_real_face']}")
```

### Liveness Detection

```python
# Passive liveness
result = client.check_liveness("selfie.jpg")
print(f"Real: {result['faces'][0]['is_real_face']}")

# Active liveness (challenge-response)
challenge = client.request_active_liveness("easy")
print(f"Instructions: {challenge['instructions']}")

# After recording video following instructions:
result = client.submit_active_liveness(challenge["job_uuid"], "response.mp4")
print(f"Passed: {result['passed']}")
```

## Error Handling

```python
from arsa_face_recognition import ARSAFaceClient, ARSAFaceError

client = ARSAFaceClient("your-api-key")

try:
    result = client.recognize_face("photo.jpg")
except ARSAFaceError as e:
    print(f"Error {e.status_code}: {e.message}")
    print(e.response)  # Full error response dict
except FileNotFoundError:
    print("Image file not found")
```

## Resources

- **[API Documentation](https://faceapi.arsa.technology/docs)** — Full endpoint reference
- **[Get API Key](https://faceapi.arsa.technology/auth/register)** — Free tier: 100 calls/month
- **[All Libraries](../)** — Python, JavaScript, PHP, Go, Java, C#, Ruby, Dart

## License

MIT — see [LICENSE](../LICENSE) for details.
