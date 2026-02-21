import Foundation
import UIKit
import UserNotifications

// MARK: - NotificationService
// Handles local task reminders and device registration for server push (APNs / FCM).
// Firebase Cloud Messaging integration: add FirebaseMessaging SDK and call
// Messaging.messaging().token in registerForPushNotifications to obtain the FCM token,
// then upload it to your backend for server-side pushes.

final class NotificationService: NSObject, ObservableObject {

    static let shared = NotificationService()

    @Published var isAuthorized = false

    override private init() {
        super.init()
    }

    // MARK: - Authorization

    func requestAuthorization() async {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            await MainActor.run { isAuthorized = granted }
            if granted {
                await registerForRemoteNotifications()
            }
        } catch {
            print("[NotificationService] Auth error: \(error)")
        }
    }

    func checkAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        await MainActor.run {
            isAuthorized = settings.authorizationStatus == .authorized
        }
    }

    // MARK: - Remote Notifications (APNs / FCM)

    @MainActor
    private func registerForRemoteNotifications() async {
        // Registers with APNs. When AppDelegate receives the deviceToken, pass it to
        // Firebase Messaging (Messaging.messaging().apnsToken = deviceToken) so FCM can
        // deliver server-push notifications for task reminders and daily summaries.
        UIApplication.shared.registerForRemoteNotifications()
    }

    // MARK: - Task Reminder (Local)

    func scheduleReminder(for task: TodoTask) {
        guard let reminderTime = task.reminderTime else { return }
        removeReminder(for: task)

        let content = UNMutableNotificationContent()
        content.title = "Task Reminder"
        content.body = task.title
        content.sound = .default
        content.userInfo = ["taskID": task.id.uuidString]

        let triggerDate = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: reminderTime
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: triggerDate, repeats: false)
        let request = UNNotificationRequest(
            identifier: reminderID(for: task),
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("[NotificationService] Schedule error: \(error)") }
        }
    }

    func removeReminder(for task: TodoTask) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [reminderID(for: task)])
    }

    // MARK: - Daily Summary (Local)

    func scheduleDailySummary(at hour: Int = 21, minute: Int = 0) {
        removeDailySummary()

        let content = UNMutableNotificationContent()
        content.title = "Daily Summary"
        content.body = "You have unfinished tasks today. Keep going! 💪"
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(
            identifier: "daily_summary",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("[NotificationService] Daily summary error: \(error)") }
        }
    }

    func removeDailySummary() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["daily_summary"])
    }

    // MARK: - Helpers

    private func reminderID(for task: TodoTask) -> String {
        "task_reminder_\(task.id.uuidString)"
    }
}
