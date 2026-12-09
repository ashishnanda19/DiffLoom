import DiffloomCore
import Foundation
import UserNotifications
import os

/// macOS notifications for what `NotificationPlanner` decided. Asking for permission
/// happens only when the user presses the button in the welcome window or Preferences.
@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    static let onKey = "notificationsOn"
    static let quietKey = "doNotDisturb"
    /// Most banners one board can raise. Work that finished while the app was closed would
    /// otherwise open with a pile.
    private static let most = 5

    /// Notifications are on unless the user turned them off.
    static var isOn: Bool { UserDefaults.standard.object(forKey: onKey) as? Bool ?? true }
    static var isQuiet: Bool { UserDefaults.standard.bool(forKey: quietKey) }

    /// Called with a group's id when the user clicks its notification.
    var opened: (String) -> Void = { _ in }
    private let logger = Logger(subsystem: "com.example.diffloom", category: "notify")
    private var center: UNUserNotificationCenter { .current() }

    func install() {
        center.delegate = self
    }

    func status() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    /// Shows macOS's permission question (once; afterwards the answer is remembered).
    func requestPermission() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert])
        } catch {
            logger.error("permission: \(String(describing: error), privacy: .private)")
            return false
        }
    }

    func post(_ notices: [Notice]) {
        for notice in notices.prefix(Self.most) {
            let content = UNMutableNotificationContent()
            content.title = notice.title
            content.body = notice.body
            if case .groupReady(_, _, _, _, let path) = notice { content.userInfo = ["path": path] }
            let request = UNNotificationRequest(identifier: notice.id, content: content, trigger: nil)
            center.add(request) { [logger] error in
                if let error { logger.error("post: \(String(describing: error), privacy: .private)") }
            }
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner]
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        let path = response.notification.request.content.userInfo["path"] as? String
        await MainActor.run { if let path { opened(path) } }
    }
}
