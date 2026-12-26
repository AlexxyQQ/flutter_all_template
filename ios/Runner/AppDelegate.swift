import Flutter
import UIKit
import UserNotifications
#if canImport(IosAwnCore)
import IosAwnCore
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // UIScene lifecycle: plugins register once the scene's implicit engine exists.
  // Because didFinishLaunchingNotification has already fired by this point,
  // mark AwesomeNotifications launched so getInitialNotificationAction never hangs.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    #if canImport(IosAwnCore)
    AwesomeNotifications.didFinishLaunch = true
    #endif
  }
}
