import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:taremo/features/scanner/scanner_controls.dart';
import 'package:taremo/features/scanner/viewfinder.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';
import 'package:taremo/ui/adaptive/platform.dart';
import 'package:taremo/ui/theme/app_theme.dart';

/// Builds the camera image of the scanner.
typedef ScannerPreviewBuilder = Widget Function(
  BuildContext context, {
  required MobileScannerController controller,
  required void Function(BarcodeCapture capture) onDetect,
  required Widget Function(BuildContext, MobileScannerException) errorBuilder,
});

/// The scanner's camera image: the real camera. Only the store screenshots
/// (`tool/screenshots/`) replace it, because simulators have no camera.
final scannerPreviewProvider = Provider<ScannerPreviewBuilder>(
  (ref) =>
      (
        context, {
        required controller,
        required onDetect,
        required errorBuilder,
      }) => MobileScanner(
        controller: controller,
        onDetect: onDetect,
        errorBuilder: errorBuilder,
      ),
);

/// The full-screen QR scanner. What a code does is up to [onCode].
class ScannerView extends ConsumerStatefulWidget {
  const ScannerView({
    required this.title,
    required this.onCode,
    this.allowTyping = false,
    super.key,
  });

  final String title;

  /// Handles the text of a scanned code. Returns `true` when it closed the
  /// scanner, `false` to scan again. The camera is off in the meantime.
  final Future<bool> Function(String raw) onCode;

  /// Whether the code may be typed instead of scanned.
  final bool allowTyping;

  @override
  ConsumerState<ScannerView> createState() => _ScannerViewState();
}

class _ScannerViewState extends ConsumerState<ScannerView> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _busy = false;

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    final raw = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (raw != null) await _handleCode(raw);
  }

  /// Lets the user type the code instead of scanning it.
  Future<void> _enterCode() async {
    final l10n = AppLocalizations.of(context);
    final code = await showAdaptiveTextPrompt(
      context,
      title: l10n.scannerEnterCode,
      message: l10n.scannerHint,
      confirmLabel: l10n.commonOk,
      fieldLabel: l10n.taskEditorCode,
    );
    if (code != null && code.trim().isNotEmpty) await _handleCode(code);
  }

  Future<void> _handleCode(String raw) async {
    if (_busy) return;
    _busy = true;
    await _controller.stop();
    if (!mounted) return;
    final closed = await widget.onCode(raw);
    if (closed || !mounted) return;
    _busy = false;
    await _controller.start();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final body = Stack(
      fit: StackFit.expand,
      children: [
        ref.watch(scannerPreviewProvider)(
          context,
          controller: _controller,
          onDetect: (capture) => unawaited(_onDetect(capture)),
          errorBuilder: (context, error) => PermissionMessage(l10n: l10n),
        ),
        // Not over the message that explains why there is no camera image.
        ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, state, _) => state.error == null
              ? const Viewfinder()
              : const SizedBox.shrink(),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: MediaQuery.paddingOf(context).bottom + 32,
          child: Column(
            children: [
              Text(
                l10n.scannerHint,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontSize: 16,
                  shadows: [Shadow(blurRadius: 8)],
                ),
              ),
              const SizedBox(height: 16),
              TorchButton(controller: _controller, label: l10n.scannerTorch),
              if (widget.allowTyping)
                AdaptiveButton(
                  label: l10n.scannerEnterCode,
                  onPressed: () => unawaited(_enterCode()),
                ),
            ],
          ),
        ),
      ],
    );

    if (isCupertino) {
      // Always dark, like the Camera app: in light mode the title would
      // otherwise be black on the black camera background.
      return CupertinoTheme(
        data: cupertinoTheme(Brightness.dark),
        child: Builder(
          builder: (context) => CupertinoPageScaffold(
            navigationBar: CupertinoNavigationBar(
              middle: Text(widget.title),
              leading: cupertinoBackButton(context),
            ),
            backgroundColor: const Color(0xFF000000),
            child: body,
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(widget.title)),
      body: body,
    );
  }
}
