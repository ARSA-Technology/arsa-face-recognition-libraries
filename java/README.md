# ARSA Face Recognition - Java Client Library

Official Java client library for the [ARSA Face Recognition API](https://faceapi.arsa.technology). Provides face recognition, 1:1 verification, liveness detection, and face analytics.

## Requirements

- Java 11 or higher
- Maven or Gradle

## Installation

### Maven

Add the following dependency to your `pom.xml`:

```xml
<dependency>
    <groupId>technology.arsa</groupId>
    <artifactId>arsa-face-recognition</artifactId>
    <version>1.0.0</version>
</dependency>
```

### Gradle

```groovy
implementation 'technology.arsa:arsa-face-recognition:1.0.0'
```

## Quick Start

```java
import technology.arsa.face.ARSAFaceClient;
import technology.arsa.face.ARSAFaceException;

import java.util.Map;

public class Example {
    public static void main(String[] args) {
        // Create a client with your API key
        ARSAFaceClient client = new ARSAFaceClient("your-api-key");

        // Register a face
        Map<String, Object> result = client.registerFace("employee_001", "photo.jpg");
        System.out.println(result);

        // Recognize faces
        Map<String, Object> recognition = client.recognizeFace("unknown.jpg");
        System.out.println(recognition);

        // Close when done
        client.close();
    }
}
```

### Using try-with-resources

`ARSAFaceClient` implements `AutoCloseable`, so you can use it with try-with-resources:

```java
try (ARSAFaceClient client = new ARSAFaceClient("your-api-key")) {
    Map<String, Object> result = client.recognizeFace("photo.jpg");
    System.out.println(result);
}
```

## Image Input Types

All methods that accept images support the following types:

| Type          | Description                  |
|---------------|------------------------------|
| `String`      | File path (e.g., "photo.jpg")|
| `byte[]`      | Raw image bytes              |
| `File`        | A `java.io.File` reference   |
| `InputStream` | A stream of image bytes      |

## Method Reference

### Face Recognition

#### `registerFace(String faceUid, Object image, Object... additionalImages)`

Register a new face with a unique identifier. Provide up to 3 additional images for better accuracy.

```java
// Single image
client.registerFace("emp_001", "photo.jpg");

// With additional images for better accuracy
client.registerFace("emp_001", "front.jpg", "left.jpg", "right.jpg");

// Using byte arrays
byte[] imageBytes = Files.readAllBytes(Path.of("photo.jpg"));
client.registerFace("emp_001", imageBytes);
```

#### `recognizeFace(Object image)`

Recognize faces in an image against your registered database.

```java
Map<String, Object> result = client.recognizeFace("photo.jpg");
// {"status": "success", "faces": [...], "latency_ms": ...}
```

#### `deleteFace(String faceUid)`

Delete a registered face by its UID.

```java
client.deleteFace("emp_001");
```

#### `viewDatabase()`

List all registered face UIDs.

```java
Map<String, Object> db = client.viewDatabase();
// {"status": "success", "face_count": 5, "face_ids": [...]}
```

#### `resetDatabase()`

Delete ALL registered faces. This cannot be undone.

```java
client.resetDatabase();
```

#### `validateFaces(Object image1, Object image2)`

Compare two face images for 1:1 verification.

```java
Map<String, Object> result = client.validateFaces("photo1.jpg", "photo2.jpg");
// {"status": "success", "match_result": true, "similarity_score": 0.95, ...}
```

### Face Analytics

#### `analyzeFace(Object image)`

Analyze faces for age, gender, and other attributes.

```java
Map<String, Object> result = client.analyzeFace("photo.jpg");
// {"status": "success", "face_count": 1, "faces": [{age, gender, ...}], ...}
```

### Liveness Detection

#### `checkLiveness(Object image)`

Passive liveness detection -- check if a face image is real or a spoof.

```java
Map<String, Object> result = client.checkLiveness("photo.jpg");
// {"status": "success", "faces": [{is_real_face, liveness_confidence, ...}], ...}
```

#### `requestActiveLiveness(String difficulty)`

Request an active liveness challenge with head movement instructions.

```java
Map<String, Object> challenge = client.requestActiveLiveness("easy");
String jobUuid = (String) challenge.get("job_uuid");
// Follow the instructions in challenge.get("instructions")
```

Difficulty levels: `"easy"` (1 movement), `"medium"` (2 movements), `"hard"` (3-4 movements).

#### `submitActiveLiveness(String jobUuid, Object video)`

Submit a video for active liveness verification.

```java
Map<String, Object> result = client.submitActiveLiveness(jobUuid, "recording.mp4");
// {"status": "success", "passed": true, "movement_check": {...}, ...}
```

## Error Handling

All API errors throw `ARSAFaceException`, which provides the HTTP status code, message, and full response:

```java
try {
    client.recognizeFace("photo.jpg");
} catch (ARSAFaceException e) {
    System.out.println("Status code: " + e.getStatusCode());
    System.out.println("Message: " + e.getMessage());
    System.out.println("Response: " + e.getResponse());
}
```

File-related errors throw `ARSAFaceClient.FileNotFoundException` if the specified file path does not exist.

## Custom Base URL

For self-hosted or alternative deployments:

```java
ARSAFaceClient client = new ARSAFaceClient("your-api-key", "https://your-server.com");
```

## Links

- [API Documentation](https://faceapi.arsa.technology/docs)
- [Get API Key](https://faceapi.arsa.technology/dashboard/api-key)
- [ARSA Technology](https://arsa.technology)
