import 'package:flutter/material.dart';
import 'package:ocr_scanner_app/core/constants/app_constants.dart';
import 'package:ocr_scanner_app/features/card_scanner/presentation/pages/card_scanner_page.dart';
import 'package:ocr_scanner_app/features/passbook_scanner/presentation/pages/passbook_scanner_page.dart';

final class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'On-device OCR with handwritten parsing pipelines. No third-party parsing libraries.',
            style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          _FeatureCard(
            title: 'Card scanner',
            subtitle: 'Camera capture → ML Kit OCR → custom PAN/expiry/name extraction + Luhn validation.',
            icon: Icons.credit_card,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CardScannerPage())),
          ),
          const SizedBox(height: 12),
          _FeatureCard(
            title: 'Passbook scanner',
            subtitle: 'Gallery or camera → OCR → IFSC detection + ranked account number selection + name heuristics.',
            icon: Icons.menu_book_outlined,
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PassbookScannerPage())),
          ),
        ],
      ),
    );
  }
}

final class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.title, required this.subtitle, required this.icon, required this.onTap});

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(color: theme.colorScheme.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                child: Padding(padding: const EdgeInsets.all(12), child: Icon(icon, color: theme.colorScheme.primary)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(subtitle, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
