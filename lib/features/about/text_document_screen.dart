import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/ui/adaptive/adaptive_controls.dart';
import 'package:taremo/ui/adaptive/adaptive_scaffold.dart';

/// Shows a plain-text document: a license, the privacy policy or the AI
/// notice. Either [text] or an [asset] path is given.
class TextDocumentScreen extends StatelessWidget {
  const TextDocumentScreen({
    required this.title,
    this.asset,
    this.text,
    super.key,
  }) : assert(asset != null || text != null, 'asset or text is required');

  final String title;
  final String? asset;
  final String? text;

  Future<String> _load() {
    final text = this.text;
    if (text != null) return Future.syncValue(text);
    final asset = this.asset;
    if (asset == null) throw StateError('asset or text is required');
    return rootBundle.loadString(asset);
  }

  @override
  Widget build(BuildContext context) {
    return AdaptiveScaffold(
      title: title,
      largeTitle: false,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverToBoxAdapter(
            child: FutureBuilder<String>(
              future: _load(),
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (data == null) {
                  return const Center(child: AdaptiveProgress());
                }
                return SelectableText(
                  _plain(data),
                  style: bodyStyle(context).copyWith(fontSize: 15, height: 1.4),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  /// Removes the most visible Markdown syntax so documents read as text.
  static String _plain(String markdown) => markdown
      .replaceAll(RegExp(r'^#{1,6}\s*', multiLine: true), '')
      .replaceAll('**', '')
      .replaceAll(RegExp(r'^_(.*)_$', multiLine: true), r'$1')
      .replaceAll(RegExp(r'^---$', multiLine: true), '')
      .replaceAll(r'\*', '*');
}
