import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/app_colors.dart';
import '../../util/l10n_extensions.dart';

/// Unified Settings card for Memoir's Daily Reminder and Evening Time Lock,
/// sharing one clock so both unlock and notification stay in sync.
class MemoirReminderTile extends StatelessWidget {
  final bool isReminderEnabled;
  final bool isLockEnabled;
  final int hour;
  final int minute;
  final ValueChanged<bool> onReminderToggleChanged;
  final ValueChanged<bool> onLockToggleChanged;
  final VoidCallback onPickTime;

  const MemoirReminderTile({
    super.key,
    required this.isReminderEnabled,
    required this.isLockEnabled,
    required this.hour,
    required this.minute,
    required this.onReminderToggleChanged,
    required this.onLockToggleChanged,
    required this.onPickTime,
  });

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
    final activeTrackColor =
        isDark ? AppColors.accentBlue : AppColors.primaryDarkBlue;

    final formattedTime =
        TimeOfDay(hour: hour, minute: minute).format(context);
    final showSharedClock = isReminderEnabled || isLockEnabled;

    Widget buildToggleRow({
      required Key switchKey,
      required IconData icon,
      required String title,
      required String subtitle,
      required bool value,
      required ValueChanged<bool> onChanged,
    }) {
      return SwitchListTile(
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
          child: Icon(icon, size: 20, color: iconColor),
        ),
        title: Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: secondaryTextColor,
            ),
          ),
        ),
        value: value,
        activeThumbColor: AppColors.surfaceLight,
        activeTrackColor: activeTrackColor,
        onChanged: onChanged,
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          buildToggleRow(
            switchKey: const ValueKey('memoir_reminder_switch'),
            icon: isReminderEnabled ? LucideIcons.bellRing : LucideIcons.bellOff,
            title: l10n.memoirReminderTitle,
            subtitle: l10n.memoirReminderSubtitle,
            value: isReminderEnabled,
            onChanged: onReminderToggleChanged,
          ),
          Divider(height: 1, color: borderColor, indent: 16, endIndent: 16),
          buildToggleRow(
            switchKey: const ValueKey('memoir_lock_switch'),
            icon: isLockEnabled ? LucideIcons.lock : LucideIcons.lockOpen,
            title: l10n.memoirTimeLockTitle,
            subtitle: l10n.memoirTimeLockSubtitle,
            value: isLockEnabled,
            onChanged: onLockToggleChanged,
          ),
          if (showSharedClock) ...[
            Divider(height: 1, color: borderColor, indent: 16, endIndent: 16),
            InkWell(
              key: const ValueKey('memoir_schedule_time_button'),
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
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: iconBoxColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        LucideIcons.clock,
                        size: 20,
                        color: iconColor,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.memoirScheduleTimeLabel,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.memoirScheduleTimeSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: secondaryTextColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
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
