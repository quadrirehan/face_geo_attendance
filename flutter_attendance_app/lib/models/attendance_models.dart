class GeofenceStatus {
  final double latitude;
  final double longitude;
  final double distanceMeters;
  final double allowedRadiusMeters;
  final bool isWithinZone;

  const GeofenceStatus({
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    required this.allowedRadiusMeters,
    required this.isWithinZone,
  });
}

class AttendanceRecord {
  final int id;
  final String userId;
  final String fullName;
  final DateTime timestamp;
  final double latitude;
  final double longitude;
  final double distanceMeters;
  final double confidence;
  final String status;

  const AttendanceRecord({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.timestamp,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    required this.confidence,
    required this.status,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
      userId: json['user_id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      distanceMeters: (json['distance_meters'] as num?)?.toDouble() ?? 0.0,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      status: json['status']?.toString() ?? 'PRESENT',
    );
  }
}

class AttendanceResponse {
  final bool success;
  final String message;
  final AttendanceRecord? record;

  const AttendanceResponse({
    required this.success,
    required this.message,
    this.record,
  });
}
