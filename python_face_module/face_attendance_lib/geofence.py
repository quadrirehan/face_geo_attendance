"""Haversine distance and strict 100-meter geofence validation."""

from dataclasses import dataclass
import math

EARTH_RADIUS_METERS = 6_371_000.0


@dataclass(frozen=True)
class GeofenceResult:
    """Outcome of checking a user coordinate against the target zone."""

    is_within_geofence: bool
    distance_meters: float
    allowed_radius_meters: float
    user_lat: float
    user_lng: float
    target_lat: float
    target_lng: float


def haversine_distance_meters(
    lat1: float, lng1: float, lat2: float, lng2: float
) -> float:
    """Compute the great-circle distance in meters between two WGS-84 coordinates."""
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    delta_phi = math.radians(lat2 - lat1)
    delta_lambda = math.radians(lng2 - lng1)

    a = (
        math.sin(delta_phi / 2.0) ** 2
        + math.cos(phi1) * math.cos(phi2) * math.sin(delta_lambda / 2.0) ** 2
    )
    c = 2.0 * math.atan2(math.sqrt(a), math.sqrt(1.0 - a))
    return EARTH_RADIUS_METERS * c


def validate_geofence(
    user_lat: float,
    user_lng: float,
    target_lat: float,
    target_lng: float,
    radius_meters: float = 100.0,
) -> GeofenceResult:
    """Return whether (user_lat, user_lng) lies within radius_meters of target."""
    if radius_meters <= 0:
        raise ValueError("radius_meters must be positive")
    for name, val in [("user_lat", user_lat), ("target_lat", target_lat)]:
        if not -90.0 <= val <= 90.0:
            raise ValueError(f"{name} must be between -90 and 90")
    for name, val in [("user_lng", user_lng), ("target_lng", target_lng)]:
        if not -180.0 <= val <= 180.0:
            raise ValueError(f"{name} must be between -180 and 180")

    distance = haversine_distance_meters(user_lat, user_lng, target_lat, target_lng)
    return GeofenceResult(
        is_within_geofence=distance <= radius_meters,
        distance_meters=round(distance, 2),
        allowed_radius_meters=radius_meters,
        user_lat=user_lat,
        user_lng=user_lng,
        target_lat=target_lat,
        target_lng=target_lng,
    )
