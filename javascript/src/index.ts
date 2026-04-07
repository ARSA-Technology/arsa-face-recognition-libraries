/**
 * ARSA Face Recognition API — Official JavaScript/TypeScript Client Library.
 *
 * @packageDocumentation
 */

import * as fs from "fs";
import * as path from "path";
import fetch, { Response } from "node-fetch";
import FormData from "form-data";

/** Image input accepted by all face methods: file path, Buffer, or ReadStream. */
export type ImageInput = string | Buffer | fs.ReadStream;

/** Video input accepted by active liveness submission. */
export type VideoInput = string | Buffer | fs.ReadStream;

/**
 * Error thrown when the ARSA API returns an error response.
 */
export class ARSAFaceError extends Error {
  /** HTTP status code returned by the API. */
  public readonly statusCode: number;
  /** Parsed JSON response body (if available). */
  public readonly response: Record<string, unknown>;

  constructor(
    statusCode: number,
    message: string,
    response: Record<string, unknown> = {}
  ) {
    super(`[${statusCode}] ${message}`);
    this.name = "ARSAFaceError";
    this.statusCode = statusCode;
    this.response = response;
  }
}

/**
 * Official JavaScript/TypeScript client for the ARSA Face Recognition API.
 *
 * @example
 * ```ts
 * import { ARSAFaceClient } from "arsa-face-recognition";
 *
 * const client = new ARSAFaceClient("your-api-key");
 * const result = await client.recognizeFace("photo.jpg");
 * console.log(result.faces[0].recognition_uidresult);
 * ```
 */
export class ARSAFaceClient {
  private readonly apiKey: string;
  private readonly baseUrl: string;
  private readonly timeout: number;

  /**
   * Create a new ARSA Face Recognition client.
   *
   * @param apiKey  - Your API key (from https://faceapi.arsa.technology/dashboard/api-key)
   * @param baseUrl - API base URL (default: https://faceapi.arsa.technology)
   * @param timeout - Request timeout in milliseconds (default: 120 000)
   */
  constructor(
    apiKey: string,
    baseUrl: string = "https://faceapi.arsa.technology",
    timeout: number = 120000
  ) {
    this.apiKey = apiKey;
    this.baseUrl = baseUrl.replace(/\/+$/, "");
    this.timeout = timeout;
  }

  // ------------------------------------------------------------------ helpers

  private url(endpoint: string): string {
    return `${this.baseUrl}/api/v1${endpoint}`;
  }

  /**
   * Append an image (or video) to a FormData instance.
   */
  private appendFile(
    form: FormData,
    fieldName: string,
    input: ImageInput | VideoInput,
    fallbackName: string = "image.jpg"
  ): void {
    if (typeof input === "string") {
      if (!fs.existsSync(input)) {
        throw new Error(`File not found: ${input}`);
      }
      form.append(fieldName, fs.createReadStream(input), {
        filename: path.basename(input),
      });
    } else if (Buffer.isBuffer(input)) {
      form.append(fieldName, input, { filename: fallbackName });
    } else if (input instanceof fs.ReadStream) {
      const name =
        typeof input.path === "string"
          ? path.basename(input.path)
          : fallbackName;
      form.append(fieldName, input, { filename: name });
    } else {
      throw new TypeError(
        `Unsupported input type: ${typeof input}. Use a file path (string), Buffer, or ReadStream.`
      );
    }
  }

  /**
   * Execute an API request and return the parsed JSON body.
   */
  private async request(
    method: string,
    endpoint: string,
    options: {
      form?: FormData;
      headers?: Record<string, string>;
      params?: Record<string, string>;
    } = {}
  ): Promise<Record<string, any>> {
    let url = this.url(endpoint);

    if (options.params) {
      const qs = new URLSearchParams(options.params).toString();
      url += `?${qs}`;
    }

    const headers: Record<string, string> = {
      "x-key-secret": this.apiKey,
      ...(options.headers || {}),
    };

    const fetchOptions: Record<string, any> = {
      method,
      headers: options.form
        ? { ...headers, ...options.form.getHeaders() }
        : headers,
      timeout: this.timeout,
    };

    if (options.form) {
      fetchOptions.body = options.form;
    }

    let resp: Response;
    try {
      resp = await fetch(url, fetchOptions);
    } catch (err: any) {
      throw new ARSAFaceError(0, `Network error: ${err.message}`);
    }

    let data: Record<string, any>;
    try {
      data = (await resp.json()) as Record<string, any>;
    } catch {
      data = { status: "fail", message: await resp.text() };
    }

    if (resp.status >= 400) {
      const msg =
        (data.message as string) ||
        (data.detail as string) ||
        resp.statusText;
      throw new ARSAFaceError(resp.status, msg, data);
    }

    return data;
  }

