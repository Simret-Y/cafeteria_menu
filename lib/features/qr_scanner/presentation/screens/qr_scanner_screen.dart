import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../orders/domain/entities/order_status.dart';
import '../../../staff/presentation/providers/staff_providers.dart';

enum _CameraViewState {
  idle,
  starting,
  active,
  permissionDenied,
  unavailable,
  error,
}

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  static const MethodChannel _cameraSettingsChannel = MethodChannel(
    'cafeteria/camera',
  );

  final _codeController = TextEditingController();
  final _scannerController = MobileScannerController(autoStart: false);

  _CameraViewState _cameraState = _CameraViewState.idle;
  bool _scanInProgress = false;
  bool _hasVerified = false;
  bool _resultValid = false;
  String? _resultMessage;

  @override
  void initState() {
    super.initState();
    _scannerController.addListener(_handleScannerState);
  }

  @override
  void dispose() {
    _scannerController.removeListener(_handleScannerState);
    _codeController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  void _handleScannerState() {
    if (!mounted) return;

    final state = _scannerController.value;
    final error = state.error;
    if (error?.errorCode == MobileScannerErrorCode.permissionDenied) {
      setState(() {
        _cameraState = _CameraViewState.permissionDenied;
      });
      return;
    }

    if (error != null) {
      setState(() {
        _cameraState = _CameraViewState.error;
        _resultMessage = _cameraErrorMessage(error);
      });
      return;
    }

    if (state.isInitialized &&
        (state.availableCameras == null || state.availableCameras == 0)) {
      setState(() => _cameraState = _CameraViewState.unavailable);
      return;
    }

    if (state.isRunning) {
      setState(() => _cameraState = _CameraViewState.active);
    }
  }

  Future<void> _startCamera() async {
    if (_cameraState == _CameraViewState.starting ||
        _scannerController.value.isStarting) {
      return;
    }

    setState(() {
      _cameraState = _CameraViewState.starting;
      _resultMessage = null;
    });

    try {
      await _scannerController.start();
    } on MobileScannerException catch (error) {
      if (!mounted) return;
      setState(() {
        _cameraState =
            error.errorCode == MobileScannerErrorCode.permissionDenied
            ? _CameraViewState.permissionDenied
            : _CameraViewState.error;
        _resultMessage = _cameraErrorMessage(error);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cameraState = _CameraViewState.error;
        _resultMessage = 'The camera could not start. Check device camera availability and retry.';
      });
    }
  }

  Future<void> _openAppSettings() async {
    try {
      await _cameraSettingsChannel.invokeMethod<void>('openAppSettings');
    } on PlatformException catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open app settings. Open device Settings and enable Camera for this app.',
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open app settings. Open device Settings and enable Camera for this app.',
            ),
          ),
        );
    }
  }

  Future<void> _verifyCode(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty || _scanInProgress) return;

    setState(() {
      _scanInProgress = true;
      _hasVerified = false;
      _resultMessage = null;
    });

    try {
      final cameraState = _scannerController.value;
      if (cameraState.isRunning) {
        await _scannerController.stop();
      }
      if (!mounted) return;

      final orders = ref.read(incomingOrdersProvider).value ?? const [];
      final order = orders
          .where((candidate) => candidate.id == code)
          .firstOrNull;

      if (order == null) {
        _finishVerification(
          valid: false,
          message: 'Order $code was not found.',
        );
        return;
      }

      if (order.status != OrderStatus.ready) {
        _finishVerification(
          valid: false,
          message: 'Order $code cannot be completed before it is ready.',
        );
        return;
      }

      final saved = await ref
          .read(staffOrderStatusUpdateProvider.notifier)
          .updateStatus(code, OrderStatus.completed);
      if (!mounted) return;
      _finishVerification(
        valid: saved,
        message: saved
            ? '$code verified. Pickup completed.'
            : 'Could not complete pickup for $code.',
      );
    } catch (_) {
      if (!mounted) return;
      _finishVerification(
        valid: false,
        message:
            'Could not verify $code. Check the camera and order, then retry.',
      );
    }
  }

  void _finishVerification({required bool valid, required String message}) {
    if (!mounted) return;
    setState(() {
      _scanInProgress = false;
      _hasVerified = true;
      _resultValid = valid;
      _resultMessage = message;
      if (_cameraState == _CameraViewState.active) {
        _cameraState = _CameraViewState.idle;
      }
    });
  }

  Future<void> _scanAgain() async {
    setState(() {
      _hasVerified = false;
      _resultValid = false;
      _resultMessage = null;
    });
    await _startCamera();
  }

  void _handleDetected(BarcodeCapture capture) {
    if (_scanInProgress || _hasVerified) return;
    final code = capture.barcodes
        .where((barcode) => barcode.rawValue?.isNotEmpty ?? false)
        .map((barcode) => barcode.rawValue!)
        .firstOrNull;
    if (code == null) return;
    _verifyCode(code);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('QR Scanner')),
      bottomNavigationBar: const AppBottomNav(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: AspectRatio(aspectRatio: 1, child: _buildCameraArea(theme)),
          ),
          const SizedBox(height: 16),
          Text('Or enter pickup code', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('qr_code_field'),
                  controller: _codeController,
                  enabled: !_scanInProgress,
                  decoration: const InputDecoration(
                    hintText: 'ORD-104',
                    prefixIcon: Icon(Icons.confirmation_number_outlined),
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: _verifyCode,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(92, 56)),
                onPressed: _scanInProgress
                    ? null
                    : () => _verifyCode(_codeController.text),
                child: _scanInProgress
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Verify'),
              ),
            ],
          ),
          if (_hasVerified) ...[
            const SizedBox(height: 16),
            Card(
              color: _resultValid
                  ? theme.colorScheme.primaryContainer
                  : theme.colorScheme.errorContainer,
              child: ListTile(
                leading: Icon(
                  _resultValid ? Icons.check_circle : Icons.error_outline,
                  color: _resultValid
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                title: Text(_resultMessage ?? ''),
                trailing: FilledButton.tonal(
                  onPressed: _scanAgain,
                  child: const Text('Scan again'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCameraArea(ThemeData theme) {
    switch (_cameraState) {
      case _CameraViewState.active:
        return Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: _scannerController,
              onDetect: _handleDetected,
              onDetectError: (error, stackTrace) {
                if (!mounted) return;
                setState(() {
                  _cameraState = _CameraViewState.error;
                  _resultMessage =
                      'Scanning failed. Restart the camera and try again.';
                });
              },
              errorBuilder: (context, error) => _CameraMessage(
                icon: Icons.error_outline,
                title: 'Camera unavailable',
                message: _cameraErrorMessage(error),
                actionLabel: 'Retry',
                onAction: _startCamera,
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                color: Colors.black54,
                child: const Text(
                  'Point the camera at an order QR code',
                  style: TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        );
      case _CameraViewState.starting:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Starting camera...'),
            ],
          ),
        );
      case _CameraViewState.permissionDenied:
        return _CameraMessage(
          icon: Icons.no_photography_outlined,
          title: 'Camera permission denied',
          message: 'Camera access is required to scan QR codes. You can retry, or enable Camera in app settings.',
          actionLabel: 'Retry',
          onAction: _startCamera,
          secondaryLabel: 'Open App Settings',
          onSecondary: _openAppSettings,
        );
      case _CameraViewState.unavailable:
        return _CameraMessage(
          icon: Icons.videocam_off_outlined,
          title: 'Camera unavailable',
          message: 'No usable camera was found or the camera is currently unavailable.',
          actionLabel: 'Retry',
          onAction: _startCamera,
        );
      case _CameraViewState.error:
        return _CameraMessage(
          icon: Icons.error_outline,
          title: 'Camera error',
          message: _resultMessage ?? 'The camera could not be initialized.',
          actionLabel: 'Retry',
          onAction: _startCamera,
        );
      case _CameraViewState.idle:
        return _CameraMessage(
          icon: Icons.qr_code_scanner,
          title: 'Scan an order QR code',
          message: 'Camera access is used only to scan cafeteria order codes.',
          actionLabel: 'Start Camera',
          onAction: _startCamera,
        );
    }
  }

  String _cameraErrorMessage(MobileScannerException error) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'Camera permission was denied. Allow Camera access and retry.';
      case MobileScannerErrorCode.controllerDisposed:
        return 'The camera was closed. Restart the scanner.';
      case MobileScannerErrorCode.controllerAlreadyInitialized:
        return 'The camera is already in use. Close other camera screens and retry.';
      default:
        return error.errorDetails?.message ??
            'The camera could not start. Please retry.';
    }
  }
}

class _CameraMessage extends StatelessWidget {
  const _CameraMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: theme.colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            title,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
          if (secondaryLabel != null && onSecondary != null) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: onSecondary,
              child: Text(secondaryLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
