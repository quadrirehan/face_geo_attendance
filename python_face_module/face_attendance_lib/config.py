"""Configuration defaults for the facial recognition & geofence module."""

from dataclasses import dataclass


@dataclass(frozen=True)
class AttendanceConfig:
    """Centralized configuration for recognition and geolocation rules."""

    # Maximum permitted distance from the attendance location (meters)
    geofence_radius_meters: float = 100.0

    # Cosine distance threshold for OpenCV HOG face embeddings (lower = stricter)
    face_match_tolerance: float = 0.25

    # Minimum Laplacian variance to reject severely blurry frames
    min_sharpness_score: float = 35.0

    # Default SQLite database path
    database_path: str = "attendance.db"