import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ocr_scanner_app/core/di/injection_container.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/presentation/bloc/passbook_scanner_cubit.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/presentation/bloc/passbook_scanner_state.dart';
import 'package:ocr_scanner_app/shared/utils/local_file_image.dart';
import 'package:ocr_scanner_app/shared/widgets/confidence_chip.dart';
import 'package:ocr_scanner_app/shared/widgets/key_value_tile.dart';
import 'package:ocr_scanner_app/shared/widgets/section_card.dart';

final class PassbookScannerPage extends StatelessWidget {
  const PassbookScannerPage({super.key});

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: source, imageQuality: 92);
    if (file == null) return;
    if (!context.mounted) return;
    await context.read<PassbookScannerCubit>().processPickedImage(file.path);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PassbookScannerCubit(sl()),
      child: Scaffold(
        appBar: AppBar(title: const Text('Passbook Scanner')),
        body: BlocConsumer<PassbookScannerCubit, PassbookScannerState>(
          listener: (context, state) {
            if (state is PassbookScannerFailure) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.failure.message)));
            }
          },
          builder: (context, state) {
            if (state is PassbookScannerSuccess) {
              return _Success(state: state, onRetry: () => context.read<PassbookScannerCubit>().reset());
            }
            if (state is PassbookScannerProcessing) {
              return _Processing(imagePath: state.imagePath);
            }
            return _Empty(onGallery: () => _pick(context, ImageSource.gallery), onCamera: () => _pick(context, ImageSource.camera));
          },
        ),
      ),
    );
  }
}

final class _Empty extends StatelessWidget {
  const _Empty({required this.onGallery, required this.onCamera});

  final VoidCallback onGallery;
  final VoidCallback onCamera;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_book_outlined, size: 56, color: theme.colorScheme.primary),
              const SizedBox(height: 12),
              Text('Scan or upload', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                'Pick a clear photo of the passbook page. OCR runs on-device; parsing is fully custom.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(onPressed: onGallery, icon: const Icon(Icons.photo_library_outlined), label: const Text('Upload image')),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(onPressed: onCamera, icon: const Icon(Icons.photo_camera_outlined), label: const Text('Capture with camera')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _Processing extends StatelessWidget {
  const _Processing({required this.imagePath});

  final String imagePath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(16), child: localFileImage(imagePath, fit: BoxFit.cover))),
          const SizedBox(height: 16),
          Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 12),
              Expanded(child: Text('Parsing IFSC, account number, and name…', style: theme.textTheme.titleMedium)),
            ],
          ),
        ],
      ),
    );
  }
}

final class _Success extends StatelessWidget {
  const _Success({required this.state, required this.onRetry});

  final PassbookScannerSuccess state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = state.snapshot.details;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(aspectRatio: 16 / 10, child: localFileImage(state.snapshot.imagePath, fit: BoxFit.cover)),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: 'Extracted details',
          child: Column(
            children: [
              KeyValueTile(title: 'Account holder', value: d.accountHolderName ?? '—', icon: Icons.person),
              KeyValueTile(title: 'Account number', value: d.accountNumber ?? '—', icon: Icons.numbers),
              KeyValueTile(title: 'IFSC', value: d.ifscCode ?? '—', icon: Icons.account_balance),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: 'Confidence',
          child: Column(
            children: [
              ConfidenceChip(label: 'Name', value: d.nameConfidence),
              const SizedBox(height: 12),
              ConfidenceChip(label: 'Account number', value: d.accountConfidence),
              const SizedBox(height: 12),
              ConfidenceChip(label: 'IFSC', value: d.ifscConfidence),
              const SizedBox(height: 12),
              ConfidenceChip(label: 'Overall (conservative)', value: d.overallConfidence),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Heuristics rank multiple digit runs to avoid phone numbers and dates. IFSC is matched with a noise-tolerant pattern.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Start over')),
      ],
    );
  }
}
