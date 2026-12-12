import 'package:confidants/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/app_colors.dart';
import '../../util/l10n_extensions.dart';

/// Settings card configuring a toggleable Memoir time-based preference
/// (daily reminder notification or evening input time lock).
class MemoirReminderTile extends StatelessWidget {
  final bool isEnabled;
  final int hour;
  final int minute;
  final ValueChanged<bool> onToggleChanged;
  final VoidCallback onPickTime;
  final IconData enabledIcon;
  final IconData disabledIcon;
  final L10nText titleOf;
  final L10nText subtitleOf;
  final L10nText timeLabelOf;
  final Key switchKey;
  final Key timeButtonKey;

  const MemoirReminderTile({
    super.key,
    required this.isEnabled,
    required this.hour,
    required this.minute,
    required this.onToggleChanged,
    required this.onPickTime,
  })  : enabledIcon = LucideIcons.bellRing,
        disabledIcon = LucideIcons.bellOff,
        titleOf = _reminderTitle,
        subtitleOf = _reminderSubtitle,
        timeLabelOf = _reminderTimeLabel,
        switchKey = const ValueKey('memoir_reminder_switch'),
        timeButtonKey = const ValueKey('memoir_reminder_time_button');

  const MemoirReminderTile.timeLock({
    super.key,
    required this.isEnabled,
    required this.hour,
    required this.minute,
    required this.onToggleChanged,
    required this.onPickTime,
  })  : enabledIcon = LucideIcons.lock,
        disabledIcon = LucideIcons.lockOpen,
        titleOf = _lockTitle,
        subtitleOf = _lockSubtitle,
        timeLabelOf = _lockTimeLabel,
        switchKey = const ValueKey('memoir_lock_switch'),
        timeButtonKey = const ValueKey('memoir_lock_time_button');

  static String _reminderTitle(AppLocalizations l10n) =>
      l10n.memoirReminderTitle;
  static String _reminderSubtitle(AppLocalizations l10n) =>
      l10n.memoirReminderSubtitle;
  static String _reminderTimeLabel(AppLocalizations l10n) =>
      l10n.memoirReminderTimeLabel;
  static String _lockTitle(AppLocalizations l10n) => l10n.memoirTimeLockTitle;
  static String _lockSubtitle(AppLocalizations l10n) =>
      l10n.memoirTimeLockSubtitle;
  static String _lockTimeLabel(AppLocalizations l10n) =>
      l10n.memoirTimeLockTimeLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryTextColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final iconBoxColor =
        isDark ? AppColors.secondaryDarkBlue : AppColors.backgroundLight;
    final iconColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    final formattedTime =
        TimeOfDay(hour: hour, minute: minute).format(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            key: switchKey,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 6,
            ),
            secondary: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBoxColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isEnabled ? enabledIcon : disabledIcon,
                size: 20,
                color: iconColor,
              ),
            ),
            title: Text(
              titleOf(l10n),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                subtitleOf(l10n),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: secondaryTextColor,
                ),
              ),
            ),
            value: isEnabled,
            activeThumbColor: AppColors.surfaceLight,
            activeTrackColor:
                isDark ? AppColors.accentBlue : AppColors.primaryDarkBlue,
            onChanged: onToggleChanged,
          ),
          if (isEnabled) ...[
            Divider(height: 1, color: borderColor, indent: 16, endIndent: 16),
            InkWell(
              key: timeButtonKey,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(12),
              ),
              onTap: onPickTime,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.clock,
                      size: 18,
                      color: iconColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        timeLabelOf(l10n),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: iconBoxColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        formattedTime,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: iconColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
