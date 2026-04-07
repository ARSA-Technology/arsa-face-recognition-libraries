# ARSA Face Recognition - Dart Client Library

Official Dart client library for the [ARSA Face Recognition API](https://faceapi.arsa.technology). Provides face recognition, face verification, face liveness detection, and face analytics.

## Installation

Add to your `pubspec.yaml`:

```yaml
dependencies:
  arsa_face_recognition: ^1.0.0
```

Then run:

```bash
dart pub get
```

## Quick Start

```dart
import 'package:arsa_face_recognition/arsa_face_recognition.dart';

void main() async {
  final client = ARSAFaceClient('your-api-key');

  // Recognize a face
  final result = await client.recognizeFace('photo.jpg');
  print(result['faces']);

  // Register a face
  await client.registerFace('employee_001', 'photo.jpg');

  // Compare two faces
  final match = await client.validateFaces('face1.jpg', 'face2.jpg');
  print(match['similarity_score']);

  client.dispose();
}
```

## Configuration

```dart
// Custom base URL
final client = ARSAFaceClient(
  'your-api-key',
  baseUrl: 'https://your-custom-endpoint.com',
);

// Use your own HTTP client
import 'package:http/http.dart' as http;

final httpClient = http.Client();
final client = ARSAFaceClient('your-api-key', client: httpClient);
```

## Image Input Types

All image parameters accept:
- **`String`** - File path (e.g., `'photo.jpg'`)
- **`List<int>`** - Raw image bytes

## Method Reference

### Face Recognition

| Method | Description |
|--------|-------------|
| `registerFace(faceUid, image, {additionalImages})` | Register a new face with a unique ID |
| `recognizeFace(image)` | Recognize faces against your database |
| `deleteFace(faceUid)` | Delete a registered face by UID |
| `viewDatabase()` | List all registered face UIDs |
| `resetDatabase()` | Delete all registered faces |
| `validateFaces(image1, image2)` | Compare two faces (1:1 verification) |

### Face Analytics

| Method | Description |
|--------|-------------|
| `analyzeFace(image)` | Analyze face attributes (age, gender, etc.) |

### Liveness Detection

| Method | Description |
|--------|-------------|
| `checkLiveness(image)` | Passive liveness check (real vs spoof) |
| `requestActiveLiveness({difficulty})` | Request active liveness challenge |
| `submitActiveLiveness(jobUuid, video)` | Submit video for active liveness |

## Error Handling

```dart
try {
  final result = await client.recognizeFace('photo.jpg');
} on ARSAFaceException catch (e) {
  print('API Error ${e.statusCode}: ${e.message}');
} on FileSystemException catch (e) {
  print('File error: ${e.message}');
}
```

## License

MIT License. See [LICENSE](../LICENSE) for details.

## Links

- [API Documentation](https://faceapi.arsa.technology)
- [Dashboard / API Key](https://faceapi.arsa.technology/dashboard/api-key)
