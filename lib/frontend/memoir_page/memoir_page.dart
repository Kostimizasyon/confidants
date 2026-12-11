import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../data_models/memoir_entry.dart';
import '../../services/memoir_service.dart';
import '../theme/app_colors.dart';
import '../util/custom_app_bar.dart';
import '../util/l10n_extensions.dart';
import 'util/memoir_calendar.dart';

/// Active navigation level inside [MemoirPage].
enum MemoirViewMode {
  dayEntry,
  monthScoreSheet,
  yearMonthsGrid,
}

class MemoirPage extends StatefulWidget {
  const MemoirPage({super.key});

  @override
  State<MemoirPage> createState() => _MemoirPageState();
}

class _MemoirPageState extends State<MemoirPage> with WidgetsBindingObserver {
  final MemoirService _service = MemoirService.instance;

  late DateTime _today;
  late DateTime _selectedDate;
  late int _focusedYear;
  late int _focusedMonth;
  late MemoirViewMode _viewMode;

  bool _userChangedMode = false;
  bool _isLoadingEntry = true;
  bool _isLoadingMonth = false;
  MemoirEntry? _activeEntry;
  Map<String, MemoirEntry> _monthEntries = const <String, MemoirEntry>{};

  DateTime get _effectiveToday {
    final raw = _service.today;
    return raw.isBefore(MemoirEntry.minDate) ? MemoirEntry.minDate : raw;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.revision.addListener(_onServiceRevisionChanged);

    _today = _effectiveToday;
    _selectedDate = _today;
    _focusedYear = _today.year;
    _focusedMonth = _today.month;

    // Fast 0 ms SharedPreferences-first check: open on Score Sheet if today is filled.
    _viewMode = _service.isTodayFinalizedFast()
        ? MemoirViewMode.monthScoreSheet
        : MemoirViewMode.dayEntry;

    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.revision.removeListener(_onServiceRevisionChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final latestToday = _effectiveToday;
      if (latestToday != _today) {
        setState(() {
          _today = latestToday;
        });
        _loadMonthSummaries();
      }
    }
  }

  Future<void> _bootstrap() async {
    // Only run SQLite fallback if SharedPreferences fast path was false.
    if (_viewMode == MemoirViewMode.dayEntry) {
      try {
        final finalizedInDb = await _service.isTodayFinalized();
        if (mounted && finalizedInDb && !_userChangedMode) {
          setState(() {
            _viewMode = MemoirViewMode.monthScoreSheet;
          });
        }
      } catch (_) {
        // Ignore transient DB errors during startup; day/month loads below recover.
      }
    }

    await Future.wait<void>([
      _loadSelectedEntry(),
      _loadMonthSummaries(),
    ]);
  }

  void _onServiceRevisionChanged() {
    _loadSelectedEntry();
    _loadMonthSummaries();
  }

  Future<void> _loadSelectedEntry() async {
    if (mounted) {
      setState(() => _isLoadingEntry = true);
    }
    try {
      final entry = await _service.loadEntry(_selectedDate);
      if (!mounted) return;
      setState(() {
        _activeEntry = entry;
        _isLoadingEntry = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingEntry = false);
    }
  }

  Future<void> _loadMonthSummaries() async {
    if (mounted) {
      setState(() => _isLoadingMonth = true);
    }
    try {
      final map = await _service.getMonthSummaries(_focusedYear, _focusedMonth);
      if (!mounted) return;
      setState(() {
        _monthEntries = map;
        _isLoadingMonth = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingMonth = false);
    }
  }

  // ---- Navigation bounds & arrow handlers ----

  bool get _canGoPrev {
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        return _selectedDate.isAfter(MemoirEntry.minDate);
      case MemoirViewMode.monthScoreSheet:
        return _focusedYear > MemoirEntry.minDate.year ||
            (_focusedYear == MemoirEntry.minDate.year &&
                _focusedMonth > MemoirEntry.minDate.month);
      case MemoirViewMode.yearMonthsGrid:
        return _focusedYear > MemoirEntry.minDate.year;
    }
  }

  bool get _canGoNext {
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        return _selectedDate.isBefore(_today);
      case MemoirViewMode.monthScoreSheet:
        return _focusedYear < _today.year ||
            (_focusedYear == _today.year && _focusedMonth < _today.month);
      case MemoirViewMode.yearMonthsGrid:
        return _focusedYear < _today.year;
    }
  }

