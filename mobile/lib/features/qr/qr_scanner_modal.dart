// lib/features/qr/qr_scanner_modal.dart
// Interactive racing cockpit QR code scanner & manual Wi-Fi connection modal.

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/providers.dart';
import '../../network/ws_client.dart';
import '../../theme/app_theme.dart';

class QrScannerModal extends ConsumerStatefulWidget {
  const QrScannerModal({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => const QrScannerModal(),
    );
  }

  @override
  ConsumerState<QrScannerModal> createState() => _QrScannerModalState();
}

class _QrScannerModalState extends ConsumerState<QrScannerModal> {
  late MobileScannerController _controller;
  bool _isProcessing = false;
  bool _cameraError = false;
  bool _torchEnabled = false;
  String? _errorMessage;
  final TextEditingController _manualInputController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _manualInputController.dispose();
    super.dispose();
  }

  void _handleQrData(String rawData) {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      String ip = '';
      int port = 9731;
      String? token;

      final trimmed = rawData.trim();

      if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
        // Parse JSON payload
        final jsonMap = jsonDecode(trimmed) as Map<String, dynamic>;
        ip = jsonMap['ip']?.toString() ?? '';
        if (jsonMap['port'] != null) {
          port = int.tryParse(jsonMap['port'].toString()) ?? 9731;
        }
        if (jsonMap['token'] != null &&
            jsonMap['token'].toString().isNotEmpty) {
          token = jsonMap['token'].toString();
        }
      } else if (trimmed.startsWith('ws://') ||
          trimmed.startsWith('http://') ||
          trimmed.startsWith('apexdrive://')) {
        // Parse URI
        final uri = Uri.parse(trimmed.replaceFirst('apexdrive://', 'http://'));
        ip = uri.host;
        port = uri.port > 0 ? uri.port : 9731;
        token = uri.queryParameters['token'];
      } else if (trimmed.contains(':')) {
        // Format: 192.168.1.5:9731
        final parts = trimmed.split(':');
        ip = parts[0].trim();
        port = int.tryParse(parts[1].trim()) ?? 9731;
      } else {
        // Just an IP address
        ip = trimmed;
      }

      if (ip.isEmpty) {
        throw const FormatException('No valid IP address found in QR code');
      }

      // Haptic confirmation
      HapticFeedback.heavyImpact();

      // Update and save settings
      final currentSettings = ref.read(settingsProvider);
      final updatedSettings = currentSettings.copyWith(
        pcAddress: ip,
        port: port,
        pairingToken: token,
      );
      ref.read(settingsProvider.notifier).update(updatedSettings);

      // Connect immediately
      ref.read(wsClientProvider.notifier).connect(updatedSettings);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF00E676),
            behavior: SnackBarBehavior.floating,
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.black, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'QR Matched: Connecting to $ip:$port...',
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
        _errorMessage = 'Invalid QR format: $e';
      });
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      _manualInputController.text = data.text!;
      _handleQrData(data.text!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final isCompact = screenSize.width < 560;
    final modalW = (screenSize.width - 32).clamp(280.0, 640.0);
    final modalH =
        (screenSize.height - 64).clamp(360.0, isCompact ? 620.0 : 480.0);
    final accent = Theme.of(context).colorScheme.primary;

    final viewfinder = Container(
      margin: const EdgeInsets.all(12),
      height: isCompact ? 200 : null,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!_cameraError)
            MobileScanner(
              controller: _controller,
              onDetect: (capture) {
                for (final barcode in capture.barcodes) {
                  if (barcode.rawValue != null) {
                    _handleQrData(barcode.rawValue!);
                    break;
                  }
                }
              },
              errorBuilder: (context, error) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() => _cameraError = true);
                  }
                });
                return const SizedBox.shrink();
              },
            ),
          if (_cameraError)
            Container(
              padding: const EdgeInsets.all(16),
              color: AppTheme.surface,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.camera_alt_outlined,
                        color: AppTheme.textMuted, size: 36),
                    const SizedBox(height: 8),
                    const Text(
                      'Camera Unavailable',
                      style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Paste or type your Windows Hub address below.',
                      style: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 11),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: _pasteFromClipboard,
                      icon: const Icon(Icons.paste, size: 14),
                      label: const Text('Paste Connection URL',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          if (!_cameraError)
            IgnorePointer(
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  border: Border.all(
                      color: accent.withValues(alpha: 0.7), width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          if (!_cameraError)
            Positioned(
              bottom: 6,
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      _torchEnabled ? Icons.flash_on : Icons.flash_off,
                      color: _torchEnabled ? Colors.amber : Colors.white70,
                      size: 18,
                    ),
                    onPressed: () {
                      _controller.toggleTorch();
                      setState(() => _torchEnabled = !_torchEnabled);
                    },
                    tooltip: 'Toggle Flash',
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.cameraswitch,
                        color: Colors.white70, size: 18),
                    onPressed: () => _controller.switchCamera(),
                    tooltip: 'Flip Camera',
                  ),
                ],
              ),
            ),
        ],
      ),
    );

    final manualForm = Padding(
      padding: EdgeInsets.fromLTRB(isCompact ? 14 : 0, 8, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'DIRECT / PASTE CONNECT',
            style: TextStyle(
              color: accent,
              fontWeight: FontWeight.w700,
              fontSize: 11,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Enter IP:Port or paste connection details from the Windows Hub:',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _manualInputController,
            style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'e.g. 192.168.1.50:9731',
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              suffixIcon: IconButton(
                icon: const Icon(Icons.paste,
                    size: 17, color: AppTheme.textMuted),
                onPressed: _pasteFromClipboard,
                tooltip: 'Paste',
              ),
            ),
            onSubmitted: (val) {
              if (val.trim().isNotEmpty) {
                _handleQrData(val);
              }
            },
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: () {
              final text = _manualInputController.text.trim();
              if (text.isNotEmpty) {
                _handleQrData(text);
              }
            },
            icon: const Icon(Icons.bolt_rounded, size: 16),
            label: const Text('Connect Now'),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border:
                    Border.all(color: AppTheme.error.withValues(alpha: 0.4)),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: AppTheme.error, fontSize: 11),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.wifi_rounded, color: accent, size: 16),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Make sure your phone and PC are on the same Wi-Fi network or Mobile Hotspot.',
                    style:
                        TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Container(
        width: modalW,
        height: modalH,
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.qr_code_scanner, color: accent, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Connect Phone to PC',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Scan the QR code in ApexDrive Windows Hub',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close,
                        color: AppTheme.textMuted, size: 20),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            Expanded(
              child: isCompact
                  ? SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [viewfinder, manualForm],
                      ),
                    )
                  : Row(
                      children: [
                        Expanded(flex: 6, child: viewfinder),
                        Expanded(
                          flex: 5,
                          child: SingleChildScrollView(child: manualForm),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
