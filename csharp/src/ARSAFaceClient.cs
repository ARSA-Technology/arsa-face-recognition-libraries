using System.Net.Http.Headers;
using System.Text.Json;

namespace ARSAFaceRecognition
{
    /// <summary>
    /// Raised when the ARSA Face API returns an error response.
    /// </summary>
    public class ARSAFaceException : Exception
    {
        public int StatusCode { get; }
        public Dictionary<string, object>? Response { get; }

        public ARSAFaceException(int statusCode, string message, Dictionary<string, object>? response = null)
            : base($"[{statusCode}] {message}")
        {
            StatusCode = statusCode;
            Response = response;
        }
    }

    /// <summary>
    /// Official .NET client for the ARSA Face Recognition API.
    /// </summary>
    /// <example>
    /// <code>
    /// var client = new ARSAFaceClient("your-api-key");
    /// var result = await client.RecognizeFaceAsync("photo.jpg");
    /// </code>
    /// </example>
    public class ARSAFaceClient : IDisposable
    {
        private readonly HttpClient _httpClient;
        private readonly string _baseUrl;
        private readonly string _apiKey;
        private readonly bool _disposeHttpClient;

        /// <summary>
        /// Create a new ARSA Face API client.
        /// </summary>
        /// <param name="apiKey">Your API key from https://faceapi.arsa.technology/dashboard/api-key</param>
        /// <param name="baseUrl">API base URL (default: https://faceapi.arsa.technology)</param>
        /// <param name="httpClient">Optional HttpClient instance to use (caller manages lifetime)</param>
        /// <param name="timeoutSeconds">Request timeout in seconds (default: 120)</param>
        public ARSAFaceClient(
            string apiKey,
            string baseUrl = "https://faceapi.arsa.technology",
            HttpClient? httpClient = null,
            int timeoutSeconds = 120)
        {
            _apiKey = apiKey ?? throw new ArgumentNullException(nameof(apiKey));
            _baseUrl = baseUrl.TrimEnd('/');

            if (httpClient != null)
            {
                _httpClient = httpClient;
                _disposeHttpClient = false;
            }
            else
            {
                _httpClient = new HttpClient { Timeout = TimeSpan.FromSeconds(timeoutSeconds) };
                _disposeHttpClient = true;
            }
        }

        private string BuildUrl(string path) => $"{_baseUrl}/api/v1{path}";

        private StreamContent CreateFileContent(string filePath, string fieldName)
        {
            if (!File.Exists(filePath))
                throw new FileNotFoundException($"File not found: {filePath}");

            var stream = File.OpenRead(filePath);
            var content = new StreamContent(stream);
            content.Headers.ContentType = new MediaTypeHeaderValue("application/octet-stream");
            return content;
        }

        private StreamContent CreateFileContent(byte[] data)
        {
            var stream = new MemoryStream(data);
            var content = new StreamContent(stream);
            content.Headers.ContentType = new MediaTypeHeaderValue("application/octet-stream");
            return content;
        }

        private StreamContent CreateFileContent(Stream stream)
        {
            var content = new StreamContent(stream);
            content.Headers.ContentType = new MediaTypeHeaderValue("application/octet-stream");
            return content;
        }

        private (StreamContent content, string fileName) PrepareFile(object image)
        {
            return image switch
            {
                string path => (CreateFileContent(path, "face_image"), Path.GetFileName(path)),
                byte[] data => (CreateFileContent(data), "image.jpg"),
                Stream stream => (CreateFileContent(stream), "image.jpg"),
                _ => throw new ArgumentException($"Unsupported image type: {image.GetType()}. Use file path (string), byte[], or Stream.")
            };
        }

        private void AddFileToForm(MultipartFormDataContent form, object image, string fieldName)
        {
            var (content, fileName) = PrepareFile(image);
            form.Add(content, fieldName, fileName);
        }

