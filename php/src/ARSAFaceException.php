<?php

declare(strict_types=1);

namespace ARSA\FaceRecognition;

/**
 * Exception thrown when the ARSA Face Recognition API returns an error.
 */
class ARSAFaceException extends \Exception
{
    protected int $statusCode;
    protected array $response;

    /**
     * @param int    $statusCode HTTP status code from the API
     * @param string $message    Error message
     * @param array  $response   Full decoded JSON response body
     */
    public function __construct(int $statusCode, string $message, array $response = [])
    {
        $this->statusCode = $statusCode;
        $this->response = $response;
        parent::__construct("[{$statusCode}] {$message}", $statusCode);
    }

    /**
     * Get the HTTP status code.
     */
    public function getStatusCode(): int
    {
        return $this->statusCode;
    }

    /**
     * Get the full API response body as an associative array.
     */
    public function getResponse(): array
    {
        return $this->response;
    }
}