  void _handlePrevArrow() {
    if (!_canGoPrev) return;
    _userChangedMode = true;
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        final prev = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day - 1,
        );
        if (prev.isBefore(MemoirEntry.minDate)) return;
        setState(() {
          _selectedDate = prev;
          _focusedYear = prev.year;
          _focusedMonth = prev.month;
        });
        _loadSelectedEntry();
        break;
      case MemoirViewMode.monthScoreSheet:
        final prevMonthDate = DateTime(_focusedYear, _focusedMonth - 1, 1);
        setState(() {
          _focusedYear = prevMonthDate.year;
          _focusedMonth = prevMonthDate.month;
        });
        _loadMonthSummaries();
        break;
      case MemoirViewMode.yearMonthsGrid:
        setState(() {
          _focusedYear = _focusedYear - 1;
        });
        break;
    }
  }

  void _handleNextArrow() {
    if (!_canGoNext) return;
    _userChangedMode = true;
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        final next = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day + 1,
        );
        if (next.isAfter(_today)) return;
        setState(() {
          _selectedDate = next;
          _focusedYear = next.year;
          _focusedMonth = next.month;
        });
        _loadSelectedEntry();
        break;
      case MemoirViewMode.monthScoreSheet:
        final nextMonthDate = DateTime(_focusedYear, _focusedMonth + 1, 1);
        setState(() {
          _focusedYear = nextMonthDate.year;
          _focusedMonth = nextMonthDate.month;
        });
        _loadMonthSummaries();
        break;
      case MemoirViewMode.yearMonthsGrid:
        setState(() {
          _focusedYear = _focusedYear + 1;
        });
        break;
    }
  }

  void _handlePillTap() {
    _userChangedMode = true;
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        setState(() {
          _focusedYear = _selectedDate.year;
          _focusedMonth = _selectedDate.month;
          _viewMode = MemoirViewMode.monthScoreSheet;
        });
        _loadMonthSummaries();
        break;
      case MemoirViewMode.monthScoreSheet:
        setState(() {
          _viewMode = MemoirViewMode.yearMonthsGrid;
        });
        break;
      case MemoirViewMode.yearMonthsGrid:
        // Clamp focused month into valid bounds for _focusedYear before returning.
        var clampedMonth = _focusedMonth;
        if (_focusedYear == MemoirEntry.minDate.year &&
            clampedMonth < MemoirEntry.minDate.month) {
          clampedMonth = MemoirEntry.minDate.month;
        }
        if (_focusedYear == _today.year && clampedMonth > _today.month) {
          clampedMonth = _today.month;
        }
        setState(() {
          _focusedMonth = clampedMonth;
          _viewMode = MemoirViewMode.monthScoreSheet;
        });
        _loadMonthSummaries();
        break;
    }
  }

  void _handleDaySelected(DateTime date) {
    final normalized = MemoirEntry.normalizeDate(date);
    if (!MemoirEntry.isDateSelectable(normalized, today: _today)) return;
    _userChangedMode = true;
    setState(() {
      _selectedDate = normalized;
      _focusedYear = normalized.year;
      _focusedMonth = normalized.month;
      _viewMode = MemoirViewMode.dayEntry;
    });
    _loadSelectedEntry();
  }

  void _handleMonthSelected(int month) {
    _userChangedMode = true;
    setState(() {
      _focusedMonth = month;
      _viewMode = MemoirViewMode.monthScoreSheet;
    });
    _loadMonthSummaries();
  }

  String _pillLabel(BuildContext context) {
    final localeName = Localizations.localeOf(context).toLanguageTag();
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        return DateFormat.yMMMd(localeName).format(_selectedDate);
      case MemoirViewMode.monthScoreSheet:
        return DateFormat.yMMMM(localeName)
            .format(DateTime(_focusedYear, _focusedMonth));
      case MemoirViewMode.yearMonthsGrid:
        return '$_focusedYear';
    }
  }

  String _prevTooltip(BuildContext context) {
    final l10n = context.l10n;
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        return l10n.memoirPreviousDateTooltip;
      case MemoirViewMode.monthScoreSheet:
        return l10n.memoirPreviousMonthTooltip;
      case MemoirViewMode.yearMonthsGrid:
        return l10n.memoirPreviousYearTooltip;
    }
  }

  String _nextTooltip(BuildContext context) {
    final l10n = context.l10n;
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        return l10n.memoirNextDateTooltip;
      case MemoirViewMode.monthScoreSheet:
        return l10n.memoirNextMonthTooltip;
      case MemoirViewMode.yearMonthsGrid:
        return l10n.memoirNextYearTooltip;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final fgColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Scaffold(
      appBar: CustomAppBar.memoir(
        titleWidget: _MemoirTopDateBar(
          label: _pillLabel(context),
          canGoPrev: _canGoPrev,
          canGoNext: _canGoNext,
          prevTooltip: _prevTooltip(context),
          nextTooltip: _nextTooltip(context),
          onPrev: _handlePrevArrow,
          onNext: _handleNextArrow,
          onPillTap: _handlePillTap,
          surfaceColor: surfaceColor,
          borderColor: borderColor,
          fgColor: fgColor,
          disabledColor: secondaryColor.withValues(alpha: 0.35),
          mode: _viewMode,
        ),
      ),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _buildActiveBody(context),
        ),
      ),
    );
  }

  Widget _buildActiveBody(BuildContext context) {
    switch (_viewMode) {
      case MemoirViewMode.monthScoreSheet:
        return KeyedSubtree(
          key: ValueKey('memoir_month_sheet_${_focusedYear}_$_focusedMonth'),
          child: MemoirMonthGrid(
            year: _focusedYear,
            month: _focusedMonth,
            today: _today,
            selectedDate: _selectedDate,
            monthEntries: _monthEntries,
            isLoading: _isLoadingMonth,
            onDaySelected: _handleDaySelected,
          ),
        );
      case MemoirViewMode.yearMonthsGrid:
        return KeyedSubtree(
          key: ValueKey('memoir_year_grid_$_focusedYear'),
          child: MemoirYearGrid(
            year: _focusedYear,
            focusedYear: _focusedYear,
            focusedMonth: _focusedMonth,
            today: _today,
            onMonthSelected: _handleMonthSelected,
          ),
        );
      case MemoirViewMode.dayEntry:
        return KeyedSubtree(
          key: ValueKey(
            'memoir_day_view_${MemoirEntry.formatDateKey(_selectedDate)}',
          ),
          child: _MemoirDayShell(
            date: _selectedDate,
            today: _today,
            entry: _activeEntry,
            isLoading: _isLoadingEntry,
          ),
        );
    }
  }
}

