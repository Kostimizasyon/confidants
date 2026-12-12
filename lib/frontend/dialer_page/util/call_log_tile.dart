import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../data_models/call_entry.dart';
import '../../../services/contact_index.dart';
import '../../theme/app_colors.dart';
import '../../util/contact_avatar.dart';
import '../../util/l10n_extensions.dart';

/// Date section header shown above each grouped day of calls, matching
/// the phonebook's [ContactSectionHeader] style.
class CallDateSectionHeader extends StatelessWidget {
  final String label;

  const CallDateSectionHeader({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 8),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class CallLogTile extends StatelessWidget {
  final CallEntry entry;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onCall;
  final VoidCallback onTap;

  const CallLogTile({
    super.key,
    required this.entry,
    this.isFirst = true,
    this.isLast = true,
    required this.onCall,
    required this.onTap,
  });

  /// Groups [entries] by calendar day (`YYYY-MM-DD`) in chronological order
  /// of appearance.
  static List<MapEntry<DateTime, List<CallEntry>>> groupByDate(
    List<CallEntry> entries,
  ) {
    final groups = <DateTime, List<CallEntry>>{};
    for (final entry in entries) {
      final dt = entry.timestamp;
      final dayKey = DateTime(dt.year, dt.month, dt.day);
      groups.putIfAbsent(dayKey, () => []).add(entry);
    }
    return groups.entries.toList();
  }

  /// Formats [day] into a localized section header (`Today`, `Yesterday`, or date).
  static String formatDateHeader(
    BuildContext context,
    DateTime day, {
    DateTime? nowOverride,
  }) {
    final l10n = context.l10n;
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(day.year, day.month, day.day);

    if (target == today) {
      return l10n.callDateToday;
    }
    if (target == yesterday) {
      return l10n.callDateYesterday;
    }
    final locale = Localizations.localeOf(context).languageCode;
    if (target.year == today.year) {
      return DateFormat.MMMMd(locale).format(target);
    }
    return DateFormat.yMMMMd(locale).format(target);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    const radius = Radius.circular(20);

    final isMissed = entry.type == CallType.missed ||
        entry.type == CallType.rejected ||
        entry.type == CallType.blocked;

    final formattedNumber = ContactIndex.formatPhoneDisplay(entry.number);
    final hasName = (entry.matchedConfidant != null &&
            entry.matchedConfidant!.name.trim().isNotEmpty) ||
        (entry.cachedName != null && entry.cachedName!.trim().isNotEmpty);
    final title = hasName
        ? entry.displayTitle
        : (formattedNumber.isNotEmpty ? formattedNumber : l10n.unnamedProfile);

    final showSubtitleNumber =
        entry.matchedConfidant != null && entry.number.isNotEmpty;

    return Material(
      color: surface,
      borderRadius: BorderRadius.vertical(
        top: isFirst ? radius : Radius.zero,
        bottom: isLast ? radius : Radius.zero,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            children: [
              if (entry.matchedConfidant != null)
                ContactAvatar(profile: entry.matchedConfidant!, size: 44)
              else
                _buildDefaultAvatar(context, isDark),
              const SizedBox(width: 14),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(0, 10, 8, 10),
                  decoration: BoxDecoration(
                    border: isLast
                        ? null
                        : Border(
                            bottom: BorderSide(color: borderColor, width: 1),
                          ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isMissed
                                    ? AppColors.error
                                    : (isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimaryLight),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                _buildTypeIcon(context),
                                const SizedBox(width: 5),
                                Text(
                                  _getTypeLabel(l10n),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color:
                                        isMissed ? AppColors.error : secondaryColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  ' • ${_formatTimestamp(context, entry.timestamp)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: secondaryColor,
                                  ),
                                ),
                              ],
                            ),
                            if (showSubtitleNumber) ...[
                              const SizedBox(height: 2),
                              Text(
                                formattedNumber,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: secondaryColor,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: onCall,
                        tooltip: l10n.callNowTooltip(title),
                        icon: const Icon(
                          LucideIcons.phone,
                          size: 20,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultAvatar(BuildContext context, bool isDark) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        LucideIcons.user,
        size: 20,
        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
      ),
    );
  }

  Widget _buildTypeIcon(BuildContext context) {
    switch (entry.type) {
      case CallType.incoming:
        return const Icon(
          LucideIcons.phoneIncoming,
          size: 14,
          color: AppColors.success,
        );
      case CallType.outgoing:
        return const Icon(
          LucideIcons.phoneOutgoing,
          size: 14,
          color: AppColors.accentHighlight,
        );
      case CallType.missed:
        return const Icon(
          LucideIcons.phoneMissed,
          size: 14,
          color: AppColors.error,
        );
      case CallType.rejected:
      case CallType.blocked:
        return const Icon(
          LucideIcons.phoneOff,
          size: 14,
          color: AppColors.error,
        );
      case CallType.unknown:
        return const Icon(
          LucideIcons.phone,
          size: 14,
          color: AppColors.accentHighlight,
        );
    }
  }

  String _getTypeLabel(dynamic l10n) {
    switch (entry.type) {
      case CallType.incoming:
        return l10n.callTypeIncoming;
      case CallType.outgoing:
        return l10n.callTypeOutgoing;
      case CallType.missed:
        return l10n.callTypeMissed;
      case CallType.rejected:
        return l10n.callTypeRejected;
      case CallType.blocked:
        return l10n.callTypeBlocked;
      case CallType.unknown:
        return '';
    }
  }

  String _formatTimestamp(BuildContext context, DateTime dt) {
    return DateFormat.Hm().format(dt);
  }
}
