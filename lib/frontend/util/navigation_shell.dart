import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../services/memoir_notification_service.dart';
import '../chat_page/chat_page.dart';
import '../dialer_page/dialer_page.dart';
import '../memoir_page/memoir_page.dart';
import '../profiles_page/profiles_page.dart';
import '../theme/app_colors.dart';
import 'l10n_extensions.dart';

/// Bottom tabs, left to right: Keypad, Confidants, Memoir, Chat.
/// Settings lives in the top-right of each tab's [CustomAppBar].
class NavigationShell extends StatefulWidget {
  final int initialIndex;

  const NavigationShell({
    super.key,
    this.initialIndex = 0,
  });

  const NavigationShell.dialer({super.key}) : initialIndex = 0;

  const NavigationShell.profiles({super.key}) : initialIndex = 1;

  const NavigationShell.memoir({super.key}) : initialIndex = 2;

  const NavigationShell.chat({super.key}) : initialIndex = 3;

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> {
  final GlobalKey<DialerPageState> _dialerKey = GlobalKey<DialerPageState>();
  final GlobalKey<ProfilesPageState> _profilesKey =
      GlobalKey<ProfilesPageState>();
  final GlobalKey<MemoirPageState> _memoirKey = GlobalKey<MemoirPageState>();

  late int _currentIndex;
  late final List<Widget> _tabs;
  final List<int> _tabHistory = <int>[];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _tabs = [
      DialerPage(
        key: _dialerKey,
        manageSystemBack: false,
        onBackStateChanged: _onChildBackStateChanged,
      ),
      ProfilesPage(
        key: _profilesKey,
        manageSystemBack: false,
        onBackStateChanged: _onChildBackStateChanged,
      ),
      MemoirPage(
        key: _memoirKey,
        manageSystemBack: false,
        onBackStateChanged: _onChildBackStateChanged,
      ),
      const ChatPage(),
    ];
    MemoirNotificationService.instance.requestedTabIndexNotifier
        .addListener(_onNotificationTabRequested);
    final pendingTab =
        MemoirNotificationService.instance.consumeRequestedTabIndex();
    if (pendingTab != null && pendingTab >= 0 && pendingTab < _tabs.length) {
      _currentIndex = pendingTab;
    }
  }

  @override
  void dispose() {
    MemoirNotificationService.instance.requestedTabIndexNotifier
        .removeListener(_onNotificationTabRequested);
    super.dispose();
  }

  void _onChildBackStateChanged() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  void _selectTab(int index, {bool recordHistory = true}) {
    if (index == _currentIndex || index < 0 || index >= _tabs.length) return;
    if (recordHistory) {
      _tabHistory.remove(index);
      _tabHistory.add(_currentIndex);
    }
    setState(() => _currentIndex = index);
  }

  bool get _activeTabCanHandleBack {
    return switch (_currentIndex) {
      0 => _dialerKey.currentState?.canHandleBack ?? false,
      1 => _profilesKey.currentState?.canHandleBack ?? false,
      2 => _memoirKey.currentState?.canHandleBack ?? false,
      _ => false,
    };
  }

  bool get _canHandleBack => _activeTabCanHandleBack || _tabHistory.isNotEmpty;

  void _handleSystemBack() {
    final handledByTab = switch (_currentIndex) {
      0 => _dialerKey.currentState?.handleBack() ?? false,
      1 => _profilesKey.currentState?.handleBack() ?? false,
      2 => _memoirKey.currentState?.handleBack() ?? false,
      _ => false,
    };
    if (handledByTab) {
      _onChildBackStateChanged();
      return;
    }

    if (_tabHistory.isNotEmpty) {
      final previousIndex = _tabHistory.removeLast();
      setState(() => _currentIndex = previousIndex);
    }
  }

  void _onNotificationTabRequested() {
    final target =
        MemoirNotificationService.instance.consumeRequestedTabIndex();
    if (target == null || target < 0 || target >= _tabs.length || !mounted) {
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
    _selectTab(target);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return PopScope<Object?>(
      key: const ValueKey('navigation_shell_pop_scope'),
      canPop: !_canHandleBack,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleSystemBack();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _tabs,
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _FloatingCapsuleNavBar(
              currentIndex: _currentIndex,
              onTap: _selectTab,
              items: [
                _CapsuleNavItem(
                  icon: LucideIcons.grid3x3,
                  label: l10n.navKeypad,
                ),
                _CapsuleNavItem(
                  icon: LucideIcons.user,
                  label: l10n.navProfiles,
                ),
                _CapsuleNavItem(
                  icon: LucideIcons.bookOpen,
                  label: l10n.navMemoir,
                ),
                _CapsuleNavItem(
                  icon: LucideIcons.messageSquare,
                  label: l10n.navChat,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingCapsuleNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<_CapsuleNavItem> items;

  const _FloatingCapsuleNavBar({
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final backgroundColor =
        isDark ? AppColors.navBarDark : AppColors.navBarLight;
    final borderColor =
        isDark ? AppColors.navBarBorderDark : AppColors.navBarBorderLight;

    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          for (int i = 0; i < items.length; i++)
            Expanded(
              child: _CapsuleTile(
                item: items[i],
                isSelected: i == currentIndex,
                onTap: () => onTap(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _CapsuleNavItem {
  final IconData icon;
  final String label;

  const _CapsuleNavItem({
    required this.icon,
    required this.label,
  });
}

class _CapsuleTile extends StatelessWidget {
  final _CapsuleNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _CapsuleTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final pillColor = isSelected
        ? (isDark ? AppColors.navPillDark : AppColors.navPillLight)
        : AppColors.transparent;

    final textColor = isSelected
        ? (isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)
        : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight);

    final iconColor = textColor;
    final fontWeight = isSelected ? FontWeight.w600 : FontWeight.w500;

    return Material(
      color: AppColors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: pillColor,
            borderRadius: BorderRadius.circular(28),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                item.icon,
                size: 20,
                color: iconColor,
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: textColor,
                  fontWeight: fontWeight,
                  fontSize: 11.5,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
