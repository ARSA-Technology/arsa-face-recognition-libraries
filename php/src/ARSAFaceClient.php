<?php

declare(strict_types=1);

namespace ARSA\FaceRecognition;

/**
 * Official PHP client for the ARSA Face Recognition API.
 *
 * Provides face detection, recognition, verification, liveness detection,
 * and age/gender estimation via a simple method-based interface.
 *
 * @see https://faceapi.arsa.technology/docs Full API documentation
 *
 * Example:
 *   $client = new ARSAFaceClient("your-api-key");
 *   $result = $client->recognizeFace("photo.jpg");
 *   echo $result["faces"][0]["recognition_uidresult"];
 */
class ARSAFaceClient
{
    private string $apiKey;
    private string $baseUrl;
    private int $timeout;

    /**
     * Create a new ARSA Face Recognition API client.
     *
     * @param string $apiKey  Your API key (from https://faceapi.arsa.technology/dashboard/api-key)
     * @param string $baseUrl API base URL
     * @param int    $timeout Request timeout in seconds
     */
    public function __construct(
        string $apiKey,
        string $baseUrl = 'https://faceapi.arsa.technology',
        int $timeout = 120,
    ) {
        $this->apiKey = $apiKey;
        $this->baseUrl = rtrim($baseUrl, '/');
        $this->timeout = $timeout;
    }

    // ==================== Face Recognition ====================

    /**
     * Register a new face with a unique identifier.
     *
     * @param string          $faceUid          Unique identifier for the face (e.g., "employee_001")
     * @param string          $image            Primary face image — file path or raw bytes
     * @param array<string>   $additionalImages Up to 3 additional images for better accuracy
     * @return array{status: string, message: string, latency_ms: float}
     * @throws ARSAFaceException
     */
    public function registerFace(
        string $faceUid,
        string $image,
        array $additionalImages = [],
    ): array {
        $files = $this->prepareFile($image, 'face_image');

        $additionalImages = array_slice($additionalImages, 0, 3);
        foreach ($additionalImages as $i => $img) {
            $files = array_merge($files, $this->prepareFile($img, "additional_face_image_{$i}"));
        }

        return $this->request('POST', '/face_recognition/register_face', $files, [
            'x-face-uid' => $faceUid,
        ]);
    }

    /**
     * Recognize faces in an image against your registered database.
     *
     * @param string $image Face image — file path or raw bytes
     * @return array{status: string, faces: array, latency_ms: float}
     * @throws ARSAFaceException
     */
    public function recognizeFace(string $image): array
    {
        $files = $this->prepareFile($image, 'face_image');
        return $this->request('POST', '/face_recognition/recognize_face', $files);
    }

    /**
     * Delete a registered face by UID.
     *
     * @param string $faceUid The face UID to delete
     * @return array{status: string, message: string}
     * @throws ARSAFaceException
     */
    public function deleteFace(string $faceUid): array
    {
        return $this->request('DELETE', '/face_recognition/delete_face', [], [
            'x-face-uid' => $faceUid,
        ]);
    }

    /**
     * List all registered face UIDs in your database.
     *
     * @return array{status: string, face_count: int, face_ids: array}
     * @throws ARSAFaceException
     */
    public function viewDatabase(): array
    {
        return $this->request('GET', '/face_recognition/view_db');
    }

    /**
     * Delete ALL registered faces. This cannot be undone.
     *
     * @return array{status: string, message: string}
     * @throws ARSAFaceException
     */
    public function resetDatabase(): array
    {
        return $this->request('DELETE', '/face_recognition/reset_db');
    }

    /**
     * Compare two face images (1:1 verification).
     *
     * @param string $image1 First face image — file path or raw bytes
     * @param string $image2 Second face image — file path or raw bytes
     * @return array{status: string, match_result: bool, similarity_score: float}
     * @throws ARSAFaceException
     */
    public function validateFaces(string $image1, string $image2): array
    {
        $files = array_merge(
            $this->prepareFile($image1, 'image1'),
            $this->prepareFile($image2, 'image2'),
        );
        return $this->request('POST', '/face_recognition/validate_faces', $files);
    }

    // ==================== Face Analytics ====================

    /**
     * Analyze faces for age, gender, and liveness.
     *
     * @param string $image Face image — file path or raw bytes
     * @return array{status: string, face_count: int, faces: array}
     * @throws ARSAFaceException
     */
    public function analyzeFace(string $image): array
    {
        $files = $this->prepareFile($image, 'face_image');
        return $this->request('POST', '/face_analytics', $files);
    }

    // ==================== Liveness Detection ====================

    /**
     * Check if a face is real or a spoof (passive liveness).
     *
     * @param string $image Face image — file path or raw bytes
     * @return array{status: string, faces: array}
     * @throws ARSAFaceException
     */
    public function checkLiveness(string $image): array
    {
        $files = $this->prepareFile($image, 'face_image');
        return $this->request('POST', '/face_liveness', $files);
    }

