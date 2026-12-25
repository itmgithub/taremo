import 'package:package_info_plus/package_info_plus.dart';

/// The installed app's version, as set in `pubspec.yaml`.
class AppVersion {
  const AppVersion({required this.version, required this.buildNumber});

  /// `X.Y.Z`, without a `v`.
  final String version;

  /// `YYYYMMDD##`: build date plus a daily counter.
  final String buildNumber;
}

/// Reads information about the installed app.
abstract interface class AppInfo {
  /// The version and build number of the installed app.
  Future<AppVersion> version();
}

/// [AppInfo] via `package_info_plus`.
class PackageInfoAppInfo implements AppInfo {
  const PackageInfoAppInfo();

  @override
  Future<AppVersion> version() async {
    final info = await PackageInfo.fromPlatform();
    return AppVersion(version: info.version, buildNumber: info.buildNumber);
  }
}
