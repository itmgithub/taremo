import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/application/providers.dart';
import 'package:taremo/application/unlock_controller.dart';
import 'package:taremo/l10n/generated/app_localizations.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_dialogs.dart';
import 'package:taremo/ui/adaptive/adaptive_list.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

/// Settings → Password: set, change or remove it.
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _editing = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_password.text.length < 4) {
      setState(() => _error = l10n.securityTooShort);
      return;
    }
    if (_password.text != _repeat.text) {
      setState(() => _error = l10n.securityMismatch);
      return;
    }
    setState(() => _busy = true);
    await ref.read(passwordServiceProvider).setPassword(_password.text);
    // Unlock first, so the router never sees "password set, locked" here.
    ref
      ..read(unlockProvider.notifier).unlock()
      ..invalidate(hasPasswordProvider);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _editing = false;
      _error = null;
      _password.clear();
      _repeat.clear();
    });
    showAdaptiveToast(context, l10n.securitySaved);
  }

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showAdaptiveConfirm(
      context,
      title: l10n.securityRemovePassword,
      message: l10n.securityRemoveConfirm,
      confirmLabel: l10n.securityRemovePassword,
      destructive: true,
    );
    if (!ok) return;
    await ref.read(passwordServiceProvider).removePassword();
    ref.invalidate(hasPasswordProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasPassword = ref.watch(hasPasswordProvider).value ?? false;
    return AdaptiveScaffold(
      title: l10n.securityTitle,
      largeTitle: false,
      slivers: [
        SliverList.list(
          children: [
            AdaptiveSection(
              footer: l10n.securityForgotWarning,
              children: [
                AdaptiveSectionText(
                  hasPassword ? l10n.securitySet : l10n.securityNone,
                ),
                if (_editing) ...[
                  AdaptiveTextFieldTile(
                    label: l10n.securityNewPassword,
                    controller: _password,
                    obscureText: true,
                    autofocus: true,
                  ),
                  AdaptiveTextFieldTile(
                    label: l10n.securityRepeatPassword,
                    controller: _repeat,
                    obscureText: true,
                    error: _error,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: _busy
                        ? const Center(child: AdaptiveProgress())
                        : AdaptiveButton(
                            label: l10n.commonSave,
                            filled: true,
                            onPressed: _save,
                          ),
                  ),
                ] else
                  AdaptiveTile(
                    title: hasPassword
                        ? l10n.securityChangePassword
                        : l10n.securitySetPassword,
                    onTap: () => setState(() => _editing = true),
                  ),
                if (hasPassword && !_editing)
                  AdaptiveTile(
                    title: l10n.securityRemovePassword,
                    destructive: true,
                    showChevron: false,
                    onTap: _remove,
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
