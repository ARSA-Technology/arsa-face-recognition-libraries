# ARSA Face Recognition - Ruby Client Library

Official Ruby client library for the [ARSA Face Recognition API](https://faceapi.arsa.technology). Provides face recognition, face verification, face liveness detection, and face analytics.

## Installation

```bash
gem install arsa-face-recognition
```

Or add to your Gemfile:

```ruby
gem "arsa-face-recognition"
```

## Quick Start

```ruby
require "arsa_face_recognition"

client = ARSAFaceRecognition::Client.new("your-api-key")

# Recognize a face
result = client.recognize_face("photo.jpg")
puts result["faces"]

# Register a face
client.register_face("employee_001", "photo.jpg")

# Compare two faces
match = client.validate_faces("face1.jpg", "face2.jpg")
puts match["similarity_score"]
```

## Configuration

```ruby
# Custom base URL and timeout
client = ARSAFaceRecognition::Client.new(
  "your-api-key",
  base_url: "https://your-custom-endpoint.com",
  timeout: 60
)
```

## Image Input Types

All image parameters accept:
- **`String`** - File path (e.g., `"photo.jpg"`)
- **`IO`** - Any object that responds to `#read` (e.g., `File.open("photo.jpg")`)

## Method Reference

### Face Recognition

| Method | Description |
|--------|-------------|
| `register_face(face_uid, image, additional_images:)` | Register a new face with a unique ID |
| `recognize_face(image)` | Recognize faces against your database |
| `delete_face(face_uid)` | Delete a registered face by UID |
| `view_database` | List all registered face UIDs |
| `reset_database` | Delete all registered faces |
| `validate_faces(image1, image2)` | Compare two faces (1:1 verification) |

### Face Analytics

| Method | Description |
|--------|-------------|
| `analyze_face(image)` | Analyze face attributes (age, gender, etc.) |

### Liveness Detection

| Method | Description |
|--------|-------------|
| `check_liveness(image)` | Passive liveness check (real vs spoof) |
| `request_active_liveness(difficulty:)` | Request active liveness challenge |
| `submit_active_liveness(job_uuid, video)` | Submit video for active liveness |

## Error Handling

```ruby
begin
  result = client.recognize_face("photo.jpg")
rescue ARSAFaceRecognition::ARSAFaceError => e
  puts "API Error #{e.status_code}: #{e.message}"
rescue Errno::ENOENT => e
  puts "File error: #{e.message}"
end
```

## License

MIT License. See [LICENSE](../LICENSE) for details.

## Links

- [API Documentation](https://faceapi.arsa.technology)
- [Dashboard / API Key](https://faceapi.arsa.technology/dashboard/api-key)
