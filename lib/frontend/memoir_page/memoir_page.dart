import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../data_models/memoir_entry.dart';
import '../../data_models/user_profile.dart';
import '../../services/database_helper.dart';
import '../../services/memoir_service.dart';
import '../../services/preferences_service.dart';
import '../profiles_page/profile_detail_page.dart';
import '../settings_page/settings_page.dart';
import '../theme/app_colors.dart';
import '../util/l10n_extensions.dart';
import '../util/proteinbar.dart';
import 'util/memoir_calendar.dart';
import 'util/memoir_entry_view.dart';
import 'util/memoir_finalize_sheet.dart';

/// Active navigation level inside [MemoirPage].
enum MemoirViewMode {
  dayEntry,
  monthScoreSheet,
  yearMonthsGrid,
}

/// Snapshot pushed to [MemoirPageState]'s local back stack whenever the user
/// drills between day entry, monthly score sheet, and year grid.
class _MemoirNavSnapshot {
  final MemoirViewMode mode;
  final DateTime selectedDate;
  final int focusedYear;
  final int focusedMonth;

  const _MemoirNavSnapshot({
    required this.mode,
    required this.selectedDate,
    required this.focusedYear,
    required this.focusedMonth,
  });
}

class MemoirPage extends StatefulWidget {
  final bool manageSystemBack;
  final VoidCallback? onBackStateChanged;

  const MemoirPage({
    super.key,
    this.manageSystemBack = true,
    this.onBackStateChanged,
  });

  @override
  State<MemoirPage> createState() => MemoirPageState();
}

class MemoirPageState extends State<MemoirPage> with WidgetsBindingObserver {
  final MemoirService _service = MemoirService.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final PreferencesService _prefs = PreferencesService.instance;
  final GlobalKey<MemoirEntryViewState> _entryViewKey =
      GlobalKey<MemoirEntryViewState>();

  Timer? _timeLockTicker;

  late DateTime _today;
  late DateTime _selectedDate;
  late int _focusedYear;
  late int _focusedMonth;
  late MemoirViewMode _viewMode;
  final List<_MemoirNavSnapshot> _viewHistory = <_MemoirNavSnapshot>[];

  bool _userChangedMode = false;
  bool _isLoadingEntry = true;
  bool _isLoadingMonth = false;
  MemoirEntry? _activeEntry;
  Map<String, MemoirEntry> _monthEntries = const <String, MemoirEntry>{};
  List<UserProfile> _contacts = const <UserProfile>[];

  DateTime get _effectiveToday {
    final raw = _service.today;
    return raw.isBefore(MemoirEntry.minDate) ? MemoirEntry.minDate : raw;
  }

  bool get _isSelectedDateTimeLocked =>
      !(_activeEntry?.isFinalized ?? false) &&
      _service.isDateTimeLocked(_selectedDate);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.revision.addListener(_onServiceRevisionChanged);
    _dbHelper.revision.addListener(_loadContacts);
    _prefs.memoirLockEnabledNotifier.addListener(_onLockSettingsChanged);
    _prefs.memoirLockHourNotifier.addListener(_onLockSettingsChanged);
    _prefs.memoirLockMinuteNotifier.addListener(_onLockSettingsChanged);

    _today = _effectiveToday;
    _selectedDate = _today;
    _focusedYear = _today.year;
    _focusedMonth = _today.month;

    // Fast 0 ms SharedPreferences-first check: open on Score Sheet if today is filled.
    _viewMode = _service.isTodayFinalizedFast()
        ? MemoirViewMode.monthScoreSheet
        : MemoirViewMode.dayEntry;

