import Cocoa
import FlutterMacOS
import ServiceManagement

@main
class AppDelegate: FlutterAppDelegate {
  // MainMenu.xib keeps the window hidden at launch. A normal launch shows it
  // here; a launch by the login item leaves it hidden, and the app runs from
  // the menu bar.
  @objc func applicationDidFinishLaunching(_ notification: Notification) {
    let atLogin = Self.launchedAsLoginItem()
    StartupChannel.shared.finishLaunching(atLogin: atLogin)
    if !atLogin {
      mainFlutterWindow?.makeKeyAndOrderFront(self)
    }
  }

  // Closing the window hides it to the menu bar; processing keeps running.
  // Quit comes from the menu-bar menu or ⌘Q.
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  // Clicking the Dock icon brings a hidden window back.
  override func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool)
    -> Bool
  {
    if !flag {
      for window in sender.windows {
        window.makeKeyAndOrderFront(self)
      }
    }
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  // The "open application" event says whether the login item started us.
  private static func launchedAsLoginItem() -> Bool {
    let event = NSAppleEventManager.shared().currentAppleEvent
    return event?.eventID == kAEOpenApplication
      && event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue
        == keyAELaunchedAsLogInItem
  }
}

/// The `mute_around/startup` method channel: the login item that starts Mute
/// Around when the user logs in (SMAppService) and whether this run was
/// started by it. The contract is documented in
/// lib/features/background/data/datasources/login_item_data_source.dart.
final class StartupChannel {
  static let shared = StartupChannel()

  /// `nil` until the app finishes launching; answers wait until then.
  private var launchedAtLogin: Bool?
  private var waiting: [FlutterResult] = []

  func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "mute_around/startup", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  func finishLaunching(atLogin: Bool) {
    launchedAtLogin = atLogin
    for result in waiting {
      result(atLogin)
    }
    waiting.removeAll()
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let service = SMAppService.mainApp
    switch call.method {
    case "launchedAtLogin":
      if let launchedAtLogin {
        result(launchedAtLogin)
      } else {
        waiting.append(result)
      }
    case "loginItemStatus":
      result(Self.describe(service.status))
    case "setLoginItemEnabled":
      guard let enabled = call.arguments as? Bool else {
        result(FlutterError(code: "BAD_ARGUMENTS", message: "Expected a bool", details: nil))
        return
      }
      do {
        switch (enabled, service.status) {
        case (true, .notRegistered), (true, .notFound):
          try service.register()
        case (false, .enabled), (false, .requiresApproval):
          try service.unregister()
        default:
          break
        }
        result(Self.describe(service.status))
      } catch {
        result(
          FlutterError(
            code: "LOGIN_ITEM_FAILED", message: error.localizedDescription, details: nil))
      }
    case "openLoginItemSettings":
      SMAppService.openSystemSettingsLoginItems()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func describe(_ status: SMAppService.Status) -> String {
    switch status {
    case .enabled:
      return "enabled"
    case .requiresApproval:
      // Registered, but turned off in System Settings → Login Items.
      return "blockedBySystem"
    case .notRegistered, .notFound:
      return "disabled"
    @unknown default:
      return "disabled"
    }
  }
}
