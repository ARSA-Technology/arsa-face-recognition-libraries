package technology.arsa.face;

import com.google.gson.Gson;
import com.google.gson.reflect.TypeToken;
import org.apache.hc.client5.http.classic.methods.HttpDelete;
import org.apache.hc.client5.http.classic.methods.HttpGet;
import org.apache.hc.client5.http.classic.methods.HttpPost;
import org.apache.hc.client5.http.config.RequestConfig;
import org.apache.hc.client5.http.entity.mime.MultipartEntityBuilder;
import org.apache.hc.client5.http.impl.classic.CloseableHttpClient;
import org.apache.hc.client5.http.impl.classic.HttpClients;
import org.apache.hc.core5.http.ContentType;
import org.apache.hc.core5.http.io.entity.EntityUtils;
import org.apache.hc.core5.util.Timeout;

import java.io.*;
import java.lang.reflect.Type;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Map;

/**
 * Official Java client for the ARSA Face Recognition API.
 *
 * <p>Provides methods for face recognition, verification, liveness detection,
 * and face analytics. All methods communicate with the ARSA Face API over HTTPS.</p>
 *
 * <p>Image parameters accept any of the following types:</p>
 * <ul>
 *   <li>{@link String} -- interpreted as a file path</li>
 *   <li>{@code byte[]} -- raw image bytes</li>
 *   <li>{@link File} -- a file reference</li>
 *   <li>{@link InputStream} -- a stream of image bytes</li>
 * </ul>
 *
 * <pre>{@code
 * ARSAFaceClient client = new ARSAFaceClient("your-api-key");
 * Map<String, Object> result = client.recognizeFace("photo.jpg");
 * System.out.println(result);
 * }</pre>
 *
 * @see <a href="https://faceapi.arsa.technology/docs">API Documentation</a>
 */
public class ARSAFaceClient implements AutoCloseable {

    private static final String DEFAULT_BASE_URL = "https://faceapi.arsa.technology";
    private static final Gson GSON = new Gson();
    private static final Type MAP_TYPE = new TypeToken<Map<String, Object>>() {}.getType();

    private final String apiKey;
    private final String baseUrl;
    private final CloseableHttpClient httpClient;

    /**
     * Creates a new client with the default base URL.
     *
     * @param apiKey your API key from <a href="https://faceapi.arsa.technology/dashboard/api-key">the dashboard</a>
     */
    public ARSAFaceClient(String apiKey) {
        this(apiKey, DEFAULT_BASE_URL);
    }

    /**
     * Creates a new client with a custom base URL.
     *
     * @param apiKey  your API key
     * @param baseUrl API base URL (e.g., "https://faceapi.arsa.technology")
     */
    public ARSAFaceClient(String apiKey, String baseUrl) {
        if (apiKey == null || apiKey.isBlank()) {
            throw new IllegalArgumentException("apiKey must not be null or blank");
        }
        this.apiKey = apiKey;
        this.baseUrl = baseUrl.replaceAll("/+$", "");
        RequestConfig requestConfig = RequestConfig.custom()
                .setResponseTimeout(Timeout.ofSeconds(120))
                .setConnectionRequestTimeout(Timeout.ofSeconds(30))
                .build();
        this.httpClient = HttpClients.custom()
                .setDefaultRequestConfig(requestConfig)
                .build();
    }

    // ==================== Face Recognition ====================

