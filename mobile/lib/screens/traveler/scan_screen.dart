import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'consent_share_screen.dart';

/// Scans the vendor's proof-request QR with ML Kit (on-device).
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Start explicitly so the camera (re)initializes once permission is granted.
    unawaited(_controller.start());
  }

  // Restart the camera when returning to the app (e.g. after granting the
  // permission in Settings) — this is what fixes the "stuck error" case.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        unawaited(_controller.start());
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        unawaited(_controller.stop());
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final b in capture.barcodes) {
      final raw = b.rawValue;
      if (raw == null) continue;
      try {
        final data = jsonDecode(raw);
        if (data is Map && data['type'] == 'proof-request') {
          _handled = true;
          final claims = Map<String, dynamic>.from(data['required_claims'] ?? {});
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ConsentShareScreen(
                sessionId: data['session_id'],
                requiredClaims: claims,
              ),
            ),
          ).then((_) => setState(() => _handled = false));
        }
      } catch (_) {
        // not our QR — ignore
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) {
              return Container(
                color: Colors.black,
                alignment: Alignment.center,
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.no_photography_outlined,
                        color: Colors.white70, size: 52),
                    const SizedBox(height: 16),
                    const Text('Camera unavailable',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Text(
                      'Code: ${error.errorCode.name}\n\n'
                      'Enable Camera for trevEZ:\n'
                      'Settings → Apps → trevEZ → Permissions → Camera → Allow,\n'
                      'then tap Retry.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => unawaited(_controller.start()),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry camera'),
                    ),
                  ],
                ),
              );
            },
          ),
          Container(color: Colors.black.withValues(alpha: 0.35)),
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.verified, width: 3),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Scan to verify',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 6),
                  const StatusChip(
                      label: 'ML Kit · on-device camera',
                      icon: Icons.center_focus_strong),
                  const Spacer(),
                  const Center(
                    child: Text('Point at the vendor\'s proof-request QR',
                        style: TextStyle(color: Colors.white70)),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton.filledTonal(
                        onPressed: () => _controller.toggleTorch(),
                        icon: const Icon(Icons.flashlight_on_outlined),
                      ),
                      const SizedBox(width: 16),
                      IconButton.filledTonal(
                        onPressed: () => _controller.switchCamera(),
                        icon: const Icon(Icons.cameraswitch_outlined),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
