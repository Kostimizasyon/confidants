import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../data_models/memoir_entry.dart';
import '../../../data_models/user_profile.dart';
import '../../../services/memoir_service.dart';
import '../../theme/app_colors.dart';
import '../../util/l10n_extensions.dart';

/// Output returned when the user completes the finalize wizard and confirms
/// permanent locking.
class MemoirFinalizeResult {
  final int score;
  final List<MemoirInteraction> interactions;

  const MemoirFinalizeResult({
    required this.score,
    required this.interactions,
  });
}

enum _FinalizeStep { interactions, score, confirmLock }

class _EditableInteraction {
  final int? profileId;
  final String personName;
  final TextEditingController noteController;

  _EditableInteraction({
    this.profileId,
    required this.personName,
    String initialNote = '',
  }) : noteController = TextEditingController(text: initialNote);

  void dispose() => noteController.dispose();

  MemoirInteraction toModel() => MemoirInteraction(
        profileId: profileId,
        personName: personName,
        note: noteController.text.trim(),
      );
}

/// Multi-step modal sheet for finalizing a Memoir day:
/// 1. Optional Interaction Map (hybrid scanned + `@` mentioned people, plain reflection notes)
/// 2. Input-driven `/ 100` integer score (no slider, no mood emojis)
/// 3. Permanent-lock warning confirmation
class MemoirFinalizeSheet extends StatefulWidget {
  final List<MemoirInteraction> initialInteractions;
  final List<UserProfile> allProfiles;

  const MemoirFinalizeSheet({
    super.key,
    required this.initialInteractions,
    required this.allProfiles,
  });

  static Future<MemoirFinalizeResult?> show(
    BuildContext context, {
    required List<MemoirInteraction> initialInteractions,
    required List<UserProfile> allProfiles,
  }) {
    return showModalBottomSheet<MemoirFinalizeResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => MemoirFinalizeSheet(
        initialInteractions: initialInteractions,
        allProfiles: allProfiles,
      ),
    );
  }

  @override
  State<MemoirFinalizeSheet> createState() => _MemoirFinalizeSheetState();
}

class _MemoirFinalizeSheetState extends State<MemoirFinalizeSheet> {
  final List<_EditableInteraction> _items = <_EditableInteraction>[];
  final TextEditingController _scoreController = TextEditingController();

  _FinalizeStep _step = _FinalizeStep.interactions;
  bool _skippedInteractions = false;

