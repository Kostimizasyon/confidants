import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/app_colors.dart';
import '../../util/l10n_extensions.dart';

/// Settings card configuring the daily Memoir reminder notification toggle
/// and preferred notification time.
class MemoirReminderTile extends StatelessWidget {
  final bool isEnabled;
  final int hour;
  final int minute;
  final ValueChanged<bool> onToggleChanged;
  final VoidCallback onPickTime;

  const MemoirReminderTile({
    super.key,
    required this.isEnabled,
    required this.hour,
    required this.minute,
    required this.onToggleChanged,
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

    final formattedTime =
        TimeOfDay(hour: hour, minute: minute).format(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            key: const ValueKey('memoir_reminder_switch'),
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
                isEnabled ? LucideIcons.bellRing : LucideIcons.bellOff,
                size: 20,
                color: iconColor,
              ),
            ),
            title: Text(
              l10n.memoirReminderTitle,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.memoirReminderSubtitle,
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
              key: const ValueKey('memoir_reminder_time_button'),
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
                        l10n.memoirReminderTimeLabel,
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
