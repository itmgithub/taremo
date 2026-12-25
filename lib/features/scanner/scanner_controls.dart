import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_icons.dart';

/// Switches the flashlight; hidden when the camera has none.
class TorchButton extends StatelessWidget {
  const TorchButton({required this.controller, required this.label, super.key});

  final MobileScannerController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, state, _) {
        if (state.torchState == TorchState.unavailable) {
          return const SizedBox.shrink();
        }
        final on = state.torchState == TorchState.on;
        return Semantics(
          label: label,
          button: true,
          toggled: on,
          child: GestureDetector(
            onTap: () => unawaited(controller.toggleTorch()),
            child: CircleAvatar(
              radius: 28,
              backgroundColor: on
                  ? const Color(0xFFFFFFFF)
                  : const Color(0x66000000),
              child: Icon(
                AdaptiveIcons.torch,
                color: on ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Shown instead of the camera image when the app may not use the camera.
class PermissionMessage extends ConsumerWidget {
  const PermissionMessage({required this.l10n, super.key});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const white = Color(0xFFFFFFFF);
    return ColoredBox(
      color: const Color(0xFF000000),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.scannerNoPermissionTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.scannerNoPermissionBody,
                textAlign: TextAlign.center,
                style: const TextStyle(color: white),
              ),
              const SizedBox(height: 16),
              AdaptiveButton(
                label: l10n.scannerOpenSettings,
                filled: true,
                onPressed: () => unawaited(
                  ref.read(systemSettingsProvider).openAppSettings(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