class _MemoirTopDateBar extends StatelessWidget {
  final String label;
  final bool canGoPrev;
  final bool canGoNext;
  final String prevTooltip;
  final String nextTooltip;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onPillTap;
  final Color surfaceColor;
  final Color borderColor;
  final Color fgColor;
  final Color disabledColor;
  final MemoirViewMode mode;

  const _MemoirTopDateBar({
    required this.label,
    required this.canGoPrev,
    required this.canGoNext,
    required this.prevTooltip,
    required this.nextTooltip,
    required this.onPrev,
    required this.onNext,
    required this.onPillTap,
    required this.surfaceColor,
    required this.borderColor,
    required this.fgColor,
    required this.disabledColor,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pillIcon = switch (mode) {
      MemoirViewMode.dayEntry => LucideIcons.calendarDays,
      MemoirViewMode.monthScoreSheet => LucideIcons.calendarRange,
      MemoirViewMode.yearMonthsGrid => LucideIcons.chevronUp,
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const ValueKey('memoir_prev_button'),
          tooltip: prevTooltip,
          visualDensity: VisualDensity.compact,
          onPressed: canGoPrev ? onPrev : null,
          icon: Icon(
            LucideIcons.chevronLeft,
            size: 20,
            color: canGoPrev ? fgColor : disabledColor,
          ),
        ),
        Flexible(
          child: Material(
            color: AppColors.transparent,
            child: InkWell(
              key: const ValueKey('memoir_date_pill'),
              borderRadius: BorderRadius.circular(20),
              onTap: onPillTap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(pillIcon, size: 15, color: fgColor),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: fgColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('memoir_next_button'),
          tooltip: nextTooltip,
          visualDensity: VisualDensity.compact,
          onPressed: canGoNext ? onNext : null,
          icon: Icon(
            LucideIcons.chevronRight,
            size: 20,
            color: canGoNext ? fgColor : disabledColor,
          ),
        ),
      ],
    );
  }
}

/// Day entry preview shell (replaced by the unified Markdown editor / locked
/// viewer widget in Chunk 3).
class _MemoirDayShell extends StatelessWidget {
  final DateTime date;
  final DateTime today;
  final MemoirEntry? entry;
  final bool isLoading;

  const _MemoirDayShell({
    required this.date,
    required this.today,
    required this.entry,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    if (isLoading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }

    final isToday = date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    final current = entry;
    final isFinalized = current != null && current.isFinalized;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (isToday) ...[
                      _DayBadge(
                        icon: LucideIcons.calendarCheck,
                        label: l10n.memoirTodayBadge,
                        color: isDark
                            ? AppColors.accentHighlight
                            : AppColors.primaryDarkBlue,
                        isDark: isDark,
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (isFinalized && current.score != null) ...[
                      _DayBadge(
                        icon: LucideIcons.lock,
                        label: l10n.memoirScoreOutOfHundred(current.score!),
                        color: AppColors.memoirScoreColor(current.score!),
                        isDark: isDark,
                        useScoreForeground: true,
                      ),
                      const SizedBox(width: 8),
                      _DayBadge(
                        icon: LucideIcons.shieldCheck,
                        label: l10n.memoirLockedBadge,
                        color: secondaryColor,
                        isDark: isDark,
                      ),
                    ] else if (current != null &&
                        current.bodyMarkdown.trim().isNotEmpty) ...[
                      _DayBadge(
                        icon: LucideIcons.filePenLine,
                        label: l10n.memoirDraftBadge,
                        color: secondaryColor,
                        isDark: isDark,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                if (current != null && current.bodyMarkdown.trim().isNotEmpty)
                  Text(
                    current.bodyMarkdown,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
                  )
                else ...[
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.bookOpen,
                            size: 36,
                            color: secondaryColor.withValues(alpha: 0.65),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.memoirEmptyDayTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.memoirEmptyDaySubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: secondaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (current != null && current.interactions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                l10n.memoirInteractionsHeading,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: secondaryColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final interaction in current.interactions)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      interaction.personName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (interaction.note.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        interaction.note,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondaryColor,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _DayBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;
  final bool useScoreForeground;

  const _DayBadge({
    required this.icon,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.2 : 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
