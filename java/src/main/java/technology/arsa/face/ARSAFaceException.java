package technology.arsa.face;

import java.util.Map;

/**
 * Exception thrown when the ARSA Face Recognition API returns an error.
 *
 * <p>Contains the HTTP status code, error message, and the full parsed
 * response body for detailed error inspection.</p>
 *
 * <pre>{@code
 * try {
 *     client.recognizeFace("photo.jpg");
 * } catch (ARSAFaceException e) {
 *     System.out.println("Status: " + e.getStatusCode());
 *     System.out.println("Message: " + e.getMessage());
 *     System.out.println("Response: " + e.getResponse());
 * }
 * }</pre>
 */
public class ARSAFaceException extends RuntimeException {

    private final int statusCode;
    private final Map<String, Object> response;

    /**
     * Creates a new ARSAFaceException.
     *
     * @param statusCode the HTTP status code returned by the API
     * @param message    the error message
     * @param response   the full parsed JSON response body, or null
     */
    public ARSAFaceException(int statusCode, String message, Map<String, Object> response) {
        super("[" + statusCode + "] " + message);
        this.statusCode = statusCode;
        this.response = response != null ? response : Map.of();
    }

    /**
     * Returns the HTTP status code from the API response.
     *
     * @return the status code (e.g., 401, 403, 422, 500)
     */
    public int getStatusCode() {
        return statusCode;
    }

    /**
     * Returns the full parsed JSON response body.
     *
     * @return the response as a map, or an empty map if unavailable
     */
    public Map<String, Object> getResponse() {
        return response;
    }
}
