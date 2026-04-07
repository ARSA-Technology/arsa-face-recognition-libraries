/// Official Dart client library for the ARSA Face Recognition API.
///
/// Provides face recognition, face verification, face liveness detection,
/// and face analytics capabilities.
///
/// ```dart
/// import 'package:arsa_face_recognition/arsa_face_recognition.dart';
///
/// final client = ARSAFaceClient('your-api-key');
/// final result = await client.recognizeFace('photo.jpg');
/// print(result['faces']);
/// ```
library arsa_face_recognition;

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';

/// Thrown when the ARSA Face API returns an error response.
class ARSAFaceException implements Exception {
  /// HTTP status code returned by the API.
  final int statusCode;

  /// Error message from the API.
  final String message;

  /// Full response body parsed as a map, if available.
  final Map<String, dynamic>? response;

  ARSAFaceException(this.statusCode, this.message, [this.response]);

  @override
  String toString() => 'ARSAFaceException: [$statusCode] $message';
}

/// Official Dart client for the ARSA Face Recognition API.
///
/// All methods are asynchronous and return `Future<Map<String, dynamic>>`.
///
/// Image parameters accept either a [String] file path or a [List<int>] of bytes.
/// Video parameters (for active liveness) accept the same types.
class ARSAFaceClient {
  /// Your API key.
  final String apiKey;

  /// API base URL.
  final String baseUrl;

  /// HTTP client used for requests.
  final http.Client _client;

  /// Whether to close the HTTP client on dispose.
  final bool _ownsClient;

  /// Creates a new ARSA Face API client.
  ///
  /// [apiKey] - Your API key from https://faceapi.arsa.technology/dashboard/api-key
  /// [baseUrl] - API base URL (default: https://faceapi.arsa.technology)
  /// [client] - Optional HTTP client instance (caller manages lifetime)
  ARSAFaceClient(
    this.apiKey, {
    this.baseUrl = 'https://faceapi.arsa.technology',
    http.Client? client,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null;

  String _buildUrl(String path, [Map<String, String>? queryParams]) {
    final base = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final uri = Uri.parse('$base/api/v1$path');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams).toString();
    }
    return uri.toString();
  }

  Future<http.MultipartFile> _prepareFile(
    dynamic input,
    String fieldName, {
    String defaultFilename = 'image.jpg',
  }) async {
    if (input is String) {
      final file = File(input);
      if (!await file.exists()) {
        throw FileSystemException('File not found', input);
      }
      final mimeType = lookupMimeType(input) ?? 'application/octet-stream';
      final parts = mimeType.split('/');
      return http.MultipartFile.fromPath(
        fieldName,
        input,
        filename: file.uri.pathSegments.last,
        contentType: MediaType(parts[0], parts.length > 1 ? parts[1] : 'octet-stream'),
      );
    } else if (input is List<int>) {
      return http.MultipartFile.fromBytes(
        fieldName,
        input,
        filename: defaultFilename,
      );
    } else {
      throw ArgumentError(
        'Unsupported input type: ${input.runtimeType}. Use a file path (String) or List<int> (bytes).',
      );
    }
  }

  Future<Map<String, dynamic>> _sendRequest(
    String method,
    String path, {
    List<http.MultipartFile>? files,
    Map<String, String>? extraHeaders,
    Map<String, String>? queryParams,
  }) async {
    final url = _buildUrl(path, queryParams);

    http.Response response;

    if (files != null && files.isNotEmpty) {
      final request = http.MultipartRequest(method, Uri.parse(url));
      request.headers['x-key-secret'] = apiKey;
      if (extraHeaders != null) {
        request.headers.addAll(extraHeaders);
      }
      request.files.addAll(files);

      final streamedResponse = await _client.send(request);
      response = await http.Response.fromStream(streamedResponse);
    } else {
      final headers = <String, String>{'x-key-secret': apiKey};
      if (extraHeaders != null) {
        headers.addAll(extraHeaders);
      }

      final uri = Uri.parse(url);
      switch (method.toUpperCase()) {
        case 'GET':
          response = await _client.get(uri, headers: headers);
          break;
        case 'POST':
          response = await _client.post(uri, headers: headers);
          break;
        case 'DELETE':
          response = await _client.delete(uri, headers: headers);
          break;
        default:
          throw ArgumentError('Unsupported HTTP method: $method');
      }
    }

    Map<String, dynamic> data;
    try {
      data = json.decode(response.body) as Map<String, dynamic>;
    } catch (_) {
      data = {'status': 'fail', 'message': response.body};
    }

    if (response.statusCode >= 400) {
      final msg = data['message'] ?? data['detail'] ?? response.body;
      throw ARSAFaceException(response.statusCode, msg.toString(), data);
    }

    return data;
  }

