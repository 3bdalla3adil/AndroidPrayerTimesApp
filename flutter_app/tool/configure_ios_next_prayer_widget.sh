#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
test -f ios/Runner.xcodeproj/project.pbxproj
gem install xcodeproj --no-document

mkdir -p ios/NextPrayerWidgetExtension
cat > ios/NextPrayerWidgetExtension/Info.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>$(DEVELOPMENT_LANGUAGE)</string>
    <key>CFBundleExecutable</key>
    <string>$(EXECUTABLE_NAME)</string>
    <key>CFBundleIdentifier</key>
    <string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$(PRODUCT_NAME)</string>
    <key>CFBundlePackageType</key>
    <string>XPC!</string>
    <key>CFBundleShortVersionString</key>
    <string>$(MARKETING_VERSION)</string>
    <key>CFBundleVersion</key>
    <string>$(CURRENT_PROJECT_VERSION)</string>
    <key>NSExtension</key>
    <dict>
        <key>NSExtensionPointIdentifier</key>
        <string>com.apple.widgetkit-extension</string>
    </dict>
</dict>
</plist>
PLIST

cat > ios/NextPrayerWidgetExtension/NextPrayerWidget.swift <<'SWIFT'
import WidgetKit
import SwiftUI

private let appGroupId = "group.com.salawat_quran"
private let widgetKind = "NextPrayerLockScreenWidget"

private struct PrayerRecord: Decodable {
    let name: String
    let arabicName: String
    let timestamp: String
}

private struct NextPrayerEntry: TimelineEntry {
    let date: Date
    let hijriDate: String
    let prayerName: String
    let prayerTime: String
    let prayerDate: Date?
    let enabled: Bool
    let isArabic: Bool
}

private struct NextPrayerProvider: TimelineProvider {
    func placeholder(in context: Context) -> NextPrayerEntry {
        makeEntry(at: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (NextPrayerEntry) -> Void) {
        completion(makeEntry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<NextPrayerEntry>) -> Void) {
        let now = Date()
        let records = loadRecords()
        var dates = [now]
        dates.append(contentsOf: records.compactMap { parseDate($0.timestamp) }.filter { $0 > now }.map { $0.addingTimeInterval(1) })
        let entries = dates.sorted().map { makeEntry(at: $0) }
        let refresh = (records.compactMap { parseDate($0.timestamp) }.max() ?? now.addingTimeInterval(6 * 60 * 60)).addingTimeInterval(60)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }

    private func loadRecords() -> [PrayerRecord] {
        guard let defaults = UserDefaults(suiteName: appGroupId),
              defaults.bool(forKey: "widget_enabled"),
              let raw = defaults.string(forKey: "prayer_schedule"),
              let data = raw.data(using: .utf8),
              let records = try? JSONDecoder().decode([PrayerRecord].self, from: data) else {
            return []
        }
        return records.sorted { (parseDate($0.timestamp) ?? .distantFuture) < (parseDate($1.timestamp) ?? .distantFuture) }
    }

    private func parseDate(_ value: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) { return date }
        let standard = ISO8601DateFormatter()
        return standard.date(from: value)
    }

    private func makeEntry(at date: Date) -> NextPrayerEntry {
        let defaults = UserDefaults(suiteName: appGroupId)
        let isArabic = (defaults?.string(forKey: "widget_locale") ?? "ar") == "ar"
        let enabled = defaults?.bool(forKey: "widget_enabled") ?? false
        let next = loadRecords().first { (parseDate($0.timestamp) ?? .distantPast) > date }
        let prayerDate = next.flatMap { parseDate($0.timestamp) }
        let hijri = DateFormatter()
        hijri.calendar = Calendar(identifier: .islamicUmmAlQura)
        hijri.locale = Locale(identifier: isArabic ? "ar_SA" : "en")
        hijri.dateFormat = "d MMMM yyyy"
        let time = DateFormatter()
        time.locale = Locale(identifier: isArabic ? "ar" : "en_US")
        time.timeZone = .current
        time.dateFormat = isArabic ? "HH:mm" : "h:mm a"
        return NextPrayerEntry(
            date: date,
            hijriDate: hijri.string(from: date),
            prayerName: next.map { isArabic ? $0.arabicName : $0.name } ?? (isArabic ? "الفجر" : "Fajr"),
            prayerTime: prayerDate.map { time.string(from: $0) } ?? "--:--",
            prayerDate: prayerDate,
            enabled: enabled,
            isArabic: isArabic
        )
    }
}

