#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
PROJECT="ios/Runner.xcodeproj/project.pbxproj"
APP_DELEGATE="ios/Runner/AppDelegate.swift"
NATIVE_SOURCE="ios/Runner/IOSPrayerNotificationScheduler.swift"

test -f "$PROJECT"
test -f "$APP_DELEGATE"
test -s "$NATIVE_SOURCE"

gem install xcodeproj --no-document

ruby <<'RUBY'
require 'xcodeproj'

project = Xcodeproj::Project.open('ios/Runner.xcodeproj')
runner = project.targets.find { |target| target.name == 'Runner' }
abort 'Runner target not found' unless runner

group = project.main_group.find_subpath('Runner', true)
group.path = 'Runner'
source = group.files.find { |file| file.path == 'IOSPrayerNotificationScheduler.swift' } ||
         group.new_file('IOSPrayerNotificationScheduler.swift')
runner.source_build_phase.add_file_reference(source) unless
  runner.source_build_phase.files_references.include?(source)

framework = project.frameworks_group.files.find do |file|
  file.path == '/System/Library/Frameworks/UserNotifications.framework'
end || project.frameworks_group.new_file('/System/Library/Frameworks/UserNotifications.framework')
runner.frameworks_build_phase.add_file_reference(framework) unless
  runner.frameworks_build_phase.files_references.include?(framework)

project.save
RUBY

python3 <<'PY'
import re
from pathlib import Path

path = Path("ios/Runner/AppDelegate.swift")
source = path.read_text()
channel = "com.salawat_quran/ios_prayer_notifications"

required_methods = (
    'requestPermissions',
    'schedulePrayer',
    'enableSalawatReminder',
    'disableSalawatReminder',
    'cancelPrayerReminders',
    'requestFullAthanAlarmPermission',
    'notificationSoundEnabled',
)
# Do not mistake method names in another channel or switch statement
# for a registered handler on the exact channel used by Dart.
def channel_is_registered(text: str) -> bool:
    # Accept both an inline literal and a Swift constant/variable passed by
    # name to FlutterMethodChannel, while requiring the actual method handler.
    channel_names = {channel}
    for match in re.finditer(
        r'\\b(?:let|var)\\s+(\\w+)\\s*(?::[^=]+)?=\\s*"([^"]+)"',
        text,
    ):
        if match.group(2) == channel:
            channel_names.add(match.group(1))
    for name in channel_names:
        if re.search(
            rf'FlutterMethodChannel\\s*\\([\\s\\S]{{0,500}}?name:\\s*(?:"{re.escape(channel)}"|{re.escape(name)}\\b)',
            text,
        ) and 'setMethodCallHandler' in text:
            return True
    return False

registered_channel = channel_is_registered(source)
registered_methods = all(
    f'case "{method}"' in source for method in required_methods
)

