"""Quick standalone demo showing how to import face_attendance_lib directly."""

import argparse
from pathlib import Path

from face_attendance_lib import AttendanceConfig, AttendanceDatabase, FaceAttendanceEngine, validate_geofence


def main() -> None:
    parser = argparse.ArgumentParser(description="Test face_attendance_lib locally.")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_geo = sub.add_parser("check-geo", help="Verify if a coordinate is within 100m.")
    p_geo.add_argument("--lat", type=float, required=True)
    p_geo.add_argument("--lng", type=float, required=True)
    p_geo.add_argument("--target-lat", type=float, required=True)
    p_geo.add_argument("--target-lng", type=float, required=True)

    p_enroll = sub.add_parser("enroll", help="Enroll a user face image.")
    p_enroll.add_argument("--user-id", required=True)
    p_enroll.add_argument("--name", required=True)
    p_enroll.add_argument("--image", required=True)

    p_id = sub.add_parser("identify", help="Identify a face from an image.")
    p_id.add_argument("--image", required=True)

    args = parser.parse_args()
    cfg = AttendanceConfig()
    db = AttendanceDatabase(cfg.database_path)
    engine = FaceAttendanceEngine(config=cfg, database=db)

    if args.cmd == "check-geo":
        res = validate_geofence(args.lat, args.lng, args.target_lat, args.target_lng, 100.0)
        print(res)
    elif args.cmd == "enroll":
        data = Path(args.image).read_bytes()
        print(engine.register_user(args.user_id, args.name, data))
    elif args.cmd == "identify":
        data = Path(args.image).read_bytes()
        print(engine.identify_face(data))


if __name__ == "__main__":
    main()