private struct NextPrayerWidgetView: View {
    let entry: NextPrayerProvider.Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let content = VStack(alignment: .leading, spacing: family == .accessoryRectangular ? 3 : 7) {
            Text(entry.hijriDate)
                .font(family == .accessoryRectangular ? .caption2 : .caption)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if !entry.enabled {
                Text(entry.isArabic ? "فعّل الويدجت من الإعدادات" : "Enable widget in Settings")
                    .font(.caption)
                    .lineLimit(2)
            } else {
                HStack(spacing: 4) {
                    Text(entry.isArabic ? "الصلاة القادمة:" : "Next prayer:")
                        .font(.caption2)
                    Text(entry.prayerName)
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                HStack(spacing: 5) {
                    Text(entry.prayerTime)
                        .font(.caption)
                    if let prayerDate = entry.prayerDate {
                        Text(timerInterval: entry.date...prayerDate, countsDown: true)
                            .font(family == .accessoryRectangular ? .caption : .title3.monospacedDigit())
                            .fontWeight(.semibold)
                            .monospacedDigit()
                            .minimumScaleFactor(0.7)
                    }
                }
            }
        }
        .foregroundStyle(family == .accessoryRectangular ? .white : Color.primary)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(family == .accessoryRectangular ? 2 : 12)
        .widgetURL(URL(string: "salawatquran://prayer"))

        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) {
                widgetContainerBackground
            }
        } else {
            content.background(widgetContainerBackground)
        }
    }

    private var widgetContainerBackground: some View {
        Group {
            if family == .accessoryRectangular {
                Color.clear
            } else {
                Color(red: 0.04, green: 0.16, blue: 0.13)
            }
        }
    }
}

@main
struct NextPrayerLockScreenWidget: Widget {
    let kind = widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: NextPrayerProvider()) { entry in
            NextPrayerWidgetView(entry: entry)
        }
        .configurationDisplayName("Next Prayer")
        .description("Hijri date, next prayer time and live countdown.")
        .supportedFamilies([.accessoryRectangular, .systemSmall])
    }
}
SWIFT

ruby <<'RUBY'
require 'xcodeproj'
require 'yaml'
require 'cfpropertylist'

# Keep the widget extension version aligned with the Flutter app version.
app_version = YAML.load_file('pubspec.yaml')['version'].to_s
marketing_version, build_number = app_version.split('+', 2)
abort "Invalid pubspec version: #{app_version}" if marketing_version.to_s.empty? || build_number.to_s.empty?

project_path = 'ios/Runner.xcodeproj'
project = Xcodeproj::Project.open(project_path)
runner = project.targets.find { |target| target.name == 'Runner' }
abort 'Runner target not found' unless runner

target_name = 'NextPrayerWidgetExtension'
target = project.targets.find { |item| item.name == target_name }
unless target
  target = project.new_target(:app_extension, target_name, :ios, '16.0')
end