    /**
     * Register a new face with a unique identifier.
     *
     * @param faceUid          unique identifier for the face (e.g., "employee_001")
     * @param image            primary face image (String path, byte[], File, or InputStream)
     * @param additionalImages up to 3 additional images for better accuracy
     * @return parsed JSON response: {@code {"status": "success", "message": "...", "latency_ms": ...}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> registerFace(String faceUid, Object image, Object... additionalImages) {
        MultipartEntityBuilder builder = MultipartEntityBuilder.create();
        addImagePart(builder, "face_image", image);
        if (additionalImages != null) {
            int limit = Math.min(additionalImages.length, 3);
            for (int i = 0; i < limit; i++) {
                addImagePart(builder, "additional_face_image_" + i, additionalImages[i]);
            }
        }
        return postMultipart("/face_recognition/register_face", builder, Map.of("x-face-uid", faceUid));
    }

    /**
     * Recognize faces in an image against your registered database.
     *
     * @param image face image to recognize (String path, byte[], File, or InputStream)
     * @return parsed JSON response: {@code {"status": "success", "faces": [...], "latency_ms": ...}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> recognizeFace(Object image) {
        MultipartEntityBuilder builder = MultipartEntityBuilder.create();
        addImagePart(builder, "face_image", image);
        return postMultipart("/face_recognition/recognize_face", builder, Map.of());
    }

    /**
     * Delete a registered face by UID.
     *
     * @param faceUid the face UID to delete
     * @return parsed JSON response: {@code {"status": "success", "message": "..."}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> deleteFace(String faceUid) {
        return delete("/face_recognition/delete_face", Map.of("x-face-uid", faceUid));
    }

    /**
     * List all registered face UIDs in your database.
     *
     * @return parsed JSON response: {@code {"status": "success", "face_count": N, "face_ids": [...]}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> viewDatabase() {
        return get("/face_recognition/view_db");
    }

    /**
     * Delete ALL registered faces. This cannot be undone.
     *
     * @return parsed JSON response: {@code {"status": "success", "message": "..."}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> resetDatabase() {
        return delete("/face_recognition/reset_db", Map.of());
    }

    /**
     * Compare two face images (1:1 verification).
     *
     * @param image1 first face image (String path, byte[], File, or InputStream)
     * @param image2 second face image (String path, byte[], File, or InputStream)
     * @return parsed JSON response: {@code {"status": "success", "match_result": true/false, "similarity_score": 0.95, ...}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> validateFaces(Object image1, Object image2) {
        MultipartEntityBuilder builder = MultipartEntityBuilder.create();
        addImagePart(builder, "image1", image1);
        addImagePart(builder, "image2", image2);
        return postMultipart("/face_recognition/validate_faces", builder, Map.of());
    }

    // ==================== Face Analytics ====================

    /**
     * Analyze faces for age, gender, and other attributes.
     *
     * @param image face image to analyze (String path, byte[], File, or InputStream)
     * @return parsed JSON response: {@code {"status": "success", "face_count": N, "faces": [{age, gender, ...}], ...}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> analyzeFace(Object image) {
        MultipartEntityBuilder builder = MultipartEntityBuilder.create();
        addImagePart(builder, "face_image", image);
        return postMultipart("/face_analytics", builder, Map.of());
    }

    // ==================== Liveness Detection ====================

    /**
     * Check if a face is real or a spoof (passive liveness).
     *
     * @param image face image to check (String path, byte[], File, or InputStream)
     * @return parsed JSON response: {@code {"status": "success", "faces": [{is_real_face, liveness_confidence, ...}], ...}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> checkLiveness(Object image) {
        MultipartEntityBuilder builder = MultipartEntityBuilder.create();
        addImagePart(builder, "face_image", image);
        return postMultipart("/face_liveness", builder, Map.of());
    }

    /**
     * Request an active liveness challenge (head movement instructions).
     *
     * @param difficulty "easy" (1 movement), "medium" (2), or "hard" (3-4). Defaults to "easy".
     * @return parsed JSON response: {@code {"status": "success", "job_uuid": "...", "instructions": [...], ...}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> requestActiveLiveness(String difficulty) {
        if (difficulty == null || difficulty.isBlank()) {
            difficulty = "easy";
        }
        return post("/face_liveness_active/request", "difficulty=" + difficulty);
    }

    /**
     * Request an active liveness challenge with default "easy" difficulty.
     *
     * @return parsed JSON response
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> requestActiveLiveness() {
        return requestActiveLiveness("easy");
    }

    /**
     * Submit video for active liveness verification.
     *
     * @param jobUuid job UUID from {@link #requestActiveLiveness(String)}
     * @param video   video file (String path, byte[], File, or InputStream)
     * @return parsed JSON response: {@code {"status": "success", "passed": true/false, "movement_check": {...}, ...}}
     * @throws ARSAFaceException if the API returns an error
     */
    public Map<String, Object> submitActiveLiveness(String jobUuid, Object video) {
        MultipartEntityBuilder builder = MultipartEntityBuilder.create();
        addVideoPart(builder, "video", video);
        return postMultipart("/face_liveness_active/submit", builder, Map.of(), "job_uuid=" + jobUuid);
    }

    /**
     * Closes the underlying HTTP client and releases resources.
     */
    @Override
    public void close() {
        try {
            httpClient.close();
        } catch (IOException e) {
            // Ignore close errors
        }
    }

    // ==================== Internal Helpers ====================

    private String url(String path) {
        return baseUrl + "/api/v1" + path;
    }

    private String url(String path, String queryString) {
        if (queryString != null && !queryString.isEmpty()) {
            return url(path) + "?" + queryString;
        }
        return url(path);
    }

    private void addImagePart(MultipartEntityBuilder builder, String fieldName, Object image) {
        if (image instanceof String) {
            File file = new File((String) image);
            if (!file.isFile()) {
                throw new FileNotFoundException(file.getAbsolutePath());
            }
            builder.addBinaryBody(fieldName, file, ContentType.APPLICATION_OCTET_STREAM, file.getName());
        } else if (image instanceof byte[]) {
            builder.addBinaryBody(fieldName, (byte[]) image, ContentType.APPLICATION_OCTET_STREAM, "image.jpg");
        } else if (image instanceof File) {
            File file = (File) image;
            if (!file.isFile()) {
                throw new FileNotFoundException(file.getAbsolutePath());
            }
            builder.addBinaryBody(fieldName, file, ContentType.APPLICATION_OCTET_STREAM, file.getName());
        } else if (image instanceof InputStream) {
            builder.addBinaryBody(fieldName, (InputStream) image, ContentType.APPLICATION_OCTET_STREAM, "image.jpg");
        } else {
            throw new IllegalArgumentException(
                    "Unsupported image type: " + image.getClass().getName()
                            + ". Use String (file path), byte[], File, or InputStream.");
        }
    }