if not (registered_channel and registered_methods):
    bridge = """
    // The root view controller may not exist yet during didFinishLaunching.
    // Register against Flutter's registrar to avoid silently skipping the channel.
    guard let registrar = self.registrar(forPlugin: "IOSPrayerNotificationScheduler") else {
      fatalError("Unable to register iOS prayer notification channel")
    }
    let prayerNotifications = FlutterMethodChannel(
      name: "com.salawat_quran/ios_prayer_notifications",
      binaryMessenger: registrar.messenger()
    )
      prayerNotifications.setMethodCallHandler { call, result in
        switch call.method {
        case "requestPermissions":
          IOSPrayerNotificationScheduler.shared.requestPermissions { outcome in
            DispatchQueue.main.async {
              switch outcome {
              case .success(let granted): result(granted)
              case .failure(let error): result(FlutterError(
                code: "permission_error", message: error.localizedDescription, details: nil
              ))
              }
            }
          }
        case "notificationSoundEnabled":
          IOSPrayerNotificationScheduler.shared.notificationSoundEnabled { outcome in
            DispatchQueue.main.async {
              switch outcome {
              case .success(let enabled): result(enabled)
              case .failure(let error): result(FlutterError(
                code: "notification_sound_status_error", message: error.localizedDescription, details: nil
              ))
              }
            }
          }
        case "requestFullAthanAlarmPermission":
          IOSPrayerNotificationScheduler.shared.requestFullAthanAlarmPermission { outcome in
            DispatchQueue.main.async {
              switch outcome {
              case .success(let granted): result(granted)
              case .failure(let error): result(FlutterError(
                code: "alarm_permission_error", message: error.localizedDescription, details: nil
              ))
              }
            }
          }
        case "schedulePrayer":
          guard let arguments = call.arguments as? [String: Any] else {
            result(FlutterError(code: "invalid_arguments", message: "Expected a map.", details: nil))
            return
          }
          IOSPrayerNotificationScheduler.shared.schedule(arguments: arguments) { outcome in
            DispatchQueue.main.async {
              switch outcome {
              case .success(let scheduled): result(scheduled)
              case .failure(let error): result(FlutterError(
                code: "schedule_error", message: error.localizedDescription, details: nil
              ))
              }
            }
          }
        case "enableSalawatReminder":
          let arguments = call.arguments as? [String: Any] ?? [:]
          let interval = arguments["intervalSeconds"] as? Double ?? 3600
          IOSPrayerNotificationScheduler.shared.setSalawatReminder(enabled: true, intervalSeconds: interval) { outcome in
            DispatchQueue.main.async {
              switch outcome {
              case .success: result(true)
              case .failure(let error): result(FlutterError(code: "salawat_schedule_error", message: error.localizedDescription, details: nil))
              }
            }
          }
        case "disableSalawatReminder":
          IOSPrayerNotificationScheduler.shared.setSalawatReminder(enabled: false) { outcome in
            DispatchQueue.main.async {
              switch outcome {
              case .success: result(true)
              case .failure(let error): result(FlutterError(code: "salawat_cancel_error", message: error.localizedDescription, details: nil))
              }
            }
          }
        case "cancelPrayerReminders":
          IOSPrayerNotificationScheduler.shared.cancelPrayerReminders { outcome in
            DispatchQueue.main.async {
              switch outcome {
              case .success: result(nil)
              case .failure(let error): result(FlutterError(
                code: "cancel_error", message: error.localizedDescription, details: nil
              ))
              }
            }
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
"""
    # Flutter 3.47's generated AppDelegate can omit the old plugin-registration
    # statement. The WatchConnectivity setup already uses the launch-return hook.
    hooks = (
        "GeneratedPluginRegistrant.register(with: self)",
        "return super.application(application, didFinishLaunchingWithOptions: launchOptions)",
    )
    hook = next((candidate for candidate in hooks if candidate in source), None)
    if hook is None:
        raise SystemExit("Could not find a supported AppDelegate launch hook.")
    source = source.replace(hook, bridge + "\n    " + hook, 1)
    path.write_text(source)
    print("Registered native iOS prayer notification method channel.")
else:
    print("Native iOS prayer notification method channel already registered.")

# Fail the build rather than shipping a binary whose Dart method calls have no
# native handler. This catches the MissingPluginException shown in the app.
verified = path.read_text()
missing = [method for method in required_methods if f'case "{method}"' not in verified]
channel_registered = channel_is_registered(verified)
if missing or not channel_registered:
    raise SystemExit(
        "iOS prayer notification bridge is incomplete: "
        f"missing_methods={missing}, channel_registered={channel_registered}"
    )
print("Verified the exact iOS prayer notification channel and all required methods.")
PY

# AlarmKit is available on iOS 26+. The usage description is required
# before the app can request authorization to schedule full Athan alarms.
python3 <<'PY'
import plistlib
from pathlib import Path

path = Path("ios/Runner/Info.plist")
with path.open("rb") as stream:
    info = plistlib.load(stream)
info["NSAlarmKitUsageDescription"] = (
    "Salawat schedules a short custom prayer-time alarm sound. "
    "You can stop the alarm from the Lock Screen."
)
with path.open("wb") as stream:
    plistlib.dump(info, stream, sort_keys=False)
print("Configured NSAlarmKitUsageDescription.")
PY

echo "Configured native iOS prayer notifications and optional AlarmKit support."
