import 'package:url_launcher/url_launcher.dart';

/// Opens other apps, such as the mail app.
abstract interface class ExternalLinks {
  /// Opens the mail app with a new message to [address].
  Future<void> composeEmail(String address);
}

/// [ExternalLinks] via `url_launcher`.
class UrlLauncherExternalLinks implements ExternalLinks {
  const UrlLauncherExternalLinks();

  @override
  Future<void> composeEmail(String address) async {
    await launchUrl(Uri(scheme: 'mailto', path: address));
  }
}