  // ==================== Face Recognition ====================

  /// Register a new face with a unique identifier.
  ///
  /// [faceUid] - Unique identifier for the face (e.g., "employee_001")
  /// [image] - Primary face image: file path [String] or bytes [List<int>]
  /// [additionalImages] - Up to 3 additional images for better accuracy
  Future<Map<String, dynamic>> registerFace(
    String faceUid,
    dynamic image, {
    List<dynamic>? additionalImages,
  }) async {
    final files = <http.MultipartFile>[
      await _prepareFile(image, 'face_image'),
    ];

    if (additionalImages != null) {
      for (var i = 0; i < additionalImages.length && i < 3; i++) {
        files.add(await _prepareFile(
          additionalImages[i],
          'additional_face_image_$i',
        ));
      }
    }

    return _sendRequest(
      'POST',
      '/face_recognition/register_face',
      files: files,
      extraHeaders: {'x-face-uid': faceUid},
    );
  }

  /// Recognize faces in an image against your registered database.
  ///
  /// [image] - Face image: file path [String] or bytes [List<int>]
  Future<Map<String, dynamic>> recognizeFace(dynamic image) async {
    return _sendRequest(
      'POST',
      '/face_recognition/recognize_face',
      files: [await _prepareFile(image, 'face_image')],
    );
  }

  /// Delete a registered face by UID.
  ///
  /// [faceUid] - The face UID to delete
  Future<Map<String, dynamic>> deleteFace(String faceUid) async {
    return _sendRequest(
      'DELETE',
      '/face_recognition/delete_face',
      extraHeaders: {'x-face-uid': faceUid},
    );
  }

  /// List all registered face UIDs in your database.
  Future<Map<String, dynamic>> viewDatabase() async {
    return _sendRequest('GET', '/face_recognition/view_db');
  }

  /// Delete ALL registered faces. This cannot be undone.
  Future<Map<String, dynamic>> resetDatabase() async {
    return _sendRequest('DELETE', '/face_recognition/reset_db');
  }

  /// Compare two face images (1:1 verification).
  ///
  /// [image1] - First face image: file path [String] or bytes [List<int>]
  /// [image2] - Second face image: file path [String] or bytes [List<int>]
  Future<Map<String, dynamic>> validateFaces(
    dynamic image1,
    dynamic image2,
  ) async {
    return _sendRequest(
      'POST',
      '/face_recognition/validate_faces',
      files: [
        await _prepareFile(image1, 'image1'),
        await _prepareFile(image2, 'image2'),
      ],
    );
  }

  // ==================== Face Analytics ====================

  /// Analyze faces for age, gender, and other attributes.
  ///
  /// [image] - Face image: file path [String] or bytes [List<int>]
  Future<Map<String, dynamic>> analyzeFace(dynamic image) async {
    return _sendRequest(
      'POST',
      '/face_analytics',
      files: [await _prepareFile(image, 'face_image')],
    );
  }

  // ==================== Liveness Detection ====================

  /// Check if a face is real or a spoof (passive liveness).
  ///
  /// [image] - Face image: file path [String] or bytes [List<int>]
  Future<Map<String, dynamic>> checkLiveness(dynamic image) async {
    return _sendRequest(
      'POST',
      '/face_liveness',
      files: [await _prepareFile(image, 'face_image')],
    );
  }

  /// Request an active liveness challenge (head movement instructions).
  ///
  /// [difficulty] - "easy" (1 movement), "medium" (2), or "hard" (3-4)
  Future<Map<String, dynamic>> requestActiveLiveness({
    String difficulty = 'easy',
  }) async {
    return _sendRequest(
      'POST',
      '/face_liveness_active/request',
      queryParams: {'difficulty': difficulty},
    );
  }

  /// Submit video for active liveness verification.
  ///
  /// [jobUuid] - Job UUID from [requestActiveLiveness]
  /// [video] - Video file: file path [String] or bytes [List<int>]
  Future<Map<String, dynamic>> submitActiveLiveness(
    String jobUuid,
    dynamic video,
  ) async {
    return _sendRequest(
      'POST',
      '/face_liveness_active/submit',
      files: [
        await _prepareFile(video, 'video', defaultFilename: 'video.mp4'),
      ],
      queryParams: {'job_uuid': jobUuid},
    );
  }

  /// Dispose of the HTTP client if it was created internally.
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
