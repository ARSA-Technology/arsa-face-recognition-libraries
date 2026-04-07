/**
 * ARSA Face Recognition — KYC Verification Example (Node.js)
 *
 * Verifies a customer's identity by:
 * 1. Comparing selfie with ID photo (1:1 verification)
 * 2. Checking liveness to prevent spoofing
 * 3. Estimating age for age-restricted services
 *
 * Usage:
 *   npm install arsa-face-recognition
 *   ARSA_API_KEY=your-key node index.js
 */

const { ARSAFaceClient } = require("arsa-face-recognition");

const API_KEY = process.env.ARSA_API_KEY || "your-api-key-here";
const client = new ARSAFaceClient(API_KEY);

async function verifyIdentity(selfiePath, idPhotoPath) {
  console.log("=== KYC Identity Verification ===\n");
  const results = { passed: true, checks: {} };

  // Step 1: Liveness check — is this a real person?
  console.log("1. Checking liveness...");
  try {
    const liveness = await client.checkLiveness(selfiePath);
    const face = liveness.faces[0];
    const isReal = face.is_real_face;
    const confidence = face.liveness_confidence;

    results.checks.liveness = { passed: isReal, confidence };
    console.log(`   Real face: ${isReal} (confidence: ${confidence})`);

    if (!isReal) {
      results.passed = false;
      console.log("   FAILED: Possible spoof detected.\n");
      return results;
    }
  } catch (err) {
    console.log(`   ERROR: ${err.message}`);
    results.passed = false;
    return results;
  }

  // Step 2: Face verification — does selfie match ID photo?
  console.log("2. Comparing selfie with ID photo...");
  try {
    const verification = await client.validateFaces(selfiePath, idPhotoPath);
    const match = verification.match_result;
    const score = verification.similarity_score;

    results.checks.verification = { passed: match, similarity: score };
    console.log(`   Match: ${match} (similarity: ${score})`);

    if (!match) {
      results.passed = false;
      console.log("   FAILED: Faces do not match.\n");
      return results;
    }
  } catch (err) {
    console.log(`   ERROR: ${err.message}`);
    results.passed = false;
    return results;
  }

  // Step 3: Age estimation — for age-restricted services
  console.log("3. Estimating age...");
  try {
    const analytics = await client.analyzeFace(selfiePath);
    const face = analytics.faces[0];

    results.checks.age = { estimated_age: face.age, gender: face.gender };
    console.log(`   Age: ${face.age}, Gender: ${face.gender}`);
  } catch (err) {
    console.log(`   Age check skipped: ${err.message}`);
  }

  // Final result
  console.log(`\nVerification ${results.passed ? "PASSED" : "FAILED"}`);
  return results;
}

// Run example
verifyIdentity("selfie.jpg", "id_photo.jpg").catch(console.error);
