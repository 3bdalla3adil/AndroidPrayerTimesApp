import Foundation
import UserNotifications

#if canImport(AlarmKit)
import AlarmKit
import ActivityKit
import SwiftUI

private struct PrayerAlarmMetadata: AlarmMetadata {}
#endif

/// Owns prayer reminders on iOS. Brief mode uses a local notification sound.
/// Full mode uses AlarmKit on iOS 26+; older systems or failed AlarmKit
/// scheduling fall back to a brief local notification.
final class IOSPrayerNotificationScheduler {
    static let shared = IOSPrayerNotificationScheduler()

    private let center = UNUserNotificationCenter.current()
    private let prayerIdentifierPrefix = "salawat.prayer."
    private let prePrayerIdentifierPrefix = "salawat.preprayer."

    private init() {}

    func requestPermissions(completion: @escaping (Result<Bool, Error>) -> Void) {
        center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error {
                completion(.failure(error))
            } else {
                completion(.success(granted))
            }
        }
    }

    func notificationSoundEnabled(completion: @escaping (Result<Bool, Error>) -> Void) {
        center.getNotificationSettings { settings in
            completion(.success(settings.soundSetting == .enabled))
        }
    }

    func requestFullAthanAlarmPermission(completion: @escaping (Result<Bool, Error>) -> Void) {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            Task { @MainActor in
                do {
                    let state = try await AlarmManager.shared.requestAuthorization()
                    completion(.success(state == .authorized))
                } catch {
                    completion(.failure(error))
                }
            }
            return
        }
        #endif
        // AlarmKit is not available on older iOS versions. Brief local
        // notification sounds remain supported there.
        completion(.success(false))
    }

    func schedule(arguments: [String: Any], completion: @escaping (Result<Bool, Error>) -> Void) {
        guard
            let id = arguments["id"] as? Int,
            let prayerName = arguments["prayerName"] as? String,
            let timestamp = arguments["timestampMilliseconds"] as? Double,
            let withSound = arguments["withSound"] as? Bool
        else {
            completion(.failure(SchedulerError.invalidArguments))
            return
        }

        let date = Date(timeIntervalSince1970: timestamp / 1_000)
        guard date.timeIntervalSinceNow > 2 else {
            completion(.success(false))
            return
        }

        let title = (arguments["title"] as? String) ?? "حان وقت الصلاة"
        let isPreReminder = arguments["isPreReminder"] as? Bool ?? false
        let playbackMode = arguments["playbackMode"] as? String ?? "brief"
        let briefSoundName = arguments["soundName"] as? String ?? ""
        let alarmSoundName = arguments["alarmSoundName"] as? String ?? ""

        if withSound, !isPreReminder, playbackMode == "full", !alarmSoundName.isEmpty {
            #if canImport(AlarmKit)
            if #available(iOS 26.0, *) {
                Task { @MainActor in
                    do {
                        try await scheduleAlarmKitPrayerAlert(
                            id: id,
                            prayerName: prayerName,
                            date: date,
                            soundName: alarmSoundName
                        )
                        completion(.success(true))
                    } catch {
                        // Fall back only when iOS notification alerts and
                        // sounds are actually enabled; never report a silent
                        // notification as a successfully scheduled Athan.
                        self.center.getNotificationSettings { settings in
                            guard settings.authorizationStatus == .authorized,
                                  settings.soundSetting == .enabled else {
                                completion(.failure(error))
                                return
                            }
                            self.scheduleLocalNotification(
                                id: id,
                                prayerName: prayerName,
                                title: title,
                                date: date,
                                withSound: true,
                                soundName: briefSoundName,
                                isPreReminder: false,
                                completion: completion
                            )
                        }
                    }
                }
                return
            }
            #endif
        }

        scheduleLocalNotification(
            id: id,
            prayerName: prayerName,
            title: title,
            date: date,
            withSound: withSound,
            soundName: briefSoundName,
            isPreReminder: isPreReminder,
            completion: completion
        )
    }

    private func scheduleLocalNotification(
        id: Int,
        prayerName: String,
        title: String,
        date: Date,
        withSound: Bool,
        soundName: String,
        isPreReminder: Bool,
        completion: @escaping (Result<Bool, Error>) -> Void
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = prayerName
        content.userInfo = [
            "kind": "prayer",
            "prayerName": prayerName,
            "payload": "prayer:\(prayerName)"
        ]
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }

        if withSound, !soundName.isEmpty {
            content.sound = UNNotificationSound(
                named: UNNotificationSoundName(rawValue: soundName)
            )
        } else {
            content.sound = nil
        }

        var components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: date
        )
        components.calendar = Calendar.current
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let prefix = isPreReminder ? prePrayerIdentifierPrefix : prayerIdentifierPrefix
        let request = UNNotificationRequest(
            identifier: "\(prefix)\(id)",
            content: content,
            trigger: trigger
        )

        center.add(request) { error in
            if let error {
                completion(.failure(error))
            } else {
                completion(.success(true))
            }
        }
    }

    #if canImport(AlarmKit)
    @available(iOS 26.0, *)
    @MainActor
    private func scheduleAlarmKitPrayerAlert(
        id: Int,
        prayerName: String,
        date: Date,
        soundName: String
    ) async throws {
        let alert = AlarmPresentation.Alert(
            title: LocalizedStringResource(stringLiteral: prayerName),
            stopButton: AlarmButton(
                text: "Stop",
                textColor: .white,
                systemImageName: "stop.fill"
            )
        )
        let attributes = AlarmAttributes<PrayerAlarmMetadata>(
            presentation: AlarmPresentation(alert: alert),
            metadata: PrayerAlarmMetadata(),
            tintColor: Color(red: 0.04, green: 0.29, blue: 0.22)
        )
        let configuration = AlarmManager.AlarmConfiguration.alarm(
            schedule: .fixed(date),
            attributes: attributes,
            stopIntent: nil,
            secondaryIntent: nil,
            sound: AlertConfiguration.AlertSound.named(soundName)
        )
        try await AlarmManager.shared.schedule(
            id: alarmKitIdentifier(for: id),
            configuration: configuration
        )
    }

    @available(iOS 26.0, *)
    @MainActor
    private func cancelAlarmKitPrayerReminders() {
        for day in 0..<12 {
            // Prayer IDs reserve ten slots per day. Clear every reserved slot,
            // not only the five currently used, so an older/future schedule
            // cannot leave an AlarmKit identifier behind during a settings refresh.
            for prayerIndex in 0..<10 {
                let id = 1_000 + day * 10 + prayerIndex
                try? AlarmManager.shared.cancel(id: alarmKitIdentifier(for: id))
            }
        }
    }

    @available(iOS 26.0, *)
    private func alarmKitIdentifier(for id: Int) -> UUID {
        // Stable IDs allow schedule refreshes to replace the previous day's
        // prayer alarms instead of accumulating duplicates.
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", id))!
    }
    #endif

    func setSalawatReminder(
        enabled: Bool,
        intervalSeconds: TimeInterval = 3600,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let identifier = "salawat.periodic.reminder"
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        center.removeDeliveredNotifications(withIdentifiers: [identifier])
        guard enabled else {
            completion(.success(()))
            return
        }
        guard intervalSeconds >= 60 else {
            completion(.failure(SchedulerError.invalidArguments))
            return
        }
        let content = UNMutableNotificationContent()
        content.title = "الصلاة على النبي ﷺ"
        content.body = "اللهم صل وسلم على نبينا محمد"
        content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: "salawat_notification.caf"))
        if #available(iOS 15.0, *) { content.interruptionLevel = .active }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: intervalSeconds, repeats: true)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request) { error in
            if let error { completion(.failure(error)) } else { completion(.success(())) }
        }
    }

    func cancelPrayerReminders(completion: @escaping (Result<Void, Error>) -> Void) {
        center.getPendingNotificationRequests { [center, prayerIdentifierPrefix, prePrayerIdentifierPrefix] requests in
            let identifiers = requests
                .map(\.identifier)
                .filter {
                    $0.hasPrefix(prayerIdentifierPrefix) ||
                    $0.hasPrefix(prePrayerIdentifierPrefix)
                }
            center.removePendingNotificationRequests(withIdentifiers: identifiers)
            center.removeDeliveredNotifications(withIdentifiers: identifiers)

            #if canImport(AlarmKit)
            if #available(iOS 26.0, *) {
                Task { @MainActor in
                    self.cancelAlarmKitPrayerReminders()
                    completion(.success(()))
                }
                return
            }
            #endif
            completion(.success(()))
        }
    }

    enum SchedulerError: LocalizedError {
        case invalidArguments

        var errorDescription: String? {
            "Invalid prayer notification arguments."
        }
    }
}
