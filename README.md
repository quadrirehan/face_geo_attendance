# FaceGeo Attendance (Flutter + Python Module)

A complete reference project implementing:
1. **Flutter Mobile App (`flutter_attendance_app/`)** that marks attendance only when **both** facial recognition and a strict **100-meter geolocation geofence** pass.
2. **Reusable Python Facial Recognition Library (`python_face_module/face_attendance_lib/`)** packaged as an installable module (`pyproject.toml`) with a FastAPI bridge (`server.py`) so Flutter can call it cleanly from Android and iOS.

## Architecture

- **Python module (`face_attendance_lib`)**
  - `recognizer.py` — `FaceAttendanceEngine` for image blur checks (Laplacian variance), single-face enforcement, 128-D face encoding, enrollment, identification, and verification.
  - `geofence.py` — Haversine great-circle distance and strict `100.0 m` geofence validation.
  - `storage.py` — SQLite persistence for enrolled face embeddings and attendance logs.
  - `config.py` — Thresholds (`geofence_radius_meters = 100.0`, `face_match_tolerance = 0.50`).
- **Python REST Bridge (`server.py`)**
  - `GET /health`, `GET /users`, `POST /enroll`, `POST /mark-attendance`, `GET /attendance`.
  - Enforces the 100-meter geofence **both** on the device (Flutter) and on the server (Python).
- **Flutter app (`flutter_attendance_app`)**
  - `HomeScreen` — live GPS check against the 100m zone.
  - `EnrollScreen` — front-camera capture to register a face in the Python module.
  - `AttendanceScreen` — blocks capture if outside 100m; otherwise sends selfie + GPS to Python module.
  - `HistoryScreen` — lists verified attendance logs with timestamp, distance, and match confidence.
  - `SettingsScreen` — set the Python API URL and target latitude/longitude.

> **Note on using Python inside Flutter:** Flutter compiles to native ARM binaries and cannot directly `import` a `.py` file in Dart. Using the Python module via FastAPI (`server.py`) is the standard production approach for Android and iOS. For 100% offline on-device execution on Android, you can embed the exact same `face_attendance_lib/` package using **Chaquopy** behind a Flutter `MethodChannel` and call `FaceAttendanceEngine` directly.

## Quick Start

### 1. Run the Python Facial Recognition Module
```bash
cd python_face_module
python -m venv .venv
source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -e .
uvicorn server:app --host 0.0.0.0 --port 8000
```
Open `http://localhost:8000/docs` to test the interactive API docs, or test the library directly:
```bash
python cli_demo.py check-geo --lat 19.8762 --lng 75.3433 --target-lat 19.8765 --target-lng 75.3433
```

### 2. Run the Flutter Mobile App
```bash
cd flutter_attendance_app
flutter pub get
flutter run
```
- **Android Emulator:** default URL `http://10.0.2.2:8000` points to your host machine.
- **Physical Phone:** open **Settings** in the app and set the API URL to your computer's LAN IP (e.g., `http://192.168.1.10:8000`).
- Tap **Use My Current Location as 100m Center** in Settings to test from your desk.
