import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// A button in the navigation bar (or the FAB on Android).
class AdaptiveAction {
  const AdaptiveAction({
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;

  /// Without an icon the action is shown as a text button.
  final IconData? icon;
  final VoidCallback? onPressed;
}

/// iOS: the back button of a pushed screen, labelled for VoiceOver ("Back").
/// Flutter's own back button shows only the chevron, without a label.
/// `null` on the first screen.
Widget? cupertinoBackButton(BuildContext context) {
  if (!(ModalRoute.of(context)?.canPop ?? false)) return null;
  return Semantics(
    label: CupertinoLocalizations.of(context).backButtonLabel,
    button: true,
    excludeSemantics: true,
    child: const CupertinoNavigationBarBackButton(),
  );
}

/// The widest the content of a screen gets (lists, forms), in logical
/// pixels: about the readable width the system apps use on a tablet.
const double maxContentWidth = 680;

/// A page with a platform navigation bar and scrolling [slivers].
///
/// iOS: `CupertinoSliverNavigationBar` with a large title that collapses.
/// Android: `SliverAppBar.large` and an optional floating action button.
class AdaptiveScaffold extends StatelessWidget {
  const AdaptiveScaffold({
    required this.title,
    required this.slivers,
    this.actions = const [],
    this.primaryAction,
    this.leadingAction,
    this.largeTitle = true,
    super.key,
  });

  final String title;
  final List<Widget> slivers;

  /// Shown in the navigation bar.
  final List<AdaptiveAction> actions;

  /// Android: floating action button. iOS: first navigation bar action.
  final AdaptiveAction? primaryAction;

  /// Replaces the back button, e.g. "Cancel" in an editor.
  final AdaptiveAction? leadingAction;

  /// Large collapsing title (lists) or a standard bar (forms).
  final bool largeTitle;

  @override
  Widget build(BuildContext context) =>
      isCupertino ? _buildCupertino(context) : _buildMaterial(context);

  /// [slivers], centred at most [maxContentWidth] wide on tablets and in
  /// landscape; the navigation bar keeps the full width, as in the system
  /// apps.
  List<Widget> _readable(BuildContext context) {
    final extra = MediaQuery.sizeOf(context).width - maxContentWidth;
    if (extra <= 0) return slivers;
    final padding = EdgeInsets.symmetric(horizontal: extra / 2);
    return [
      for (final sliver in slivers)
        SliverPadding(padding: padding, sliver: sliver),
    ];
  }

  Widget _buildCupertino(BuildContext context) {
    final all = [?primaryAction, ...actions];
    final trailing = all.isEmpty
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [for (final a in all) _cupertinoButton(a)],
          );
    final leadingAction = this.leadingAction;
    final leading = leadingAction == null
        ? cupertinoBackButton(context)
        : _cupertinoButton(leadingAction);
    if (!largeTitle) {
      // Forms use a standard bar, like the editors in the system apps.
      return CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          middle: Text(title),
          trailing: trailing,
          leading: leading,
        ),
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              ..._readable(context),
              const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
            ],
          ),
        ),
      );
    }
    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          CupertinoSliverNavigationBar(
            // The bar does not redraw its large title when only the text
            // changes (e.g. after switching the language); a new key makes
            // it rebuild.
            key: ValueKey(title),
            largeTitle: Text(title),
            trailing: trailing,
            leading: leading,
          ),
          ..._readable(context),
          const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
        ],
      ),
    );
  }

  Widget _cupertinoButton(AdaptiveAction action) {
    final icon = action.icon;
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(44, 44),
      onPressed: action.onPressed,
      child: icon == null
          ? Text(action.label)
          : Icon(icon, semanticLabel: action.label),
    );
  }

  Widget _buildMaterial(BuildContext context) {
    final primary = primaryAction;
    final leading = leadingAction;
    final materialActions = [
      for (final a in actions)
        if (a.icon == null)
          TextButton(onPressed: a.onPressed, child: Text(a.label))
        else
          IconButton(
            onPressed: a.onPressed,
            icon: Icon(a.icon),
            tooltip: a.label,
          ),
      const SizedBox(width: 4),
    ];
    final leadingWidget = leading == null
        ? null
        : IconButton(
            onPressed: leading.onPressed,
            icon: Icon(leading.icon ?? Icons.close),
            tooltip: leading.label,
          );
    return Scaffold(
      floatingActionButton: primary == null
          ? null
          : FloatingActionButton.extended(
              onPressed: primary.onPressed,
              icon: primary.icon == null ? null : Icon(primary.icon),
              label: Text(primary.label),
            ),
      body: CustomScrollView(
        slivers: [
          if (largeTitle)
            SliverAppBar.large(
              title: Text(title),
              actions: materialActions,
              leading: leadingWidget,
            )
          else
            SliverAppBar(
              pinned: true,
              title: Text(title),
              actions: materialActions,
              leading: leadingWidget,
            ),
          ..._readable(context),
          SliverPadding(
            padding: EdgeInsets.only(bottom: primary == null ? 24 : 96),
          ),
        ],
      ),
    );
  }
}