    _syncTimeLockTicker();
    _bootstrap();
  }

  @override
  void dispose() {
    _timeLockTicker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _service.revision.removeListener(_onServiceRevisionChanged);
    _dbHelper.revision.removeListener(_loadContacts);
    _prefs.memoirLockEnabledNotifier.removeListener(_onLockSettingsChanged);
    _prefs.memoirLockHourNotifier.removeListener(_onLockSettingsChanged);
    _prefs.memoirLockMinuteNotifier.removeListener(_onLockSettingsChanged);
    super.dispose();
  }

  void _onLockSettingsChanged() {
    if (!mounted) return;
    _syncTimeLockTicker();
    setState(() {});
  }

  void _syncTimeLockTicker() {
    _timeLockTicker?.cancel();
    _timeLockTicker = null;
    if (_viewMode == MemoirViewMode.dayEntry && _isSelectedDateTimeLocked) {
      _timeLockTicker = Timer.periodic(const Duration(seconds: 30), (_) {
        if (!mounted) return;
        if (!_isSelectedDateTimeLocked) {
          _timeLockTicker?.cancel();
          _timeLockTicker = null;
        }
        setState(() {});
      });
    }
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
        // Ignore transient DB errors during startup; loads below recover.
      }
    }

    await Future.wait<void>([
      _loadSelectedEntry(),
      _loadMonthSummaries(),
      _loadContacts(),
    ]);
  }

  void _onServiceRevisionChanged() {
    _loadMonthSummaries();
    // Only reload the active day if it is finalized or not currently being typed into.
    if (_viewMode != MemoirViewMode.dayEntry ||
        (_activeEntry?.isFinalized ?? false)) {
      _loadSelectedEntry();
    }
  }

  Future<void> _loadContacts() async {
    try {
      final profiles = await _dbHelper.getAllProfiles();
      if (!mounted) return;
      setState(() => _contacts = profiles);
    } catch (_) {
      // Non-fatal: @ autocomplete & scan degrade cleanly to empty list.
    }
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

  Future<void> _flushActiveDraftIfNeeded() async {
    if (_viewMode == MemoirViewMode.dayEntry) {
      await _entryViewKey.currentState?.flushPendingSave();
    }
  }

  Future<void> _handleSaveDraft(String bodyMarkdown) async {
    final saved = await _service.saveDraft(
      date: _selectedDate,
      bodyMarkdown: bodyMarkdown,
      interactions: _activeEntry?.interactions ?? const <MemoirInteraction>[],
    );
    if (!mounted) return;
    setState(() {
      _activeEntry = saved;
    });
  }

  Future<void> _handleFinalizeRequested(
    String bodyMarkdown,
    List<MemoirInteraction> explicitMentions,
  ) async {
    final l10n = context.l10n;
    if (bodyMarkdown.trim().isEmpty) {
      ProteinBar.fail(context, l10n.memoirFinalizeEmptyToast);
      return;
    }

    final detected = MemoirService.scanContactsInMarkdown(
      bodyMarkdown: bodyMarkdown,
      profiles: _contacts,
      explicitMentions: explicitMentions,
    );

    final result = await MemoirFinalizeSheet.show(
      context,
      initialInteractions: detected,
      allProfiles: _contacts,
    );
    if (result == null || !mounted) return;

    final finalized = await _service.finalizeEntry(
      date: _selectedDate,
      bodyMarkdown: bodyMarkdown,
      score: result.score,
      interactions: result.interactions,
    );
    if (!mounted) return;

    ProteinBar.success(
      context,
      l10n.memoirFinalizedToast,
      icon: LucideIcons.lock,
    );

    final finalizedToday = _selectedDate.year == _today.year &&
        _selectedDate.month == _today.month &&
        _selectedDate.day == _today.day;

    setState(() {
      _activeEntry = finalized;
      if (finalizedToday) {
        _focusedYear = _today.year;
        _focusedMonth = _today.month;
        _viewMode = MemoirViewMode.monthScoreSheet;
      }
    });
    await _loadMonthSummaries();
  }

  Future<void> _handleShareEntry() async {
    final l10n = context.l10n;
    await _flushActiveDraftIfNeeded();
    if (!mounted) return;

    var entry = _activeEntry;
    final editorText = _entryViewKey.currentState?.currentMarkdown ?? '';
    if (entry != null &&
        !entry.isFinalized &&
        editorText.trim().isNotEmpty &&
        (entry.bodyMarkdown != editorText || !File(entry.filePath).existsSync())) {
      entry = await _service.saveDraft(
        date: _selectedDate,
        bodyMarkdown: editorText,
        interactions: entry.interactions,
      );
      if (mounted) {
        setState(() => _activeEntry = entry);
      }
    }

    if (entry == null || entry.bodyMarkdown.trim().isEmpty) {
      if (!mounted) return;
      ProteinBar.fail(context, l10n.memoirShareEmptyToast);
      return;
    }

    final file = File(entry.filePath);
    if (!file.existsSync()) {
      if (!mounted) return;
      ProteinBar.fail(context, l10n.memoirShareEmptyToast);
      return;
    }

    if (!mounted) return;
    final options = await _MemoirShareOptionsSheet.show(
      context,
      entry: entry,
    );
    if (options == null || !mounted) return;

    try {
      await _service.shareEntry(
        entry,
        subject: l10n.memoirShareSubject(entry.dateKey),
        includeScore: !options.hideScore,
        includeInteractions: !options.hideInteractions,
      );
    } catch (_) {
      if (!mounted) return;
      ProteinBar.fail(context, l10n.memoirShareFailedToast);
    }
  }

  Future<void> _handleContactTapped(int profileId) async {
    final profile = await _dbHelper.getProfileById(profileId);
    if (profile == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileDetailPage.edit(profile: profile),
      ),
    );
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

  Future<void> _handlePrevArrow() async {
    if (!_canGoPrev) return;
    _userChangedMode = true;
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        await _flushActiveDraftIfNeeded();
        if (!mounted) return;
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
        _syncTimeLockTicker();
        await _loadSelectedEntry();
        break;
      case MemoirViewMode.monthScoreSheet:
        final prevMonthDate = DateTime(_focusedYear, _focusedMonth - 1, 1);
        setState(() {
          _focusedYear = prevMonthDate.year;
          _focusedMonth = prevMonthDate.month;
        });
        await _loadMonthSummaries();
        break;
      case MemoirViewMode.yearMonthsGrid:
        setState(() {
          _focusedYear = _focusedYear - 1;
        });
        break;
    }
  }

  Future<void> _handleNextArrow() async {
    if (!_canGoNext) return;
    _userChangedMode = true;
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        await _flushActiveDraftIfNeeded();
        if (!mounted) return;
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
        _syncTimeLockTicker();
        await _loadSelectedEntry();
        break;
      case MemoirViewMode.monthScoreSheet:
        final nextMonthDate = DateTime(_focusedYear, _focusedMonth + 1, 1);
        setState(() {
          _focusedYear = nextMonthDate.year;
          _focusedMonth = nextMonthDate.month;
        });
        await _loadMonthSummaries();
        break;
      case MemoirViewMode.yearMonthsGrid:
        setState(() {
          _focusedYear = _focusedYear + 1;
        });
        break;
    }
  }

  _MemoirNavSnapshot _currentSnapshot() => _MemoirNavSnapshot(
        mode: _viewMode,
        selectedDate: _selectedDate,
        focusedYear: _focusedYear,
        focusedMonth: _focusedMonth,
      );

  void _pushCurrentToHistory() {
    final snap = _currentSnapshot();
    if (_viewHistory.isNotEmpty &&
        _viewHistory.last.mode == snap.mode &&
        _viewHistory.last.selectedDate == snap.selectedDate &&
        _viewHistory.last.focusedYear == snap.focusedYear &&
        _viewHistory.last.focusedMonth == snap.focusedMonth) {
      return;
    }
    _viewHistory.add(snap);
    if (_viewHistory.length > 20) {
      _viewHistory.removeAt(0);
    }
  }

  void _notifyBackStateChanged() {
    widget.onBackStateChanged?.call();
  }

  bool get canHandleBack {
    if (_viewMode == MemoirViewMode.dayEntry &&
        (_entryViewKey.currentState?.canHandleBack ?? false)) {
      return true;
    }
    return _viewHistory.isNotEmpty ||
        _viewMode == MemoirViewMode.yearMonthsGrid;
  }

  /// Handles system Back presses inside Memoir (closes mention popup / preview,
  /// or pops Memoir's internal Day <-> Month <-> Year drill-down stack).
  bool handleBack() {
    if (_viewMode == MemoirViewMode.dayEntry &&
        (_entryViewKey.currentState?.handleBack() ?? false)) {
      _notifyBackStateChanged();
      return true;
    }

    if (_viewHistory.isNotEmpty) {
      final wasDay = _viewMode == MemoirViewMode.dayEntry;
      if (wasDay) {
        unawaited(_flushActiveDraftIfNeeded());
      }
      final prev = _viewHistory.removeLast();
      _userChangedMode = true;
      setState(() {
        _viewMode = prev.mode;
        _selectedDate = prev.selectedDate;
        _focusedYear = prev.focusedYear;
        _focusedMonth = prev.focusedMonth;
      });
      _syncTimeLockTicker();
      if (prev.mode == MemoirViewMode.dayEntry) {
        unawaited(_loadSelectedEntry());
      } else if (prev.mode == MemoirViewMode.monthScoreSheet) {
        unawaited(_loadMonthSummaries());
      }
      _notifyBackStateChanged();
      return true;
    }

    if (_viewMode == MemoirViewMode.yearMonthsGrid) {
      _userChangedMode = true;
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
      unawaited(_loadMonthSummaries());
      _notifyBackStateChanged();
      return true;
    }

    return false;
  }

  Future<void> _handlePillTap() async {
    _userChangedMode = true;
    switch (_viewMode) {
      case MemoirViewMode.dayEntry:
        await _flushActiveDraftIfNeeded();
        if (!mounted) return;
        if (_viewHistory.isNotEmpty &&
            _viewHistory.last.mode == MemoirViewMode.monthScoreSheet) {
          _viewHistory.removeLast();
        } else {
          _pushCurrentToHistory();
        }
        setState(() {
          _focusedYear = _selectedDate.year;
          _focusedMonth = _selectedDate.month;
          _viewMode = MemoirViewMode.monthScoreSheet;
        });
        _syncTimeLockTicker();
        _notifyBackStateChanged();
        await _loadMonthSummaries();
        break;
      case MemoirViewMode.monthScoreSheet:
        _pushCurrentToHistory();
        setState(() {
          _viewMode = MemoirViewMode.yearMonthsGrid;
        });
        _notifyBackStateChanged();
        break;
      case MemoirViewMode.yearMonthsGrid:
        if (_viewHistory.isNotEmpty &&
            _viewHistory.last.mode == MemoirViewMode.monthScoreSheet) {
          _viewHistory.removeLast();
        }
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
        _notifyBackStateChanged();
        await _loadMonthSummaries();
        break;
    }
  }

  void _handleDaySelected(DateTime date) {
    final normalized = MemoirEntry.normalizeDate(date);
    if (!MemoirEntry.isDateSelectable(normalized, today: _today)) return;
    _userChangedMode = true;
    _pushCurrentToHistory();
    setState(() {
      _selectedDate = normalized;
      _focusedYear = normalized.year;
      _focusedMonth = normalized.month;
      _viewMode = MemoirViewMode.dayEntry;
    });
    _syncTimeLockTicker();
    _notifyBackStateChanged();
    _loadSelectedEntry();
  }

  void _handleMonthSelected(int month) {
    _userChangedMode = true;
    if (_viewHistory.isNotEmpty &&
        _viewHistory.last.mode == MemoirViewMode.monthScoreSheet) {
      _viewHistory.removeLast();
    }
    setState(() {
      _focusedMonth = month;
      _viewMode = MemoirViewMode.monthScoreSheet;
    });
    _notifyBackStateChanged();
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
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final fgColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    final scaffold = Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _MemoirTopDateBar(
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
                    ),
                    if (_viewMode == MemoirViewMode.dayEntry &&
                        !_isSelectedDateTimeLocked)
                      IconButton(
                        key: const ValueKey('memoir_share_button'),
                        tooltip: l10n.memoirShareTooltip,
                        onPressed: _handleShareEntry,
                        icon: Icon(LucideIcons.share2, size: 20, color: fgColor),
                      ),
                    IconButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SettingsPage(),
                          ),
                        );
                      },
                      icon: Icon(
                        LucideIcons.ellipsisVertical,
                        size: 22,
                        color: fgColor,
                      ),
                      tooltip: l10n.settingsTooltip,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _buildActiveBody(context),
              ),
            ),
          ],
        ),
      ),
    );

    if (!widget.manageSystemBack) return scaffold;
    return PopScope(
      canPop: !canHandleBack,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        handleBack();
      },
      child: scaffold,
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
          key: const ValueKey('memoir_day_view'),
          child: MemoirEntryView(
            key: _entryViewKey,
            date: _selectedDate,
            today: _today,
            entry: _activeEntry,
            isLoading: _isLoadingEntry,
            isTimeLocked: _isSelectedDateTimeLocked,
            unlockHour: _prefs.memoirLockHour,
            unlockMinute: _prefs.memoirLockMinute,
            timeUntilUnlock: _service.timeUntilUnlock(_selectedDate),
            onOpenScoreSheet: () {
              _userChangedMode = true;
              _pushCurrentToHistory();
              setState(() {
                _focusedYear = _selectedDate.year;
                _focusedMonth = _selectedDate.month;
                _viewMode = MemoirViewMode.monthScoreSheet;
              });
              _syncTimeLockTicker();
              _notifyBackStateChanged();
              _loadMonthSummaries();
            },
            contacts: _contacts,
            onSaveDraft: _handleSaveDraft,
            onFinalizeRequested: _handleFinalizeRequested,
            onContactTapped: _handleContactTapped,
            onBackStateChanged: _notifyBackStateChanged,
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

class _MemoirShareOptions {
  final bool hideScore;
  final bool hideInteractions;

  const _MemoirShareOptions({
    required this.hideScore,
    required this.hideInteractions,
  });
}

class _MemoirShareOptionsSheet extends StatefulWidget {
  final MemoirEntry entry;

  const _MemoirShareOptionsSheet({required this.entry});

  static Future<_MemoirShareOptions?> show(
    BuildContext context, {
    required MemoirEntry entry,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<_MemoirShareOptions>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _MemoirShareOptionsSheet(entry: entry),
    );
  }

  @override
  State<_MemoirShareOptionsSheet> createState() =>
      _MemoirShareOptionsSheetState();
}

class _MemoirShareOptionsSheetState extends State<_MemoirShareOptionsSheet> {
  bool _hideScore = false;
  bool _hideInteractions = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accentColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;
    final cardBg = isDark ? AppColors.backgroundDark : AppColors.backgroundLight;

    final hasScore = widget.entry.score != null;
    final hasInteractions = widget.entry.interactions.isNotEmpty;

    Widget buildToggleTile({
      required Key switchKey,
      required IconData icon,
      required String title,
      required String subtitle,
      required bool value,
      required bool enabled,
      required ValueChanged<bool> onChanged,
    }) {
      return Opacity(
        opacity: enabled ? 1.0 : 0.52,
        child: Material(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: enabled ? () => onChanged(!value) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: enabled && value
                      ? accentColor.withValues(alpha: 0.65)
                      : borderColor,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(
                        alpha: isDark ? 0.18 : 0.1,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 17, color: accentColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch.adaptive(
                    key: switchKey,
                    value: enabled && value,
                    activeTrackColor: accentColor,
                    onChanged: enabled ? onChanged : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: isDark ? 0.2 : 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    LucideIcons.share2,
                    size: 18,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.memoirShareSheetTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    '${widget.entry.dateKey}.md',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.memoirShareSheetSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: secondaryColor,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            buildToggleTile(
              switchKey: const ValueKey('memoir_share_hide_score_switch'),
              icon: LucideIcons.award,
              title: l10n.memoirShareHideScoreTitle,
              subtitle: hasScore
                  ? l10n.memoirShareHideScoreSubtitle(widget.entry.score!)
                  : l10n.memoirShareNoScoreSubtitle,
              value: _hideScore,
              enabled: hasScore,
              onChanged: (v) => setState(() => _hideScore = v),
            ),
            const SizedBox(height: 10),
            buildToggleTile(
              switchKey:
                  const ValueKey('memoir_share_hide_interactions_switch'),
              icon: LucideIcons.users,
              title: l10n.memoirShareHideInteractionsTitle,
              subtitle: hasInteractions
                  ? l10n.memoirShareHideInteractionsSubtitle(
                      widget.entry.interactions.length,
                    )
                  : l10n.memoirShareNoInteractionsSubtitle,
              value: _hideInteractions,
              enabled: hasInteractions,
              onChanged: (v) => setState(() => _hideInteractions = v),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              key: const ValueKey('memoir_share_confirm_button'),
              onPressed: () {
                Navigator.of(context).pop(
                  _MemoirShareOptions(
                    hideScore: hasScore && _hideScore,
                    hideInteractions: hasInteractions && _hideInteractions,
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: AppColors.textPrimaryDark,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(LucideIcons.share2, size: 17),
              label: Text(l10n.memoirShareConfirmButton),
            ),
          ],
        ),
      ),
    );
  }
}
