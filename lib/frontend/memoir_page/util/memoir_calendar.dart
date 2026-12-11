import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../data_models/memoir_entry.dart';
import '../../theme/app_colors.dart';
import '../../util/l10n_extensions.dart';

/// Active month score sheet displaying finalized `/100` color-coded scores,
/// red `X` markers for unfilled past days (`>= 01.12.2026`), and `?` for future days.
class MemoirMonthGrid extends StatelessWidget {
  final int year;
  final int month;
  final DateTime today;
  final DateTime selectedDate;
  final Map<String, MemoirEntry> monthEntries;
  final bool isLoading;
  final ValueChanged<DateTime> onDaySelected;

  const MemoirMonthGrid({
    super.key,
    required this.year,
    required this.month,
    required this.today,
    required this.selectedDate,
    required this.monthEntries,
    required this.isLoading,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final localeName = Localizations.localeOf(context).toLanguageTag();

    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    final firstOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1; // Monday = 1 -> 0 blanks

    // Compute month summary stats from finalized entries.
    final finalizedScores = monthEntries.values
        .where((e) => e.isFinalized && e.score != null)
        .map((e) => e.score!)
        .toList();
    final avgScore = finalizedScores.isEmpty
        ? null
        : (finalizedScores.reduce((a, b) => a + b) / finalizedScores.length)
            .round();

    // Localized weekday headers starting Monday (2024-01-01 was a Monday).
    final weekdayLabels = List<String>.generate(7, (index) {
      final refDay = DateTime(2024, 1, 1 + index);
      final short = DateFormat.E(localeName).format(refDay);
      return short.length > 3 ? short.substring(0, 3) : short;
    });

    final totalCells = leadingBlanks + daysInMonth;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header summary island
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.memoirScoreSheetTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _StatPill(
                      label: l10n.memoirMonthStatsFilled(finalizedScores.length),
                      color: isDark
                          ? AppColors.accentHighlight
                          : AppColors.primaryDarkBlue,
                      isDark: isDark,
                    ),
                    if (avgScore != null) ...[
                      const SizedBox(width: 6),
                      _StatPill(
                        label: l10n.memoirMonthStatsAverage(avgScore),
                        color: AppColors.memoirScoreColor(avgScore),
                        isDark: isDark,
                        useScoreForeground: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.memoirScoreSheetHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: secondaryColor,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Calendar grid card
          Container(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Row(
                  children: weekdayLabels
                      .map(
                        (label) => Expanded(
                          child: Center(
                            child: Text(
                              label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: secondaryColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      childAspectRatio: 0.86,
                    ),
                    itemCount: totalCells,
                    itemBuilder: (context, index) {
                      if (index < leadingBlanks) {
                        return const SizedBox.shrink();
                      }
                      final dayNumber = index - leadingBlanks + 1;
                      final cellDate = DateTime(year, month, dayNumber);
                      final dateKey = MemoirEntry.formatDateKey(cellDate);
                      final entry = monthEntries[dateKey];

                      return _MemoirDayCell(
                        key: ValueKey('memoir_day_$dateKey'),
                        date: cellDate,
                        today: today,
                        isSelected:
                            MemoirEntry.formatDateKey(selectedDate) == dateKey,
                        entry: entry,
                        onTap: () => onDaySelected(cellDate),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Score palette legend
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _ScoreKeyChip(
                  label: '90–100',
                  color: AppColors.memoirGold,
                  isDark: isDark,
                ),
                _ScoreKeyChip(
                  label: '80–89',
                  color: AppColors.memoirGreen,
                  isDark: isDark,
                ),
                _ScoreKeyChip(
                  label: '70–79',
                  color: AppColors.memoirYellow,
                  isDark: isDark,
                ),
                _ScoreKeyChip(
                  label: '50–69',
                  color: AppColors.memoirOrange,
                  isDark: isDark,
                ),
                _ScoreKeyChip(
                  label: '30–49',
                  color: AppColors.memoirRed,
                  isDark: isDark,
                ),
                _ScoreKeyChip(
                  label: '0–29',
                  color: AppColors.memoirDarkRed,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemoirDayCell extends StatelessWidget {
  final DateTime date;
  final DateTime today;
  final bool isSelected;
  final MemoirEntry? entry;
  final VoidCallback onTap;

  const _MemoirDayCell({
    super.key,
    required this.date,
    required this.today,
    required this.isSelected,
    required this.entry,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    final isBeforeMin = date.isBefore(MemoirEntry.minDate);
    final isFuture = date.isAfter(today);
    final isToday = date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    final isFinalized = entry != null && entry!.isFinalized && entry!.score != null;

    // Dates before 01.12.2026 are outside the Memoir timeline.
    if (isBeforeMin) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          color: (isDark ? AppColors.backgroundDark : AppColors.backgroundLight)
              .withValues(alpha: 0.45),
        ),
        child: Center(
          child: Text(
            '${date.day}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: secondaryColor.withValues(alpha: 0.35),
            ),
          ),
        ),
      );
    }

    // Future dates show "?" and are locked.
    if (isFuture) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
          border: Border.all(
            color: (isDark ? AppColors.borderDark : AppColors.borderLight)
                .withValues(alpha: 0.7),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: secondaryColor.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              '?',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: secondaryColor.withValues(alpha: 0.75),
              ),
            ),
          ],
        ),
      );
    }

    // Finalized day with score/100.
    if (isFinalized) {
      final score = entry!.score!;
      final baseColor = AppColors.memoirScoreColor(score);
      final isDarkRed = baseColor == AppColors.memoirDarkRed;
      final fillAlpha = isDark
          ? (isDarkRed ? 0.45 : 0.22)
          : (isDarkRed ? 0.22 : 0.16);
      final fgColor = AppColors.memoirScoreForeground(baseColor, isDark: isDark);
      final borderCol = isToday
          ? (isDark ? AppColors.textPrimaryDark : AppColors.primaryDarkBlue)
          : baseColor.withValues(alpha: isDark ? 0.78 : 0.65);

      return Material(
        color: AppColors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: baseColor.withValues(alpha: fillAlpha),
              border: Border.all(
                color: borderCol,
                width: isToday || isSelected ? 1.6 : 1.0,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    color: secondaryColor,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '$score',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: fgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Today (not finalized yet) — tappable neutral prompt cell.
    if (isToday) {
      final highlightColor =
          isDark ? AppColors.textPrimaryDark : AppColors.primaryDarkBlue;
      return Material(
        color: AppColors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              color: (isDark
                      ? AppColors.secondaryDarkBlue
                      : AppColors.accentHighlight)
                  .withValues(alpha: isDark ? 0.45 : 0.14),
              border: Border.all(color: highlightColor, width: 1.6),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: highlightColor,
                  ),
                ),
                const SizedBox(height: 2),
                Icon(
                  LucideIcons.penLine,
                  size: 13,
                  color: highlightColor,
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Unfilled previous day (>= 01.12.2026 and < today): Red X, tappable retroactively.
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            color: AppColors.memoirRed.withValues(alpha: isDark ? 0.13 : 0.08),
            border: Border.all(
              color: AppColors.memoirRed.withValues(
                alpha: isSelected ? 0.9 : 0.45,
              ),
              width: isSelected ? 1.6 : 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${date.day}',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: secondaryColor,
                ),
              ),
              const SizedBox(height: 1),
              const Icon(
                LucideIcons.x,
                size: 14,
                color: AppColors.memoirRed,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 12-month grid for a selected year, respecting the `01.12.2026..today` bounds.
class MemoirYearGrid extends StatelessWidget {
  final int year;
  final int focusedYear;
  final int focusedMonth;
  final DateTime today;
  final ValueChanged<int> onMonthSelected;

  const MemoirYearGrid({
    super.key,
    required this.year,
    required this.focusedYear,
    required this.focusedMonth,
    required this.today,
    required this.onMonthSelected,
  });

  bool _isMonthEnabled(int month) {
    final min = MemoirEntry.minDate;
    final afterOrEqualMin =
        year > min.year || (year == min.year && month >= min.month);
    final beforeOrEqualToday =
        year < today.year || (year == today.year && month <= today.month);
    return afterOrEqualMin && beforeOrEqualToday;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accentColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.memoirSelectMonthTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  l10n.memoirCalendarStartHint,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: secondaryColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 56,
              ),
              itemCount: 12,
              itemBuilder: (context, index) {
                final month = index + 1;
                final enabled = _isMonthEnabled(month);
                final isSelected =
                    year == focusedYear && month == focusedMonth;
                final label =
                    DateFormat.MMMM(localeName).format(DateTime(year, month));

                return Material(
                  color: AppColors.transparent,
                  child: InkWell(
                    key: ValueKey('memoir_month_${year}_$month'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: enabled ? () => onMonthSelected(month) : null,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: isSelected
                            ? accentColor.withValues(alpha: isDark ? 0.24 : 0.14)
                            : (enabled
                                ? (isDark
                                    ? AppColors.backgroundDark
                                    : AppColors.backgroundLight)
                                : AppColors.transparent),
                        border: Border.all(
                          color: isSelected
                              ? accentColor
                              : borderColor.withValues(
                                  alpha: enabled ? 0.9 : 0.35,
                                ),
                          width: isSelected ? 1.5 : 1.0,
                        ),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: enabled
                              ? (isSelected
                                  ? (isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.primaryDarkBlue)
                                  : null)
                              : secondaryColor.withValues(alpha: 0.38),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;
  final bool useScoreForeground;

  const _StatPill({
    required this.label,
    required this.color,
    required this.isDark,
    this.useScoreForeground = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = useScoreForeground
        ? AppColors.memoirScoreForeground(color, isDark: isDark)
        : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _ScoreKeyChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDark;

  const _ScoreKeyChip({
    required this.label,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: secondaryColor,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
