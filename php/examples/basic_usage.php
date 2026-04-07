<?php

/**
 * Basic usage examples for ARSA Face Recognition API PHP client.
 *
 * Install:   composer require arsa/face-recognition
 * API docs:  https://faceapi.arsa.technology/docs
 * Dashboard: https://faceapi.arsa.technology/dashboard/api-key
 */

require_once __DIR__ . '/../vendor/autoload.php';

use ARSA\FaceRecognition\ARSAFaceClient;
use ARSA\FaceRecognition\ARSAFaceException;

// Initialize client with your API key
$client = new ARSAFaceClient('your-api-key-here');

try {
    // --- Face Analytics (age, gender, liveness) ---
    $result = $client->analyzeFace('photo.jpg');
    foreach ($result['faces'] as $face) {
        echo "Age: {$face['age']}, Gender: {$face['gender']}, Real: " .
            ($face['passive_liveness']['is_real_face'] ? 'true' : 'false') . "\n";
    }

    // --- Register a face ---
    $result = $client->registerFace('employee_001', 'john.jpg');
    echo $result['message'] . "\n"; // "employee_001 registered successfully"

    // --- Recognize a face ---
    $result = $client->recognizeFace('unknown.jpg');
    foreach ($result['faces'] as $face) {
        echo "Identity: {$face['recognition_uidresult']} (confidence: {$face['recognition_confidence']})\n";
        echo "Age: {$face['age']}, Gender: {$face['gender']}\n";
    }

    // --- Compare two faces (1:1 verification) ---
    $result = $client->validateFaces('selfie.jpg', 'id_photo.jpg');
    echo "Match: " . ($result['match_result'] ? 'true' : 'false') .
        ", Score: {$result['similarity_score']}\n";

    // --- Check liveness ---
    $result = $client->checkLiveness('selfie.jpg');
    echo "Real face: " . ($result['faces'][0]['is_real_face'] ? 'true' : 'false') . "\n";

    // --- View registered faces ---
    $result = $client->viewDatabase();
    echo "Registered faces: " . implode(', ', $result['face_ids']) . "\n";

    // --- Delete a face ---
    $client->deleteFace('employee_001');

    // --- Reset entire database ---
    // $client->resetDatabase(); // Uncomment to delete ALL faces

} catch (ARSAFaceException $e) {
    echo "API Error [{$e->getStatusCode()}]: {$e->getMessage()}\n";
    print_r($e->getResponse());
}
