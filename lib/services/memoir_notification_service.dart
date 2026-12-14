import 'package:confidants/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../frontend/theme/app_colors.dart';
import 'memoir_service.dart';
import 'preferences_service.dart';

typedef MemoirScheduleTestHook = void Function(
  List<tz.TZDateTime> scheduledDates,
  String title,
  String body,
);

/// Manages daily local reminder notifications for Memoir via
/// `flutter_local_notifications`.
///
/// Uses a rolling 14-day schedule of concrete [tz.TZDateTime] slots (instead of
/// `DateTimeComponents.time`, which ignores the date part and would still fire
/// tonight). Whenever today is already finalized (checked via
/// `SharedPreferences` first, SQLite fallback second), today's slot is omitted
/// and reminders resume cleanly tomorrow at the user's configured time.
class MemoirNotificationService {
  MemoirNotificationService._();

  static final MemoirNotificationService instance =
      MemoirNotificationService._();

  static const int baseReminderId = 4100;
  static const int rollingWindowDays = 14;
  static const String channelId = 'memoir_daily_reminder';
  static const String androidSmallIcon = '@drawable/ic_stat_confidants';
  static const int memoirTabIndex = 2;
  static const int chatTabIndex = 3;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Pending bottom-tab index requested by tapping a notification
  /// (`2` = Memoir, `3` = Chat), consumed by `NavigationShell`.
  final ValueNotifier<int?> requestedTabIndexNotifier =
      ValueNotifier<int?>(null);

  PreferencesService _prefs = PreferencesService.instance;
  MemoirService _memoirService = MemoirService.instance;

  bool _timeZonesInitialized = false;
  bool _pluginInitialized = false;
  tz.Location? _locationOverrideForTesting;
  DateTime Function()? _clockOverrideForTesting;
  bool? _permissionOverrideForTesting;
  MemoirScheduleTestHook? _scheduleHookForTesting;
  VoidCallback? _cancelHookForTesting;

  @visibleForTesting
  void configureForTesting({
    PreferencesService? prefs,
    MemoirService? memoirService,
    bool? permissionResult,
    DateTime Function()? clock,
    tz.Location? location,
    MemoirScheduleTestHook? onSchedule,
    VoidCallback? onCancel,
  }) {
    if (prefs != null) _prefs = prefs;
    if (memoirService != null) _memoirService = memoirService;
    _permissionOverrideForTesting = permissionResult;
    _clockOverrideForTesting = clock;
    _locationOverrideForTesting = location;
    _scheduleHookForTesting = onSchedule;
    _cancelHookForTesting = onCancel;
  }

  @visibleForTesting
  void resetForTesting() {
    _prefs = PreferencesService.instance;
    _memoirService = MemoirService.instance;
    _permissionOverrideForTesting = null;
    _clockOverrideForTesting = null;
    _locationOverrideForTesting = null;
    _scheduleHookForTesting = null;
    _cancelHookForTesting = null;
    requestedTabIndexNotifier.value = null;
  }

  /// Requests that `NavigationShell` switch to [tabIndex] (e.g. from a
  /// notification tap).
  void requestTabNavigation(int tabIndex) {
    requestedTabIndexNotifier.value = tabIndex;
  }

  /// Returns and clears any pending notification-driven tab navigation.
  int? consumeRequestedTabIndex() {
    final target = requestedTabIndexNotifier.value;
    if (target != null) {
      requestedTabIndexNotifier.value = null;
    }
    return target;
  }

  /// Routes a notification payload string to its target `NavigationShell` tab.
  void handleNotificationPayload(String? payload) {
    switch (payload) {
      case 'memoir_daily_reminder':
      case 'memoir':
        requestTabNavigation(memoirTabIndex);
        break;
      case 'chat':
        requestTabNavigation(chatTabIndex);
        break;
    }
  }

  bool get _isTestIntercepted =>
      _scheduleHookForTesting != null || _cancelHookForTesting != null;

  void _ensureTimeZonesInitialized() {
    if (_timeZonesInitialized) return;
    tzdata.initializeTimeZones();
    _timeZonesInitialized = true;
  }

