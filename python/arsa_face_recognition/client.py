"""ARSA Face Recognition API Client for Python."""

import os
from typing import Optional, List, Union, BinaryIO
import requests


class ARSAFaceError(Exception):
    """Raised when the ARSA API returns an error."""
    def __init__(self, status_code: int, message: str, response: dict = None):
        self.status_code = status_code
        self.message = message
        self.response = response or {}
        super().__init__(f"[{status_code}] {message}")


class ARSAFaceClient:
    """Official Python client for the ARSA Face Recognition API.

    Args:
        api_key: Your API key (from https://faceapi.arsa.technology/dashboard/api-key)
        base_url: API base URL (default: https://faceapi.arsa.technology)
        timeout: Request timeout in seconds (default: 120)

    Example:
        >>> from arsa_face_recognition import ARSAFaceClient
        >>> client = ARSAFaceClient("your-api-key")
        >>> result = client.recognize_face("photo.jpg")
        >>> print(result["faces"][0]["recognition_uidresult"])
    """

    def __init__(
        self,
        api_key: str,
        base_url: str = "https://faceapi.arsa.technology",
        timeout: int = 120,
    ):
        self.api_key = api_key
        self.base_url = base_url.rstrip("/")
        self.timeout = timeout
        self._session = requests.Session()
        self._session.headers.update({"x-key-secret": self.api_key})

    def _url(self, path: str) -> str:
        return f"{self.base_url}/api/v1{path}"

    def _prepare_file(self, image: Union[str, bytes, BinaryIO], field_name: str = "face_image") -> dict:
        """Convert various image input types to a requests-compatible files dict."""
        if isinstance(image, str):
            if not os.path.isfile(image):
                raise FileNotFoundError(f"File not found: {image}")
            return {field_name: (os.path.basename(image), open(image, "rb"))}
        elif isinstance(image, bytes):
            return {field_name: ("image.jpg", image)}
        elif hasattr(image, "read"):
            name = getattr(image, "name", "image.jpg")
            return {field_name: (os.path.basename(name), image)}
        else:
            raise TypeError(f"Unsupported image type: {type(image)}. Use file path, bytes, or file object.")

    def _request(self, method: str, path: str, files=None, headers=None, params=None) -> dict:
        """Make an API request and return parsed JSON."""
        url = self._url(path)
        opened = [v[1] for v in (files or {}).values() if hasattr(v[1], "close") and hasattr(v[1], "read")]
        try:
            resp = self._session.request(
                method, url, files=files, headers=headers, params=params, timeout=self.timeout
            )
        finally:
            for f in opened:
                try:
                    f.close()
                except Exception:
                    pass
        try:
            data = resp.json()
        except Exception:
            data = {"status": "fail", "message": resp.text}

        if resp.status_code >= 400:
            msg = data.get("message") or data.get("detail") or resp.text
            raise ARSAFaceError(resp.status_code, msg, data)

        return data

    # ==================== Face Recognition ====================

    def register_face(
        self,
        face_uid: str,
        image: Union[str, bytes, BinaryIO],
        additional_images: Optional[List[Union[str, bytes, BinaryIO]]] = None,
    ) -> dict:
        """Register a new face with a unique identifier.

        Args:
            face_uid: Unique identifier for the face (e.g., "employee_001")
            image: Primary face image (file path, bytes, or file object)
            additional_images: Up to 3 additional images for better accuracy

        Returns:
            dict: {"status": "success", "message": "...", "latency_ms": ...}
        """
        files = self._prepare_file(image, "face_image")
        if additional_images:
            for i, img in enumerate(additional_images[:3]):
                files.update(self._prepare_file(img, f"additional_face_image_{i}"))
        return self._request("POST", "/face_recognition/register_face", files=files, headers={"x-face-uid": face_uid})

    def recognize_face(self, image: Union[str, bytes, BinaryIO]) -> dict:
        """Recognize faces in an image against your registered database.

        Args:
            image: Face image to recognize

        Returns:
            dict: {"status": "success", "faces": [...], "latency_ms": ...}
        """
        files = self._prepare_file(image)
        return self._request("POST", "/face_recognition/recognize_face", files=files)

    def delete_face(self, face_uid: str) -> dict:
        """Delete a registered face by UID.

        Args:
            face_uid: The face UID to delete

        Returns:
            dict: {"status": "success", "message": "..."}
        """
        return self._request("DELETE", "/face_recognition/delete_face", headers={"x-face-uid": face_uid})

    def view_database(self) -> dict:
        """List all registered face UIDs in your database.

        Returns:
            dict: {"status": "success", "face_count": N, "face_ids": [...]}
        """
        return self._request("GET", "/face_recognition/view_db")

    def reset_database(self) -> dict:
        """Delete ALL registered faces. This cannot be undone.

        Returns:
            dict: {"status": "success", "message": "..."}
        """
        return self._request("DELETE", "/face_recognition/reset_db")

    def validate_faces(
        self,
        image1: Union[str, bytes, BinaryIO],
        image2: Union[str, bytes, BinaryIO],
    ) -> dict:
        """Compare two face images (1:1 verification).

        Args:
            image1: First face image
            image2: Second face image

        Returns:
            dict: {"status": "success", "match_result": bool, "similarity_score": float, ...}
        """
        files = {}
        files.update(self._prepare_file(image1, "image1"))
        files.update(self._prepare_file(image2, "image2"))
        return self._request("POST", "/face_recognition/validate_faces", files=files)

    # ==================== Face Analytics ====================

    def analyze_face(self, image: Union[str, bytes, BinaryIO]) -> dict:
        """Analyze faces for age, gender, and liveness.

        Args:
            image: Face image to analyze

        Returns:
            dict: {"status": "success", "face_count": N, "faces": [{age, gender, ...}], ...}
        """
        files = self._prepare_file(image)
        return self._request("POST", "/face_analytics", files=files)

    # ==================== Liveness Detection ====================

    def check_liveness(self, image: Union[str, bytes, BinaryIO]) -> dict:
        """Check if a face is real or a spoof (passive liveness).

        Args:
            image: Face image to check

        Returns:
            dict: {"status": "success", "faces": [{is_real_face, liveness_confidence, ...}], ...}
        """
        files = self._prepare_file(image)
        return self._request("POST", "/face_liveness", files=files)

    def request_active_liveness(self, difficulty: str = "easy") -> dict:
        """Request an active liveness challenge (head movement instructions).

        Args:
            difficulty: "easy" (1 movement), "medium" (2), or "hard" (3-4)

        Returns:
            dict: {"status": "success", "job_uuid": "...", "instructions": [...], ...}
        """
        return self._request("POST", "/face_liveness_active/request", params={"difficulty": difficulty})

    def submit_active_liveness(
        self,
        job_uuid: str,
        video: Union[str, bytes, BinaryIO],
    ) -> dict:
        """Submit video for active liveness verification.

        Args:
            job_uuid: Job UUID from request_active_liveness()
            video: Video file (mp4, webm)

        Returns:
            dict: {"status": "success", "passed": bool, "movement_check": {...}, ...}
        """
        if isinstance(video, str):
            files = {"video": (os.path.basename(video), open(video, "rb"))}
        elif isinstance(video, bytes):
            files = {"video": ("video.mp4", video)}
        else:
            files = {"video": (getattr(video, "name", "video.mp4"), video)}
        return self._request("POST", "/face_liveness_active/submit", files=files, params={"job_uuid": job_uuid})
