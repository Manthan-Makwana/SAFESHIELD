import 'package:flutter_test/flutter_test.dart';
import 'package:safeshield/domain/models/focus_models.dart';

void main() {
  group('FocusSchedule.isActiveAt', () {
    test('matches daytime weekday schedule accurately', () {
      const schedule = FocusSchedule(
        name: 'Work',
        preset: FocusModePreset.work,
        startMinutes: 9 * 60,
        endMinutes: 17 * 60,
        weekdays: {1, 2, 3, 4, 5},
        categories: {'social_media'},
        customDomains: [],
      );

      // Monday 10:30
      expect(schedule.isActiveAt(DateTime(2026, 11, 30, 10, 30)), isTrue);
      // Monday 17:00 (end exclusive)
      expect(schedule.isActiveAt(DateTime(2026, 11, 30, 17, 0)), isFalse);
      // Sunday 10:30
      expect(schedule.isActiveAt(DateTime(2026, 11, 29, 10, 30)), isFalse);
    });

    test('matches overnight sleep schedule across midnight', () {
      const sleep = FocusSchedule(
        name: 'Sleep',
        preset: FocusModePreset.sleep,
        startMinutes: 22 * 60 + 30,
        endMinutes: 6 * 60 + 30,
        weekdays: {1, 2, 3, 4, 5}, // Mon-Fri nights
        categories: {'social_media', 'gaming'},
        customDomains: [],
      );

      // Monday 23:15 -> active
      expect(sleep.isActiveAt(DateTime(2026, 11, 30, 23, 15)), isTrue);
      // Tuesday 05:45 (from Monday night) -> active
      expect(sleep.isActiveAt(DateTime(2026, 12, 1, 5, 45)), isTrue);
      // Saturday 05:45 (from Friday night) -> active
      expect(sleep.isActiveAt(DateTime(2026, 12, 5, 5, 45)), isTrue);
      // Sunday 05:45 (from Saturday night, not in weekdays) -> inactive
      expect(sleep.isActiveAt(DateTime(2026, 12, 6, 5, 45)), isFalse);
    });
  });
}
