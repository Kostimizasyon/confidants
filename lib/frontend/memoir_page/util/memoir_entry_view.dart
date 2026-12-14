import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:markdown/markdown.dart' as md;
import '../../../data_models/memoir_entry.dart';
import '../../../data_models/user_profile.dart';
import '../../../services/contact_index.dart';
import '../../../services/memoir_service.dart';
import '../../theme/app_colors.dart';
import '../../util/avatar_icon_helper.dart';
import '../../util/l10n_extensions.dart';

/// Custom [TextEditingController] that live-styles Markdown tokens (`# headings`,
/// `**bold**`, `*italic*`, `~~strike~~`, `` `code` ``, `@mentions`) while
/// preserving every character 1:1 so cursor offsets stay exact.
class MemoirMarkdownController extends TextEditingController {
  MemoirMarkdownController({super.text});

  static final RegExp _inlinePattern = RegExp(
    r'(\*\*[^*\n]+\*\*)'
    r'|(\~\~[^~\n]+\~\~)'
    r'|(`[^`\n]+`)'
    r'|((?<!\*)\*[^*\n]+\*(?!\*))'
    r'|(@[^\s@]+)',
  );

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseStyle = style ?? theme.textTheme.bodyMedium ?? const TextStyle();
    final markerColor = (isDark
            ? AppColors.textSecondaryDark
            : AppColors.textSecondaryLight)
        .withValues(alpha: 0.55);
    final mentionColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;
    final codeBg = isDark
        ? AppColors.secondaryDarkBlue.withValues(alpha: 0.7)
        : AppColors.backgroundLight;

    final raw = text;
    if (raw.isEmpty) {
      return TextSpan(style: baseStyle, text: '');
    }

