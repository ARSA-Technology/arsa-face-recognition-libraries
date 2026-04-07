# ARSA Face Recognition - JavaScript/TypeScript Client

Official JavaScript/TypeScript client library for the [ARSA Face Recognition API](https://faceapi.arsa.technology).

## Installation

```bash
npm install arsa-face-recognition
```

## Quick Start

```js
const { ARSAFaceClient } = require("arsa-face-recognition");
// or: import { ARSAFaceClient } from "arsa-face-recognition";

const client = new ARSAFaceClient("your-api-key");

// Recognize a face
const result = await client.recognizeFace("photo.jpg");
console.log(result.faces);
```

Get your API key at [faceapi.arsa.technology/dashboard/api-key](https://faceapi.arsa.technology/dashboard/api-key).

## Image Input

All methods that accept images support three input types:

| Type         | Example                                  |
| ------------ | ---------------------------------------- |
| File path    | `"photo.jpg"`                            |
| Buffer       | `fs.readFileSync("photo.jpg")`           |
| ReadStream   | `fs.createReadStream("photo.jpg")`       |

## Method Reference

| Method | Description |
| ------ | ----------- |
| `registerFace(faceUid, image, additionalImages?)` | Register a face with a unique ID. Up to 3 additional images for better accuracy. |
| `recognizeFace(image)` | Recognize faces against your registered database. |
| `deleteFace(faceUid)` | Delete a registered face by UID. |
| `viewDatabase()` | List all registered face UIDs. |
| `resetDatabase()` | Delete **all** registered faces (irreversible). |
| `validateFaces(image1, image2)` | Compare two faces 1:1 and return match result + similarity score. |
| `analyzeFace(image)` | Estimate age, gender, and passive liveness for detected faces. |
| `checkLiveness(image)` | Passive liveness detection (real vs. spoof). |
| `requestActiveLiveness(difficulty?)` | Request an active liveness challenge (`"easy"`, `"medium"`, `"hard"`). |
| `submitActiveLiveness(jobUuid, video)` | Submit a video to complete an active liveness challenge. |

## Examples

### Register and Recognize

```js
// Register
await client.registerFace("employee_001", "john.jpg");

// Recognize
const result = await client.recognizeFace("unknown.jpg");
for (const face of result.faces) {
  console.log(`${face.recognition_uidresult} (${face.recognition_confidence})`);
}
```

### Face Verification (1:1)

```js
const result = await client.validateFaces("selfie.jpg", "id_photo.jpg");
console.log(`Match: ${result.match_result}, Score: ${result.similarity_score}`);
```

### Face Analytics

```js
const result = await client.analyzeFace("photo.jpg");
for (const face of result.faces) {
  console.log(`Age: ${face.age}, Gender: ${face.gender}`);
}
```

### Liveness Detection

```js
// Passive
const result = await client.checkLiveness("selfie.jpg");
console.log(result.faces[0].is_real_face);

// Active
const challenge = await client.requestActiveLiveness("easy");
console.log(challenge.instructions); // Show to user
const verification = await client.submitActiveLiveness(challenge.job_uuid, "recording.mp4");
console.log(verification.passed);
```

## Error Handling

```js
const { ARSAFaceClient, ARSAFaceError } = require("arsa-face-recognition");

const client = new ARSAFaceClient("your-api-key");

try {
  await client.recognizeFace("photo.jpg");
} catch (err) {
  if (err instanceof ARSAFaceError) {
    console.error(`Status: ${err.statusCode}`);
    console.error(`Message: ${err.message}`);
    console.error(`Response:`, err.response);
  } else {
    throw err;
  }
}
```

## Constructor Options

```js
const client = new ARSAFaceClient(
  "your-api-key",                          // required
  "https://faceapi.arsa.technology",       // base URL (default)
  120000                                   // timeout in ms (default: 120 000)
);
```

## Links

- [ARSA Face Recognition SaaS](https://faceapi.arsa.technology)
- [API Documentation](https://faceapi.arsa.technology/docs)
- [All Client Libraries](https://github.com/ARSA-Technology/arsa-face-recognition-libraries)
