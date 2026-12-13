import SwiftUI
import UserNotifications
import UIKit

struct ReminderSettings: View {
    @AppStorage("reminderEnabled") private var enabled = false
    @AppStorage("reminderHour") private var hour = 8
    @AppStorage("reminderMinute") private var minute = 0
    @State private var status = ""
    @State private var busy = false
    var body: some View {
        Section { DisclosureGroup("Notifications") {
            Toggle("Daily reminder", isOn: $enabled)
            DatePicker("Time", selection: Binding(get: {
                Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: .now) ?? .now
            }, set: { date in
                hour = Calendar.current.component(.hour, from: date)
                minute = Calendar.current.component(.minute, from: date)
            }), displayedComponents: .hourAndMinute)
            Button("Save reminder") { Task {
                busy = true; defer { busy = false }
                do {
                    if enabled {
                        guard try await NotificationService.requestPermission() else { status = "Enable notifications in Settings."; return }
                        try await NotificationService.scheduleDaily(id: "daily", title: "Accomplivo", hour: hour, minute: minute)
                    } else { NotificationService.cancel(id: "daily") }
                    status = "Reminder saved."
                } catch { status = "Could not save reminder." }
            } }.disabled(busy)
            Button("Enable remote notifications") { Task {
                do {
                    if try await NotificationService.requestPermission() { UIApplication.shared.registerForRemoteNotifications(); status = "Requested device registration. Requires APNs signing." }
                } catch { status = "Notification permission failed." }
            } }
            if !status.isEmpty { Text(status).font(.footnote) }
        } }
    }
}
final class PushDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02x", $0) }.joined()
        Task { _ = try? await API.post("devices/register", body: ["token": token], authenticated: true) }
    }
    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        NSLog("APNs registration failed: %@", error.localizedDescription)
    }
}
