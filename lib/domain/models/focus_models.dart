enum FocusModePreset {
  study('study', 'Study Mode', 'Blocks social media, gaming, and distracting portals'),
  work('work', 'Work Mode', 'Blocks social feeds, entertainment, and gaming during deep work'),
  sleep('sleep', 'Sleep Mode', 'Restricts distracting and late-night social domains'),
  custom('custom', 'Custom Focus', 'Your personalized set of categories and custom domains');

  const FocusModePreset(this.id, this.title, this.description);
  final String id;
  final String title;
  final String description;

  static FocusModePreset fromId(String? id) {
    for (final v in values) {
      if (v.id == id) return v;
    }
    return FocusModePreset.study;
  }
}

class FocusSchedule {
  const FocusSchedule({
    this.id,
    required this.name,
    required this.preset,
    required this.startMinutes,
    required this.endMinutes,
    required this.weekdays,
    required this.categories,
    required this.customDomains,
    this.enabled = true,
  });

  final int? id;
  final String name;
  final FocusModePreset preset;
  final int startMinutes; // minutes from midnight [0..1439]
  final int endMinutes;
  final Set<int> weekdays; // 1=Mon .. 7=Sun (DateTime.weekday)
  final Set<String> categories;
  final List<String> customDomains;
  final bool enabled;

  bool isActiveAt(DateTime now) {
    if (!enabled || weekdays.isEmpty) return false;
    final nowMins = now.hour * 60 + now.minute;
    if (startMinutes <= endMinutes) {
      return weekdays.contains(now.weekday) &&
          nowMins >= startMinutes &&
          nowMins < endMinutes;
    }
    // Overnight schedule (e.g., 22:30 -> 06:30)
    final prevDay = now.weekday == 1 ? 7 : now.weekday - 1;
    return (weekdays.contains(now.weekday) && nowMins >= startMinutes) ||
        (weekdays.contains(prevDay) && nowMins < endMinutes);
  }

  Map<String, Object?> toDbMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'preset': preset.id,
      'start_minutes': startMinutes,
      'end_minutes': endMinutes,
      'weekdays_csv': (weekdays.toList()..sort()).join(','),
      'categories_csv': categories.join(','),
      'custom_domains_csv': customDomains.join(','),
      'enabled': enabled ? 1 : 0,
    };
  }

  factory FocusSchedule.fromDbMap(Map<String, Object?> map) {
    final daysStr = (map['weekdays_csv'] as String?) ?? '';
    final catsStr = (map['categories_csv'] as String?) ?? '';
    final domsStr = (map['custom_domains_csv'] as String?) ?? '';
    return FocusSchedule(
      id: (map['id'] as num?)?.toInt(),
      name: (map['name'] as String?) ?? 'Schedule',
      preset: FocusModePreset.fromId(map['preset'] as String?),
      startMinutes: (map['start_minutes'] as num?)?.toInt() ?? 540,
      endMinutes: (map['end_minutes'] as num?)?.toInt() ?? 1020,
      weekdays: daysStr
          .split(',')
          .where((s) => s.isNotEmpty)
          .map(int.tryParse)
          .whereType<int>()
          .toSet(),
      categories: catsStr.split(',').where((s) => s.isNotEmpty).toSet(),
      customDomains: domsStr.split(',').where((s) => s.isNotEmpty).toList(),
      enabled: ((map['enabled'] as num?)?.toInt() ?? 1) == 1,
    );
  }

  FocusSchedule copyWith({
    int? id,
    String? name,
    FocusModePreset? preset,
    int? startMinutes,
    int? endMinutes,
    Set<int>? weekdays,
    Set<String>? categories,
    List<String>? customDomains,
    bool? enabled,
  }) {
    return FocusSchedule(
      id: id ?? this.id,
      name: name ?? this.name,
      preset: preset ?? this.preset,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      weekdays: weekdays ?? this.weekdays,
      categories: categories ?? this.categories,
      customDomains: customDomains ?? this.customDomains,
      enabled: enabled ?? this.enabled,
    );
  }
}

class ActiveFocusSession {
  const ActiveFocusSession({
    this.isActive = false,
    this.preset = FocusModePreset.study,
    this.startedAtMs,
    this.expiresAtMs,
    this.categories = const {'social_media', 'gaming', 'distractions'},
    this.customDomains = const [],
  });

  final bool isActive;
  final FocusModePreset preset;
  final int? startedAtMs;
  final int? expiresAtMs;
  final Set<String> categories;
  final List<String> customDomains;

  bool get isExpired =>
      expiresAtMs != null && DateTime.now().millisecondsSinceEpoch >= expiresAtMs!;

  ActiveFocusSession copyWith({
    bool? isActive,
    FocusModePreset? preset,
    int? startedAtMs,
    int? expiresAtMs,
    bool clearTimes = false,
    Set<String>? categories,
    List<String>? customDomains,
  }) {
    return ActiveFocusSession(
      isActive: isActive ?? this.isActive,
      preset: preset ?? this.preset,
      startedAtMs: clearTimes ? null : (startedAtMs ?? this.startedAtMs),
      expiresAtMs: clearTimes ? null : (expiresAtMs ?? this.expiresAtMs),
      categories: categories ?? this.categories,
      customDomains: customDomains ?? this.customDomains,
    );
  }
}
