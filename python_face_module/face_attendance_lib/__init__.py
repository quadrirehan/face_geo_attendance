"""Reusable Python library for facial recognition and 100m geofenced attendance."""

from .config import AttendanceConfig
from .geofence import GeofenceResult, haversine_distance_meters, validate_geofence
from .recognizer import FaceAttendanceEngine, FaceMatchResult, FaceQualityError
from .storage import AttendanceDatabase

__all__ = [
    "AttendanceConfig",
    "AttendanceDatabase",
    "FaceAttendanceEngine",
    "FaceMatchResult",
    "FaceQualityError",
    "GeofenceResult",
    "haversine_distance_meters",
    "validate_geofence",
]
__version__ = "1.0.0"
