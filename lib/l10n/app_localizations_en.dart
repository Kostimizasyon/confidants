// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Confidants';

  @override
  String get navChat => 'Chat';

  @override
  String get navProfiles => 'Confidants';

  @override
  String get navMemoir => 'Memoir';

  @override
  String get navSettings => 'Settings';

  @override
  String get navKeypad => 'Keypad';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get dialerTitle => 'Keypad';

  @override
  String get dialerSubtitle => 'Dial a number or search your confidants';

  @override
  String get dialerEmptyHint => 'Type digits to match numbers and names';

  @override
  String get dialerNoMatches => 'No matching confidants';

  @override
  String get dialerCallTooltip => 'Call';

  @override
  String get dialerBackspaceTooltip => 'Delete';

  @override
  String get dialerCallFailed =>
      'Could not open the phone dialer on this device.';

  @override
  String get dialerCreateProfile => 'Create confidant with this number';

  @override
  String get dialerOpenKeypad => 'Open keypad';

  @override
  String get dialerHideKeypad => 'Hide keypad';

  @override
  String get recentCallsTitle => 'Recent Calls';

  @override
  String get recentCallsEmpty => 'No recent calls found';

  @override
  String get recentCallsPermissionTitle => 'Call History Permission';

  @override
  String get recentCallsPermissionSubtitle =>
      'Allow Confidants to access your device call history to display recent calls.';

  @override
  String get recentCallsPermissionButton => 'Grant Permission';

  @override
  String get callTypeIncoming => 'Incoming';

  @override
  String get callTypeOutgoing => 'Outgoing';

  @override
  String get callTypeMissed => 'Missed';

  @override
  String get callTypeRejected => 'Rejected';

  @override
  String get callTypeBlocked => 'Blocked';

  @override
  String callNowTooltip(String name) {
    return 'Call $name';
  }

  @override
  String get favoritesSectionTitle => 'Favorites';

  @override
  String favoriteAddedToast(String name) {
    return '$name added to favorites.';
  }

  @override
  String favoriteRemovedToast(String name) {
    return '$name removed from favorites.';
  }

  @override
  String get chatTitle => 'Confidants AI';

  @override
  String get chatSubtitle => 'Offline personal context assistant';

  @override
  String get chatPlaceholderTitle => 'Local AI Chat Interface';

  @override
  String get chatPlaceholderMessage =>
      'Ask anything about your saved confidants. Context chunks are loaded locally on your device.';

  @override
  String get profilesTitle => 'Confidants';

  @override
  String get profilesSubtitle => 'Contacts & personal knowledge base';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSubtitle => 'Security, appearance & AI';

  @override
  String get detailSubtitle => 'Confidant details & custom attributes';

  @override
  String get newProfileTitle => 'New Confidant';

  @override
  String get unnamedProfile => 'Unnamed Confidant';

  @override
  String get authVaultLockedTitle => 'Confidants Vault Locked';

  @override
  String get authVaultLockedMessage =>
      'Verify your identity with biometrics or device credentials to continue.';

  @override
  String get authVaultFailedMessage =>
      'Authentication was canceled or did not succeed. Verify your identity to access offline confidants.';

  @override
  String get authUnlockButton => 'Unlock Confidants';

  @override
  String get authUnlockReason => 'Authenticate to unlock Confidants';

  @override
  String get authEnableReason =>
      'Confirm your identity to enable biometric launch lock';

  @override
  String get biometricsUnavailable =>
      'Biometric authentication is not available on this device.';

  @override
  String get languageTitle => 'Display Language';

  @override
  String get languageSubtitle => 'Choose your preferred display language';

  @override
  String get languageSystem => 'System Default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String languageSwitchedToast(String language) {
    return 'Language changed to $language.';
  }

  @override
  String get darkModeTitle => 'Dark Mode';

  @override
  String get darkModeSubtitleOn => 'Dark blue & carbon theme active';

  @override
  String get darkModeSubtitleOff => 'High-contrast light theme active';

  @override
  String get biometricLockTitle => 'Biometric Launch Lock';

  @override
  String get biometricLockSubtitle =>
      'Require fingerprint or device authentication on startup';

  @override
  String get trainingTitle => 'Include in AI Knowledge Base';

  @override
  String get trainingSubtitle =>
      'Export this confidant to local mini-LLM context chunks';

  @override
  String get aiOptInTitle => 'Enable Local AI Assistant';

  @override
  String get aiOptInSubtitle =>
      'Opt in to query your confidants with an on-device mini-LLM';

  @override
  String get aiModelSectionTitle => 'AI Model Configuration';

  @override
  String get aiModelDropdownLabel => 'Select On-Device Model';

  @override
  String get aiModelSmolTitle => 'SmolLM2 360M Instruct';

  @override
  String get aiModelSmolSpecs => 'Storage: ~250 MB • RAM: ~450 MB';

  @override
  String get aiModelSmolWarning =>
      'Featherlight footprint. Runs smoothly on almost any device with minimal battery impact, best for simple English keyword lookups.';

  @override
  String get aiModelQwenHalfTitle => 'Qwen 2.5 0.5B Instruct (Default)';

  @override
  String get aiModelQwenHalfSpecs => 'Storage: ~350 MB • RAM: ~600 MB';

  @override
  String get aiModelQwenHalfWarning =>
      'Low storage and memory usage. Fast response speed on most phones and handles basic English context recall reliably.';

  @override
  String get aiModelLlamaOneTitle => 'Llama 3.2 1B Instruct';

  @override
  String get aiModelLlamaOneSpecs => 'Storage: ~750 MB • RAM: ~1.3 GB';

  @override
  String get aiModelLlamaOneWarning =>
      'Moderate download and RAM usage. Stronger conversational English reasoning, but may warm up older devices.';

  @override
  String get aiModelQwenOneHalfTitle => 'Qwen 2.5 1.5B Instruct';

  @override
  String get aiModelQwenOneHalfSpecs => 'Storage: ~1.0 GB • RAM: ~1.8 GB';

  @override
  String get aiModelQwenOneHalfWarning =>
      'Requires ~1 GB storage and nearly 2 GB free RAM. Better multi-confidant reasoning, recommended for mid-to-high-tier devices.';

  @override
  String get aiModelLlamaThreeTitle => 'Llama 3.2 3B Instruct';

  @override
  String get aiModelLlamaThreeSpecs => 'Storage: ~2.0 GB • RAM: ~3.2 GB';

  @override
  String get aiModelLlamaThreeWarning =>
      'Heavy storage and RAM warning: Needs 2 GB disk space and over 3 GB free RAM. May cause slowdowns or out-of-memory crashes on budget phones.';

  @override
  String aiModelSwitchedToast(String modelName) {
    return 'Active model set to $modelName.';
  }

  @override
  String get chatOptInRequiredTitle => 'Local AI is Disabled';

  @override
  String get chatOptInRequiredSubtitle =>
      'Opt in to Local AI in Settings or tap below to enable on-device confidant querying.';

  @override
  String get chatOptInButton => 'Enable Local AI';

  @override
  String get chatEmptyTitle => 'Ask About Your Confidants';

  @override
  String chatEmptySubtitle(String modelName, int chunkCount) {
    String _temp0 = intl.Intl.pluralLogic(
      chunkCount,
      locale: localeName,
      other: '$chunkCount confidant chunks in memory',
      one: '1 confidant chunk in memory',
      zero: 'No confidant chunks indexed yet',
    );
    return 'Active model: $modelName • $_temp0';
  }

  @override
  String get chatInputHint => 'Ask about birthdays, coffee orders, hobbies...';

  @override
  String get chatClearTooltip => 'Clear Conversation';

  @override
  String get chatClearedToast => 'Conversation cleared.';

  @override
  String get chatGeneratingStatus => 'Thinking...';

  @override
  String get chatErrorResponse =>
      'Unable to generate a response from local AI context.';

  @override
  String get chatNoContextResponse =>
      'No training-enabled confidant chunks are indexed yet. Add a confidant in the Confidants tab first.';

  @override
  String chatMockPrefix(String modelName, int chunkCount, String summary) {
    return '[$modelName • $chunkCount chunks in context]\n$summary';
  }

  @override
  String get chatNoMatchSummary =>
      'I checked your exported confidant context chunks, but couldn\'t find a direct match for that query. Try asking by a person\'s name, nickname, birthday, likes, or custom attributes.';

  @override
  String get searchProfilesHint =>
      'Search confidants by name, phone, or notes...';

  @override
  String get importFromContactsTooltip => 'Import from Contacts';

  @override
  String get newProfileTooltip => 'New Confidant';

  @override
  String get addProfileButton => 'Add Confidant';

  @override
  String get noContactsFound => 'No contacts found or permission denied.';

  @override
  String get emptyInitialTitle => 'No Confidants Yet';

  @override
  String get emptyInitialSubtitle =>
      'Import a contact from your address book or create a rich personal confidant manually.';

  @override
  String get importContactButton => 'Import Contact';

  @override
  String get createManuallyButton => 'Create Manually';

  @override
  String get emptySearchTitle => 'No Matching Confidants';

  @override
  String get emptySearchSubtitle =>
      'Try adjusting your search keywords or phone number filter.';

  @override
  String get importDeviceContactTitle => 'Import Device Contact';

  @override
  String get searchContactsHint => 'Search contacts by name or phone...';

  @override
  String get noMatchingContacts => 'No matching contacts found.';

  @override
  String get enterNameError => 'Please enter a name for this confidant.';

  @override
  String profileSaved(String name) {
    return 'Confidant saved for $name.';
  }

  @override
  String profileDeleted(String name) {
    return 'Deleted $name.';
  }

  @override
  String get deleteProfileTooltip => 'Delete Confidant';

  @override
  String get noPhoneNumber => 'No phone number';

  @override
  String sha256Label(String hash) {
    return 'SHA-256: $hash';
  }

  @override
  String customAttributesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count custom attributes',
      one: '1 custom attribute',
      zero: 'No custom attributes',
    );
    return '$_temp0';
  }

  @override
  String get sectionBasicInfo => 'Basic Information';

  @override
  String get sectionBasicInfoSubtitle =>
      'Name, avatar icon, and favorite status';

  @override
  String get sectionContactDetails => 'Contact Details';

  @override
  String get sectionContactDetailsSubtitle => 'Phone, email, and birthday';

  @override
  String get sectionPersonalContext => 'Personal Context';

  @override
  String get sectionPersonalContextSubtitle =>
      'Notes, likes, dislikes, and hobbies';

  @override
  String get sectionCustomAttributes => 'Custom Attributes';

  @override
  String get sectionCustomAttributesSubtitle => 'Dynamic key-value pairs';

  @override
  String get chooseAvatarTitle => 'Choose Avatar Icon';

  @override
  String get favoriteTooltip => 'Toggle Favorite';

  @override
  String get favoriteLabel => 'Favorite Confidant';

  @override
  String get favoriteSubtitle => 'Pin to the top of your confidants list';

  @override
  String get favoritesOnlyFilter => 'Favorites';

  @override
  String get allProfilesFilter => 'All';

  @override
  String get fieldFullName => 'Full Name';

  @override
  String get hintFullName => 'Enter contact name';

  @override
  String get fieldNickname => 'Nickname (Optional)';

  @override
  String get hintNickname => 'What do you call them?';

  @override
  String get fieldPhone => 'Phone Number';

  @override
  String get hintPhone => '+1 555 010 9999';

  @override
  String get fieldEmail => 'Email Address (Optional)';

  @override
  String get hintEmail => 'person@example.com';

  @override
  String get fieldNotes => 'Notes to Remember';

  @override
  String get hintNotes => 'Key personal context, stories, and reminders...';

  @override
  String get fieldLikes => 'Likes';

  @override
  String get hintLikes => 'e.g. Matcha';

  @override
  String get fieldDislikes => 'Dislikes';

  @override
  String get hintDislikes => 'e.g. Crowded places';

  @override
  String get fieldHobbies => 'Hobbies & Interests';

  @override
  String get hintHobbies => 'e.g. Analog photography';

  @override
  String get fieldImportantDates => 'Important Dates';

  @override
  String get hintImportantDates => 'e.g. 2026-05-14 — Anniversary';

  @override
  String get fieldImportantEvents => 'Important Events';

  @override
  String get hintImportantEvents => 'e.g. Graduated college';

  @override
  String get pickDateTooltip => 'Pick Date';

  @override
  String get callDateToday => 'Today';

  @override
  String get callDateYesterday => 'Yesterday';

  @override
  String get selectBirthday => 'Select Birthday';

  @override
  String get birthdayStoredHint => 'e.g. 15041998 or 1998-04-15';

  @override
  String get saveProfileButton => 'Save Confidant';

  @override
  String get customAttributesTitle => 'Custom Attributes';

  @override
  String get addRowButton => 'Add Row';

  @override
  String get customAttributesEmptyHint =>
      'Add dynamic key-value pairs (e.g., Favorite Coffee, Allergies, Pet Name).';

  @override
  String get attributeLabel => 'Attribute';

  @override
  String get attributeHint => 'e.g. Coffee';

  @override
  String get valueLabel => 'Value';

  @override
  String get valueHint => 'e.g. Oat Cortado';

  @override
  String get removeAttributeTooltip => 'Remove attribute';

  @override
  String get addAnotherButton => 'Add Another';

  @override
  String get addToPhonebookTitle => 'Add to Phone Contacts';

  @override
  String get addToPhonebookSubtitle =>
      'Save this person to your device\'s address book';

  @override
  String get phonebookSaveFailed =>
      'Could not save contact to device address book.';

  @override
  String profileAndPhonebookSaved(String name) {
    return 'Confidant and phone contact saved for $name.';
  }

  @override
  String get editProfileButton => 'Edit';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get deleteButton => 'Delete';

  @override
  String get messageTooltip => 'Message';

  @override
  String importAllContactsButton(int count) {
    return 'Import All ($count)';
  }

  @override
  String importedContactsToast(int count) {
    return 'Imported $count Confidants.';
  }

  @override
  String get profileSavedGeneric => 'Confidant saved!';

  @override
  String get profileDeletedGeneric => 'Confidant deleted!';

  @override
  String get profileAndPhonebookSavedGeneric =>
      'Confidant and phone contact saved!';

  @override
  String get favoriteAddedToastGeneric => 'Added to favorites!';

  @override
  String get favoriteRemovedToastGeneric => 'Removed from favorites!';

  @override
  String get phoneCopiedToast => 'Phone number copied!';

  @override
  String get aiModelInstallButton => 'Install Model';

  @override
  String get aiModelDeleteButton => 'Delete Model';

  @override
  String get aiModelInstalledBadge => 'Installed';

  @override
  String get aiModelNotInstalledBadge => 'Not Installed';

  @override
  String aiModelInstallingLabel(int percent) {
    return 'Downloading model... $percent%';
  }

  @override
  String aiModelDownloadingDetailedLabel(
    int percent,
    String downloadedMb,
    String totalMb,
  ) {
    return 'Downloading... $percent% ($downloadedMb / $totalMb)';
  }

  @override
  String get aiModelCancelDownloadButton => 'Cancel';

  @override
  String get aiModelDownloadCancelledToast => 'Model download cancelled.';

  @override
  String get wifiWarningTitle => 'Not Connected to Wi-Fi';

  @override
  String get wifiWarningBody =>
      'You\'re currently on mobile data. Downloading this AI model may use a large amount of data. Would you like to continue?';

  @override
  String get wifiWarningConfirm => 'Download Anyway';

  @override
  String get swapModelDeleteOldTitle => 'Delete Previous Model?';

  @override
  String swapModelDeleteOldBody(String oldModel) {
    return 'Would you like to delete $oldModel to free up storage space?';
  }

  @override
  String get keepOldModelButton => 'Keep Both';

  @override
  String get deleteOldModelButton => 'Delete Old Model';

  @override
  String get aiModelInstalledToast => 'Model installed!';

  @override
  String get aiModelInstallFailedToast => 'Model download failed!';

  @override
  String aiModelInstallFailedWithReasonToast(String reason) {
    return 'Model download failed: $reason';
  }

  @override
  String get aiModelDeletedToast => 'Model deleted!';

  @override
  String get aiModelAlreadyInstalledToast =>
      'Model already installed — switched active model!';

  @override
  String get chatModelRequiredTitle => 'No AI Model Installed';

  @override
  String chatModelRequiredSubtitle(String modelName) {
    return 'Please install $modelName in Settings before chatting with your local AI agent.';
  }

  @override
  String get chatInstallModelButton => 'Install Model in Settings';

  @override
  String get memoirTitle => 'Memoir';

  @override
  String get memoirPreviousDateTooltip => 'Previous date';

  @override
  String get memoirNextDateTooltip => 'Next date';

  @override
  String get memoirPreviousMonthTooltip => 'Previous month';

  @override
  String get memoirNextMonthTooltip => 'Next month';

  @override
  String get memoirPreviousYearTooltip => 'Previous year';

  @override
  String get memoirNextYearTooltip => 'Next year';

  @override
  String get memoirScoreSheetTitle => 'Monthly Score Sheet';

  @override
  String get memoirScoreSheetHint =>
      'Tap a scored day to read it, or tap an unfilled past day to write retroactively.';

  @override
  String get memoirSelectMonthTitle => 'Select Month';

  @override
  String get memoirCalendarStartHint => 'Memoir starts 01.12.2026';

  @override
  String get memoirLegendFilled => 'Scored';

  @override
  String get memoirLegendMissed => 'Unfilled';

  @override
  String get memoirLegendFuture => 'Future';

  @override
  String memoirMonthStatsFilled(int count) {
    return '$count logged';
  }

  @override
  String memoirMonthStatsAverage(int average) {
    return 'Avg $average/100';
  }

  @override
  String get memoirLockedBadge => 'Locked';

  @override
  String get memoirDraftBadge => 'Draft';

  @override
  String get memoirTodayBadge => 'Today';

  @override
  String memoirScoreOutOfHundred(int score) {
    return '$score / 100';
  }

  @override
  String get memoirInteractionsHeading => 'Interactions';

  @override
  String get memoirEmptyDayTitle => 'Ready for your Memoir';

  @override
  String get memoirEmptyDaySubtitle =>
      'Capture thoughts, moments, and people from this day.';

  @override
  String get memoirOpenScoreSheetTooltip => 'Open monthly score sheet';

  @override
  String get memoirWriteMode => 'Write';

  @override
  String get memoirPreviewMode => 'Preview';

  @override
  String get memoirEditorHint =>
      'Write your Memoir in Markdown... Use **bold**, *italic*, or @ to tag a Confidant.';

  @override
  String get memoirDraftSaved => 'Saved';

  @override
  String get memoirDraftSaving => 'Saving...';

  @override
  String get memoirPreviewEmptyHint =>
      'Nothing to preview yet. Switch to Write to begin.';

  @override
  String get memoirFmtBoldTooltip => 'Bold';

  @override
  String get memoirFmtItalicTooltip => 'Italic';

  @override
  String get memoirFmtHeadingTooltip => 'Heading';

  @override
  String get memoirFmtBulletTooltip => 'Bullet list';

  @override
  String get memoirFmtQuoteTooltip => 'Quote';

  @override
  String get memoirFmtStrikeTooltip => 'Strikethrough';

  @override
  String get memoirFmtMentionTooltip => 'Tag Confidant';

  @override
  String get memoirShareTooltip => 'Export / Share .md';

  @override
  String get memoirShareEmptyToast =>
      'Write something before exporting this Memoir.';

  @override
  String get memoirShareFailedToast => 'Could not share Memoir file.';

  @override
  String memoirShareSubject(String date) {
    return 'Memoir — $date';
  }

  @override
  String get memoirFinalizeButton => 'Finalize';

  @override
  String get memoirFinalizeEmptyToast => 'Write an entry before finalizing.';

  @override
  String get memoirInteractionMapTitle => 'Interaction Map';

  @override
  String get memoirInteractionMapSubtitle =>
      'Optional — add brief reflections about people from this day, or skip straight to scoring.';

  @override
  String get memoirInteractionMapEmpty =>
      'No Confidants detected in your entry. Add someone manually or skip this step.';

  @override
  String get memoirInteractionNoteHint =>
      'Thoughts or reflection about this person...';

  @override
  String get memoirInteractionConfidantTag => 'Confidant';

  @override
  String get memoirAddPersonButton => 'Add Person';

  @override
  String get memoirAddPersonDialogTitle => 'Add Person to Map';

  @override
  String get memoirAddPersonCustomHint => 'Or type a custom name...';

  @override
  String get memoirAddPersonConfirm => 'Add';

  @override
  String get memoirSkipButton => 'Skip';

  @override
  String get memoirContinueButton => 'Continue';

  @override
  String get memoirBackButton => 'Back';

  @override
  String get memoirScoreStepTitle => 'Score Your Day';

  @override
  String get memoirScoreStepSubtitle =>
      'Enter a whole number from 0 to 100 to rate this day.';

  @override
  String get memoirScoreInputHint => '0–100';

  @override
  String get memoirScoreOutOfSuffix => '/ 100';

  @override
  String get memoirScoreValidationError => 'Enter a number between 0 and 100.';

  @override
  String get memoirReviewLockButton => 'Review & Lock';

  @override
  String get memoirLockWarningTitle => 'Lock This Memoir Permanently?';

  @override
  String get memoirLockWarningBody =>
      'Once finalized, this day\'s Memoir entry, score, and interactions are permanently locked and cannot be edited.';

  @override
  String memoirLockSummaryInteractions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count person reflections attached',
      one: '1 person reflection attached',
      zero: 'No interactions attached',
    );
    return '$_temp0';
  }

  @override
  String get memoirLockConfirmButton => 'Finalize & Lock';

  @override
  String get memoirFinalizedToast => 'Memoir finalized and locked!';

  @override
  String get memoirReminderTitle => 'Memoir Daily Reminder';

  @override
  String get memoirReminderSubtitle =>
      'Notify me daily if today\'s Memoir isn\'t filled';

  @override
  String get memoirReminderTimeLabel => 'Reminder Time';

  @override
  String memoirReminderEnabledToast(String time) {
    return 'Memoir reminder set for $time.';
  }

  @override
  String get memoirReminderDisabledToast => 'Memoir daily reminder turned off.';

  @override
  String get memoirReminderPermissionDeniedToast =>
      'Notification permission denied. Enable notifications in system settings.';

  @override
  String get memoirReminderNotifChannelName => 'Memoir Reminders';

  @override
  String get memoirReminderNotifChannelDesc =>
      'Daily reminders to fill out your Memoir entry';

  @override
  String get memoirReminderNotifTitle => 'Time for your Memoir';

  @override
  String get memoirReminderNotifBody =>
      'You haven\'t logged today\'s Memoir yet. Take a moment to reflect and score your day.';

  @override
  String get memoirMentionSectionFavorites => 'Favorites';

  @override
  String get memoirMentionSectionAll => 'Confidants';

  @override
  String get memoirMentionPickerHint => 'Tag a Confidant';

  @override
  String get memoirMentionNoMatches => 'No matching Confidants';

  @override
  String get memoirTimeLockTitle => 'Memoir Time Lock';

  @override
  String get memoirTimeLockSubtitle =>
      'Lock today\'s Memoir input until your chosen hour';

  @override
  String get memoirTimeLockTimeLabel => 'Unlock Time';

  @override
  String memoirTimeLockEnabledToast(String time) {
    return 'Memoir unlocks daily at $time.';
  }

  @override
  String get memoirTimeLockDisabledToast => 'Memoir time lock turned off.';

  @override
  String memoirTimeLockedCardTitle(String time) {
    return 'Memoir Opens at $time';
  }

  @override
  String get memoirTimeLockedCardBody =>
      'Today\'s Memoir is locked until your reflection hour. You can still browse your score sheet or fill missed past days.';

  @override
  String memoirTimeLockedCountdownHours(int hours, int minutes) {
    return 'Unlocks in ${hours}h ${minutes}m';
  }

  @override
  String memoirTimeLockedCountdownMinutes(int minutes) {
    return 'Unlocks in ${minutes}m';
  }

  @override
  String get memoirTimeLockedViewCalendarButton => 'Open Score Sheet';

  @override
  String get memoirShareSheetTitle => 'Share Memoir';

  @override
  String get memoirShareSheetSubtitle =>
      'Choose what to hide before exporting your Markdown file.';

  @override
  String get memoirShareHideScoreTitle => 'Hide score';

  @override
  String memoirShareHideScoreSubtitle(int score) {
    return 'Omit your $score / 100 rating from the shared file';
  }

  @override
  String get memoirShareNoScoreSubtitle => 'No score recorded in this entry';

  @override
  String get memoirShareHideInteractionsTitle => 'Hide people\'s thoughts';

  @override
  String memoirShareHideInteractionsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Omit your reflections about $count people',
      one: 'Omit your reflection about 1 person',
    );
    return '$_temp0';
  }

  @override
  String get memoirShareNoInteractionsSubtitle =>
      'No people reflections in this entry';

  @override
  String get memoirShareConfirmButton => 'Share Markdown';

  @override
  String get memoirScheduleTimeLabel => 'Memoir Time';

  @override
  String get memoirScheduleTimeSubtitle =>
      'Shared clock for both daily reminder and time lock';

  @override
  String memoirScheduleTimeUpdatedToast(String time) {
    return 'Memoir time set to $time.';
  }

  @override
  String get modelDownloadNotifChannelName => 'AI Model Downloads';

  @override
  String get modelDownloadNotifChannelDesc =>
      'Progress notifications while downloading local AI models';

  @override
  String modelDownloadNotifProgressTitle(String model) {
    return 'Downloading $model';
  }

  @override
  String get modelDownloadNotifStartingBody => 'Starting download...';

  @override
  String modelDownloadNotifProgressBody(
    int percent,
    String downloaded,
    String total,
  ) {
    return '$percent% • $downloaded / $total';
  }

  @override
  String get modelDownloadNotifCancelAction => 'Cancel';

  @override
  String modelDownloadNotifDoneTitle(String model) {
    return '$model ready';
  }

  @override
  String get modelDownloadNotifDoneBody =>
      'Model installed and ready for offline chat.';
}
