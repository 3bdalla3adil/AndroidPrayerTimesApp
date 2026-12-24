import Foundation
import UserNotifications

/// Owns scheduled prayer reminders on iOS. Android continues using the Flutter
/// notification plugin; this service is only called through the iOS method channel.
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

        let content = UNMutableNotificationContent()
        content.title = (arguments["title"] as? String) ?? "حان وقت الصلاة"
        content.body = prayerName
        content.userInfo = ["kind": "prayer", "prayerName": prayerName]
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }

        if withSound, let soundName = arguments["soundName"] as? String, !soundName.isEmpty {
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
        let prefix = (arguments["isPreReminder"] as? Bool ?? false)
            ? prePrayerIdentifierPrefix
            : prayerIdentifierPrefix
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

    func setSalawatReminder(enabled: Bool, intervalSeconds: TimeInterval = 3600, completion: @escaping (Result<Void, Error>) -> Void) {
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
        content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: "salawat.wav"))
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