target.product_name = target_name
target.product_reference.path = "#{target_name}.appex"
target.product_reference.name = "#{target_name}.appex"
target.build_configurations.each do |config|
  settings = config.build_settings
  settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.salawatquran.salawatQuran.NextPrayerWidgetExtension'
  settings['PRODUCT_NAME'] = target_name
  settings['EXECUTABLE_NAME'] = target_name
  settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
  settings['SWIFT_VERSION'] = '5.0'
  settings['SKIP_INSTALL'] = 'YES'
  settings['CODE_SIGN_ENTITLEMENTS'] = 'NextPrayerWidgetExtension/NextPrayerWidgetExtension.entitlements'
  settings['GENERATE_INFOPLIST_FILE'] = 'NO'
  settings['INFOPLIST_FILE'] = 'NextPrayerWidgetExtension/Info.plist'
  settings['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  settings['MARKETING_VERSION'] = marketing_version
  settings['CURRENT_PROJECT_VERSION'] = build_number
  settings['INFOPLIST_KEY_CFBundleShortVersionString'] = marketing_version
  settings['INFOPLIST_KEY_CFBundleVersion'] = build_number
  settings['INFOPLIST_KEY_NSHumanReadableCopyright'] = ''
end

group = project.main_group.find_subpath('NextPrayerWidgetExtension', true)
group.path = 'NextPrayerWidgetExtension'
source = group.files.find { |file| file.path == 'NextPrayerWidget.swift' } ||
         group.new_file('NextPrayerWidget.swift')
target.source_build_phase.add_file_reference(source) unless target.source_build_phase.files_references.include?(source)

%w[WidgetKit.framework SwiftUI.framework].each do |framework|
  ref = project.frameworks_group.files.find { |file| file.path == "/System/Library/Frameworks/#{framework}" } ||
        project.frameworks_group.new_file("/System/Library/Frameworks/#{framework}")
  target.frameworks_build_phase.add_file_reference(ref) unless target.frameworks_build_phase.files_references.include?(ref)
end

runner.add_dependency(target) unless runner.dependencies.any? { |dependency| dependency.target == target }

runner.build_configurations.each do |config|
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
end

def write_group_entitlements(path)
  File.write(path, <<~PLIST)
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
    <plist version="1.0"><dict><key>com.apple.security.application-groups</key><array><string>group.com.salawat_quran</string></array></dict></plist>
  PLIST
end
write_group_entitlements('ios/Runner/Runner.entitlements')
write_group_entitlements('ios/NextPrayerWidgetExtension/NextPrayerWidgetExtension.entitlements')

embed = runner.copy_files_build_phases.find { |phase| phase.name == 'Embed App Extensions' } ||
        runner.new_copy_files_build_phase('Embed App Extensions')
embed.dst_subfolder_spec = '13'
unless embed.files_references.include?(target.product_reference)
  build_file = embed.add_file_reference(target.product_reference)
  build_file.settings = { 'ATTRIBUTES' => ['CodeSignOnCopy', 'RemoveHeadersOnCopy'] }
end

# Embed the extension before Flutter's Thin Binary phase. Leaving the copy phase
# after Thin Binary creates an Xcode dependency cycle through Runner.app/Info.plist.
thin_binary = runner.shell_script_build_phases.find { |phase| phase.name == 'Thin Binary' }
if thin_binary
  runner.build_phases.delete(embed)
  runner.build_phases.insert(runner.build_phases.index(thin_binary), embed)
end

project.save

# Register the widget's custom URL scheme with the containing Flutter app.
runner_info_path = 'ios/Runner/Info.plist'
if File.exist?(runner_info_path)
  parsed_plist = CFPropertyList::List.new(file: runner_info_path)
  info = CFPropertyList.native_types(parsed_plist.value)
  abort "Runner Info.plist must contain a top-level dictionary" unless info.is_a?(Hash)
  url_types = info['CFBundleURLTypes'] ||= []
  unless url_types.any? { |entry| Array(entry['CFBundleURLSchemes']).include?('salawatquran') }
    url_types << {
      'CFBundleURLName' => 'com.salawatquran.app',
      'CFBundleURLSchemes' => ['salawatquran']
    }
  end
  plist = CFPropertyList::List.new
  plist.value = CFPropertyList.guess(info)
  plist.save(runner_info_path, CFPropertyList::List::FORMAT_XML)
else
  abort "Runner Info.plist not found at #{runner_info_path}"
end

puts 'Configured WidgetKit Lock Screen extension, App Group entitlements, and prayer deep link.'
RUBY
