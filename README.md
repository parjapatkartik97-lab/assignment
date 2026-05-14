# OCR Scanner App

Flutter app for **on-device text recognition** (Google ML Kit) with **custom parsing** (no third-party parsing libraries) for:

- **Cards:** PAN, expiry, cardholder name, plus Luhn validation  
- **Passbooks:** IFSC, account number, account holder name  

Parsing and cleanup are plain Dart under `lib/core/parsers/`.

## Requirements

- Flutter **stable** (see `pubspec.yaml` for the SDK constraint)
- Android device or emulator with a camera (main target)
- iOS builds with the camera and photo library usage strings in `Info.plist`

## Setup

```bash
cd assignment
flutter pub get
flutter run
```

### Android

- `minSdk` **24** for CameraX and ML Kit compatibility  
- `CAMERA` declared in `AndroidManifest.xml`  
- Portrait orientation locked at the activity level  

### iOS

- `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` in `ios/Runner/Info.plist`  
- Portrait-only interface orientations for iPhone and iPad  

## OCR limitations

**Embossed, foil, or otherwise shiny card text** often does not parse reliably.

Specular highlights flatten contrast, digits disappear into glare, and ML Kit may return partial or empty text. The app applies several image variants (contrast, invert, gamma, sharpen) and merges results, but **physical capture quality still dominates**: clipped highlights cannot be recovered in software.

Within the scope of this project, **time and complexity were capped** on camera tuning and preprocessing, so this remains a known weak area—not a bug in the parser alone.

## Future improvements

- **Preprocessing:** stronger glare handling (e.g. local contrast, exposure-aware pipelines, or guided capture UX)  
- **OCR:** more passes or fusion (rotations, crops, confidence-weighted merging—not only extra filters on the full frame)  
- **Parsing:** broader layout and issuer templates, clearer separation when OCR glues lines together  

## Architecture

Layered layout under `lib/`:

```
lib/
  app/                 # Theming
  core/
    constants/
    di/                # GetIt wiring
    error/             # Failures + Result
    extensions/
    logging/           # Debug-only parse logs
    models/
    parsers/           # OCR cleanup + parsers + strategies
    utils/             # Luhn, etc.
  features/
    home/
    card_scanner/      # data / domain / presentation
    passbook_scanner/
  shared/
    services/          # ML Kit OCR
    utils/
    widgets/
```

**DI** (`lib/core/di/injection_container.dart`): `OcrService` → `MlKitOcrService`, parsers, repositories that run OCR then parse.

## Dependencies (main)

| Area   | Package                         | Role                          |
|--------|---------------------------------|-------------------------------|
| State  | `flutter_bloc`                | UI state via `Cubit`          |
| DI     | `get_it`                      | Service locator               |
| OCR    | `google_mlkit_text_recognition` | On-device Latin script       |
| Camera | `camera`                      | Preview + still capture       |
| Media  | `image_picker`                | Gallery / camera for passbook |
| Models | `equatable`                   | Value equality                |

## Parsing (summary)

**Cleanup:** `OcrCleanupPipeline` keeps **newlines** while normalizing punctuation and horizontal space so unrelated numbers are not merged.

**Cards (`parseCard`):** Strategies under `lib/core/parsers/card/strategies/`—PAN candidates with homoglyph fixes only in digit-heavy contexts, expiry (delimited and compact), name heuristics (blocked tokens, expiry-like lines). **Luhn** in `lib/core/utils/luhn.dart`.

**Passbooks (`parsePassbook`):** IFSC regex with tail noise fixes; account candidates scored with label context and penalties (e.g. mobile-like runs); name heuristics with banking keyword filters.

**Confidence:** Per-field scores plus a conservative overall (roughly the weakest field) so partial reads are not overstated.

**Logging:** `ParseLogger` only in **debug** builds.

## Trade-offs

- Heuristic parsers fit common layouts; odd scans need code changes or manual review.  
- Showing a masked PAN is **not** PCI compliance; production needs vaulting, tokens, and policy.  
- **Web:** `camera` and ML Kit are not supported here; a stub exists so non-mobile targets still compile.

Out of scope for this repo: hosted OCR, trainable layout models, and golden image tests against ML Kit (output varies by device).

## Tests

```bash
flutter test
```

Covers Luhn, `parseCard`, `parsePassbook`, and a minimal widget smoke test.

## Screens

- **Home:** entry points and short copy  
- **Card scanner:** portrait preview → capture → results, confidence, retry  
- **Passbook scanner:** pick image → results, confidence, restart  

## License

Add a license if you reuse this beyond evaluation or coursework.
