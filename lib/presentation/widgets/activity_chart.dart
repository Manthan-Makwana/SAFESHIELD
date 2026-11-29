import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:safeshield/core/constants/app_colors.dart';
import 'package:safeshield/domain/models/vpn_status.dart';

/// Custom animated bar chart for real daily/weekly blocked DNS request counts.
class ActivityBarChart extends StatefulWidget {
  const ActivityBarChart({
    super.key,
    required this.points,
    required this.reduceMotion,
  });

  final List<DailyStatPoint> points;
  final bool reduceMotion;

  @override
  State<ActivityBarChart> createState() => _ActivityBarChartState();
}

class _ActivityBarChartState extends State<ActivityBarChart> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (widget.points.isEmpty) {
      return const SizedBox.shrink();
    }
    final maxCount = widget.points.fold<int>(
      1,
      (prev, e) => math.max(prev, e.count),
    );

    final selected = (_selectedIndex != null && _selectedIndex! < widget.points.length)
        ? widget.points[_selectedIndex!]
        : widget.points.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              selected.dateKey,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            Text(
              '${selected.count} blocked DNS requests',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: cs.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 148,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(widget.points.length, (i) {
              final pt = widget.points[i];
              final ratio = pt.count / maxCount;
              final isSelected = _selectedIndex == i ||
                  (_selectedIndex == null && i == widget.points.length - 1);
              final label = pt.dateKey.length >= 10
                  ? pt.dateKey.substring(5)
                  : pt.dateKey;

              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _selectedIndex = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedFractionallySizedBox(
                              duration: widget.reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 350),
                              curve: Curves.easeOutCubic,
                              heightFactor: pt.count == 0 ? 0.04 : ratio.clamp(0.08, 1.0),
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  color: isSelected
                                      ? AppColors.electricBlue
                                      : cs.primary.withValues(alpha: 0.28),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (widget.points.length <= 10 || i.isEven)
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              fontSize: 10,
                              color: isSelected ? cs.onSurface : cs.onSurfaceVariant,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          )
                        else
                          const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}
