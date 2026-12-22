"""Core facial recognition engine using OpenCV Haar detection + HOG embeddings.

No dlib or Visual Studio C++ Build Tools required; works on Python 3.9–3.15.
"""

from dataclasses import dataclass
from typing import Optional

import cv2
import numpy as np

from .config import AttendanceConfig
from .storage import AttendanceDatabase


class FaceQualityError(ValueError):
    """Raised when an input image cannot produce a reliable face encoding."""


@dataclass(frozen=True)
class FaceMatchResult:
    matched: bool
    user_id: Optional[str]
    full_name: Optional[str]
    distance: Optional[float]
    confidence: float
    message: str


class FaceAttendanceEngine:
    """Reusable library engine for registering faces and verifying identity."""

    def __init__(
        self,
        config: Optional[AttendanceConfig] = None,
        database: Optional[AttendanceDatabase] = None,
    ) -> None:
        self.config = config or AttendanceConfig()
        self.db = database or AttendanceDatabase(self.config.database_path)

        cascade_path = cv2.data.haarcascades + "haarcascade_frontalface_default.xml"
        self._detector = cv2.CascadeClassifier(cascade_path)
        if self._detector.empty():
            raise RuntimeError("Failed to load OpenCV Haar cascade for face detection.")

        self._hog = cv2.HOGDescriptor(
            _winSize=(64, 64),
            _blockSize=(16, 16),
            _blockStride=(8, 8),
            _cellSize=(8, 8),
            _nbins=9,
        )

    @staticmethod
    def decode_image_bytes(image_bytes: bytes) -> np.ndarray:
        if not image_bytes:
            raise FaceQualityError("Empty image payload received.")
        arr = np.frombuffer(image_bytes, dtype=np.uint8)
        bgr = cv2.imdecode(arr, cv2.IMREAD_COLOR)
        if bgr is None:
            raise FaceQualityError("Could not decode image bytes. Provide a valid JPEG or PNG.")
        return bgr

    def check_sharpness(self, bgr_image: np.ndarray) -> float:
        gray = cv2.cvtColor(bgr_image, cv2.COLOR_BGR2GRAY)
        return float(cv2.Laplacian(gray, cv2.CV_64F).var())

    @staticmethod
    def _cosine_distance(a: np.ndarray, b: np.ndarray) -> float:
        norm_a = np.linalg.norm(a)
        norm_b = np.linalg.norm(b)
        if norm_a == 0.0 or norm_b == 0.0:
            return 1.0
        sim = float(np.dot(a, b) / (norm_a * norm_b))
        return max(0.0, min(1.0, 1.0 - sim))

    def extract_single_encoding(self, image_bytes: bytes) -> np.ndarray:
        bgr = self.decode_image_bytes(image_bytes)

        sharpness = self.check_sharpness(bgr)
        if sharpness < self.config.min_sharpness_score:
            raise FaceQualityError(
                f"Image is too blurry (sharpness={sharpness:.1f}). Hold steady in good lighting."
            )

        gray = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
        faces = self._detector.detectMultiScale(
            gray,
            scaleFactor=1.1,
            minNeighbors=5,
            minSize=(80, 80),
        )

        if len(faces) == 0:
            raise FaceQualityError("No face detected. Position your face inside the frame.")
        if len(faces) > 1:
            raise FaceQualityError(
                f"Multiple faces detected ({len(faces)}). Only one person may be in frame."
            )

        x, y, w, h = faces[0]
        face_roi = gray[y : y + h, x : x + w]
        face_resized = cv2.resize(face_roi, (64, 64), interpolation=cv2.INTER_AREA)
        face_norm = cv2.equalizeHist(face_resized)

        vector = self._hog.compute(face_norm).flatten().astype(np.float64)
        norm = np.linalg.norm(vector)
        if norm > 0:
            vector = vector / norm
        return vector

    def register_user(self, user_id: str, full_name: str, image_bytes: bytes) -> dict:
        if not user_id.strip() or not full_name.strip():
            raise ValueError("user_id and full_name are required.")
        encoding = self.extract_single_encoding(image_bytes)
        return self.db.upsert_user(user_id=user_id, full_name=full_name, encoding=encoding)

    def identify_face(self, image_bytes: bytes) -> FaceMatchResult:
        users = self.db.get_all_users_with_encodings()
        if not users:
            return FaceMatchResult(
                matched=False,
                user_id=None,
                full_name=None,
                distance=None,
                confidence=0.0,
                message="No users are enrolled yet.",
            )

        probe = self.extract_single_encoding(image_bytes)
        distances = [self._cosine_distance(u["encoding"], probe) for u in users]

        best_index = int(np.argmin(distances))
        best_distance = float(distances[best_index])
        confidence = max(0.0, min(1.0, 1.0 - best_distance))

        if best_distance <= self.config.face_match_tolerance:
            matched_user = users[best_index]
            return FaceMatchResult(
                matched=True,
                user_id=matched_user["user_id"],
                full_name=matched_user["full_name"],
                distance=round(best_distance, 4),
                confidence=round(confidence, 4),
                message=f"Matched {matched_user['full_name']}.",
            )

        return FaceMatchResult(
            matched=False,
            user_id=None,
            full_name=None,
            distance=round(best_distance, 4),
            confidence=round(confidence, 4),
            message="Face did not match any enrolled user.",
        )

    def verify_user(self, user_id: str, image_bytes: bytes) -> FaceMatchResult:
        user = self.db.get_user(user_id)
        if user is None:
            return FaceMatchResult(
                matched=False,
                user_id=None,
                full_name=None,
                distance=None,
                confidence=0.0,
                message=f"User '{user_id}' is not enrolled.",
            )

        probe = self.extract_single_encoding(image_bytes)
        distance = self._cosine_distance(user["encoding"], probe)
        confidence = max(0.0, min(1.0, 1.0 - distance))
        matched = distance <= self.config.face_match_tolerance

        return FaceMatchResult(
            matched=matched,
            user_id=user["user_id"] if matched else None,
            full_name=user["full_name"] if matched else None,
            distance=round(distance, 4),
            confidence=round(confidence, 4),
            message=f"Verified {user['full_name']}." if matched else "Face verification failed.",
        )