  @override
  void initState() {
    super.initState();
    for (final interaction in widget.initialInteractions) {
      _items.add(
        _EditableInteraction(
          profileId: interaction.profileId,
          personName: interaction.personName,
          initialNote: interaction.note,
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    _scoreController.dispose();
    super.dispose();
  }

  int? get _parsedScore {
    final raw = _scoreController.text.trim();
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  bool get _isScoreValid {
    final s = _parsedScore;
    return s != null && s >= 0 && s <= 100;
  }

  List<MemoirInteraction> get _resolvedInteractions {
    if (_skippedInteractions) return const <MemoirInteraction>[];
    return _items.map((e) => e.toModel()).toList();
  }

  void _removeInteraction(int index) {
    final removed = _items.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  void _addPerson({int? profileId, required String name}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final folded = MemoirService.foldForMatching(trimmed);
    final duplicate = _items.any(
      (e) =>
          (profileId != null && e.profileId == profileId) ||
          MemoirService.foldForMatching(e.personName) == folded,
    );
    if (duplicate) return;

    setState(() {
      _items.add(
        _EditableInteraction(profileId: profileId, personName: trimmed),
      );
    });
  }

  Future<void> _openAddPersonDialog() async {
    final existingIds = _items
        .where((i) => i.profileId != null)
        .map((i) => i.profileId!)
        .toSet();
    final existingFolded = _items
        .map((i) => MemoirService.foldForMatching(i.personName))
        .toSet();

    final availableProfiles = widget.allProfiles.where((p) {
      if (p.id != null && existingIds.contains(p.id)) return false;
      return !existingFolded.contains(MemoirService.foldForMatching(p.name));
    }).toList();

    final picked = await showDialog<({int? profileId, String name})>(
      context: context,
      builder: (_) => _AddPersonDialog(availableProfiles: availableProfiles),
    );

    if (picked != null && mounted) {
      _addPerson(profileId: picked.profileId, name: picked.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor =
        isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: borderColor),
            left: BorderSide(color: borderColor),
            right: BorderSide(color: borderColor),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: borderColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: switch (_step) {
                      _FinalizeStep.interactions =>
                        _buildInteractionsStep(context),
                      _FinalizeStep.score => _buildScoreStep(context),
                      _FinalizeStep.confirmLock =>
                        _buildConfirmLockStep(context),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInteractionsStep(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accentColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;
    final cardBg =
        isDark ? AppColors.backgroundDark : AppColors.backgroundLight;

    return Column(
      key: const ValueKey('finalize_step_interactions'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.memoirInteractionMapTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            OutlinedButton.icon(
              key: const ValueKey('memoir_add_person_button'),
              onPressed: _openAddPersonDialog,
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                side: BorderSide(color: borderColor),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
              ),
              icon: const Icon(LucideIcons.userPlus, size: 14),
              label: Text(l10n.memoirAddPersonButton),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          l10n.memoirInteractionMapSubtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: secondaryColor,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 14),
        if (_items.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              l10n.memoirInteractionMapEmpty,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: secondaryColor,
                height: 1.4,
              ),
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final item = _items[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(LucideIcons.user, size: 15, color: accentColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.personName,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (item.profileId != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(
                                  alpha: isDark ? 0.2 : 0.12,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                l10n.memoirInteractionConfidantTag,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 10.5,
                                  color: accentColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const SizedBox(width: 4),
                          IconButton(
                            key: ValueKey('memoir_interaction_remove_$index'),
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            onPressed: () => _removeInteraction(index),
                            icon: Icon(
                              LucideIcons.x,
                              size: 16,
                              color: secondaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        key: ValueKey('memoir_interaction_note_$index'),
                        controller: item.noteController,
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: l10n.memoirInteractionNoteHint,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('memoir_skip_interactions_button'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: borderColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _skippedInteractions = true;
                    _step = _FinalizeStep.score;
                  });
                },
                child: Text(l10n.memoirSkipButton),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('memoir_continue_to_score_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: AppColors.textPrimaryDark,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  setState(() {
                    _skippedInteractions = false;
                    _step = _FinalizeStep.score;
                  });
                },
                child: Text(l10n.memoirContinueButton),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildScoreStep(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final accentColor =
        isDark ? AppColors.accentHighlight : AppColors.primaryDarkBlue;

    final parsed = _parsedScore;
    final hasInput = _scoreController.text.trim().isNotEmpty;
    final valid = _isScoreValid;
    final tierColor = valid ? AppColors.memoirScoreColor(parsed!) : null;
    final tierFg = tierColor != null
        ? AppColors.memoirScoreForeground(tierColor, isDark: isDark)
        : null;

    return Column(
      key: const ValueKey('finalize_step_score'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.memoirScoreStepTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.memoirScoreStepSubtitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: secondaryColor,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Container(
            constraints: const BoxConstraints(minWidth: 190),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: tierColor != null
                  ? tierColor.withValues(alpha: isDark ? 0.18 : 0.14)
                  : (isDark
                      ? AppColors.backgroundDark
                      : AppColors.backgroundLight),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: hasInput && !valid
                    ? AppColors.memoirRed
                    : (tierColor ?? borderColor),
                width: tierColor != null ? 1.8 : 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 78,
                  child: TextField(
                    key: const ValueKey('memoir_score_input'),
                    controller: _scoreController,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    onChanged: (_) => setState(() {}),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: tierFg,
                    ),
                    decoration: InputDecoration(
                      hintText: l10n.memoirScoreInputHint,
                      hintStyle: theme.textTheme.titleLarge?.copyWith(
                        color: secondaryColor.withValues(alpha: 0.45),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  l10n.memoirScoreOutOfSuffix,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: secondaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasInput && !valid) ...[
          const SizedBox(height: 10),
          Text(
            l10n.memoirScoreValidationError,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.memoirRed,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('memoir_score_back_button'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: borderColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () =>
                    setState(() => _step = _FinalizeStep.interactions),
                child: Text(l10n.memoirBackButton),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('memoir_review_lock_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: AppColors.textPrimaryDark,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: valid
                    ? () => setState(() => _step = _FinalizeStep.confirmLock)
                    : null,
                child: Text(l10n.memoirReviewLockButton),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildConfirmLockStep(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final secondaryColor =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final score = _parsedScore ?? 0;
    final scoreColor = AppColors.memoirScoreColor(score);
    final scoreFg = AppColors.memoirScoreForeground(scoreColor, isDark: isDark);
    final finalInteractions = _resolvedInteractions;

    return Column(
      key: const ValueKey('finalize_step_confirm_lock'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: AppColors.memoirRed.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            LucideIcons.lock,
            color: AppColors.memoirRed,
            size: 24,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          l10n.memoirLockWarningTitle,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.memoirLockWarningBody,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: secondaryColor,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: scoreColor.withValues(alpha: isDark ? 0.18 : 0.13),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scoreColor.withValues(alpha: 0.65)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.memoirScoreOutOfHundred(score),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: scoreFg,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '•',
                style: TextStyle(color: secondaryColor),
              ),
              const SizedBox(width: 10),
              Text(
                l10n.memoirLockSummaryInteractions(finalInteractions.length),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: secondaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('memoir_lock_cancel_button'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: borderColor),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.cancelButton),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('memoir_lock_confirm_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.memoirRed,
                  foregroundColor: AppColors.textPrimaryDark,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop(
                    MemoirFinalizeResult(
                      score: score,
                      interactions: finalInteractions,
                    ),
                  );
                },
                child: Text(l10n.memoirLockConfirmButton),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AddPersonDialog extends StatefulWidget {
  final List<UserProfile> availableProfiles;

  const _AddPersonDialog({required this.availableProfiles});

  @override
  State<_AddPersonDialog> createState() => _AddPersonDialogState();
}

class _AddPersonDialogState extends State<_AddPersonDialog> {
  final TextEditingController _customController = TextEditingController();

  @override
  void dispose() {
    _customController.dispose();
    super.dispose();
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

    return Dialog(
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: borderColor),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.memoirAddPersonDialogTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (widget.availableProfiles.isNotEmpty) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var idx = 0;
                          idx < widget.availableProfiles.length;
                          idx++) ...[
                        if (idx > 0) const SizedBox(height: 6),
                        InkWell(
                          key: ValueKey(
                            'memoir_pick_profile_${widget.availableProfiles[idx].id ?? widget.availableProfiles[idx].name}',
                          ),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).pop(
                            (
                              profileId: widget.availableProfiles[idx].id,
                              name: widget.availableProfiles[idx].name,
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: borderColor),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  LucideIcons.user,
                                  size: 15,
                                  color: accentColor,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.availableProfiles[idx].nickname !=
                                                null &&
                                            widget.availableProfiles[idx]
                                                .nickname!
                                                .isNotEmpty
                                        ? '${widget.availableProfiles[idx].name} (${widget.availableProfiles[idx].nickname})'
                                        : widget.availableProfiles[idx].name,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  LucideIcons.plus,
                                  size: 15,
                                  color: secondaryColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              key: const ValueKey('memoir_custom_person_input'),
              controller: _customController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText: l10n.memoirAddPersonCustomHint,
                isDense: true,
              ),
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) {
                  Navigator.of(context).pop(
                    (profileId: null, name: value.trim()),
                  );
                }
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.cancelButton),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('memoir_add_person_confirm_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accentColor,
                      foregroundColor: AppColors.textPrimaryDark,
                    ),
                    onPressed: () {
                      final text = _customController.text.trim();
                      if (text.isEmpty) return;
                      Navigator.of(context).pop(
                        (profileId: null, name: text),
                      );
                    },
                    child: Text(l10n.memoirAddPersonConfirm),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
