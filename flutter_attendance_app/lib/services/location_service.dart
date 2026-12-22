import 'package:geolocator/geolocator.dart';
import '../config/app_config.dart';
import '../models/attendance_models.dart';

class LocationService {
  Future<Position> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Please enable GPS.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permission denied.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission permanently denied. Enable it in system settings.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  Future<GeofenceStatus> checkGeofence({
    required double targetLat,
    required double targetLng,
    double radiusMeters = AppConfig.maxGeofenceRadiusMeters,
  }) async {
    final pos = await getCurrentPosition();
    final distance = Geolocator.distanceBetween(
      pos.latitude,
      pos.longitude,
      targetLat,
      targetLng,
    );

    return GeofenceStatus(
      latitude: pos.latitude,
      longitude: pos.longitude,
      distanceMeters: distance,
      allowedRadiusMeters: radiusMeters,
      isWithinZone: distance <= radiusMeters,
    );
  }
}
