import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static const double maxGeofenceRadiusMeters = 100.0;

  static const String defaultBaseUrl = 'http://10.0.2.2:8000';
  static const double defaultTargetLat = 19.8762;
  static const double defaultTargetLng = 75.3433;

  static const _kBaseUrl = 'api_base_url';
  static const _kTargetLat = 'target_lat';
  static const _kTargetLng = 'target_lng';

  final String baseUrl;
  final double targetLat;
  final double targetLng;

  const AppConfig({
    required this.baseUrl,
    required this.targetLat,
    required this.targetLng,
  });

  static Future<AppConfig> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AppConfig(
      baseUrl: prefs.getString(_kBaseUrl) ?? defaultBaseUrl,
      targetLat: prefs.getDouble(_kTargetLat) ?? defaultTargetLat,
      targetLng: prefs.getDouble(_kTargetLng) ?? defaultTargetLng,
    );
  }

  static Future<void> save({
    required String baseUrl,
    required double targetLat,
    required double targetLng,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrl, baseUrl.trim().replaceAll(RegExp(r'/$'), ''));
    await prefs.setDouble(_kTargetLat, targetLat);
    await prefs.setDouble(_kTargetLng, targetLng);
  }
}
