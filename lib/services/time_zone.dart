import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

bool _databaseLoaded = false;

/// Sets the device's time zone as `tz.local`, for evaluating schedules.
///
/// Called at start-up, when the app comes back to the foreground (the user
/// may have travelled) and in background work. If the zone cannot be read,
/// the previous one is kept; the first time, UTC is used rather than
/// failing.
Future<void> refreshLocalTimeZone() async {
  if (!_databaseLoaded) {
    tzdata.initializeTimeZones();
    _databaseLoaded = true;
  }
  try {
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));
  } on Object {
    if (!_hasLocal) tz.setLocalLocation(tz.UTC);
  }
}

bool get _hasLocal {
  try {
    tz.local;
    return true;
  } on Object {
    return false;
  }
}
