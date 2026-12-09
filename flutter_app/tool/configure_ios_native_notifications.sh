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
from pathlib import Path

path = Path("ios/Runner/AppDelegate.swift")
source = path.read_text()
marker = "GeneratedPluginRegistrant.register(with: self)"
if marker not in source:
    raise SystemExit("Could not find Flutter plugin registration hook in AppDelegate.swift.")

if "com.salawat_quran/ios_prayer_notifications" not in source:
    bridge = """
    guard let prayerRegistrar = self.registrar(forPlugin: "IOSPrayerNotificationScheduler") else {
      fatalError("Unable to create the native prayer notification registrar.")
    }
    let prayerNotifications = FlutterMethodChannel(
      name: "com.salawat_quran/ios_prayer_notifications",
      binaryMessenger: prayerRegistrar.messenger()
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
    source = source.replace(marker, marker + "\n" + bridge, 1)
    path.write_text(source)
    print("Registered native iOS prayer notification method channel.")
else:
    print("Native iOS prayer notification method channel already registered.")
PY

echo "Configured native iOS prayer notification scheduler."