        private async Task<Dictionary<string, object>> SendRequestAsync(
            HttpMethod method,
            string path,
            MultipartFormDataContent? formContent = null,
            Dictionary<string, string>? extraHeaders = null,
            Dictionary<string, string>? queryParams = null)
        {
            var url = BuildUrl(path);

            if (queryParams != null && queryParams.Count > 0)
            {
                var query = string.Join("&", queryParams.Select(kv =>
                    $"{Uri.EscapeDataString(kv.Key)}={Uri.EscapeDataString(kv.Value)}"));
                url = $"{url}?{query}";
            }

            using var request = new HttpRequestMessage(method, url);
            request.Headers.Add("x-key-secret", _apiKey);

            if (extraHeaders != null)
            {
                foreach (var kv in extraHeaders)
                    request.Headers.Add(kv.Key, kv.Value);
            }

            if (formContent != null)
                request.Content = formContent;

            HttpResponseMessage response;
            try
            {
                response = await _httpClient.SendAsync(request);
            }
            catch (TaskCanceledException ex) when (ex.InnerException is TimeoutException || !ex.CancellationToken.IsCancellationRequested)
            {
                throw new ARSAFaceException(0, "Request timed out.");
            }

            var body = await response.Content.ReadAsStringAsync();

            Dictionary<string, object> data;
            try
            {
                var jsonDoc = JsonDocument.Parse(body);
                data = JsonElementToDict(jsonDoc.RootElement);
            }
            catch
            {
                data = new Dictionary<string, object>
                {
                    { "status", "fail" },
                    { "message", body }
                };
            }

            if ((int)response.StatusCode >= 400)
            {
                var msg = data.ContainsKey("message") ? data["message"]?.ToString()
                    : data.ContainsKey("detail") ? data["detail"]?.ToString()
                    : body;
                throw new ARSAFaceException((int)response.StatusCode, msg ?? "Unknown error", data);
            }

            return data;
        }

        private static Dictionary<string, object> JsonElementToDict(JsonElement element)
        {
            var dict = new Dictionary<string, object>();
            if (element.ValueKind != JsonValueKind.Object)
            {
                dict["value"] = JsonElementToObject(element);
                return dict;
            }

            foreach (var prop in element.EnumerateObject())
            {
                dict[prop.Name] = JsonElementToObject(prop.Value);
            }
            return dict;
        }

        private static object JsonElementToObject(JsonElement element)
        {
            return element.ValueKind switch
            {
                JsonValueKind.Object => JsonElementToDict(element),
                JsonValueKind.Array => element.EnumerateArray().Select(JsonElementToObject).ToList(),
                JsonValueKind.String => element.GetString()!,
                JsonValueKind.Number => element.TryGetInt64(out var l) ? l : element.GetDouble(),
                JsonValueKind.True => true,
                JsonValueKind.False => false,
                JsonValueKind.Null => null!,
                _ => element.GetRawText()
            };
        }

        // ==================== Face Recognition ====================

        /// <summary>
        /// Register a new face with a unique identifier.
        /// </summary>
        /// <param name="faceUid">Unique identifier for the face (e.g., "employee_001")</param>
        /// <param name="image">Primary face image: file path (string), byte[], or Stream</param>
        /// <param name="additionalImages">Up to 3 additional images for better accuracy</param>
        /// <returns>API response with status and message</returns>
        public async Task<Dictionary<string, object>> RegisterFaceAsync(
            string faceUid,
            object image,
            List<object>? additionalImages = null)
        {
            var form = new MultipartFormDataContent();
            AddFileToForm(form, image, "face_image");

            if (additionalImages != null)
            {
                for (int i = 0; i < Math.Min(additionalImages.Count, 3); i++)
                {
                    AddFileToForm(form, additionalImages[i], $"additional_face_image_{i}");
                }
            }

            var headers = new Dictionary<string, string> { { "x-face-uid", faceUid } };
            return await SendRequestAsync(HttpMethod.Post, "/face_recognition/register_face", form, headers);
        }

        /// <summary>
        /// Recognize faces in an image against your registered database.
        /// </summary>
        /// <param name="image">Face image: file path (string), byte[], or Stream</param>
        /// <returns>API response with recognized faces</returns>
        public async Task<Dictionary<string, object>> RecognizeFaceAsync(object image)
        {
            var form = new MultipartFormDataContent();
            AddFileToForm(form, image, "face_image");
            return await SendRequestAsync(HttpMethod.Post, "/face_recognition/recognize_face", form);
        }

        /// <summary>
        /// Delete a registered face by UID.
        /// </summary>
        /// <param name="faceUid">The face UID to delete</param>
        /// <returns>API response with status</returns>
        public async Task<Dictionary<string, object>> DeleteFaceAsync(string faceUid)
        {
            var headers = new Dictionary<string, string> { { "x-face-uid", faceUid } };
            return await SendRequestAsync(HttpMethod.Delete, "/face_recognition/delete_face", extraHeaders: headers);
        }

