import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ocr_scanner_app/core/di/injection_container.dart';
import 'package:ocr_scanner_app/features/card_scanner/presentation/bloc/card_scanner_cubit.dart';
import 'package:ocr_scanner_app/features/card_scanner/presentation/bloc/card_scanner_state.dart';
import 'package:ocr_scanner_app/shared/utils/local_file_image.dart';
import 'package:ocr_scanner_app/shared/widgets/confidence_chip.dart';
import 'package:ocr_scanner_app/shared/widgets/key_value_tile.dart';
import 'package:ocr_scanner_app/shared/widgets/section_card.dart';

final class CardScannerPage extends StatefulWidget {
  const CardScannerPage({super.key});

  @override
  State<CardScannerPage> createState() => _CardScannerPageState();
}

class _CardScannerPageState extends State<CardScannerPage> {
  CameraController? _controller;
  var _initializing = true;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _setupCamera();
  }

  Future<void> _setupCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _cameraError = 'No cameras found on this device.';
          _initializing = false;
        });
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.veryHigh,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      await controller.setFlashMode(FlashMode.off);
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (!mounted) return;
      setState(() {
        _controller = controller;
        _initializing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cameraError = e.toString();
        _initializing = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CardScannerCubit(sl()),
      child: Scaffold(
        appBar: AppBar(title: const Text('Card Scanner')),
        body: BlocConsumer<CardScannerCubit, CardScannerState>(
          listener: (context, state) {
            if (state is CardScannerFailure) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.failure.message)));
            }
          },
          builder: (context, state) {
            if (state is CardScannerSuccess) {
              return _SuccessView(
                state: state,
                onRetry: () => context.read<CardScannerCubit>().reset(),
              );
            }
            if (state is CardScannerProcessing) {
              return _ProcessingView(imagePath: state.imagePath);
            }
            if (_initializing) {
              return const Center(child: CircularProgressIndicator());
            }
            if (_cameraError != null || _controller == null) {
              return _CameraError(message: _cameraError ?? 'Camera unavailable');
            }
            return _LivePreview(controller: _controller!, onCapture: () => _capture(context));
          },
        ),
      ),
    );
  }

  Future<void> _capture(BuildContext context) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    try {
      final file = await controller.takePicture();
      if (!context.mounted) return;
      await context.read<CardScannerCubit>().processCapturedImage(file.path);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Capture failed: $e')));
    }
  }
}

final class _LivePreview extends StatelessWidget {
  const _LivePreview({required this.controller, required this.onCapture});

  final CameraController controller;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              CameraPreview(controller),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Portrait lock is on. Fill the frame, tilt the card slightly to kill mirror glare on shiny or silver emboss. Flash stays off. The app runs several contrast, invert, gamma, and sharpen passes for OCR.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onCapture,
                icon: const Icon(Icons.camera),
                label: const Text('Capture & OCR'),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

final class _ProcessingView extends StatelessWidget {
  const _ProcessingView({required this.imagePath});

  final String imagePath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = localFileImage(imagePath, fit: BoxFit.cover);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: preview,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 12),
              Expanded(child: Text('Running on-device OCR…', style: theme.textTheme.titleMedium)),
            ],
          ),
        ],
      ),
    );
  }
}

final class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.state, required this.onRetry});

  final CardScannerSuccess state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = state.snapshot.details;
    final preview = localFileImage(state.snapshot.imagePath, fit: BoxFit.cover);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(aspectRatio: 16 / 10, child: preview),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: 'Extracted details',
          child: Column(
            children: [
              KeyValueTile(title: 'Card number', value: d.maskedNumber, icon: Icons.credit_card),
              KeyValueTile(title: 'Expiry', value: d.expiryDisplay ?? '—', icon: Icons.date_range),
              KeyValueTile(title: 'Cardholder', value: d.holderName ?? '—', icon: Icons.person),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Tip: many debit cards print embossed light digits on a busy background and omit the name on the front. Use bright, even light, avoid glare, fill the frame, and retry. OCR uses your photo plus extra contrast/inverted passes to help read metallic-looking numbers.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Confidence',
          child: Column(
            children: [
              ConfidenceChip(label: 'Number', value: d.numberConfidence),
              const SizedBox(height: 12),
              ConfidenceChip(label: 'Expiry', value: d.expiryConfidence),
              const SizedBox(height: 12),
              ConfidenceChip(label: 'Name', value: d.nameConfidence),
              const SizedBox(height: 12),
              ConfidenceChip(label: 'Overall (conservative)', value: d.overallConfidence),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          d.hasValidatedNumber
              ? 'Luhn checksum passed. Never store or transmit full PANs in production apps without PCI controls.'
              : 'Could not validate a PAN with Luhn. The preview is still shown for manual verification.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry scan'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

final class _CameraError extends StatelessWidget {
  const _CameraError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam_off, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text('Camera error', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