  Future<tz.Location> _resolveLocation() async {
    _ensureTimeZonesInitialized();
    if (_locationOverrideForTesting != null) {
      return _locationOverrideForTesting!;
    }
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      final loc = tz.getLocation(info.identifier);
      tz.setLocalLocation(loc);
      return loc;
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
      return tz.UTC;
    }
  }

  /// Initializes timezone data, local notifications plugin, and syncs the
  /// active daily reminder schedule on app startup.
  Future<void> init() async {
    await _resolveLocation();
    await _ensurePluginInitialized();
    await syncSchedule();
  }

  Future<bool> _ensurePluginInitialized() async {
    if (_pluginInitialized) return true;
    if (_isTestIntercepted || kIsWeb) return false;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return false;
    }
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings(androidSmallIcon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          handleNotificationPayload(response.payload);
        },
      );
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        handleNotificationPayload(launchDetails?.notificationResponse?.payload);
      }
      _pluginInitialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Requests OS notification permissions (Android 13+ / iOS).
  Future<bool> requestPermissions() async {
    if (_permissionOverrideForTesting != null) {
      return _permissionOverrideForTesting!;
    }
    if (kIsWeb) return false;
    final initialized = await _ensurePluginInitialized();
    if (!initialized) return true;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return (await androidPlugin?.requestNotificationsPermission()) ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return (await iosPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )) ??
            true;
      }
    } catch (_) {
      return false;
    }
    return true;
  }

  /// Computes upcoming daily trigger timestamps in [location], skipping today
  /// when [isTodayFinalized] is true or when [hour]:[minute] has already passed.
  ///
  /// Uses calendar day arithmetic (`day + offset`) so DST changes preserve the
  /// exact local clock time.
  static List<tz.TZDateTime> computeUpcomingTriggers({
    required DateTime now,
    required int hour,
    required int minute,
    required bool isTodayFinalized,
    required tz.Location location,
    int windowDays = rollingWindowDays,
  }) {
    final nowTz = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
      now.second,
    );
    final todayCandidate = tz.TZDateTime(
      location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    final startOffset =
        (isTodayFinalized || !todayCandidate.isAfter(nowTz)) ? 1 : 0;

    return List<tz.TZDateTime>.generate(
      windowDays,
      (i) => tz.TZDateTime(
        location,
        now.year,
        now.month,
        now.day + startOffset + i,
        hour,
        minute,
      ),
    );
  }

  /// Synchronizes scheduled OS notifications with the user's Settings and
  /// today's Memoir completion status.
  Future<void> syncSchedule() async {
    await cancelAllMemoirReminders();

    if (!_prefs.memoirReminderEnabled) return;

    final location = await _resolveLocation();
    final now = (_clockOverrideForTesting ?? () => _memoirService.now)();
    final isTodayDone = await _memoirService.isTodayFinalized();

    final triggers = computeUpcomingTriggers(
      now: now,
      hour: _prefs.memoirReminderHour,
      minute: _prefs.memoirReminderMinute,
      isTodayFinalized: isTodayDone,
      location: location,
    );

    final l10n = _resolveActiveL10n();
    final title = l10n.memoirReminderNotifTitle;
    final body = l10n.memoirReminderNotifBody;

    if (_scheduleHookForTesting != null) {
      _scheduleHookForTesting!(triggers, title, body);
      return;
    }

    final initialized = await _ensurePluginInitialized();
    if (!initialized) return;

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        l10n.memoirReminderNotifChannelName,
        channelDescription: l10n.memoirReminderNotifChannelDesc,
        icon: androidSmallIcon,
        color: AppColors.accentBlue,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: const DarwinNotificationDetails(),
    );

    for (var i = 0; i < triggers.length; i++) {
      try {
        await _plugin.zonedSchedule(
          id: baseReminderId + i,
          title: title,
          body: body,
          scheduledDate: triggers[i],
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'memoir_daily_reminder',
        );
      } catch (_) {
        // Never crash app flows if OS alarm scheduling is restricted.
        break;
      }
    }
  }

  /// Cancels all rolling Memoir reminder notification slots.
  Future<void> cancelAllMemoirReminders() async {
    if (_cancelHookForTesting != null) {
      _cancelHookForTesting!();
      return;
    }
    if (!_pluginInitialized) return;
    for (var i = 0; i < rollingWindowDays; i++) {
      try {
        await _plugin.cancel(id: baseReminderId + i);
      } catch (_) {}
    }
  }

  AppLocalizations _resolveActiveL10n() {
    final code = _prefs.languageCode;
    if (code == 'en') return lookupAppLocalizations(const Locale('en'));
    if (code == 'tr') return lookupAppLocalizations(const Locale('tr'));
    try {
      final platformLocale =
          WidgetsBinding.instance.platformDispatcher.locale;
      if (platformLocale.languageCode == 'tr') {
        return lookupAppLocalizations(const Locale('tr'));
      }
    } catch (_) {}
    return lookupAppLocalizations(const Locale('en'));
  }
}
