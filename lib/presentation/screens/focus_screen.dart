import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/core/constants/category_catalog.dart';
import 'package:safeshield/core/utils/domain_validator.dart';
import 'package:safeshield/domain/models/app_block_rule.dart';
import 'package:safeshield/domain/models/focus_models.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/widgets/section_card.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  FocusModePreset _selectedPreset = FocusModePreset.study;
  int _durationMinutes = 45;
  final Set<String> _selectedCategories = {'social_media', 'gaming', 'distractions'};
  final List<String> _customFocusDomains = [];
  final TextEditingController _domainCtrl = TextEditingController();
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && ref.read(appControllerProvider).focusSession.isActive) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _domainCtrl.dispose();
    super.dispose();
  }

  void _applyPresetDefaults(FocusModePreset preset) {
    _selectedPreset = preset;
    _selectedCategories.clear();
    switch (preset) {
      case FocusModePreset.study:
        _selectedCategories.addAll({'social_media', 'gaming', 'distractions', 'dating'});
        _durationMinutes = 45;
      case FocusModePreset.work:
        _selectedCategories.addAll({'social_media', 'gaming', 'distractions'});
        _durationMinutes = 60;
      case FocusModePreset.sleep:
        _selectedCategories.addAll({'social_media', 'gaming', 'distractions', 'dating'});
        _durationMinutes = 480;
      case FocusModePreset.custom:
        _selectedCategories.addAll({'social_media', 'distractions'});
        _durationMinutes = 30;
    }
  }

  String _formatRemaining(int? expiresAtMs) {
    if (expiresAtMs == null) return '00:00';
    final diff = expiresAtMs - DateTime.now().millisecondsSinceEpoch;
    if (diff <= 0) return '00:00';
    final d = Duration(milliseconds: diff);
    String two(int n) => n.toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${two(d.inHours)}:${two(d.inMinutes.remainder(60))}:${two(d.inSeconds.remainder(60))}';
    }
    return '${two(d.inMinutes)}:${two(d.inSeconds.remainder(60))}';
  }

  Future<void> _showCreateScheduleDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => _CreateScheduleDialog(
        customDomains: _customFocusDomains.toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final cs = Theme.of(context).colorScheme;
    final session = state.focusSession;
    final focusSelectable = CategoryCatalog.all
        .where((c) => c.group == CategoryGroup.optional)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Focus & Wellbeing')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          if (session.isActive && !session.isExpired) ...[
            SectionCard(
              child: Column(
                children: [
                  StatusPill(
                    label: '${session.preset.title} Active',
                    color: AppColors.emeraldGreen,
                    icon: Icons.timer_outlined,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _formatRemaining(session.expiresAtMs),
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontSize: 38,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Remaining Focus session time',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          ref.read(appControllerProvider.notifier).stopFocusSession(),
                      icon: const Icon(Icons.stop_circle_outlined),
                      label: const Text('End Focus Session'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          const SectionHeader(title: 'Focus Mode Presets'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: FocusModePreset.values.map((preset) {
              final selected = _selectedPreset == preset;
              return ChoiceChip(
                label: Text(preset.title),
                selected: selected,
                onSelected: (_) => setState(() => _applyPresetDefaults(preset)),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedPreset.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  _selectedPreset.description,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Session Duration',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [15, 30, 45, 60, 90, 120, 480].map((mins) {
                    final label = mins >= 60 ? '${mins ~/ 60}h' : '${mins}m';
                    return ChoiceChip(
                      label: Text(label),
                      selected: _durationMinutes == mins,
                      onSelected: (_) => setState(() => _durationMinutes = mins),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Categories Blocked During Focus',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: focusSelectable.map((cat) {
                    final selected = _selectedCategories.contains(cat.id);
                    return FilterChip(
                      label: Text(cat.name),
                      selected: selected,
                      onSelected: (v) => setState(() {
                        if (v) {
                          _selectedCategories.add(cat.id);
                        } else {
                          _selectedCategories.remove(cat.id);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _domainCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Add extra focus domain (e.g. news.ycombinator.com)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      onPressed: () {
                        final norm = DomainValidator.normalize(_domainCtrl.text);
                        if (norm == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Enter a valid domain.')),
                          );
                          return;
                        }
                        if (!_customFocusDomains.contains(norm)) {
                          setState(() {
                            _customFocusDomains.add(norm);
                            _domainCtrl.clear();
                          });
                        }
                      },
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                if (_customFocusDomains.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _customFocusDomains
                        .map(
                          (d) => InputChip(
                            label: Text(d),
                            onDeleted: () =>
                                setState(() => _customFocusDomains.remove(d)),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await ref.read(appControllerProvider.notifier).startFocusSession(
                            preset: _selectedPreset,
                            durationMinutes: _durationMinutes,
                            categories: _selectedCategories.toSet(),
                            customDomains: _customFocusDomains.toList(),
                          );
                      if (!state.vpnStatus.state.isActive && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Focus rules armed. Turn on SafeShield protection on Home to enforce network filtering.',
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Start Focus Session'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Apps Blocked During Focus',
            trailing: TextButton.icon(
              onPressed: () => context.push('/app-blocker?filter=focus'),
              icon: const Icon(Icons.apps_outlined, size: 18),
              label: const Text('Manage Apps'),
            ),
          ),
          Builder(
            builder: (context) {
              final focusApps = state.appBlockRules
                  .where((r) => r.enabled && r.scope == AppBlockScope.focusOnly)
                  .toList();
              return SectionCard(
                onTap: () => context.push('/app-blocker?filter=focus'),
                child: Row(
                  children: [
                    Icon(Icons.app_blocking_outlined, color: cs.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            focusApps.isEmpty
                                ? 'Pick specific apps to lock during Focus'
                                : focusApps.map((a) => a.appName).join(', '),
                            style: Theme.of(context).textTheme.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Locks selected installed apps automatically whenever a Focus session or schedule is active.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Weekly Schedules',
            trailing: TextButton.icon(
              onPressed: _showCreateScheduleDialog,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Schedule'),
            ),
          ),
          if (state.focusSchedules.isEmpty)
            SectionCard(
              child: Text(
                'No weekly schedules configured yet. Add a schedule to automatically block distracting categories during study or work hours while SafeShield VPN is active.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          else
            SectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < state.focusSchedules.length; i++) ...[
                    _ScheduleTile(
                      schedule: state.focusSchedules[i],
                      onToggle: (enabled) => ref
                          .read(appControllerProvider.notifier)
                          .saveFocusSchedule(
                            state.focusSchedules[i].copyWith(enabled: enabled),
                          ),
                      onDelete: () {
                        final id = state.focusSchedules[i].id;
                        if (id != null) {
                          ref
                              .read(appControllerProvider.notifier)
                              .deleteFocusSchedule(id);
                        }
                      },
                    ),
                    if (i < state.focusSchedules.length - 1) const Divider(),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'Android Scheduling Note: Focus schedules persist across restarts and are enforced while SafeShield VPN protection is running. Android restricts background auto-start of VPN services unless "Always-on VPN" is enabled in system settings.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _CreateScheduleDialog extends ConsumerStatefulWidget {
  const _CreateScheduleDialog({required this.customDomains});
  final List<String> customDomains;

  @override
  ConsumerState<_CreateScheduleDialog> createState() => _CreateScheduleDialogState();
}

class _CreateScheduleDialogState extends ConsumerState<_CreateScheduleDialog> {
  final TextEditingController _nameCtrl =
      TextEditingController(text: 'Weekday Study Hours');
  FocusModePreset _preset = FocusModePreset.study;
  TimeOfDay _start = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 17, minute: 0);
  final Set<int> _weekdays = {1, 2, 3, 4, 5};
  final Set<String> _categories = {'social_media', 'gaming', 'distractions'};

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Focus Schedule'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Schedule Name'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<FocusModePreset>(
              initialValue: _preset,
              decoration: const InputDecoration(labelText: 'Focus Mode'),
              items: FocusModePreset.values
                  .map((p) => DropdownMenuItem(value: p, child: Text(p.title)))
                  .toList(),
              onChanged: (p) {
                if (p != null) setState(() => _preset = p);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked =
                          await showTimePicker(context: context, initialTime: _start);
                      if (picked != null) setState(() => _start = picked);
                    },
                    child: Text('Start ${_start.format(context)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked =
                          await showTimePicker(context: context, initialTime: _end);
                      if (picked != null) setState(() => _end = picked);
                    },
                    child: Text('End ${_end.format(context)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Days of week', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: List.generate(7, (i) {
                final day = i + 1;
                const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                final selected = _weekdays.contains(day);
                return FilterChip(
                  label: Text(labels[i]),
                  selected: selected,
                  onSelected: (v) => setState(() {
                    if (v) {
                      _weekdays.add(day);
                    } else {
                      _weekdays.remove(day);
                    }
                  }),
                );
              }),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _weekdays.isEmpty
              ? null
              : () async {
                  await ref.read(appControllerProvider.notifier).saveFocusSchedule(
                        FocusSchedule(
                          name: _nameCtrl.text.trim().isEmpty
                              ? 'Focus Schedule'
                              : _nameCtrl.text.trim(),
                          preset: _preset,
                          startMinutes: _start.hour * 60 + _start.minute,
                          endMinutes: _end.hour * 60 + _end.minute,
                          weekdays: _weekdays.toSet(),
                          categories: _categories.toSet(),
                          customDomains: widget.customDomains,
                        ),
                      );
                  if (context.mounted) Navigator.of(context).pop();
                },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({
    required this.schedule,
    required this.onToggle,
    required this.onDelete,
  });

  final FocusSchedule schedule;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  String _fmtMinutes(int mins) {
    final h = (mins ~/ 60).toString().padLeft(2, '0');
    final m = (mins % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    const dayNames = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final days = (schedule.weekdays.toList()..sort()).map((d) => dayNames[d]).join(', ');

    return ListTile(
      title: Text(schedule.name),
      subtitle: Text(
        '${_fmtMinutes(schedule.startMinutes)} – ${_fmtMinutes(schedule.endMinutes)} • $days',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(value: schedule.enabled, onChanged: onToggle),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