    final children = <InlineSpan>[];
    final lines = raw.split('\n');

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (i > 0) {
        children.add(const TextSpan(text: '\n'));
      }
      _appendStyledLine(
        line: line,
        baseStyle: baseStyle,
        markerColor: markerColor,
        mentionColor: mentionColor,
        codeBg: codeBg,
        out: children,
      );
    }

    return TextSpan(style: baseStyle, children: children);
  }

  void _appendStyledLine({
    required String line,
    required TextStyle baseStyle,
    required Color markerColor,
    required Color mentionColor,
    required Color codeBg,
    required List<InlineSpan> out,
  }) {
    if (line.isEmpty) return;

    TextStyle lineStyle = baseStyle;
    var startOffset = 0;

    final headingMatch = RegExp(r'^(#{1,3}\s+)').firstMatch(line);
    if (headingMatch != null) {
      final prefix = headingMatch.group(1)!;
      final level = prefix.trim().length;
      final sizeBoost = level == 1 ? 6.0 : (level == 2 ? 3.5 : 1.5);
      out.add(
        TextSpan(
          text: prefix,
          style: baseStyle.copyWith(
            color: markerColor,
            fontWeight: FontWeight.w700,
            fontSize: (baseStyle.fontSize ?? 15) + sizeBoost,
          ),
        ),
      );
      lineStyle = baseStyle.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: (baseStyle.fontSize ?? 15) + sizeBoost,
      );
      startOffset = prefix.length;
    } else if (line.startsWith('> ')) {
      out.add(
        TextSpan(
          text: '> ',
          style: baseStyle.copyWith(
            color: mentionColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      lineStyle = baseStyle.copyWith(
        fontStyle: FontStyle.italic,
        color: baseStyle.color?.withValues(alpha: 0.8),
      );
      startOffset = 2;
    } else if (line.startsWith('- ') || line.startsWith('* ')) {
      out.add(
        TextSpan(
          text: line.substring(0, 2),
          style: baseStyle.copyWith(
            color: mentionColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      startOffset = 2;
    }

    final remainder = line.substring(startOffset);
    var cursor = 0;

    for (final match in _inlinePattern.allMatches(remainder)) {
      if (match.start > cursor) {
        out.add(
          TextSpan(
            text: remainder.substring(cursor, match.start),
            style: lineStyle,
          ),
        );
      }

      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**') && token.length > 4) {
        out.add(TextSpan(text: '**', style: lineStyle.copyWith(color: markerColor)));
        out.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: lineStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
        out.add(TextSpan(text: '**', style: lineStyle.copyWith(color: markerColor)));
      } else if (token.startsWith('~~') &&
          token.endsWith('~~') &&
          token.length > 4) {
        out.add(TextSpan(text: '~~', style: lineStyle.copyWith(color: markerColor)));
        out.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: lineStyle.copyWith(decoration: TextDecoration.lineThrough),
          ),
        );
        out.add(TextSpan(text: '~~', style: lineStyle.copyWith(color: markerColor)));
      } else if (token.startsWith('`') &&
          token.endsWith('`') &&
          token.length > 2) {
        out.add(TextSpan(text: '`', style: lineStyle.copyWith(color: markerColor)));
        out.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: lineStyle.copyWith(
              fontFamily: 'monospace',
              backgroundColor: codeBg,
            ),
          ),
        );
        out.add(TextSpan(text: '`', style: lineStyle.copyWith(color: markerColor)));
      } else if (token.startsWith('*') &&
          token.endsWith('*') &&
          token.length > 2) {
        out.add(TextSpan(text: '*', style: lineStyle.copyWith(color: markerColor)));
        out.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: lineStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
        out.add(TextSpan(text: '*', style: lineStyle.copyWith(color: markerColor)));
      } else if (token.startsWith('@')) {
        out.add(
          TextSpan(
            text: token,
            style: lineStyle.copyWith(
              color: mentionColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      } else {
        out.add(TextSpan(text: token, style: lineStyle));
      }

      cursor = match.end;
    }

    if (cursor < remainder.length) {
      out.add(
        TextSpan(
          text: remainder.substring(cursor),
          style: lineStyle,
        ),
      );
    }
  }
}

/// Unified day Memoir view handling both editable Write/Preview mode
/// (`isLocked == false`) and locked read-only mode (`isLocked == true`).
class MemoirEntryView extends StatefulWidget {
  final DateTime date;
  final DateTime today;
  final MemoirEntry? entry;
  final bool isLoading;
  final bool isTimeLocked;
  final int unlockHour;
  final int unlockMinute;
  final Duration? timeUntilUnlock;
  final VoidCallback? onOpenScoreSheet;
  final List<UserProfile> contacts;
  final Future<void> Function(String bodyMarkdown) onSaveDraft;
  final Future<void> Function(
    String bodyMarkdown,
    List<MemoirInteraction> explicitMentions,
  ) onFinalizeRequested;
  final ValueChanged<int>? onContactTapped;
  final VoidCallback? onBackStateChanged;

  const MemoirEntryView({
    super.key,
    required this.date,
    required this.today,
    required this.entry,
    required this.isLoading,
    this.isTimeLocked = false,
    this.unlockHour = 21,
    this.unlockMinute = 0,
    this.timeUntilUnlock,
    this.onOpenScoreSheet,
    required this.contacts,
    required this.onSaveDraft,
    required this.onFinalizeRequested,
    this.onContactTapped,
    this.onBackStateChanged,
  });

  @override
  State<MemoirEntryView> createState() => MemoirEntryViewState();
}

class MemoirEntryViewState extends State<MemoirEntryView> {
  late final MemoirMarkdownController _controller;
  final FocusNode _editorFocusNode = FocusNode();

  bool _isPreviewMode = false;
  bool _isSavingDraft = false;
  bool _hasUnsavedChanges = false;
  bool _hasSavedAtLeastOnce = false;
  Timer? _debounceTimer;

  /// Explicit `@` tagged Confidants collected while editing.
  final List<MemoirInteraction> _explicitMentions = <MemoirInteraction>[];

  /// Active `@query` range when cursor sits at an `@` mention token.
  int? _mentionStartOffset;
  String? _mentionQuery;
  bool _mentionPopupDismissed = false;

  bool get _isLocked => widget.entry?.isFinalized == true;

  bool get canHandleBack => _showMentionPopup || (!_isLocked && _isPreviewMode);

  bool handleBack() {
    if (_showMentionPopup) {
      setState(() => _mentionPopupDismissed = true);
      widget.onBackStateChanged?.call();
      return true;
    }
    if (!_isLocked && _isPreviewMode) {
      setState(() => _isPreviewMode = false);
      widget.onBackStateChanged?.call();
      return true;
    }
    return false;
  }

  String get currentMarkdown => _controller.text;

  List<MemoirInteraction> get explicitMentions =>
      List<MemoirInteraction>.unmodifiable(_explicitMentions);

  @override
  void initState() {
    super.initState();
    _controller = MemoirMarkdownController(
      text: widget.entry?.bodyMarkdown ?? '',
    );
    _hasSavedAtLeastOnce = (widget.entry?.bodyMarkdown.isNotEmpty ?? false);
    _controller.addListener(_onTextOrSelectionChanged);
  }

  @override
  void didUpdateWidget(covariant MemoirEntryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final dateChanged = oldWidget.date != widget.date;
    final oldKey = oldWidget.entry?.dateKey;
    final newKey = widget.entry?.dateKey;
    final loadedAfterSpinner = oldWidget.isLoading && !widget.isLoading;
    final lockedChanged =
        (oldWidget.entry?.isFinalized ?? false) != _isLocked;

    if (dateChanged || oldKey != newKey || loadedAfterSpinner || lockedChanged) {
      _debounceTimer?.cancel();
      final incoming = widget.entry?.bodyMarkdown ?? '';
      if (_controller.text != incoming) {
        _controller.removeListener(_onTextOrSelectionChanged);
        _controller.value = TextEditingValue(
          text: incoming,
          selection: TextSelection.collapsed(offset: incoming.length),
        );
        _controller.addListener(_onTextOrSelectionChanged);
      }
      _hasUnsavedChanges = false;
      _isSavingDraft = false;
      _hasSavedAtLeastOnce = incoming.isNotEmpty;
      _mentionStartOffset = null;
      _mentionQuery = null;
      _mentionPopupDismissed = false;
      if (dateChanged || oldKey != newKey) {
        _explicitMentions.clear();
        _isPreviewMode = false;
      }
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _controller.removeListener(_onTextOrSelectionChanged);
    _controller.dispose();
    _editorFocusNode.dispose();
    super.dispose();
  }

  /// Flushes any pending debounced draft edit immediately (called before
  /// date switches, sharing, or finalizing).
  Future<void> flushPendingSave() async {
    _debounceTimer?.cancel();
    if (_isLocked || !_hasUnsavedChanges) return;
    await _persistDraftNow();
  }

  Future<void> _persistDraftNow() async {
    if (_isLocked) return;
    final text = _controller.text;
    if (mounted) {
      setState(() => _isSavingDraft = true);
    }
    try {
      await widget.onSaveDraft(text);
      if (!mounted) return;
      setState(() {
        _isSavingDraft = false;
        _hasUnsavedChanges = false;
        _hasSavedAtLeastOnce = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSavingDraft = false);
    }
  }

  void _onTextOrSelectionChanged() {
    if (_isLocked) return;
    _detectMentionToken();
  }

  void _onEditorTextChanged(String value) {
    if (_isLocked) return;
    _hasUnsavedChanges = true;
    _detectMentionToken();
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 700), () {
      _persistDraftNow();
    });
    setState(() {});
  }

  void _detectMentionToken() {
    final wasShowing = _showMentionPopup;
    final selection = _controller.selection;
    if (!selection.isValid || !selection.isCollapsed) {
      if (_mentionQuery != null) {
        setState(() {
          _mentionStartOffset = null;
          _mentionQuery = null;
        });
        if (wasShowing != _showMentionPopup) {
          widget.onBackStateChanged?.call();
        }
      }
      return;
    }

    final cursor = selection.baseOffset;
    final text = _controller.text;
    if (cursor <= 0 || cursor > text.length) {
      if (_mentionQuery != null) {
        setState(() {
          _mentionStartOffset = null;
          _mentionQuery = null;
        });
        if (wasShowing != _showMentionPopup) {
          widget.onBackStateChanged?.call();
        }
      }
      return;
    }

    // Walk backward until whitespace or start of text.
    var tokenStart = cursor - 1;
    while (tokenStart >= 0 &&
        !RegExp(r'\s').hasMatch(text[tokenStart])) {
      tokenStart--;
    }
    tokenStart++;

    final token = text.substring(tokenStart, cursor);
    if (token.startsWith('@') && !token.substring(1).contains('@')) {
      final query = token.substring(1);
      if (_mentionStartOffset != tokenStart || _mentionQuery != query) {
        setState(() {
          _mentionStartOffset = tokenStart;
          _mentionQuery = query;
          _mentionPopupDismissed = false;
        });
        if (wasShowing != _showMentionPopup) {
          widget.onBackStateChanged?.call();
        }
      }
    } else if (_mentionQuery != null) {
      setState(() {
        _mentionStartOffset = null;
        _mentionQuery = null;
        _mentionPopupDismissed = false;
      });
      if (wasShowing != _showMentionPopup) {
        widget.onBackStateChanged?.call();
      }
    }
  }

  List<MemoirFuzzyContactMatch> get _fuzzyMentionMatches {
    final query = _mentionQuery;
    if (query == null || _mentionPopupDismissed) {
      return const <MemoirFuzzyContactMatch>[];
    }
    return MemoirService.fuzzySearchContacts(
      rawQuery: query,
      profiles: widget.contacts,
    );
  }

  bool get _showMentionPopup =>
      !_isLocked &&
      !_isPreviewMode &&
      _mentionQuery != null &&
      !_mentionPopupDismissed;

  void _selectMentionContact(UserProfile profile) {
    final start = _mentionStartOffset;
    final selection = _controller.selection;
    if (start == null || !selection.isValid) return;

    final end = selection.baseOffset;
    final text = _controller.text;
    final insertion = '@${profile.name} ';
    final updated = text.replaceRange(start, end, insertion);

    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + insertion.length),
    );

    final alreadyTagged = _explicitMentions.any(
      (m) =>
          (profile.id != null && m.profileId == profile.id) ||
          MemoirService.foldForMatching(m.personName) ==
              MemoirService.foldForMatching(profile.name),
    );
    if (!alreadyTagged) {
      _explicitMentions.add(
        MemoirInteraction(
          profileId: profile.id,
          personName: profile.name,
        ),
      );
    }

    setState(() {
      _mentionStartOffset = null;
      _mentionQuery = null;
    });
    _onEditorTextChanged(updated);
    _editorFocusNode.requestFocus();
  }

  // ---- Markdown formatting toolbar helpers ----

  void _wrapSelection(String prefix, String suffix) {
    final text = _controller.text;
    var selection = _controller.selection;
    if (!selection.isValid) {
      selection = TextSelection.collapsed(offset: text.length);
    }
    final start = selection.start;
    final end = selection.end;
    final selected = text.substring(start, end);
    final replacement = '$prefix$selected$suffix';
    final updated = text.replaceRange(start, end, replacement);
    final newCursor = selected.isEmpty
        ? start + prefix.length
        : start + replacement.length;

    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: newCursor),
    );
    _onEditorTextChanged(updated);
    _editorFocusNode.requestFocus();
  }

  void _toggleLinePrefix(String prefix) {
    final text = _controller.text;
    var selection = _controller.selection;
    if (!selection.isValid) {
      selection = TextSelection.collapsed(offset: text.length);
    }
    final cursor = selection.start;
    final lineStart =
        cursor == 0 ? 0 : text.lastIndexOf('\n', cursor - 1) + 1;

    String updated;
    int newCursor;
    if (text.substring(lineStart).startsWith(prefix)) {
      updated = text.replaceRange(lineStart, lineStart + prefix.length, '');
      newCursor = (cursor - prefix.length).clamp(lineStart, updated.length);
    } else {
      updated = text.replaceRange(lineStart, lineStart, prefix);
      newCursor = cursor + prefix.length;
    }

    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: newCursor),
    );
    _onEditorTextChanged(updated);
    _editorFocusNode.requestFocus();
  }

  void _insertMentionAtCursor() {
    final text = _controller.text;
    var selection = _controller.selection;
    if (!selection.isValid) {
      selection = TextSelection.collapsed(offset: text.length);
    }
    final start = selection.start;
    final end = selection.end;
    final needsSpace =
        start > 0 && !RegExp(r'\s').hasMatch(text[start - 1]);
    final insertion = needsSpace ? ' @' : '@';
    final updated = text.replaceRange(start, end, insertion);

    _controller.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + insertion.length),
    );
    _onEditorTextChanged(updated);
    _editorFocusNode.requestFocus();
  }

  MarkdownStyleSheet _buildMarkdownStyleSheet(
    ThemeData theme,
    bool isDark,
    Color surfaceColor,
    Color borderColor,
    Color secondaryColor,
  ) {
    final accentColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;
    return MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: theme.textTheme.bodyMedium?.copyWith(height: 1.65, fontSize: 15),
      h1: theme.textTheme.titleLarge?.copyWith(
        fontSize: 23,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      h2: theme.textTheme.titleLarge?.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      h3: theme.textTheme.titleMedium?.copyWith(
        fontSize: 16.5,
        fontWeight: FontWeight.w600,
      ),
      blockquote: TextStyle(color: secondaryColor, height: 1.55),
      blockquoteDecoration: BoxDecoration(
        color: (isDark ? AppColors.backgroundDark : AppColors.backgroundLight)
            .withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: accentColor, width: 3.5),
        ),
      ),
      blockquotePadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 8,
      ),
      code: TextStyle(
        fontFamily: 'monospace',
        fontSize: 13.5,
        backgroundColor: isDark
            ? AppColors.secondaryDarkBlue
            : AppColors.backgroundLight,
      ),
      codeblockDecoration: BoxDecoration(
        color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
    );
  }

  Widget _buildTimeLockedView({
    required BuildContext context,
    required ThemeData theme,
    required bool isDark,
    required Color surfaceColor,
    required Color borderColor,
    required Color secondaryColor,
    required Color accentColor,
  }) {
    final l10n = context.l10n;
    final unlockTimeLabel = TimeOfDay(
      hour: widget.unlockHour,
      minute: widget.unlockMinute,
    ).format(context);

    final remaining = widget.timeUntilUnlock;
    String? countdownLabel;
    if (remaining != null) {
      final totalMinutes = remaining.inMinutes.clamp(1, 24 * 60);
      final hours = totalMinutes ~/ 60;
      final minutes = totalMinutes % 60;
      countdownLabel = hours > 0
          ? l10n.memoirTimeLockedCountdownHours(hours, minutes)
          : l10n.memoirTimeLockedCountdownMinutes(minutes);
    }

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          key: const ValueKey('memoir_time_locked_card'),
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.2 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.clock,
                  size: 26,
                  color: accentColor,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.memoirTimeLockedCardTitle(unlockTimeLabel),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.memoirTimeLockedCardBody,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: secondaryColor,
                  height: 1.45,
                ),
              ),
              if (countdownLabel != null) ...[
                const SizedBox(height: 16),
                _EntryStatusBadge(
                  icon: LucideIcons.lock,
                  label: countdownLabel,
                  color: accentColor,
                  isDark: isDark,
                ),
              ],
              if (widget.onOpenScoreSheet != null) ...[
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  key: const ValueKey('memoir_time_locked_open_calendar'),
                  onPressed: widget.onOpenScoreSheet,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: borderColor),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(LucideIcons.calendarDays, size: 16),
                  label: Text(l10n.memoirTimeLockedViewCalendarButton),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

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
    final accentColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;

    if (widget.isLoading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }

    final isToday = widget.date.year == widget.today.year &&
        widget.date.month == widget.today.month &&
        widget.date.day == widget.today.day;
    final isLocked = _isLocked;

    if (!isLocked && widget.isTimeLocked) {
      return _buildTimeLockedView(
        context: context,
        theme: theme,
        isDark: isDark,
        surfaceColor: surfaceColor,
        borderColor: borderColor,
        secondaryColor: secondaryColor,
        accentColor: accentColor,
      );
    }
    final showPreview = isLocked || _isPreviewMode;
    final currentText = isLocked
        ? (widget.entry?.bodyMarkdown ?? '')
        : _controller.text;
    final interactions = widget.entry?.interactions ?? const <MemoirInteraction>[];
    final showMentionPopup = _showMentionPopup;
    final fuzzyMatches = showMentionPopup
        ? _fuzzyMentionMatches
        : const <MemoirFuzzyContactMatch>[];

    return Column(
      children: [
        // Top status / mode bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              if (isLocked) ...[
                if (widget.entry?.score != null) ...[
                  _EntryStatusBadge(
                    icon: LucideIcons.award,
                    label: l10n.memoirScoreOutOfHundred(widget.entry!.score!),
                    color: AppColors.memoirScoreColor(widget.entry!.score!),
                    isDark: isDark,
                    useScoreForeground: true,
                  ),
                  const SizedBox(width: 8),
                ],
                _EntryStatusBadge(
                  icon: LucideIcons.lock,
                  label: l10n.memoirLockedBadge,
                  color: secondaryColor,
                  isDark: isDark,
                ),
                const Spacer(),
                if (isToday)
                  _EntryStatusBadge(
                    icon: LucideIcons.calendarCheck,
                    label: l10n.memoirTodayBadge,
                    color: accentColor,
                    isDark: isDark,
                  ),
              ] else ...[
                // mdreader-inspired Write / Preview capsule toggle
                _WritePreviewToggle(
                  isPreview: _isPreviewMode,
                  writeLabel: l10n.memoirWriteMode,
                  previewLabel: l10n.memoirPreviewMode,
                  onChanged: (preview) {
                    setState(() => _isPreviewMode = preview);
                    widget.onBackStateChanged?.call();
                  },
                ),
                const SizedBox(width: 8),
                if (_isSavingDraft)
                  Text(
                    l10n.memoirDraftSaving,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: secondaryColor,
                    ),
                  )
                else if (_hasSavedAtLeastOnce && !_hasUnsavedChanges)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        LucideIcons.check,
                        size: 13,
                        color: secondaryColor,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        l10n.memoirDraftSaved,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: secondaryColor,
                        ),
                      ),
                    ],
                  )
                else if (isToday)
                  _EntryStatusBadge(
                    icon: LucideIcons.calendarCheck,
                    label: l10n.memoirTodayBadge,
                    color: accentColor,
                    isDark: isDark,
                  ),
                const Spacer(),
                FilledButton.icon(
                  key: const ValueKey('memoir_finalize_button'),
                  onPressed: () {
                    _debounceTimer?.cancel();
                    widget.onFinalizeRequested(
                      _controller.text,
                      explicitMentions,
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: AppColors.textPrimaryDark,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(LucideIcons.lock, size: 14),
                  label: Text(l10n.memoirFinalizeButton),
                ),
              ],
            ],
          ),
        ),

        // Main content area: Write editor OR rendered Markdown preview (+ Interactions when locked)
        Expanded(
          child: showPreview
              ? SingleChildScrollView(
                  key: const ValueKey('memoir_preview_scroll'),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        constraints: const BoxConstraints(minHeight: 180),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderColor),
                        ),
                        child: currentText.trim().isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 32,
                                  ),
                                  child: Text(
                                    l10n.memoirPreviewEmptyHint,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: secondaryColor,
                                    ),
                                  ),
                                ),
                              )
                            : MarkdownBody(
                                data: currentText,
                                selectable: true,
                                extensionSet: md.ExtensionSet.gitHubFlavored,
                                styleSheet: _buildMarkdownStyleSheet(
                                  theme,
                                  isDark,
                                  surfaceColor,
                                  borderColor,
                                  secondaryColor,
                                ),
                              ),
                      ),
                      if (isLocked && interactions.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            l10n.memoirInteractionsHeading,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: secondaryColor,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        for (final item in interactions)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: borderColor),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: (item.profileId != null &&
                                      widget.onContactTapped != null)
                                  ? () => widget.onContactTapped!(item.profileId!)
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: accentColor.withValues(
                                          alpha: isDark ? 0.2 : 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        LucideIcons.user,
                                        size: 16,
                                        color: accentColor,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.personName,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          if (item.note.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              item.note,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: secondaryColor,
                                                height: 1.4,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    if (item.profileId != null &&
                                        widget.onContactTapped != null)
                                      Icon(
                                        LucideIcons.chevronRight,
                                        size: 16,
                                        color: secondaryColor,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderColor),
                    ),
                    child: TextField(
                      key: const ValueKey('memoir_markdown_input'),
                      controller: _controller,
                      focusNode: _editorFocusNode,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      keyboardType: TextInputType.multiline,
                      onChanged: _onEditorTextChanged,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.6,
                        fontSize: 15,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.memoirEditorHint,
                        hintStyle: theme.textTheme.bodyMedium?.copyWith(
                          color: secondaryColor.withValues(alpha: 0.7),
                          height: 1.5,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                ),
        ),

        // Vertical fuzzy-finder @ mention palette (unlocked Write mode only)
        if (showMentionPopup)
          _MentionFuzzyFinderPopup(
            query: _mentionQuery ?? '',
            matches: fuzzyMatches,
            onSelect: _selectMentionContact,
            onDismiss: () {
              setState(() => _mentionPopupDismissed = true);
              widget.onBackStateChanged?.call();
            },
          ),

        // Markdown formatting toolbar (unlocked Write mode only)
        if (!isLocked && !showPreview)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _ToolbarButton(
                    key: const ValueKey('memoir_fmt_bold'),
                    icon: LucideIcons.bold,
                    tooltip: l10n.memoirFmtBoldTooltip,
                    onTap: () => _wrapSelection('**', '**'),
                  ),
                  _ToolbarButton(
                    key: const ValueKey('memoir_fmt_italic'),
                    icon: LucideIcons.italic,
                    tooltip: l10n.memoirFmtItalicTooltip,
                    onTap: () => _wrapSelection('*', '*'),
                  ),
                  _ToolbarButton(
                    key: const ValueKey('memoir_fmt_heading'),
                    icon: LucideIcons.heading,
                    tooltip: l10n.memoirFmtHeadingTooltip,
                    onTap: () => _toggleLinePrefix('# '),
                  ),
                  _ToolbarButton(
                    key: const ValueKey('memoir_fmt_bullet'),
                    icon: LucideIcons.list,
                    tooltip: l10n.memoirFmtBulletTooltip,
                    onTap: () => _toggleLinePrefix('- '),
                  ),
                  _ToolbarButton(
                    key: const ValueKey('memoir_fmt_quote'),
                    icon: LucideIcons.quote,
                    tooltip: l10n.memoirFmtQuoteTooltip,
                    onTap: () => _toggleLinePrefix('> '),
                  ),
                  _ToolbarButton(
                    key: const ValueKey('memoir_fmt_strike'),
                    icon: LucideIcons.strikethrough,
                    tooltip: l10n.memoirFmtStrikeTooltip,
                    onTap: () => _wrapSelection('~~', '~~'),
                  ),
                  const SizedBox(width: 4),
                  Container(width: 1, height: 20, color: borderColor),
                  const SizedBox(width: 4),
                  _ToolbarButton(
                    key: const ValueKey('memoir_fmt_mention'),
                    icon: LucideIcons.atSign,
                    tooltip: l10n.memoirFmtMentionTooltip,
                    onTap: _insertMentionAtCursor,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _WritePreviewToggle extends StatelessWidget {
  final bool isPreview;
  final String writeLabel;
  final String previewLabel;
  final ValueChanged<bool> onChanged;

  const _WritePreviewToggle({
    required this.isPreview,
    required this.writeLabel,
    required this.previewLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final accentColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    Widget buildTab({
      required Key key,
      required bool active,
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) {
      return InkWell(
        key: key,
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: active
                ? accentColor.withValues(alpha: isDark ? 0.24 : 0.14)
                : AppColors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: active ? accentColor : secondaryColor,
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? accentColor : secondaryColor,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          buildTab(
            key: const ValueKey('memoir_mode_write'),
            active: !isPreview,
            icon: LucideIcons.penLine,
            label: writeLabel,
            onTap: () => onChanged(false),
          ),
          buildTab(
            key: const ValueKey('memoir_mode_preview'),
            active: isPreview,
            icon: LucideIcons.eye,
            label: previewLabel,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _ToolbarButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _ToolbarButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Icon(icon, size: 17, color: fg),
        ),
      ),
    );
  }
}

class _EntryStatusBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;
  final bool useScoreForeground;

  const _EntryStatusBadge({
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

/// Command-palette style vertical fuzzy-finder popup triggered when typing `@`.
class _MentionFuzzyFinderPopup extends StatelessWidget {
  final String query;
  final List<MemoirFuzzyContactMatch> matches;
  final ValueChanged<UserProfile> onSelect;
  final VoidCallback onDismiss;

  const _MentionFuzzyFinderPopup({
    required this.query,
    required this.matches,
    required this.onSelect,
    required this.onDismiss,
  });

  String _subtitleFor(UserProfile profile) {
    final parts = <String>[];
    final nick = profile.nickname?.trim() ?? '';
    if (nick.isNotEmpty) parts.add(nick);
    final noteFirstLine = profile.notesToRemember
        .split('\n')
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => '');
    if (noteFirstLine.isNotEmpty) {
      parts.add(noteFirstLine);
    } else if (profile.phoneNumber.trim().isNotEmpty) {
      parts.add(ContactIndex.formatPhoneDisplay(profile.phoneNumber.trim()));
    }
    return parts.join(' · ');
  }

  TextSpan _buildHighlightedName(
    String name,
    Set<int> matchedIndices, {
    required TextStyle normalStyle,
    required TextStyle highlightStyle,
  }) {
    if (matchedIndices.isEmpty) {
      return TextSpan(text: name, style: normalStyle);
    }
    final spans = <InlineSpan>[];
    for (var i = 0; i < name.length; i++) {
      spans.add(
        TextSpan(
          text: name[i],
          style: matchedIndices.contains(i) ? highlightStyle : normalStyle,
        ),
      );
    }
    return TextSpan(children: spans);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final panelBg = isDark ? AppColors.navBarDark : AppColors.surfaceLight;
    final borderColor =
        isDark ? AppColors.navBarBorderDark : AppColors.borderLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final primaryColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final accentColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;
    final activeRowBg = isDark
        ? AppColors.secondaryDarkBlue.withValues(alpha: 0.72)
        : AppColors.primaryDarkBlue.withValues(alpha: 0.08);

    final favoriteMatches =
        matches.where((m) => m.profile.isFavorite).toList();
    final otherMatches =
        matches.where((m) => !m.profile.isFavorite).toList();
    final topProfileKey = matches.isNotEmpty
        ? (matches.first.profile.id ?? matches.first.profile.name)
        : null;

    Widget buildSectionHeader(String title) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Text(
          title,
          style: theme.textTheme.labelSmall?.copyWith(
            color: secondaryColor.withValues(alpha: 0.85),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      );
    }

    Widget buildRow(MemoirFuzzyContactMatch match) {
      final profile = match.profile;
      final subtitle = _subtitleFor(profile);
      final isHighlighted =
          (profile.id ?? profile.name) == topProfileKey;
      final normalStyle = theme.textTheme.bodyMedium!.copyWith(
        color: primaryColor,
        fontWeight: FontWeight.w600,
        fontSize: 13.5,
      );
      final highlightStyle = normalStyle.copyWith(
        color: isDark ? AppColors.gradientSkyStart : AppColors.primaryDarkBlue,
        fontWeight: FontWeight.w800,
      );

      return Material(
        color: AppColors.transparent,
        child: InkWell(
          key: ValueKey('memoir_mention_option_${profile.id ?? profile.name}'),
          onTap: () => onSelect(profile),
          child: Container(
            color: isHighlighted ? activeRowBg : AppColors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Icon(
                  AvatarIconHelper.resolve(profile.avatarIcon),
                  size: 16,
                  color: isHighlighted ? accentColor : secondaryColor,
                ),
                const SizedBox(width: 10),
                Flexible(
                  flex: subtitle.isEmpty ? 1 : 0,
                  child: RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: _buildHighlightedName(
                      profile.name,
                      match.matchedNameIndices,
                      normalStyle: normalStyle,
                      highlightStyle: highlightStyle,
                    ),
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondaryColor.withValues(alpha: 0.85),
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      key: const ValueKey('memoir_mention_popup'),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      constraints: const BoxConstraints(maxHeight: 215),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.10),
            blurRadius: 16,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Compact filter header
            Container(
              padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: borderColor.withValues(alpha: 0.7)),
                ),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.atSign, size: 13, color: accentColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      query.isEmpty ? l10n.memoirMentionPickerHint : '@$query',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: query.isEmpty ? secondaryColor : accentColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  InkWell(
                    key: const ValueKey('memoir_mention_dismiss'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: onDismiss,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        LucideIcons.x,
                        size: 14,
                        color: secondaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (matches.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                child: Text(
                  l10n.memoirMentionNoMatches,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: secondaryColor,
                  ),
                ),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (favoriteMatches.isNotEmpty) ...[
                        buildSectionHeader(l10n.memoirMentionSectionFavorites),
                        for (final m in favoriteMatches) buildRow(m),
                      ],
                      if (otherMatches.isNotEmpty) ...[
                        buildSectionHeader(l10n.memoirMentionSectionAll),
                        for (final m in otherMatches) buildRow(m),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
