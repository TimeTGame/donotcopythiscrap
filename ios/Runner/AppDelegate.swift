import AVFoundation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let pushChannelName = "org.sharix.mobile/push"
  private let attentionChannelName = "org.sharix.mobile/attention"
  private var pushChannel: FlutterMethodChannel?
  private var attentionChannel: FlutterMethodChannel?
  private var attentionPlayer: AVAudioPlayer?
  private var apnsToken: String?
  private var initialNotification: [String: Any]?
  private var pendingOpenedNotification: [String: Any]?
  private var dartPushReady = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    if let payload = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
      initialNotification = normalizeDictionary(payload)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: pushChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    pushChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(FlutterError(code: "UNAVAILABLE", message: "Push bridge is unavailable.", details: nil))
        return
      }
      switch call.method {
      case "initialize":
        self.initializePush(result: result)
      case "clearBadge":
        UIApplication.shared.applicationIconBadgeNumber = 0
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let attentionChannel = FlutterMethodChannel(
      name: attentionChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    self.attentionChannel = attentionChannel
    attentionChannel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "playChime":
        self?.playAttentionChime(call.arguments)
        result(nil)
      case "stop":
        self?.stopAttentionChime()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func playAttentionChime(_ arguments: Any?) {
    stopAttentionChime()
    guard
      let values = arguments as? [String: Any],
      let typedData = values["wav"] as? FlutterStandardTypedData
    else {
      return
    }
    do {
      let player = try AVAudioPlayer(data: typedData.data)
      player.prepareToPlay()
      attentionPlayer = player
      player.play()
    } catch {
      attentionPlayer = nil
    }
  }

  private func stopAttentionChime() {
    attentionPlayer?.stop()
    attentionPlayer = nil
  }

  private func initializePush(result: @escaping FlutterResult) {
    dartPushReady = true
    UNUserNotificationCenter.current().delegate = self
    UNUserNotificationCenter.current().requestAuthorization(
      options: [.alert, .badge, .sound]
    ) { [weak self] granted, error in
      DispatchQueue.main.async {
        guard let self else {
          result(FlutterError(code: "UNAVAILABLE", message: "Push bridge is unavailable.", details: nil))
          return
        }
        if let error {
          self.pushChannel?.invokeMethod("registrationError", arguments: error.localizedDescription)
        }
        UIApplication.shared.registerForRemoteNotifications()

        var response: [String: Any] = ["authorized": granted]
        if let token = self.apnsToken {
          response["token"] = token
        }
        if let notification = self.initialNotification ?? self.pendingOpenedNotification {
          response["initial_notification"] = notification
          self.initialNotification = nil
          self.pendingOpenedNotification = nil
        }
        result(response)
      }
    }
  }

  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
    let token = deviceToken.map { String(format: "%02x", $0) }.joined()
    apnsToken = token
    if dartPushReady {
      pushChannel?.invokeMethod("token", arguments: token)
    }
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
    if dartPushReady {
      pushChannel?.invokeMethod("registrationError", arguments: error.localizedDescription)
    }
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    let info = notification.request.content.userInfo
    if let data = info["sharix"] as? [String: Any],
       data["event"] as? String == "order.offer" {
      // The active app already presents the actionable XMPP offer and sound.
      completionHandler([])
      return
    }
    completionHandler([.banner, .list, .badge, .sound])
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let payload = normalizeDictionary(response.notification.request.content.userInfo)
    if dartPushReady {
      pushChannel?.invokeMethod("notificationOpened", arguments: payload)
    } else {
      pendingOpenedNotification = payload
    }
    completionHandler()
  }

  override func application(
    _ application: UIApplication,
    didReceiveRemoteNotification userInfo: [AnyHashable: Any],
    fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
  ) {
    let payload = normalizeDictionary(userInfo)
    if application.applicationState == .inactive {
      if dartPushReady {
        pushChannel?.invokeMethod("notificationOpened", arguments: payload)
      } else {
        pendingOpenedNotification = payload
      }
    }
    completionHandler(.newData)
  }

  private func normalizeDictionary(_ value: [AnyHashable: Any]) -> [String: Any] {
    var result: [String: Any] = [:]
    for (key, item) in value {
      result[String(describing: key)] = normalizeValue(item)
    }
    return result
  }

  private func normalizeValue(_ value: Any) -> Any {
    if let dictionary = value as? [AnyHashable: Any] {
      return normalizeDictionary(dictionary)
    }
    if let array = value as? [Any] {
      return array.map(normalizeValue)
    }
    if value is String || value is NSNumber || value is NSNull {
      return value
    }
    return String(describing: value)
  }
}