        /// <summary>
        /// List all registered face UIDs in your database.
        /// </summary>
        /// <returns>API response with face IDs and count</returns>
        public async Task<Dictionary<string, object>> ViewDatabaseAsync()
        {
            return await SendRequestAsync(HttpMethod.Get, "/face_recognition/view_db");
        }

        /// <summary>
        /// Delete ALL registered faces. This cannot be undone.
        /// </summary>
        /// <returns>API response with status</returns>
        public async Task<Dictionary<string, object>> ResetDatabaseAsync()
        {
            return await SendRequestAsync(HttpMethod.Delete, "/face_recognition/reset_db");
        }

        /// <summary>
        /// Compare two face images (1:1 verification).
        /// </summary>
        /// <param name="image1">First face image: file path (string), byte[], or Stream</param>
        /// <param name="image2">Second face image: file path (string), byte[], or Stream</param>
        /// <returns>API response with match result and similarity score</returns>
        public async Task<Dictionary<string, object>> ValidateFacesAsync(object image1, object image2)
        {
            var form = new MultipartFormDataContent();
            AddFileToForm(form, image1, "image1");
            AddFileToForm(form, image2, "image2");
            return await SendRequestAsync(HttpMethod.Post, "/face_recognition/validate_faces", form);
        }

        // ==================== Face Analytics ====================

        /// <summary>
        /// Analyze faces for age, gender, and other attributes.
        /// </summary>
        /// <param name="image">Face image: file path (string), byte[], or Stream</param>
        /// <returns>API response with face analytics</returns>
        public async Task<Dictionary<string, object>> AnalyzeFaceAsync(object image)
        {
            var form = new MultipartFormDataContent();
            AddFileToForm(form, image, "face_image");
            return await SendRequestAsync(HttpMethod.Post, "/face_analytics", form);
        }

        // ==================== Liveness Detection ====================

        /// <summary>
        /// Check if a face is real or a spoof (passive liveness).
        /// </summary>
        /// <param name="image">Face image: file path (string), byte[], or Stream</param>
        /// <returns>API response with liveness results</returns>
        public async Task<Dictionary<string, object>> CheckLivenessAsync(object image)
        {
            var form = new MultipartFormDataContent();
            AddFileToForm(form, image, "face_image");
            return await SendRequestAsync(HttpMethod.Post, "/face_liveness", form);
        }

        /// <summary>
        /// Request an active liveness challenge (head movement instructions).
        /// </summary>
        /// <param name="difficulty">"easy" (1 movement), "medium" (2), or "hard" (3-4)</param>
        /// <returns>API response with job UUID and instructions</returns>
        public async Task<Dictionary<string, object>> RequestActiveLivenessAsync(string difficulty = "easy")
        {
            var queryParams = new Dictionary<string, string> { { "difficulty", difficulty } };
            return await SendRequestAsync(HttpMethod.Post, "/face_liveness_active/request", queryParams: queryParams);
        }

        /// <summary>
        /// Submit video for active liveness verification.
        /// </summary>
        /// <param name="jobUuid">Job UUID from RequestActiveLivenessAsync()</param>
        /// <param name="video">Video file: file path (string), byte[], or Stream</param>
        /// <returns>API response with liveness verification results</returns>
        public async Task<Dictionary<string, object>> SubmitActiveLivenessAsync(string jobUuid, object video)
        {
            var form = new MultipartFormDataContent();

            var (content, fileName) = video switch
            {
                string path => (CreateFileContent(path, "video"), Path.GetFileName(path)),
                byte[] data => (CreateFileContent(data), "video.mp4"),
                Stream stream => (CreateFileContent(stream), "video.mp4"),
                _ => throw new ArgumentException($"Unsupported video type: {video.GetType()}. Use file path (string), byte[], or Stream.")
            };
            form.Add(content, "video", fileName);

            var queryParams = new Dictionary<string, string> { { "job_uuid", jobUuid } };
            return await SendRequestAsync(HttpMethod.Post, "/face_liveness_active/submit", form, queryParams: queryParams);
        }

        public void Dispose()
        {
            if (_disposeHttpClient)
                _httpClient.Dispose();
            GC.SuppressFinalize(this);
        }
    }
}
