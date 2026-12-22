"""SQLite persistence layer for enrolled face encodings and attendance records."""

from datetime import datetime, timezone
import json
import sqlite3
from typing import Any, Dict, List, Optional

import numpy as np


class AttendanceDatabase:
    """Lightweight SQLite store for users, face embeddings, and attendance logs."""

    def __init__(self, db_path: str = "attendance.db") -> None:
        self.db_path = db_path
        self._init_schema()

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row
        return conn

    def _init_schema(self) -> None:
        with self._connect() as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS users (
                    user_id TEXT PRIMARY KEY,
                    full_name TEXT NOT NULL,
                    encoding_json TEXT NOT NULL,
                    created_at TEXT NOT NULL
                )
                """
            )
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS attendance_logs (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    user_id TEXT NOT NULL,
                    full_name TEXT NOT NULL,
                    timestamp TEXT NOT NULL,
                    latitude REAL NOT NULL,
                    longitude REAL NOT NULL,
                    distance_meters REAL NOT NULL,
                    confidence REAL NOT NULL,
                    status TEXT NOT NULL,
                    FOREIGN KEY (user_id) REFERENCES users(user_id)
                )
                """
            )
            conn.commit()

    def upsert_user(
        self, user_id: str, full_name: str, encoding: np.ndarray
    ) -> Dict[str, str]:
        now = datetime.now(timezone.utc).isoformat()
        encoding_json = json.dumps(encoding.astype(float).tolist())
        with self._connect() as conn:
            conn.execute(
                """
                INSERT INTO users (user_id, full_name, encoding_json, created_at)
                VALUES (?, ?, ?, ?)
                ON CONFLICT(user_id) DO UPDATE SET
                    full_name = excluded.full_name,
                    encoding_json = excluded.encoding_json,
                    created_at = excluded.created_at
                """,
                (user_id.strip(), full_name.strip(), encoding_json, now),
            )
            conn.commit()
        return {"user_id": user_id.strip(), "full_name": full_name.strip(), "created_at": now}

    def get_all_users_with_encodings(self) -> List[Dict[str, Any]]:
        with self._connect() as conn:
            rows = conn.execute(
                "SELECT user_id, full_name, encoding_json, created_at FROM users ORDER BY full_name ASC"
            ).fetchall()
        results: List[Dict[str, Any]] = []
        for row in rows:
            results.append(
                {
                    "user_id": row["user_id"],
                    "full_name": row["full_name"],
                    "encoding": np.array(json.loads(row["encoding_json"]), dtype=np.float64),
                    "created_at": row["created_at"],
                }
            )
        return results

    def list_users(self) -> List[Dict[str, str]]:
        with self._connect() as conn:
            rows = conn.execute(
                "SELECT user_id, full_name, created_at FROM users ORDER BY full_name ASC"
            ).fetchall()
        return [dict(row) for row in rows]

    def get_user(self, user_id: str) -> Optional[Dict[str, Any]]:
        with self._connect() as conn:
            row = conn.execute(
                "SELECT user_id, full_name, encoding_json, created_at FROM users WHERE user_id = ?",
                (user_id.strip(),),
            ).fetchone()
        if row is None:
            return None
        return {
            "user_id": row["user_id"],
            "full_name": row["full_name"],
            "encoding": np.array(json.loads(row["encoding_json"]), dtype=np.float64),
            "created_at": row["created_at"],
        }

    def log_attendance(
        self,
        user_id: str,
        full_name: str,
        latitude: float,
        longitude: float,
        distance_meters: float,
        confidence: float,
        status: str = "PRESENT",
    ) -> Dict[str, Any]:
        timestamp = datetime.now(timezone.utc).isoformat()
        with self._connect() as conn:
            cur = conn.execute(
                """
                INSERT INTO attendance_logs
                    (user_id, full_name, timestamp, latitude, longitude, distance_meters, confidence, status)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    user_id,
                    full_name,
                    timestamp,
                    latitude,
                    longitude,
                    round(distance_meters, 2),
                    round(confidence, 4),
                    status,
                ),
            )
            conn.commit()
            record_id = cur.lastrowid
        return {
            "id": record_id,
            "user_id": user_id,
            "full_name": full_name,
            "timestamp": timestamp,
            "latitude": latitude,
            "longitude": longitude,
            "distance_meters": round(distance_meters, 2),
            "confidence": round(confidence, 4),
            "status": status,
        }

    def get_attendance_logs(self, limit: int = 50) -> List[Dict[str, Any]]:
        with self._connect() as conn:
            rows = conn.execute(
                """
                SELECT id, user_id, full_name, timestamp, latitude, longitude,
                       distance_meters, confidence, status
                FROM attendance_logs
                ORDER BY id DESC
                LIMIT ?
                """,
                (limit,),
            ).fetchall()
        return [dict(row) for row in rows]
