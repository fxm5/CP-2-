import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'app_localizations.dart';
import 'favourite_story_page.dart';

class QrScanPage extends StatefulWidget {
  const QrScanPage({super.key});

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> {
  late final MobileScannerController controller;
  bool _isProcessing = false;
  bool _flashOn = false;
  String _debugLastSeen = '';

  @override
  void initState() {
    super.initState();
    controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
      formats: const [BarcodeFormat.qrCode],
    );
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final status = await Permission.camera.request();
    debugPrint('📷 Camera permission status: $status');
    if (!status.isGranted && mounted) {
      _showPermissionDenied();
    }
  }

  void _showPermissionDenied() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(context, 'camera_permission_needed')),
        content: Text(tr(context, 'camera_permission_needed')),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: Text(tr(context, 'cancel')),
          ),
          TextButton(
            onPressed: () {
              openAppSettings();
              Navigator.pop(ctx);
            },
            child: Text(tr(context, 'open_settings')),
          ),
        ],
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;

    final barcodes = capture.barcodes;
    debugPrint('🔍 Detected ${barcodes.length} barcode(s)');

    for (final b in barcodes) {
      final raw = b.rawValue;
      debugPrint('🔍 Raw value: $raw');

      if (raw == null || raw.isEmpty) continue;

      // Show on screen so we can see what was scanned
      if (mounted && _debugLastSeen != raw) {
        setState(() => _debugLastSeen = raw);
      }

      // Try to handle this code
      _handleQrDetected(raw);
      return; // stop after first valid attempt
    }
  }

  Future<void> _handleQrDetected(String code) async {
    if (_isProcessing) return;
    _isProcessing = true;

    debugPrint('✅ Handling QR: $code');

    try {
      if (!code.startsWith('aistory://v1/')) {
        debugPrint('❌ Not an AI Story QR');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr(context, 'invalid_qr')),
            backgroundColor: Colors.red,
          ),
        );
        // Allow re-scanning after 2 seconds
        await Future.delayed(const Duration(seconds: 2));
        _isProcessing = false;
        return;
      }

      final encoded = code.replaceFirst('aistory://v1/', '');
      debugPrint('📦 Encoded part: $encoded');

      final jsonStr = utf8.decode(base64Url.decode(encoded));
      debugPrint('📜 Decoded JSON: $jsonStr');

      final data = jsonDecode(jsonStr) as Map<String, dynamic>;

      final title = (data['t'] ?? 'Untitled').toString();
      final subtitle = (data['s'] ?? '').toString();
      final rawPages = data['p'] as List<dynamic>? ?? [];

      final pages = rawPages.map((p) {
        final map = Map<String, dynamic>.from(p);
        return StoryPageData(
          emoji: (map['e'] ?? '📖').toString(),
          text: (map['x'] ?? '').toString(),
          imagePrompt: '',
          imageUrl: (map['u'] ?? '').toString(),
        );
      }).toList();

      if (pages.isEmpty) {
        throw Exception('No pages found in QR');
      }

      debugPrint('🎉 Successfully parsed: "$title" with ${pages.length} pages');

      if (!mounted) return;

      // Stop the camera before navigating
      await controller.stop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(context, 'qr_loaded')),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );

      // Small delay so the snackbar shows
      await Future.delayed(const Duration(milliseconds: 300));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => StoryReaderPage(
            title: title,
            subtitle: subtitle,
            pages: pages,
          ),
        ),
      );
    } catch (e, st) {
      debugPrint('❌ QR parse error: $e\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${tr(context, 'invalid_qr')}: $e'),
          backgroundColor: Colors.red,
        ),
      );
      await Future.delayed(const Duration(seconds: 2));
      _isProcessing = false;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.blue,
        title: Text(tr(context, 'scan_qr')),
        actions: [
          IconButton(
            icon: Icon(_flashOn ? Icons.flash_on : Icons.flash_off),
            onPressed: () async {
              await controller.toggleTorch();
              setState(() => _flashOn = !_flashOn);
            },
          ),
          IconButton(
            icon: const Icon(Icons.flip_camera_ios),
            onPressed: () => controller.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
            errorBuilder: (context, error, child) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          size: 60, color: Colors.white),
                      const SizedBox(height: 12),
                      Text(
                        'Camera error: ${error.errorCode.name}',
                        style: const TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Go Back'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          // Scanning frame overlay
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          // Bottom hint
          Positioned(
            bottom: 50,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.qr_code_scanner, color: Colors.white),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr(context, 'scan_qr_hint'),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  if (_debugLastSeen.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Last seen: ${_debugLastSeen.length > 40 ? "${_debugLastSeen.substring(0, 40)}..." : _debugLastSeen}',
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 10,
                      ),
                      maxLines: 2,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Loading story...',
                      style: TextStyle(color: Colors.white),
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