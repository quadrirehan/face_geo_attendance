import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../services/location_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _urlCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();
  final _location = LocationService();
  String? _msg;

  @override
  void initState() {
    super.initState();
    AppConfig.load().then((cfg) {
      _urlCtrl.text = cfg.baseUrl;
      _latCtrl.text = cfg.targetLat.toString();
      _lngCtrl.text = cfg.targetLng.toString();
    });
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  Future<void> _useCurrentGpsAsTarget() async {
    try {
      final pos = await _location.getCurrentPosition();
      _latCtrl.text = pos.latitude.toStringAsFixed(6);
      _lngCtrl.text = pos.longitude.toStringAsFixed(6);
      setState(() => _msg = 'Captured current GPS coordinates.');
    } catch (e) {
      setState(() => _msg = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _save() async {
    final lat = double.tryParse(_latCtrl.text.trim());
    final lng = double.tryParse(_lngCtrl.text.trim());
    if (lat == null || lng == null || _urlCtrl.text.trim().isEmpty) {
      setState(() => _msg = 'Please enter a valid URL, latitude, and longitude.');
      return;
    }
    await AppConfig.save(
      baseUrl: _urlCtrl.text.trim(),
      targetLat: lat,
      targetLng: lng,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved.')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Geofence & Server Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _urlCtrl,
            decoration: const InputDecoration(
              labelText: 'Python API Base URL',
              hintText: 'http://192.168.1.10:8000',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _latCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(
              labelText: 'Target Latitude',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _lngCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(
              labelText: 'Target Longitude',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _useCurrentGpsAsTarget,
            icon: const Icon(Icons.gps_fixed),
            label: const Text('Use My Current Location as 100m Center'),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Save Settings')),
          if (_msg != null) ...[
            const SizedBox(height: 12),
            Text(_msg!, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
