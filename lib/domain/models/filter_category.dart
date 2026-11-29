import 'package:safeshield/core/constants/category_catalog.dart';

class FilterCategoryState {
  const FilterCategoryState({
    required this.definition,
    required this.enabled,
    this.blockedCount = 0,
  });

  final CategoryDefinition definition;
  final bool enabled;
  final int blockedCount;

  FilterCategoryState copyWith({
    bool? enabled,
    int? blockedCount,
  }) {
    return FilterCategoryState(
      definition: definition,
      enabled: enabled ?? this.enabled,
      blockedCount: blockedCount ?? this.blockedCount,
    );
  }
}

enum CustomRuleType { block, allow }

class CustomRule {
  const CustomRule({
    this.id,
    required this.domain,
    required this.type,
    this.includeSubdomains = true,
    this.note,
    required this.createdAtMs,
    this.expiresAtMs,
  });

  final int? id;
  final String domain;
  final CustomRuleType type;
  final bool includeSubdomains;
  final String? note;
  final int createdAtMs;
  final int? expiresAtMs;

  bool get isExpired =>
      expiresAtMs != null && DateTime.now().millisecondsSinceEpoch >= expiresAtMs!;

  Map<String, Object?> toDbMap() {
    return {
      if (id != null) 'id': id,
      'domain': domain,
      'rule_type': type == CustomRuleType.allow ? 'allow' : 'block',
      'include_subdomains': includeSubdomains ? 1 : 0,
      'note': note,
      'created_at_ms': createdAtMs,
      'expires_at_ms': expiresAtMs,
    };
  }

  Map<String, Object?> toNativeMap() {
    return {
      'domain': domain,
      'includeSubdomains': includeSubdomains,
      'expiresAtMs': expiresAtMs,
    };
  }

  factory CustomRule.fromDbMap(Map<String, Object?> map) {
    return CustomRule(
      id: (map['id'] as num?)?.toInt(),
      domain: map['domain'] as String,
      type: (map['rule_type'] as String) == 'allow'
          ? CustomRuleType.allow
          : CustomRuleType.block,
      includeSubdomains: ((map['include_subdomains'] as num?)?.toInt() ?? 1) == 1,
      note: map['note'] as String?,
      createdAtMs: (map['created_at_ms'] as num?)?.toInt() ?? 0,
      expiresAtMs: (map['expires_at_ms'] as num?)?.toInt(),
    );
  }

  CustomRule copyWith({
    int? id,
    String? domain,
    CustomRuleType? type,
    bool? includeSubdomains,
    String? note,
    int? createdAtMs,
    int? expiresAtMs,
    bool clearExpiry = false,
  }) {
    return CustomRule(
      id: id ?? this.id,
      domain: domain ?? this.domain,
      type: type ?? this.type,
      includeSubdomains: includeSubdomains ?? this.includeSubdomains,
      note: note ?? this.note,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      expiresAtMs: clearExpiry ? null : (expiresAtMs ?? this.expiresAtMs),
    );
  }
}
