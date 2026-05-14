import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ocr_scanner_app/app/theme/app_theme.dart';
import 'package:ocr_scanner_app/core/di/injection_container.dart';
import 'package:ocr_scanner_app/core/constants/app_constants.dart';
import 'package:ocr_scanner_app/features/home/presentation/pages/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  await configureDependencies();
  runApp(const OcrScannerApp());
}

final class OcrScannerApp extends StatelessWidget {
  const OcrScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}
