import Foundation
import UserNotifications

enum NotificationService {
    static func requestPermission() async throws -> Bool {
        try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
    }

    static func scheduleDaily(id: String, title: String, hour: Int, minute: Int) async throws {
        guard (0...23).contains(hour), (0...59).contains(minute) else { throw ReminderError.invalidTime }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = "Take another step towards your goals today."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: hour, minute: minute), repeats: true)
        try await UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    static func cancel(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    enum ReminderError: Error { case invalidTime }
}
