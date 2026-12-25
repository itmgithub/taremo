import 'package:material_ui/material_ui.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// What the colour of an [AdaptiveIconBadge] says.
enum BadgeTone { accent, attention, warning, destructive, muted }

/// The icon at the start of a row, on a softly tinted rounded square, like
/// the rows in the system Settings apps.
class AdaptiveIconBadge extends StatelessWidget {
  const AdaptiveIconBadge(
    this.icon, {
    this.tone = BadgeTone.accent,
    this.semanticLabel,
    super.key,
  });

  final IconData icon;
  final BadgeTone tone;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      BadgeTone.accent => accentColor(context),
      BadgeTone.attention => attentionColor(context),
      BadgeTone.warning => warningColor(context),
      BadgeTone.destructive => destructiveColor(context),
      BadgeTone.muted => secondaryTextColor(context),
    };
    return Container(
      width: isCupertino ? 30 : 40,
      height: isCupertino ? 30 : 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(isCupertino ? 8 : 12),
      ),
      child: Icon(
        icon,
        size: isCupertino ? 19 : 22,
        color: color,
        semanticLabel: semanticLabel,
      ),
    );
  }
}
