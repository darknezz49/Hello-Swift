import Foundation
import UserNotifications

enum ReminderService {
    static func requestPermissionIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        case .denied:
            return false
        @unknown default:
            return false
        }
    }

    static func syncReminders(for item: GuiWuItem) {
        let itemId = item.id
        let itemName = item.name
        let statusEnded = item.status.isEnded
        let warrantyDate = item.warrantyEndDate
        let nextMaintenanceDate = item.nextMaintenanceDate

        let center = UNUserNotificationCenter.current()
        let warrantyIdentifier = "guiwu_warranty_\(itemId)"
        let maintenanceIdentifier = "guiwu_maintenance_\(itemId)"
        center.removePendingNotificationRequests(withIdentifiers: [warrantyIdentifier, maintenanceIdentifier])

        guard !statusEnded else { return }

        Task {
            let needsScheduling = warrantyDate != nil || nextMaintenanceDate != nil
            guard needsScheduling else { return }
            let granted = await requestPermissionIfNeeded()
            guard granted else { return }

            let calendar = Calendar.current
            let now = Date()

            // Warranty reminder: 7 days before expiry (or expiry morning if <= 7 days away)
            if let warrantyDate, warrantyDate > now {
                let reminderDate: Date
                if let sevenDaysBefore = calendar.date(byAdding: .day, value: -7, to: warrantyDate),
                   sevenDaysBefore > now {
                    reminderDate = sevenDaysBefore
                } else {
                    reminderDate = warrantyDate
                }

                var comps = calendar.dateComponents([.year, .month, .day], from: reminderDate)
                comps.hour = 9
                comps.minute = 30

                let content = UNMutableNotificationContent()
                content.title = "质保即将到期"
                content.body = "【\(itemName)】的质保将于 \(GuiWuItem.isoDateString(from: warrantyDate)) 到期，建议提前检查设备状态。"
                content.sound = .default

                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let request = UNNotificationRequest(identifier: warrantyIdentifier, content: content, trigger: trigger)
                try? await center.add(request)
            }

            // Consumable / Maintenance cycle reminder
            if let nextMaintenanceDate, nextMaintenanceDate > now {
                var comps = calendar.dateComponents([.year, .month, .day], from: nextMaintenanceDate)
                comps.hour = 10
                comps.minute = 0

                let content = UNMutableNotificationContent()
                content.title = "维保 / 耗材更换提醒"
                content.body = "【\(itemName)】已到计划维护日期，记得检查或更换耗材。"
                content.sound = .default

                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let request = UNNotificationRequest(identifier: maintenanceIdentifier, content: content, trigger: trigger)
                try? await center.add(request)
            }
        }
    }

    static func removeReminders(for itemId: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [
                "guiwu_warranty_\(itemId)",
                "guiwu_maintenance_\(itemId)"
            ]
        )
    }
}
