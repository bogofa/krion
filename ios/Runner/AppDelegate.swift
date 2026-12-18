import AppTrackingTransparency
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var attChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "krakio/att",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    attChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "requestTrackingAuthorization" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.requestTrackingWhenActive(result: result)
    }
  }

  private func requestTrackingWhenActive(result: @escaping FlutterResult) {
    guard #available(iOS 14.5, *) else {
      result("authorized")
      return
    }

    let current = ATTrackingManager.trackingAuthorizationStatus
    if current != .notDetermined {
      result(Self.statusString(current))
      return
    }

    let triggerRequest = {
      // Short settle delay ensures the system ATT alert renders reliably on iPadOS & iOS.
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
        ATTrackingManager.requestTrackingAuthorization { status in
          DispatchQueue.main.async {
            result(Self.statusString(status))
          }
        }
      }
    }

    DispatchQueue.main.async {
      if UIApplication.shared.applicationState == .active {
        triggerRequest()
      } else {
        var observer: NSObjectProtocol?
        observer = NotificationCenter.default.addObserver(
          forName: UIApplication.didBecomeActiveNotification,
          object: nil,
          queue: .main
        ) { _ in
          if let obs = observer {
            NotificationCenter.default.removeObserver(obs)
          }
          triggerRequest()
        }
      }
    }
  }

  @available(iOS 14, *)
  private static func statusString(_ status: ATTrackingManager.AuthorizationStatus) -> String {
    switch status {
    case .authorized:
      return "authorized"
    case .denied:
      return "denied"
    case .restricted:
      return "restricted"
    case .notDetermined:
      return "notDetermined"
    @unknown default:
      return "unknown"
    }
  }
}
