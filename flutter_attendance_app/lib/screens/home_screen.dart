import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/attendance_models.dart';
import '../services/location_service.dart';
import 'attendance_screen.dart';
import 'enroll_screen.dart';
import 'history_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _locationService = LocationService();
  GeofenceStatus? _status;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _refreshLocation();
  }

  Future<void> _refreshLocation() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cfg = await AppConfig.load();
      final status = await _locationService.checkGeofence(
        targetLat: cfg.targetLat,
        targetLng: cfg.targetLng,
      );
      if (mounted) setState(() => _status = status);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inZone = _status?.isWithinZone ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('FaceGeo Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
              _refreshLocation();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshLocation,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              elevation: 0,
              color: inZone ? const Color(0xFFCCFBF1) : const Color(0xFFFEE2E2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          inZone ? Icons.verified_user : Icons.location_off,
                          color: inZone ? const Color(0xFF0F766E) : const Color(0xFFB91C1C),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _loading
                              ? 'Checking GPS location...'
                              : inZone
                                  ? 'Inside 100m Geofence'
                                  : 'Outside 100m Geofence',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_error != null)
                      Text(_error!, style: const TextStyle(color: Color(0xFF991B1B)))
                    else if (_status != null)
                      Text(
                        'Distance: ${_status!.distanceMeters.toStringAsFixed(1)} m '
                        '(allowed: 100 m)\n'
                        'Lat: ${_status!.latitude.toStringAsFixed(6)}, '
                        'Lng: ${_status!.longitude.toStringAsFixed(6)}',
                      ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _loading ? null : _refreshLocation,
                      icon: const Icon(Icons.my_location, size: 18),
                      label: const Text('Refresh GPS'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AttendanceScreen()),
                );
              },
              icon: const Icon(Icons.face_retouching_natural),
              label: const Text('Mark Attendance (Face + 100m GPS)'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EnrollScreen()),
                );
              },
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Register New Face'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoryScreen()),
                );
              },
              icon: const Icon(Icons.history),
              label: const Text('View Attendance Logs'),
            ),
          ],
        ),
      ),
    );
  }
}