  // ============================================================ Face Recognition

  /**
   * Register a new face with a unique identifier.
   *
   * @param faceUid          - Unique identifier for the face (e.g. "employee_001")
   * @param image            - Primary face image (file path, Buffer, or ReadStream)
   * @param additionalImages - Up to 3 additional images for better accuracy
   * @returns `{ status, message, latency_ms }`
   */
  async registerFace(
    faceUid: string,
    image: ImageInput,
    additionalImages?: ImageInput[]
  ): Promise<Record<string, any>> {
    const form = new FormData();
    this.appendFile(form, "face_image", image);

    if (additionalImages) {
      additionalImages.slice(0, 3).forEach((img, i) => {
        this.appendFile(form, `additional_face_image_${i}`, img);
      });
    }

    return this.request("POST", "/face_recognition/register_face", {
      form,
      headers: { "x-face-uid": faceUid },
    });
  }

  /**
   * Recognize faces in an image against your registered database.
   *
   * @param image - Face image to recognize
   * @returns `{ status, faces, latency_ms }`
   */
  async recognizeFace(image: ImageInput): Promise<Record<string, any>> {
    const form = new FormData();
    this.appendFile(form, "face_image", image);
    return this.request("POST", "/face_recognition/recognize_face", { form });
  }

  /**
   * Delete a registered face by UID.
   *
   * @param faceUid - The face UID to delete
   * @returns `{ status, message }`
   */
  async deleteFace(faceUid: string): Promise<Record<string, any>> {
    return this.request("DELETE", "/face_recognition/delete_face", {
      headers: { "x-face-uid": faceUid },
    });
  }

  /**
   * List all registered face UIDs in your database.
   *
   * @returns `{ status, face_count, face_ids }`
   */
  async viewDatabase(): Promise<Record<string, any>> {
    return this.request("GET", "/face_recognition/view_db");
  }

  /**
   * Delete ALL registered faces. This action cannot be undone.
   *
   * @returns `{ status, message }`
   */
  async resetDatabase(): Promise<Record<string, any>> {
    return this.request("DELETE", "/face_recognition/reset_db");
  }

  /**
   * Compare two face images (1:1 verification).
   *
   * @param image1 - First face image
   * @param image2 - Second face image
   * @returns `{ status, match_result, similarity_score, ... }`
   */
  async validateFaces(
    image1: ImageInput,
    image2: ImageInput
  ): Promise<Record<string, any>> {
    const form = new FormData();
    this.appendFile(form, "image1", image1);
    this.appendFile(form, "image2", image2);
    return this.request("POST", "/face_recognition/validate_faces", { form });
  }

  // ============================================================ Face Analytics

  /**
   * Analyze faces for age, gender, and liveness.
   *
   * @param image - Face image to analyze
   * @returns `{ status, face_count, faces: [{ age, gender, ... }], latency_ms }`
   */
  async analyzeFace(image: ImageInput): Promise<Record<string, any>> {
    const form = new FormData();
    this.appendFile(form, "face_image", image);
    return this.request("POST", "/face_analytics", { form });
  }

  // ============================================================ Liveness Detection

  /**
   * Check if a face is real or a spoof (passive liveness).
   *
   * @param image - Face image to check
   * @returns `{ status, faces: [{ is_real_face, liveness_confidence, ... }], ... }`
   */
  async checkLiveness(image: ImageInput): Promise<Record<string, any>> {
    const form = new FormData();
    this.appendFile(form, "face_image", image);
    return this.request("POST", "/face_liveness", { form });
  }

  /**
   * Request an active liveness challenge (head movement instructions).
   *
   * @param difficulty - "easy" (1 movement), "medium" (2), or "hard" (3-4)
   * @returns `{ status, job_uuid, instructions, ... }`
   */
  async requestActiveLiveness(
    difficulty: string = "easy"
  ): Promise<Record<string, any>> {
    return this.request("POST", "/face_liveness_active/request", {
      params: { difficulty },
    });
  }

  /**
   * Submit a video for active liveness verification.
   *
   * @param jobUuid - Job UUID from {@link requestActiveLiveness}
   * @param video   - Video file (mp4, webm) as file path, Buffer, or ReadStream
   * @returns `{ status, passed, movement_check, ... }`
   */
  async submitActiveLiveness(
    jobUuid: string,
    video: VideoInput
  ): Promise<Record<string, any>> {
    const form = new FormData();
    this.appendFile(form, "video", video, "video.mp4");
    return this.request("POST", "/face_liveness_active/submit", {
      form,
      params: { job_uuid: jobUuid },
    });
  }
}

export default ARSAFaceClient;
