import 'package:flutter_test/flutter_test.dart';
import 'package:salawat_quran/services/notification_service.dart';

void main() {
  group('NotificationService sound selection', () {
    test('uses the selected recitation consistently for every prayer', () {
      for (final prayer in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
        expect(NotificationService.soundForPrayer(prayer, 'classic'), 'classic');
        expect(NotificationService.soundForPrayer(prayer, 'traditional'), 'traditional');
        expect(NotificationService.soundForPrayer(prayer, 'calm'), 'calm');
      }
    });

    test('exposes only distinct bundled full-length recordings', () {
      expect(NotificationService.soundResources.keys.toSet(),
          NotificationService.soundLabels.keys.toSet());
      expect(NotificationService.soundResources.values.toSet(), {
        'azan_classic',
        'azan_traditional',
        'azan_calm',
      });
      expect(NotificationService.soundResources.values.toSet().length, 3);
    });

    test('uses the generated Salawat notification clip for in-app preview', () {
      expect(NotificationService.salawatNotificationAsset,
          'audio/salawat_notification.mp3');
    });

    test('supports brief and full playback modes', () {
      expect(NotificationService.playbackModeLabels.keys.toSet(), {
        NotificationService.briefPlaybackMode,
        NotificationService.fullPlaybackMode,
      });
    });
  });
}
