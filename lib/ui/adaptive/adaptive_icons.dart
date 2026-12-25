import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taremo/ui/adaptive/platform.dart';

/// Platform icons: SF Symbols-style on iOS, Material Symbols on Android.
abstract final class AdaptiveIcons {
  static IconData _pick(IconData material, IconData cupertino) =>
      isCupertino ? cupertino : material;

  static IconData get scan =>
      _pick(Icons.qr_code_scanner, CupertinoIcons.qrcode_viewfinder);
  static IconData get qrCode => _pick(Icons.qr_code_2, CupertinoIcons.qrcode);
  static IconData get taskCode =>
      _pick(Icons.pin_outlined, CupertinoIcons.textformat_123);
  static IconData get show =>
      _pick(Icons.visibility_outlined, CupertinoIcons.eye);
  static IconData get hide =>
      _pick(Icons.visibility_off_outlined, CupertinoIcons.eye_slash);
  static IconData get history => _pick(Icons.history, CupertinoIcons.clock);
  static IconData get settings =>
      _pick(Icons.settings_outlined, CupertinoIcons.gear_alt);
  static IconData get add => _pick(Icons.add, CupertinoIcons.add);
  static IconData get repeat => _pick(Icons.repeat, CupertinoIcons.repeat);
  static IconData get timer =>
      _pick(Icons.timer_outlined, CupertinoIcons.timer);
  static IconData get lock => _pick(Icons.lock_outline, CupertinoIcons.lock);
  static IconData get language => _pick(Icons.language, CupertinoIcons.globe);
  static IconData get appearance =>
      _pick(Icons.brightness_6_outlined, CupertinoIcons.circle_lefthalf_fill);
  static IconData get tasks =>
      _pick(Icons.checklist, CupertinoIcons.list_bullet);
  static IconData get ladder =>
      _pick(Icons.emoji_events_outlined, CupertinoIcons.rosette);
  static IconData get backup =>
      _pick(Icons.save_alt_outlined, CupertinoIcons.square_arrow_up);
  static IconData get restore =>
      _pick(Icons.settings_backup_restore, CupertinoIcons.square_arrow_down);
  static IconData get resetPoints =>
      _pick(Icons.restart_alt, CupertinoIcons.arrow_counterclockwise);
  static IconData get clearHistory =>
      _pick(Icons.delete_sweep_outlined, CupertinoIcons.trash);
  static IconData get password =>
      _pick(Icons.password, CupertinoIcons.lock_shield);
  static IconData get permissions =>
      _pick(Icons.notifications_outlined, CupertinoIcons.bell);
  static IconData get about => _pick(Icons.info_outline, CupertinoIcons.info);
  static IconData get torch =>
      _pick(Icons.flashlight_on_outlined, CupertinoIcons.lightbulb);
  static IconData get delete =>
      _pick(Icons.delete_outline, CupertinoIcons.delete);
  static IconData get check =>
      _pick(Icons.check_circle, CupertinoIcons.check_mark_circled_solid);
  static IconData get missed =>
      _pick(Icons.cancel_outlined, CupertinoIcons.xmark_circle);
  static IconData get ignored =>
      _pick(Icons.do_not_disturb_on_outlined, CupertinoIcons.minus_circle);
  static IconData get warning => _pick(
    Icons.warning_amber_rounded,
    CupertinoIcons.exclamationmark_triangle,
  );
  static IconData get close => _pick(Icons.close, CupertinoIcons.xmark);
  static IconData get mail => _pick(Icons.mail_outline, CupertinoIcons.mail);
  static IconData get notifications =>
      _pick(Icons.notifications_outlined, CupertinoIcons.bell);
  static IconData get alarm => _pick(Icons.alarm, CupertinoIcons.alarm);
  static IconData get fullScreen =>
      _pick(Icons.smartphone_outlined, CupertinoIcons.device_phone_portrait);
  static IconData get battery =>
      _pick(Icons.battery_alert_outlined, CupertinoIcons.battery_25);
}
