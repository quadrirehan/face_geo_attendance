import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../services/face_api_service.dart';
import '../services/location_service.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _locationService = LocationService();
  final _api = FaceApiService();

  CameraController? _camera;
  bool _busy = false;
  String? _statusMessage;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    final front = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    final controller = CameraController(front, ResolutionPreset.medium, enableAudio: false);
    await controller.initialize();
    if (mounted) setState(() => _camera = controller);
  }

  @override
  void dispose() {
    _camera?.dispose();
    super.dispose();
  }

  Future<void> _captureAndMark() async {
    if (_camera == null || !_camera!.value.isInitialized) return;
    setState(() {
      _busy = true;
      _statusMessage = 'Verifying 100m geofence...';
      _isSuccess = false;
    });

    try {
      final cfg = await AppConfig.load();
      final geo = await _locationService.checkGeofence(
        targetLat: cfg.targetLat,
        targetLng: cfg.targetLng,
      );

      if (!geo.isWithinZone) {
        setState(() {
          _statusMessage =
              'Blocked: You are ${geo.distanceMeters.toStringAsFixed(1)}m away '
              '(must be within 100m).';
          _isSuccess = false;
        });
        return;
      }

      setState(() => _statusMessage = 'Within 100m. Running facial recognition...');
      final photo = await _camera!.takePicture();

      final resp = await _api.markAttendance(
        imageFile: File(photo.path),
        latitude: geo.latitude,
        longitude: geo.longitude,
        targetLat: cfg.targetLat,
        targetLng: cfg.targetLng,
      );

      setState(() {
        _isSuccess = resp.success;
        _statusMessage = resp.message;
      });
    } catch (e) {
      setState(() {
        _isSuccess = false;
        _statusMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mark Attendance')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _camera != null && _camera!.value.isInitialized
                    ? CameraPreview(_camera!)
                    : const Center(child: CircularProgressIndicator()),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: _busy ? null : _captureAndMark,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(_busy ? 'Verifying...' : 'Verify Face & Mark Attendance'),
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _statusMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _isSuccess ? const Color(0xFF0F766E) : const Color(0xFFB91C1C),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
