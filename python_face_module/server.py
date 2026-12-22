"""FastAPI REST bridge exposing face_attendance_lib to the Flutter mobile app."""

from typing import Optional

from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware

from face_attendance_lib import (
    AttendanceConfig,
    AttendanceDatabase,
    FaceAttendanceEngine,
    FaceQualityError,
    validate_geofence,
)

DEFAULT_TARGET_LAT = 19.8762
DEFAULT_TARGET_LNG = 75.3433

config = AttendanceConfig(
    geofence_radius_meters=100.0,
    face_match_tolerance=0.25,
    database_path="attendance.db",
)
db = AttendanceDatabase(config.database_path)
engine = FaceAttendanceEngine(config=config, database=db)

app = FastAPI(
    title="Face & Geofence Attendance Module API",
    version="1.0.0",
    description="Exposes the Python face_attendance_lib module to Flutter.",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
def health_check():
    return {
        "status": "ok",
        "geofence_radius_meters": config.geofence_radius_meters,
        "enrolled_users": len(db.list_users()),
    }


@app.get("/users")
def list_users():
    return {"users": db.list_users()}


@app.post("/enroll")
async def enroll_user(
    user_id: str = Form(...),
    full_name: str = Form(...),
    image: UploadFile = File(...),
):
    image_bytes = await image.read()
    try:
        user = engine.register_user(
            user_id=user_id, full_name=full_name, image_bytes=image_bytes
        )
    except (FaceQualityError, ValueError) as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    return {"success": True, "user": user}


@app.post("/mark-attendance")
async def mark_attendance(
    latitude: float = Form(...),
    longitude: float = Form(...),
    image: UploadFile = File(...),
    target_lat: Optional[float] = Form(default=None),
    target_lng: Optional[float] = Form(default=None),
    user_id: Optional[str] = Form(default=None),
):
    zone_lat = DEFAULT_TARGET_LAT if target_lat is None else target_lat
    zone_lng = DEFAULT_TARGET_LNG if target_lng is None else target_lng
    try:
        geo = validate_geofence(
            user_lat=latitude,
            user_lng=longitude,
            target_lat=zone_lat,
            target_lng=zone_lng,
            radius_meters=config.geofence_radius_meters,
        )
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    if not geo.is_within_geofence:
        raise HTTPException(
            status_code=403,
            detail=(
                f"Outside 100m geofence. Current distance is "
                f"{geo.distance_meters:.1f}m (max {geo.allowed_radius_meters:.0f}m)."
            ),
        )

    image_bytes = await image.read()
    try:
        if user_id and user_id.strip():
            match = engine.verify_user(user_id=user_id.strip(), image_bytes=image_bytes)
        else:
            match = engine.identify_face(image_bytes=image_bytes)
    except FaceQualityError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    if not match.matched:
        raise HTTPException(status_code=401, detail=match.message)

    record = db.log_attendance(
        user_id=match.user_id,
        full_name=match.full_name,
        latitude=latitude,
        longitude=longitude,
        distance_meters=geo.distance_meters,
        confidence=match.confidence,
        status="PRESENT",
    )

    return {
        "success": True,
        "message": f"Attendance marked for {match.full_name}.",
        "attendance": record,
        "geofence": {
            "is_within_geofence": geo.is_within_geofence,
            "distance_meters": geo.distance_meters,
            "allowed_radius_meters": geo.allowed_radius_meters,
        },
        "recognition": {
            "matched": match.matched,
            "distance": match.distance,
            "confidence": match.confidence,
        },
    }


@app.get("/attendance")
def get_attendance(limit: int = 50):
    return {"records": db.get_attendance_logs(limit=limit)}
