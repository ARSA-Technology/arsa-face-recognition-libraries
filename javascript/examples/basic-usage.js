/**
 * Basic usage examples for ARSA Face Recognition API JavaScript client.
 *
 * Install first:  npm install arsa-face-recognition
 * Run:            node basic-usage.js
 */

const { ARSAFaceClient } = require("arsa-face-recognition");

// Initialize client with your API key
const client = new ARSAFaceClient("your-api-key-here");

async function main() {
  try {
    // --- Face Analytics (age, gender, liveness) ---
    const analytics = await client.analyzeFace("photo.jpg");
    for (const face of analytics.faces) {
      console.log(
        `Age: ${face.age}, Gender: ${face.gender}, Real: ${face.passive_liveness.is_real_face}`
      );
    }

    // --- Register a face ---
    const reg = await client.registerFace("employee_001", "john.jpg");
    console.log(reg.message); // "employee_001 registered successfully"

    // --- Recognize a face ---
    const rec = await client.recognizeFace("unknown.jpg");
    for (const face of rec.faces) {
      console.log(
        `Identity: ${face.recognition_uidresult} (confidence: ${face.recognition_confidence})`
      );
      console.log(`Age: ${face.age}, Gender: ${face.gender}`);
    }

    // --- Compare two faces (1:1 verification) ---
    const val = await client.validateFaces("selfie.jpg", "id_photo.jpg");
    console.log(`Match: ${val.match_result}, Score: ${val.similarity_score}`);

    // --- Check liveness ---
    const liveness = await client.checkLiveness("selfie.jpg");
    console.log(`Real face: ${liveness.faces[0].is_real_face}`);

    // --- View registered faces ---
    const db = await client.viewDatabase();
    console.log(`Registered faces: ${db.face_ids}`);

    // --- Delete a face ---
    await client.deleteFace("employee_001");

    // --- Reset entire database ---
    // await client.resetDatabase(); // Uncomment to delete ALL faces
  } catch (err) {
    if (err.name === "ARSAFaceError") {
      console.error(`API error [${err.statusCode}]: ${err.message}`);
    } else {
      console.error(err);
    }
  }
}

main();
