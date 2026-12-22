import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../services/face_api_service.dart';

class EnrollScreen extends StatefulWidget {
  const EnrollScreen({super.key});

  @override
  State<EnrollScreen> createState() => _EnrollScreenState();
}

class _EnrollScreenState extends State<EnrollScreen> {
  final _userIdCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _api = FaceApiService();

  CameraController? _camera;
  bool _submitting = false;
  String? _message;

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
    _userIdCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _captureAndEnroll() async {
    if (_camera == null || !_camera!.value.isInitialized) return;
    if (_userIdCtrl.text.trim().isEmpty || _nameCtrl.text.trim().isEmpty) {
      setState(() => _message = 'Enter both User ID and Full Name.');
      return;
    }

    setState(() {
      _submitting = true;
      _message = null;
    });
    try {
      final photo = await _camera!.takePicture();
      final msg = await _api.enrollUser(
        userId: _userIdCtrl.text.trim(),
        fullName: _nameCtrl.text.trim(),
        imageFile: File(photo.path),
      );
      if (mounted) setState(() => _message = msg);
    } catch (e) {
      if (mounted) setState(() => _message = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Enroll User Face')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _userIdCtrl,
            decoration: const InputDecoration(
              labelText: 'User / Employee ID',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          AspectRatio(
            aspectRatio: 3 / 4,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _camera != null && _camera!.value.isInitialized
                  ? CameraPreview(_camera!)
                  : const Center(child: CircularProgressIndicator()),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _submitting ? null : _captureAndEnroll,
            child: Text(_submitting ? 'Enrolling...' : 'Capture & Register Face'),
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ],
      ),
    );
  }
}