    private void addVideoPart(MultipartEntityBuilder builder, String fieldName, Object video) {
        if (video instanceof String) {
            File file = new File((String) video);
            if (!file.isFile()) {
                throw new FileNotFoundException(file.getAbsolutePath());
            }
            builder.addBinaryBody(fieldName, file, ContentType.APPLICATION_OCTET_STREAM, file.getName());
        } else if (video instanceof byte[]) {
            builder.addBinaryBody(fieldName, (byte[]) video, ContentType.APPLICATION_OCTET_STREAM, "video.mp4");
        } else if (video instanceof File) {
            File file = (File) video;
            if (!file.isFile()) {
                throw new FileNotFoundException(file.getAbsolutePath());
            }
            builder.addBinaryBody(fieldName, file, ContentType.APPLICATION_OCTET_STREAM, file.getName());
        } else if (video instanceof InputStream) {
            builder.addBinaryBody(fieldName, (InputStream) video, ContentType.APPLICATION_OCTET_STREAM, "video.mp4");
        } else {
            throw new IllegalArgumentException(
                    "Unsupported video type: " + video.getClass().getName()
                            + ". Use String (file path), byte[], File, or InputStream.");
        }
    }

    private Map<String, Object> parseResponse(int statusCode, String body) {
        Map<String, Object> data;
        try {
            data = GSON.fromJson(body, MAP_TYPE);
        } catch (Exception e) {
            data = Map.of("status", "fail", "message", body != null ? body : "");
        }
        if (data == null) {
            data = Map.of("status", "fail", "message", "");
        }
        if (statusCode >= 400) {
            String msg = "";
            if (data.containsKey("message")) {
                msg = String.valueOf(data.get("message"));
            } else if (data.containsKey("detail")) {
                msg = String.valueOf(data.get("detail"));
            } else {
                msg = body != null ? body : "";
            }
            throw new ARSAFaceException(statusCode, msg, data);
        }
        return data;
    }

    private Map<String, Object> get(String path) {
        try {
            HttpGet request = new HttpGet(url(path));
            request.setHeader("x-key-secret", apiKey);
            return httpClient.execute(request, response -> {
                String body = EntityUtils.toString(response.getEntity());
                return parseResponse(response.getCode(), body);
            });
        } catch (ARSAFaceException e) {
            throw e;
        } catch (Exception e) {
            throw new ARSAFaceException(0, "Request failed: " + e.getMessage(), null);
        }
    }

    private Map<String, Object> delete(String path, Map<String, String> extraHeaders) {
        try {
            HttpDelete request = new HttpDelete(url(path));
            request.setHeader("x-key-secret", apiKey);
            for (Map.Entry<String, String> entry : extraHeaders.entrySet()) {
                request.setHeader(entry.getKey(), entry.getValue());
            }
            return httpClient.execute(request, response -> {
                String body = EntityUtils.toString(response.getEntity());
                return parseResponse(response.getCode(), body);
            });
        } catch (ARSAFaceException e) {
            throw e;
        } catch (Exception e) {
            throw new ARSAFaceException(0, "Request failed: " + e.getMessage(), null);
        }
    }

    private Map<String, Object> post(String path, String queryString) {
        try {
            HttpPost request = new HttpPost(url(path, queryString));
            request.setHeader("x-key-secret", apiKey);
            return httpClient.execute(request, response -> {
                String body = EntityUtils.toString(response.getEntity());
                return parseResponse(response.getCode(), body);
            });
        } catch (ARSAFaceException e) {
            throw e;
        } catch (Exception e) {
            throw new ARSAFaceException(0, "Request failed: " + e.getMessage(), null);
        }
    }

    private Map<String, Object> postMultipart(String path, MultipartEntityBuilder builder,
                                               Map<String, String> extraHeaders) {
        return postMultipart(path, builder, extraHeaders, null);
    }

    private Map<String, Object> postMultipart(String path, MultipartEntityBuilder builder,
                                               Map<String, String> extraHeaders, String queryString) {
        try {
            HttpPost request = new HttpPost(url(path, queryString));
            request.setHeader("x-key-secret", apiKey);
            for (Map.Entry<String, String> entry : extraHeaders.entrySet()) {
                request.setHeader(entry.getKey(), entry.getValue());
            }
            request.setEntity(builder.build());
            return httpClient.execute(request, response -> {
                String body = EntityUtils.toString(response.getEntity());
                return parseResponse(response.getCode(), body);
            });
        } catch (ARSAFaceException e) {
            throw e;
        } catch (Exception e) {
            throw new ARSAFaceException(0, "Request failed: " + e.getMessage(), null);
        }
    }

    /**
     * Unchecked wrapper for {@link java.io.FileNotFoundException}.
     */
    public static class FileNotFoundException extends RuntimeException {
        public FileNotFoundException(String path) {
            super("File not found: " + path);
        }
    }
}
