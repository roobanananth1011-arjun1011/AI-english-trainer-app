import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Seven-day Mon–Sun speaking minutes rounded bar chart matching Screen 03.
class WeeklySpeakingChart extends StatefulWidget {
  const WeeklySpeakingChart({
    super.key,
    required this.weeklyMinutes,
    this.dailyGoalMinutes = 15,
  });

  /// Ordered Monday (0) through Sunday (6).
  final List<int> weeklyMinutes;
  final int dailyGoalMinutes;

  @override
  State<WeeklySpeakingChart> createState() => _WeeklySpeakingChartState();
}

class _WeeklySpeakingChartState extends State<WeeklySpeakingChart> {
  static const List<String> _dayLabels = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  static const List<String> _fullDayNames = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final values = List<int>.generate(
      7,
      (i) => i < widget.weeklyMinutes.length ? widget.weeklyMinutes[i] : 0,
    );
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final scaleMax = (maxValue > 20 ? maxValue : 28).toDouble();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Weekly Speaking',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Minutes practiced per day',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (_selectedIndex != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accentBlueSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_fullDayNames[_selectedIndex!]}: ${values[_selectedIndex!]} min',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentBlue,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 148,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List<Widget>.generate(7, (index) {
                final minutes = values[index];
                final heightFactor = minutes == 0
                    ? 0.0
                    : (minutes / scaleMax).clamp(0.18, 1.0);
                // Matches Screen 03 mockup: Fri/Sat highlight in teal; Mon-Thu in indigo blue.
                final barColor = minutes == 0
                    ? AppColors.chartEmpty
                    : (index == 4 || index == 5 || minutes >= widget.dailyGoalMinutes + 10)
                    ? AppColors.chartTeal
                    : AppColors.chartBlue;
                final isSelected = _selectedIndex == index;

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() {
                        _selectedIndex = isSelected ? null : index;
                      });
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 360),
                              curve: Curves.easeOutCubic,
                              width: isSelected ? 30 : 26,
                              height: minutes == 0
                                  ? 6
                                  : (110 * heightFactor).clamp(24, 112),
                              decoration: BoxDecoration(
                                color: barColor,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(8),
                                  bottom: Radius.circular(4),
                                ),
                                boxShadow: isSelected
                                    ? <BoxShadow>[
                                        BoxShadow(
                                          color: barColor.withValues(alpha: 0.35),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.topCenter,
                              padding: const EdgeInsets.only(top: 6),
                              child: minutes > 0
                                  ? Text(
                                      '$minutes',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (minutes == 0)
                          const Text(
                            '0',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          )
                        else
                          const SizedBox(height: 12),
                        const SizedBox(height: 2),
                        Text(
                          _dayLabels[index],
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isSelected
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