    /**
     * Request an active liveness challenge (head movement instructions).
     *
     * @param string $difficulty "easy" (1 movement), "medium" (2), or "hard" (3-4)
     * @return array{status: string, job_uuid: string, instructions: array}
     * @throws ARSAFaceException
     */
    public function requestActiveLiveness(string $difficulty = 'easy'): array
    {
        return $this->request('POST', '/face_liveness_active/request', [], [], [
            'difficulty' => $difficulty,
        ]);
    }

    /**
     * Submit video for active liveness verification.
     *
     * @param string $jobUuid Job UUID from requestActiveLiveness()
     * @param string $video   Video file path or raw bytes (mp4, webm)
     * @return array{status: string, passed: bool, movement_check: array}
     * @throws ARSAFaceException
     */
    public function submitActiveLiveness(string $jobUuid, string $video): array
    {
        $files = $this->prepareFile($video, 'video', 'video.mp4');
        return $this->request('POST', '/face_liveness_active/submit', $files, [], [
            'job_uuid' => $jobUuid,
        ]);
    }

    // ==================== Internal Helpers ====================

    /**
     * Build the full API URL for a given path.
     */
    private function url(string $path): string
    {
        return $this->baseUrl . '/api/v1' . $path;
    }

    /**
     * Prepare a file for multipart upload.
     *
     * Accepts either a file path (must exist on disk) or raw content bytes.
     *
     * @param string $image           File path or raw bytes
     * @param string $fieldName       The multipart field name
     * @param string $fallbackName    Filename used when raw bytes are provided
     * @return array<string, \CURLFile|string> Array with a single field => CURLFile entry
     * @throws \InvalidArgumentException
     */
    private function prepareFile(
        string $image,
        string $fieldName = 'face_image',
        string $fallbackName = 'image.jpg',
    ): array {
        if (is_file($image)) {
            $curlFile = new \CURLFile(
                realpath($image),
                mime_content_type($image) ?: 'application/octet-stream',
                basename($image),
            );
            return [$fieldName => $curlFile];
        }

        // Treat as raw bytes — write to a temp file so cURL can upload it
        $tmp = tempnam(sys_get_temp_dir(), 'arsa_');
        file_put_contents($tmp, $image);
        $curlFile = new \CURLFile($tmp, 'application/octet-stream', $fallbackName);
        return [$fieldName => $curlFile];
    }

    /**
     * Execute an HTTP request against the API.
     *
     * @param string $method  HTTP method (GET, POST, DELETE)
     * @param string $path    API path (appended to /api/v1)
     * @param array  $files   Multipart file fields (fieldName => CURLFile)
     * @param array  $headers Additional headers (merged with auth header)
     * @param array  $params  Query parameters
     * @return array Decoded JSON response
     * @throws ARSAFaceException
     */
    private function request(
        string $method,
        string $path,
        array $files = [],
        array $headers = [],
        array $params = [],
    ): array {
        $url = $this->url($path);
        if (!empty($params)) {
            $url .= '?' . http_build_query($params);
        }

        $ch = curl_init();

        $curlHeaders = ['x-key-secret: ' . $this->apiKey];
        foreach ($headers as $key => $value) {
            $curlHeaders[] = "{$key}: {$value}";
        }

        curl_setopt_array($ch, [
            CURLOPT_URL            => $url,
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_TIMEOUT        => $this->timeout,
            CURLOPT_HTTPHEADER     => $curlHeaders,
            CURLOPT_CUSTOMREQUEST  => strtoupper($method),
        ]);

        if (!empty($files)) {
            curl_setopt($ch, CURLOPT_POSTFIELDS, $files);
        }

        $body = curl_exec($ch);
        $httpCode = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        $curlError = curl_error($ch);
        $curlErrno = curl_errno($ch);
        curl_close($ch);

        // Clean up any temp files created by prepareFile()
        foreach ($files as $file) {
            if ($file instanceof \CURLFile) {
                $filePath = $file->getFilename();
                if (str_starts_with($filePath, sys_get_temp_dir() . '/arsa_')) {
                    @unlink($filePath);
                }
            }
        }

        if ($curlErrno !== 0) {
            throw new ARSAFaceException(0, "cURL error ({$curlErrno}): {$curlError}");
        }

        $data = json_decode((string) $body, true);
        if (!is_array($data)) {
            $data = ['status' => 'fail', 'message' => (string) $body];
        }

        if ($httpCode >= 400) {
            $msg = $data['message'] ?? $data['detail'] ?? (string) $body;
            throw new ARSAFaceException($httpCode, $msg, $data);
        }

        return $data;
    }
}
