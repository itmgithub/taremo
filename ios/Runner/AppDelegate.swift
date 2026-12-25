import Flutter
import UIKit
import UniformTypeIdentifiers
import UserNotifications
// Needed for FlutterLocalNotificationsPlugin.setPluginRegistrantCallback.
import flutter_local_notifications
// Background refresh of the planned alarms (BGAppRefreshTask).
import workmanager_apple

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// The system's "save" and "open" dialogs (FileExchange in Dart).
  private let fileExchange = FileExchange()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Lets flutter_local_notifications show and handle notifications.
    UNUserNotificationCenter.current().delegate = self

    // Tops up the planned alarms in the background, best effort:
    // iOS decides when it runs; 12 hours is the earliest. The identifier is
    // in BGTaskSchedulerPermittedIdentifiers (Info.plist) and matches
    // lib/services/background.dart.
    WorkmanagerPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    WorkmanagerPlugin.registerPeriodicTask(
      withIdentifier: "nl.notmi.taremo.resync",
      earliestBeginInSeconds: NSNumber(value: 12 * 60 * 60)
    )
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    // Makes plugins available in the isolate that handles notification actions.
    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // This app's page in the Settings app (SystemSettings in Dart).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TaremoSystem") {
      let channel = FlutterMethodChannel(
        name: "nl.notmi.taremo/system",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        // The Appearance row in Settings.bundle writes to the same key.
        let appearanceKey = "appearance"
        switch call.method {
        case "openAppSettings":
          if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
          }
          result(nil)
        case "getAppearance":
          result(UserDefaults.standard.string(forKey: appearanceKey))
        case "setAppearance":
          UserDefaults.standard.set(call.arguments as? String, forKey: appearanceKey)
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TaremoFiles") {
      let channel = FlutterMethodChannel(
        name: "nl.notmi.taremo/files",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { [fileExchange] call, result in
        fileExchange.handle(call, result: result)
      }
    }
  }
}

/// Shows UIDocumentPickerViewController to save a file where the user
/// chooses (Files, iCloud Drive, …) or to pick one. No permission needed.
final class FileExchange: NSObject, UIDocumentPickerDelegate {
  /// Matches maxBackupBytes in lib/application/backup/backup_format.dart.
  private static let maxOpenBytes = 1024 * 1024

  private var pending: FlutterResult?
  private var saving = false
  private var temporaryFile: URL?

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard pending == nil else {
      result(FlutterError(code: "busy", message: "A file dialog is already open", details: nil))
      return
    }
    switch call.method {
    case "save":
      guard
        let args = call.arguments as? [String: Any],
        let name = args["fileName"] as? String,
        let bytes = args["bytes"] as? FlutterStandardTypedData
      else {
        result(FlutterError(code: "args", message: "fileName and bytes needed", details: nil))
        return
      }
      // The exporter copies a file, so write it to a temporary one first.
      let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
      do {
        try bytes.data.write(to: url, options: .atomic)
      } catch {
        result(FlutterError(code: "io", message: error.localizedDescription, details: nil))
        return
      }
      temporaryFile = url
      saving = true
      present(UIDocumentPickerViewController(forExporting: [url], asCopy: true), result)
    case "open":
      saving = false
      // Any file: a backup sent by mail or chat often has a generic type.
      present(
        UIDocumentPickerViewController(forOpeningContentTypes: [.json, .data], asCopy: true),
        result
      )
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func present(_ picker: UIDocumentPickerViewController, _ result: @escaping FlutterResult) {
    guard let top = Self.topViewController() else {
      result(FlutterError(code: "ui", message: "No window to show the dialog in", details: nil))
      return
    }
    pending = result
    picker.delegate = self
    top.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    if saving {
      finish(true)
      return
    }
    guard let url = urls.first else {
      finish(nil)
      return
    }
    do {
      let handle = try FileHandle(forReadingFrom: url)
      defer { try? handle.close() }
      // One byte more than Dart accepts, so it can refuse a file that is
      // too large.
      let data = try handle.read(upToCount: Self.maxOpenBytes + 1) ?? Data()
      finish(FlutterStandardTypedData(bytes: data))
    } catch {
      finish(FlutterError(code: "io", message: error.localizedDescription, details: nil))
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    finish(saving ? false : nil)
  }

  private func finish(_ value: Any?) {
    if let url = temporaryFile {
      try? FileManager.default.removeItem(at: url)
      temporaryFile = nil
    }
    pending?(value)
    pending = nil
  }

  private static func topViewController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap(\.windows)
      .first { $0.isKeyWindow }
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}
