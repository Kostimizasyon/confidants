import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// Application name shown in the OS task switcher.
  ///
  /// In en, this message translates to:
  /// **'Confidants'**
  String get appTitle;

  /// No description provided for @navChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get navChat;

  /// No description provided for @navProfiles.
  ///
  /// In en, this message translates to:
  /// **'Confidants'**
  String get navProfiles;

  /// No description provided for @navMemoir.
  ///
  /// In en, this message translates to:
  /// **'Memoir'**
  String get navMemoir;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navKeypad.
  ///
  /// In en, this message translates to:
  /// **'Keypad'**
  String get navKeypad;

  /// No description provided for @settingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTooltip;

  /// No description provided for @dialerTitle.
  ///
  /// In en, this message translates to:
  /// **'Keypad'**
  String get dialerTitle;

  /// No description provided for @dialerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Dial a number or search your confidants'**
  String get dialerSubtitle;

  /// No description provided for @dialerEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Type digits to match numbers and names'**
  String get dialerEmptyHint;

  /// No description provided for @dialerNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching confidants'**
  String get dialerNoMatches;

  /// No description provided for @dialerCallTooltip.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get dialerCallTooltip;

  /// No description provided for @dialerBackspaceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get dialerBackspaceTooltip;

  /// No description provided for @dialerCallFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the phone dialer on this device.'**
  String get dialerCallFailed;

  /// No description provided for @dialerCreateProfile.
  ///
  /// In en, this message translates to:
  /// **'Create confidant with this number'**
  String get dialerCreateProfile;

  /// No description provided for @dialerOpenKeypad.
  ///
  /// In en, this message translates to:
  /// **'Open keypad'**
  String get dialerOpenKeypad;

  /// No description provided for @dialerHideKeypad.
  ///
  /// In en, this message translates to:
  /// **'Hide keypad'**
  String get dialerHideKeypad;

  /// No description provided for @recentCallsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent Calls'**
  String get recentCallsTitle;

  /// No description provided for @recentCallsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recent calls found'**
  String get recentCallsEmpty;

  /// No description provided for @recentCallsPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Call History Permission'**
  String get recentCallsPermissionTitle;

  /// No description provided for @recentCallsPermissionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allow Confidants to access your device call history to display recent calls.'**
  String get recentCallsPermissionSubtitle;

  /// No description provided for @recentCallsPermissionButton.
  ///
  /// In en, this message translates to:
  /// **'Grant Permission'**
  String get recentCallsPermissionButton;

  /// No description provided for @callTypeIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get callTypeIncoming;

  /// No description provided for @callTypeOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get callTypeOutgoing;

  /// No description provided for @callTypeMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get callTypeMissed;

  /// No description provided for @callTypeRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get callTypeRejected;

  /// No description provided for @callTypeBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get callTypeBlocked;

  /// No description provided for @callNowTooltip.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String callNowTooltip(String name);

  /// No description provided for @favoritesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesSectionTitle;

  /// No description provided for @favoriteAddedToast.
  ///
  /// In en, this message translates to:
  /// **'{name} added to favorites.'**
  String favoriteAddedToast(String name);

  /// No description provided for @favoriteRemovedToast.
  ///
  /// In en, this message translates to:
  /// **'{name} removed from favorites.'**
  String favoriteRemovedToast(String name);

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Confidants AI'**
  String get chatTitle;

  /// No description provided for @chatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Offline personal context assistant'**
  String get chatSubtitle;

  /// No description provided for @chatPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Local AI Chat Interface'**
  String get chatPlaceholderTitle;

  /// No description provided for @chatPlaceholderMessage.
  ///
  /// In en, this message translates to:
  /// **'Ask anything about your saved confidants. Context chunks are loaded locally on your device.'**
  String get chatPlaceholderMessage;

  /// No description provided for @profilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Confidants'**
  String get profilesTitle;

  /// No description provided for @profilesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts & personal knowledge base'**
  String get profilesSubtitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Security, appearance & AI'**
  String get settingsSubtitle;

  /// No description provided for @detailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Confidant details & custom attributes'**
  String get detailSubtitle;

  /// No description provided for @newProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'New Confidant'**
  String get newProfileTitle;

  /// No description provided for @unnamedProfile.
  ///
  /// In en, this message translates to:
  /// **'Unnamed Confidant'**
  String get unnamedProfile;

  /// No description provided for @authVaultLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Confidants Vault Locked'**
  String get authVaultLockedTitle;

  /// No description provided for @authVaultLockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Verify your identity with biometrics or device credentials to continue.'**
  String get authVaultLockedMessage;

  /// No description provided for @authVaultFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Authentication was canceled or did not succeed. Verify your identity to access offline confidants.'**
  String get authVaultFailedMessage;

  /// No description provided for @authUnlockButton.
  ///
  /// In en, this message translates to:
  /// **'Unlock Confidants'**
  String get authUnlockButton;

  /// No description provided for @authUnlockReason.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to unlock Confidants'**
  String get authUnlockReason;

  /// No description provided for @authEnableReason.
  ///
  /// In en, this message translates to:
  /// **'Confirm your identity to enable biometric launch lock'**
  String get authEnableReason;

  /// No description provided for @biometricsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication is not available on this device.'**
  String get biometricsUnavailable;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Display Language'**
  String get languageTitle;

  /// No description provided for @languageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your preferred display language'**
  String get languageSubtitle;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get languageSystem;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageTurkish.
  ///
  /// In en, this message translates to:
  /// **'Türkçe'**
  String get languageTurkish;

  /// No description provided for @languageSwitchedToast.
  ///
  /// In en, this message translates to:
  /// **'Language changed to {language}.'**
  String languageSwitchedToast(String language);

  /// No description provided for @darkModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkModeTitle;

  /// No description provided for @darkModeSubtitleOn.
  ///
  /// In en, this message translates to:
  /// **'Dark blue & carbon theme active'**
  String get darkModeSubtitleOn;

  /// No description provided for @darkModeSubtitleOff.
  ///
  /// In en, this message translates to:
  /// **'High-contrast light theme active'**
  String get darkModeSubtitleOff;

  /// No description provided for @biometricLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Biometric Launch Lock'**
  String get biometricLockTitle;

  /// No description provided for @biometricLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Require fingerprint or device authentication on startup'**
  String get biometricLockSubtitle;

  /// No description provided for @trainingTitle.
  ///
  /// In en, this message translates to:
  /// **'Include in AI Knowledge Base'**
  String get trainingTitle;

  /// No description provided for @trainingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Export this confidant to local mini-LLM context chunks'**
  String get trainingSubtitle;

  /// No description provided for @aiOptInTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Local AI Assistant'**
  String get aiOptInTitle;

  /// No description provided for @aiOptInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Opt in to query your confidants with an on-device mini-LLM'**
  String get aiOptInSubtitle;

  /// No description provided for @aiModelSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Model Configuration'**
  String get aiModelSectionTitle;

  /// No description provided for @aiModelDropdownLabel.
  ///
  /// In en, this message translates to:
  /// **'Select On-Device Model'**
  String get aiModelDropdownLabel;

  /// No description provided for @aiModelSmolTitle.
  ///
  /// In en, this message translates to:
  /// **'SmolLM2 360M Instruct'**
  String get aiModelSmolTitle;

  /// No description provided for @aiModelSmolSpecs.
  ///
  /// In en, this message translates to:
  /// **'Storage: ~250 MB • RAM: ~450 MB'**
  String get aiModelSmolSpecs;

  /// No description provided for @aiModelSmolWarning.
  ///
  /// In en, this message translates to:
  /// **'Featherlight footprint. Runs smoothly on almost any device with minimal battery impact, best for simple English keyword lookups.'**
  String get aiModelSmolWarning;

  /// No description provided for @aiModelQwenHalfTitle.
  ///
  /// In en, this message translates to:
  /// **'Qwen 2.5 0.5B Instruct (Default)'**
  String get aiModelQwenHalfTitle;

  /// No description provided for @aiModelQwenHalfSpecs.
  ///
  /// In en, this message translates to:
  /// **'Storage: ~350 MB • RAM: ~600 MB'**
  String get aiModelQwenHalfSpecs;

  /// No description provided for @aiModelQwenHalfWarning.
  ///
  /// In en, this message translates to:
  /// **'Low storage and memory usage. Fast response speed on most phones and handles basic English context recall reliably.'**
  String get aiModelQwenHalfWarning;

  /// No description provided for @aiModelLlamaOneTitle.
  ///
  /// In en, this message translates to:
  /// **'Llama 3.2 1B Instruct'**
  String get aiModelLlamaOneTitle;

  /// No description provided for @aiModelLlamaOneSpecs.
  ///
  /// In en, this message translates to:
  /// **'Storage: ~750 MB • RAM: ~1.3 GB'**
  String get aiModelLlamaOneSpecs;

  /// No description provided for @aiModelLlamaOneWarning.
  ///
  /// In en, this message translates to:
  /// **'Moderate download and RAM usage. Stronger conversational English reasoning, but may warm up older devices.'**
  String get aiModelLlamaOneWarning;

  /// No description provided for @aiModelQwenOneHalfTitle.
  ///
  /// In en, this message translates to:
  /// **'Qwen 2.5 1.5B Instruct'**
  String get aiModelQwenOneHalfTitle;

  /// No description provided for @aiModelQwenOneHalfSpecs.
  ///
  /// In en, this message translates to:
  /// **'Storage: ~1.0 GB • RAM: ~1.8 GB'**
  String get aiModelQwenOneHalfSpecs;

  /// No description provided for @aiModelQwenOneHalfWarning.
  ///
  /// In en, this message translates to:
  /// **'Requires ~1 GB storage and nearly 2 GB free RAM. Better multi-confidant reasoning, recommended for mid-to-high-tier devices.'**
  String get aiModelQwenOneHalfWarning;

  /// No description provided for @aiModelLlamaThreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Llama 3.2 3B Instruct'**
  String get aiModelLlamaThreeTitle;

  /// No description provided for @aiModelLlamaThreeSpecs.
  ///
  /// In en, this message translates to:
  /// **'Storage: ~2.0 GB • RAM: ~3.2 GB'**
  String get aiModelLlamaThreeSpecs;

  /// No description provided for @aiModelLlamaThreeWarning.
  ///
  /// In en, this message translates to:
  /// **'Heavy storage and RAM warning: Needs 2 GB disk space and over 3 GB free RAM. May cause slowdowns or out-of-memory crashes on budget phones.'**
  String get aiModelLlamaThreeWarning;

  /// No description provided for @aiModelSwitchedToast.
  ///
  /// In en, this message translates to:
  /// **'Active model set to {modelName}.'**
  String aiModelSwitchedToast(String modelName);

  /// No description provided for @chatOptInRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Local AI is Disabled'**
  String get chatOptInRequiredTitle;

  /// No description provided for @chatOptInRequiredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Opt in to Local AI in Settings or tap below to enable on-device confidant querying.'**
  String get chatOptInRequiredSubtitle;

  /// No description provided for @chatOptInButton.
  ///
  /// In en, this message translates to:
  /// **'Enable Local AI'**
  String get chatOptInButton;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask About Your Confidants'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Active model: {modelName} • {chunkCount, plural, =0{No confidant chunks indexed yet} =1{1 confidant chunk in memory} other{{chunkCount} confidant chunks in memory}}'**
  String chatEmptySubtitle(String modelName, int chunkCount);

  /// No description provided for @chatInputHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about birthdays, coffee orders, hobbies...'**
  String get chatInputHint;

  /// No description provided for @chatClearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear Conversation'**
  String get chatClearTooltip;

  /// No description provided for @chatClearedToast.
  ///
  /// In en, this message translates to:
  /// **'Conversation cleared.'**
  String get chatClearedToast;

  /// No description provided for @chatGeneratingStatus.
  ///
  /// In en, this message translates to:
  /// **'Thinking...'**
  String get chatGeneratingStatus;

  /// No description provided for @chatErrorResponse.
  ///
  /// In en, this message translates to:
  /// **'Unable to generate a response from local AI context.'**
  String get chatErrorResponse;

  /// No description provided for @chatNoContextResponse.
  ///
  /// In en, this message translates to:
  /// **'No training-enabled confidant chunks are indexed yet. Add a confidant in the Confidants tab first.'**
  String get chatNoContextResponse;

  /// No description provided for @chatMockPrefix.
  ///
  /// In en, this message translates to:
  /// **'[{modelName} • {chunkCount} chunks in context]\n{summary}'**
  String chatMockPrefix(String modelName, int chunkCount, String summary);

  /// No description provided for @chatNoMatchSummary.
  ///
  /// In en, this message translates to:
  /// **'I checked your exported confidant context chunks, but couldn\'t find a direct match for that query. Try asking by a person\'s name, nickname, birthday, likes, or custom attributes.'**
  String get chatNoMatchSummary;

  /// No description provided for @searchProfilesHint.
  ///
  /// In en, this message translates to:
  /// **'Search confidants by name, phone, or notes...'**
  String get searchProfilesHint;

  /// No description provided for @importFromContactsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import from Contacts'**
  String get importFromContactsTooltip;

  /// No description provided for @newProfileTooltip.
  ///
  /// In en, this message translates to:
  /// **'New Confidant'**
  String get newProfileTooltip;

  /// No description provided for @addProfileButton.
  ///
  /// In en, this message translates to:
  /// **'Add Confidant'**
  String get addProfileButton;

  /// No description provided for @noContactsFound.
  ///
  /// In en, this message translates to:
  /// **'No contacts found or permission denied.'**
  String get noContactsFound;

  /// No description provided for @emptyInitialTitle.
  ///
  /// In en, this message translates to:
  /// **'No Confidants Yet'**
  String get emptyInitialTitle;

  /// No description provided for @emptyInitialSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Import a contact from your address book or create a rich personal confidant manually.'**
  String get emptyInitialSubtitle;

  /// No description provided for @importContactButton.
  ///
  /// In en, this message translates to:
  /// **'Import Contact'**
  String get importContactButton;

  /// No description provided for @createManuallyButton.
  ///
  /// In en, this message translates to:
  /// **'Create Manually'**
  String get createManuallyButton;

  /// No description provided for @emptySearchTitle.
  ///
  /// In en, this message translates to:
  /// **'No Matching Confidants'**
  String get emptySearchTitle;

  /// No description provided for @emptySearchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting your search keywords or phone number filter.'**
  String get emptySearchSubtitle;

  /// No description provided for @importDeviceContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Import Device Contact'**
  String get importDeviceContactTitle;

  /// No description provided for @searchContactsHint.
  ///
  /// In en, this message translates to:
  /// **'Search contacts by name or phone...'**
  String get searchContactsHint;

  /// No description provided for @noMatchingContacts.
  ///
  /// In en, this message translates to:
  /// **'No matching contacts found.'**
  String get noMatchingContacts;

  /// No description provided for @enterNameError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name for this confidant.'**
  String get enterNameError;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Confidant saved for {name}.'**
  String profileSaved(String name);

  /// No description provided for @profileDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}.'**
  String profileDeleted(String name);

  /// No description provided for @deleteProfileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete Confidant'**
  String get deleteProfileTooltip;

  /// No description provided for @noPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'No phone number'**
  String get noPhoneNumber;

  /// No description provided for @sha256Label.
  ///
  /// In en, this message translates to:
  /// **'SHA-256: {hash}'**
  String sha256Label(String hash);

  /// No description provided for @customAttributesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No custom attributes} =1{1 custom attribute} other{{count} custom attributes}}'**
  String customAttributesCount(int count);

  /// No description provided for @sectionBasicInfo.
  ///
  /// In en, this message translates to:
  /// **'Basic Information'**
  String get sectionBasicInfo;

  /// No description provided for @sectionBasicInfoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name, avatar icon, and favorite status'**
  String get sectionBasicInfoSubtitle;

  /// No description provided for @sectionContactDetails.
  ///
  /// In en, this message translates to:
  /// **'Contact Details'**
  String get sectionContactDetails;

  /// No description provided for @sectionContactDetailsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Phone, email, and birthday'**
  String get sectionContactDetailsSubtitle;

  /// No description provided for @sectionPersonalContext.
  ///
  /// In en, this message translates to:
  /// **'Personal Context'**
  String get sectionPersonalContext;

  /// No description provided for @sectionPersonalContextSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notes, likes, dislikes, and hobbies'**
  String get sectionPersonalContextSubtitle;

  /// No description provided for @sectionCustomAttributes.
  ///
  /// In en, this message translates to:
  /// **'Custom Attributes'**
  String get sectionCustomAttributes;

  /// No description provided for @sectionCustomAttributesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Dynamic key-value pairs'**
  String get sectionCustomAttributesSubtitle;

  /// No description provided for @chooseAvatarTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Avatar Icon'**
  String get chooseAvatarTitle;

  /// No description provided for @favoriteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Toggle Favorite'**
  String get favoriteTooltip;

  /// No description provided for @favoriteLabel.
  ///
  /// In en, this message translates to:
  /// **'Favorite Confidant'**
  String get favoriteLabel;

  /// No description provided for @favoriteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pin to the top of your confidants list'**
  String get favoriteSubtitle;

  /// No description provided for @favoritesOnlyFilter.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesOnlyFilter;

  /// No description provided for @allProfilesFilter.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allProfilesFilter;

  /// No description provided for @fieldFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fieldFullName;

  /// No description provided for @hintFullName.
  ///
  /// In en, this message translates to:
  /// **'Enter contact name'**
  String get hintFullName;

  /// No description provided for @fieldNickname.
  ///
  /// In en, this message translates to:
  /// **'Nickname (Optional)'**
  String get fieldNickname;

  /// No description provided for @hintNickname.
  ///
  /// In en, this message translates to:
  /// **'What do you call them?'**
  String get hintNickname;

  /// No description provided for @fieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get fieldPhone;

  /// No description provided for @hintPhone.
  ///
  /// In en, this message translates to:
  /// **'+1 555 010 9999'**
  String get hintPhone;

  /// No description provided for @fieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email Address (Optional)'**
  String get fieldEmail;

  /// No description provided for @hintEmail.
  ///
  /// In en, this message translates to:
  /// **'person@example.com'**
  String get hintEmail;

  /// No description provided for @fieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes to Remember'**
  String get fieldNotes;

  /// No description provided for @hintNotes.
  ///
  /// In en, this message translates to:
  /// **'Key personal context, stories, and reminders...'**
  String get hintNotes;

  /// No description provided for @fieldLikes.
  ///
  /// In en, this message translates to:
  /// **'Likes'**
  String get fieldLikes;

  /// No description provided for @hintLikes.
  ///
  /// In en, this message translates to:
  /// **'e.g. Matcha'**
  String get hintLikes;

  /// No description provided for @fieldDislikes.
  ///
  /// In en, this message translates to:
  /// **'Dislikes'**
  String get fieldDislikes;

  /// No description provided for @hintDislikes.
  ///
  /// In en, this message translates to:
  /// **'e.g. Crowded places'**
  String get hintDislikes;

  /// No description provided for @fieldHobbies.
  ///
  /// In en, this message translates to:
  /// **'Hobbies & Interests'**
  String get fieldHobbies;

  /// No description provided for @hintHobbies.
  ///
  /// In en, this message translates to:
  /// **'e.g. Analog photography'**
  String get hintHobbies;

  /// No description provided for @fieldImportantDates.
  ///
  /// In en, this message translates to:
  /// **'Important Dates'**
  String get fieldImportantDates;

  /// No description provided for @hintImportantDates.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2026-05-14 — Anniversary'**
  String get hintImportantDates;

  /// No description provided for @fieldImportantEvents.
  ///
  /// In en, this message translates to:
  /// **'Important Events'**
  String get fieldImportantEvents;

  /// No description provided for @hintImportantEvents.
  ///
  /// In en, this message translates to:
  /// **'e.g. Graduated college'**
  String get hintImportantEvents;

  /// No description provided for @pickDateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pick Date'**
  String get pickDateTooltip;

  /// No description provided for @callDateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get callDateToday;

  /// No description provided for @callDateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get callDateYesterday;

  /// No description provided for @selectBirthday.
  ///
  /// In en, this message translates to:
  /// **'Select Birthday'**
  String get selectBirthday;

  /// No description provided for @birthdayStoredHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 15041998 or 1998-04-15'**
  String get birthdayStoredHint;

  /// No description provided for @saveProfileButton.
  ///
  /// In en, this message translates to:
  /// **'Save Confidant'**
  String get saveProfileButton;

  /// No description provided for @customAttributesTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom Attributes'**
  String get customAttributesTitle;

  /// No description provided for @addRowButton.
  ///
  /// In en, this message translates to:
  /// **'Add Row'**
  String get addRowButton;

  /// No description provided for @customAttributesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Add dynamic key-value pairs (e.g., Favorite Coffee, Allergies, Pet Name).'**
  String get customAttributesEmptyHint;

  /// No description provided for @attributeLabel.
  ///
  /// In en, this message translates to:
  /// **'Attribute'**
  String get attributeLabel;

  /// No description provided for @attributeHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Coffee'**
  String get attributeHint;

  /// No description provided for @valueLabel.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get valueLabel;

  /// No description provided for @valueHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Oat Cortado'**
  String get valueHint;

  /// No description provided for @removeAttributeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove attribute'**
  String get removeAttributeTooltip;

  /// No description provided for @addAnotherButton.
  ///
  /// In en, this message translates to:
  /// **'Add Another'**
  String get addAnotherButton;

  /// No description provided for @addToPhonebookTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to Phone Contacts'**
  String get addToPhonebookTitle;

  /// No description provided for @addToPhonebookSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save this person to your device\'s address book'**
  String get addToPhonebookSubtitle;

  /// No description provided for @phonebookSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save contact to device address book.'**
  String get phonebookSaveFailed;

  /// No description provided for @profileAndPhonebookSaved.
  ///
  /// In en, this message translates to:
  /// **'Confidant and phone contact saved for {name}.'**
  String profileAndPhonebookSaved(String name);

  /// No description provided for @editProfileButton.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editProfileButton;

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @deleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButton;

  /// No description provided for @messageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageTooltip;

  /// No description provided for @importAllContactsButton.
  ///
  /// In en, this message translates to:
  /// **'Import All ({count})'**
  String importAllContactsButton(int count);

  /// No description provided for @importedContactsToast.
  ///
  /// In en, this message translates to:
  /// **'Imported {count} Confidants.'**
  String importedContactsToast(int count);

  /// No description provided for @profileSavedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Confidant saved!'**
  String get profileSavedGeneric;

  /// No description provided for @profileDeletedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Confidant deleted!'**
  String get profileDeletedGeneric;

  /// No description provided for @profileAndPhonebookSavedGeneric.
  ///
  /// In en, this message translates to:
  /// **'Confidant and phone contact saved!'**
  String get profileAndPhonebookSavedGeneric;

  /// No description provided for @favoriteAddedToastGeneric.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites!'**
  String get favoriteAddedToastGeneric;

  /// No description provided for @favoriteRemovedToastGeneric.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites!'**
  String get favoriteRemovedToastGeneric;

  /// No description provided for @phoneCopiedToast.
  ///
  /// In en, this message translates to:
  /// **'Phone number copied!'**
  String get phoneCopiedToast;

  /// No description provided for @aiModelInstallButton.
  ///
  /// In en, this message translates to:
  /// **'Install Model'**
  String get aiModelInstallButton;

  /// No description provided for @aiModelDeleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete Model'**
  String get aiModelDeleteButton;

  /// No description provided for @aiModelInstalledBadge.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get aiModelInstalledBadge;

  /// No description provided for @aiModelNotInstalledBadge.
  ///
  /// In en, this message translates to:
  /// **'Not Installed'**
  String get aiModelNotInstalledBadge;

  /// No description provided for @aiModelInstallingLabel.
  ///
  /// In en, this message translates to:
  /// **'Downloading model... {percent}%'**
  String aiModelInstallingLabel(int percent);

  /// No description provided for @aiModelDownloadingDetailedLabel.
  ///
  /// In en, this message translates to:
  /// **'Downloading... {percent}% ({downloadedMb} / {totalMb})'**
  String aiModelDownloadingDetailedLabel(
    int percent,
    String downloadedMb,
    String totalMb,
  );

  /// No description provided for @aiModelCancelDownloadButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get aiModelCancelDownloadButton;

  /// No description provided for @aiModelDownloadCancelledToast.
  ///
  /// In en, this message translates to:
  /// **'Model download cancelled.'**
  String get aiModelDownloadCancelledToast;

  /// No description provided for @wifiWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Not Connected to Wi-Fi'**
  String get wifiWarningTitle;

  /// No description provided for @wifiWarningBody.
  ///
  /// In en, this message translates to:
  /// **'You\'re currently on mobile data. Downloading this AI model may use a large amount of data. Would you like to continue?'**
  String get wifiWarningBody;

  /// No description provided for @wifiWarningConfirm.
  ///
  /// In en, this message translates to:
  /// **'Download Anyway'**
  String get wifiWarningConfirm;

  /// No description provided for @swapModelDeleteOldTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Previous Model?'**
  String get swapModelDeleteOldTitle;

  /// No description provided for @swapModelDeleteOldBody.
  ///
  /// In en, this message translates to:
  /// **'Would you like to delete {oldModel} to free up storage space?'**
  String swapModelDeleteOldBody(String oldModel);

  /// No description provided for @keepOldModelButton.
  ///
  /// In en, this message translates to:
  /// **'Keep Both'**
  String get keepOldModelButton;

  /// No description provided for @deleteOldModelButton.
  ///
  /// In en, this message translates to:
  /// **'Delete Old Model'**
  String get deleteOldModelButton;

  /// No description provided for @aiModelInstalledToast.
  ///
  /// In en, this message translates to:
  /// **'Model installed!'**
  String get aiModelInstalledToast;

  /// No description provided for @aiModelInstallFailedToast.
  ///
  /// In en, this message translates to:
  /// **'Model download failed!'**
  String get aiModelInstallFailedToast;

  /// No description provided for @aiModelInstallFailedWithReasonToast.
  ///
  /// In en, this message translates to:
  /// **'Model download failed: {reason}'**
  String aiModelInstallFailedWithReasonToast(String reason);

  /// No description provided for @aiModelDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Model deleted!'**
  String get aiModelDeletedToast;

  /// No description provided for @aiModelAlreadyInstalledToast.
  ///
  /// In en, this message translates to:
  /// **'Model already installed — switched active model!'**
  String get aiModelAlreadyInstalledToast;

  /// No description provided for @chatModelRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'No AI Model Installed'**
  String get chatModelRequiredTitle;

  /// No description provided for @chatModelRequiredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Please install {modelName} in Settings before chatting with your local AI agent.'**
  String chatModelRequiredSubtitle(String modelName);

  /// No description provided for @chatInstallModelButton.
  ///
  /// In en, this message translates to:
  /// **'Install Model in Settings'**
  String get chatInstallModelButton;

  /// No description provided for @memoirTitle.
  ///
  /// In en, this message translates to:
  /// **'Memoir'**
  String get memoirTitle;

  /// No description provided for @memoirPreviousDateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous date'**
  String get memoirPreviousDateTooltip;

  /// No description provided for @memoirNextDateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next date'**
  String get memoirNextDateTooltip;

  /// No description provided for @memoirPreviousMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get memoirPreviousMonthTooltip;

  /// No description provided for @memoirNextMonthTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get memoirNextMonthTooltip;

  /// No description provided for @memoirPreviousYearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous year'**
  String get memoirPreviousYearTooltip;

  /// No description provided for @memoirNextYearTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next year'**
  String get memoirNextYearTooltip;

  /// No description provided for @memoirScoreSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Score Sheet'**
  String get memoirScoreSheetTitle;

  /// No description provided for @memoirScoreSheetHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a scored day to read it, or tap an unfilled past day to write retroactively.'**
  String get memoirScoreSheetHint;

  /// No description provided for @memoirSelectMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Month'**
  String get memoirSelectMonthTitle;

  /// No description provided for @memoirCalendarStartHint.
  ///
  /// In en, this message translates to:
  /// **'Memoir starts 01.12.2026'**
  String get memoirCalendarStartHint;

  /// No description provided for @memoirLegendFilled.
  ///
  /// In en, this message translates to:
  /// **'Scored'**
  String get memoirLegendFilled;

  /// No description provided for @memoirLegendMissed.
  ///
  /// In en, this message translates to:
  /// **'Unfilled'**
  String get memoirLegendMissed;

  /// No description provided for @memoirLegendFuture.
  ///
  /// In en, this message translates to:
  /// **'Future'**
  String get memoirLegendFuture;

  /// No description provided for @memoirMonthStatsFilled.
  ///
  /// In en, this message translates to:
  /// **'{count} logged'**
  String memoirMonthStatsFilled(int count);

  /// No description provided for @memoirMonthStatsAverage.
  ///
  /// In en, this message translates to:
  /// **'Avg {average}/100'**
  String memoirMonthStatsAverage(int average);

  /// No description provided for @memoirLockedBadge.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get memoirLockedBadge;

  /// No description provided for @memoirDraftBadge.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get memoirDraftBadge;

  /// No description provided for @memoirTodayBadge.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get memoirTodayBadge;

  /// No description provided for @memoirScoreOutOfHundred.
  ///
  /// In en, this message translates to:
  /// **'{score} / 100'**
  String memoirScoreOutOfHundred(int score);

  /// No description provided for @memoirInteractionsHeading.
  ///
  /// In en, this message translates to:
  /// **'Interactions'**
  String get memoirInteractionsHeading;

  /// No description provided for @memoirEmptyDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready for your Memoir'**
  String get memoirEmptyDayTitle;

  /// No description provided for @memoirEmptyDaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture thoughts, moments, and people from this day.'**
  String get memoirEmptyDaySubtitle;

  /// No description provided for @memoirOpenScoreSheetTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open monthly score sheet'**
  String get memoirOpenScoreSheetTooltip;

  /// No description provided for @memoirWriteMode.
  ///
  /// In en, this message translates to:
  /// **'Write'**
  String get memoirWriteMode;

  /// No description provided for @memoirPreviewMode.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get memoirPreviewMode;

  /// No description provided for @memoirEditorHint.
  ///
  /// In en, this message translates to:
  /// **'Write your Memoir in Markdown... Use **bold**, *italic*, or @ to tag a Confidant.'**
  String get memoirEditorHint;

  /// No description provided for @memoirDraftSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get memoirDraftSaved;

  /// No description provided for @memoirDraftSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get memoirDraftSaving;

  /// No description provided for @memoirPreviewEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing to preview yet. Switch to Write to begin.'**
  String get memoirPreviewEmptyHint;

  /// No description provided for @memoirFmtBoldTooltip.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get memoirFmtBoldTooltip;

  /// No description provided for @memoirFmtItalicTooltip.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get memoirFmtItalicTooltip;

  /// No description provided for @memoirFmtHeadingTooltip.
  ///
  /// In en, this message translates to:
  /// **'Heading'**
  String get memoirFmtHeadingTooltip;

  /// No description provided for @memoirFmtBulletTooltip.
  ///
  /// In en, this message translates to:
  /// **'Bullet list'**
  String get memoirFmtBulletTooltip;

  /// No description provided for @memoirFmtQuoteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get memoirFmtQuoteTooltip;

  /// No description provided for @memoirFmtStrikeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Strikethrough'**
  String get memoirFmtStrikeTooltip;

  /// No description provided for @memoirFmtMentionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Tag Confidant'**
  String get memoirFmtMentionTooltip;

  /// No description provided for @memoirShareTooltip.
  ///
  /// In en, this message translates to:
  /// **'Export / Share .md'**
  String get memoirShareTooltip;

  /// No description provided for @memoirShareEmptyToast.
  ///
  /// In en, this message translates to:
  /// **'Write something before exporting this Memoir.'**
  String get memoirShareEmptyToast;

  /// No description provided for @memoirShareFailedToast.
  ///
  /// In en, this message translates to:
  /// **'Could not share Memoir file.'**
  String get memoirShareFailedToast;

  /// No description provided for @memoirShareSubject.
  ///
  /// In en, this message translates to:
  /// **'Memoir — {date}'**
  String memoirShareSubject(String date);

  /// No description provided for @memoirFinalizeButton.
  ///
  /// In en, this message translates to:
  /// **'Finalize'**
  String get memoirFinalizeButton;

  /// No description provided for @memoirFinalizeEmptyToast.
  ///
  /// In en, this message translates to:
  /// **'Write an entry before finalizing.'**
  String get memoirFinalizeEmptyToast;

  /// No description provided for @memoirInteractionMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Interaction Map'**
  String get memoirInteractionMapTitle;

  /// No description provided for @memoirInteractionMapSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional — add brief reflections about people from this day, or skip straight to scoring.'**
  String get memoirInteractionMapSubtitle;

  /// No description provided for @memoirInteractionMapEmpty.
  ///
  /// In en, this message translates to:
  /// **'No Confidants detected in your entry. Add someone manually or skip this step.'**
  String get memoirInteractionMapEmpty;

  /// No description provided for @memoirInteractionNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Thoughts or reflection about this person...'**
  String get memoirInteractionNoteHint;

  /// No description provided for @memoirInteractionConfidantTag.
  ///
  /// In en, this message translates to:
  /// **'Confidant'**
  String get memoirInteractionConfidantTag;

  /// No description provided for @memoirAddPersonButton.
  ///
  /// In en, this message translates to:
  /// **'Add Person'**
  String get memoirAddPersonButton;

  /// No description provided for @memoirAddPersonDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Person to Map'**
  String get memoirAddPersonDialogTitle;

  /// No description provided for @memoirAddPersonCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Or type a custom name...'**
  String get memoirAddPersonCustomHint;

  /// No description provided for @memoirAddPersonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get memoirAddPersonConfirm;

  /// No description provided for @memoirSkipButton.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get memoirSkipButton;

  /// No description provided for @memoirContinueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get memoirContinueButton;

  /// No description provided for @memoirBackButton.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get memoirBackButton;

  /// No description provided for @memoirScoreStepTitle.
  ///
  /// In en, this message translates to:
  /// **'Score Your Day'**
  String get memoirScoreStepTitle;

  /// No description provided for @memoirScoreStepSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 0 to 100 to rate this day.'**
  String get memoirScoreStepSubtitle;

  /// No description provided for @memoirScoreInputHint.
  ///
  /// In en, this message translates to:
  /// **'0–100'**
  String get memoirScoreInputHint;

  /// No description provided for @memoirScoreOutOfSuffix.
  ///
  /// In en, this message translates to:
  /// **'/ 100'**
  String get memoirScoreOutOfSuffix;

  /// No description provided for @memoirScoreValidationError.
  ///
  /// In en, this message translates to:
  /// **'Enter a number between 0 and 100.'**
  String get memoirScoreValidationError;

  /// No description provided for @memoirReviewLockButton.
  ///
  /// In en, this message translates to:
  /// **'Review & Lock'**
  String get memoirReviewLockButton;

  /// No description provided for @memoirLockWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock This Memoir Permanently?'**
  String get memoirLockWarningTitle;

  /// No description provided for @memoirLockWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Once finalized, this day\'s Memoir entry, score, and interactions are permanently locked and cannot be edited.'**
  String get memoirLockWarningBody;

  /// No description provided for @memoirLockSummaryInteractions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No interactions attached} =1{1 person reflection attached} other{{count} person reflections attached}}'**
  String memoirLockSummaryInteractions(int count);

  /// No description provided for @memoirLockConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Finalize & Lock'**
  String get memoirLockConfirmButton;

  /// No description provided for @memoirFinalizedToast.
  ///
  /// In en, this message translates to:
  /// **'Memoir finalized and locked!'**
  String get memoirFinalizedToast;

  /// No description provided for @memoirReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Memoir Daily Reminder'**
  String get memoirReminderTitle;

  /// No description provided for @memoirReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Notify me daily if today\'s Memoir isn\'t filled'**
  String get memoirReminderSubtitle;

  /// No description provided for @memoirReminderTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder Time'**
  String get memoirReminderTimeLabel;

  /// No description provided for @memoirReminderEnabledToast.
  ///
  /// In en, this message translates to:
  /// **'Memoir reminder set for {time}.'**
  String memoirReminderEnabledToast(String time);

  /// No description provided for @memoirReminderDisabledToast.
  ///
  /// In en, this message translates to:
  /// **'Memoir daily reminder turned off.'**
  String get memoirReminderDisabledToast;

  /// No description provided for @memoirReminderPermissionDeniedToast.
  ///
  /// In en, this message translates to:
  /// **'Notification permission denied. Enable notifications in system settings.'**
  String get memoirReminderPermissionDeniedToast;

  /// No description provided for @memoirReminderNotifChannelName.
  ///
  /// In en, this message translates to:
  /// **'Memoir Reminders'**
  String get memoirReminderNotifChannelName;

  /// No description provided for @memoirReminderNotifChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Daily reminders to fill out your Memoir entry'**
  String get memoirReminderNotifChannelDesc;

  /// No description provided for @memoirReminderNotifTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for your Memoir'**
  String get memoirReminderNotifTitle;

  /// No description provided for @memoirReminderNotifBody.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t logged today\'s Memoir yet. Take a moment to reflect and score your day.'**
  String get memoirReminderNotifBody;

  /// No description provided for @memoirMentionSectionFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get memoirMentionSectionFavorites;

  /// No description provided for @memoirMentionSectionAll.
  ///
  /// In en, this message translates to:
  /// **'Confidants'**
  String get memoirMentionSectionAll;

  /// No description provided for @memoirMentionPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Tag a Confidant'**
  String get memoirMentionPickerHint;

  /// No description provided for @memoirMentionNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching Confidants'**
  String get memoirMentionNoMatches;

  /// No description provided for @memoirTimeLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Memoir Time Lock'**
  String get memoirTimeLockTitle;

  /// No description provided for @memoirTimeLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lock today\'s Memoir input until your chosen hour'**
  String get memoirTimeLockSubtitle;

  /// No description provided for @memoirTimeLockTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Unlock Time'**
  String get memoirTimeLockTimeLabel;

  /// No description provided for @memoirTimeLockEnabledToast.
  ///
  /// In en, this message translates to:
  /// **'Memoir unlocks daily at {time}.'**
  String memoirTimeLockEnabledToast(String time);

  /// No description provided for @memoirTimeLockDisabledToast.
  ///
  /// In en, this message translates to:
  /// **'Memoir time lock turned off.'**
  String get memoirTimeLockDisabledToast;

  /// No description provided for @memoirTimeLockedCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Memoir Opens at {time}'**
  String memoirTimeLockedCardTitle(String time);

  /// No description provided for @memoirTimeLockedCardBody.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Memoir is locked until your reflection hour. You can still browse your score sheet or fill missed past days.'**
  String get memoirTimeLockedCardBody;

  /// No description provided for @memoirTimeLockedCountdownHours.
  ///
  /// In en, this message translates to:
  /// **'Unlocks in {hours}h {minutes}m'**
  String memoirTimeLockedCountdownHours(int hours, int minutes);

  /// No description provided for @memoirTimeLockedCountdownMinutes.
  ///
  /// In en, this message translates to:
  /// **'Unlocks in {minutes}m'**
  String memoirTimeLockedCountdownMinutes(int minutes);

  /// No description provided for @memoirTimeLockedViewCalendarButton.
  ///
  /// In en, this message translates to:
  /// **'Open Score Sheet'**
  String get memoirTimeLockedViewCalendarButton;

  /// No description provided for @memoirShareSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Share Memoir'**
  String get memoirShareSheetTitle;

  /// No description provided for @memoirShareSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose what to hide before exporting your Markdown file.'**
  String get memoirShareSheetSubtitle;

  /// No description provided for @memoirShareHideScoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Hide score'**
  String get memoirShareHideScoreTitle;

  /// No description provided for @memoirShareHideScoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Omit your {score} / 100 rating from the shared file'**
  String memoirShareHideScoreSubtitle(int score);

  /// No description provided for @memoirShareNoScoreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No score recorded in this entry'**
  String get memoirShareNoScoreSubtitle;

  /// No description provided for @memoirShareHideInteractionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Hide people\'s thoughts'**
  String get memoirShareHideInteractionsTitle;

  /// No description provided for @memoirShareHideInteractionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Omit your reflection about 1 person} other{Omit your reflections about {count} people}}'**
  String memoirShareHideInteractionsSubtitle(int count);

  /// No description provided for @memoirShareNoInteractionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No people reflections in this entry'**
  String get memoirShareNoInteractionsSubtitle;

  /// No description provided for @memoirShareConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Share Markdown'**
  String get memoirShareConfirmButton;

  /// No description provided for @memoirScheduleTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Memoir Time'**
  String get memoirScheduleTimeLabel;

  /// No description provided for @memoirScheduleTimeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Shared clock for both daily reminder and time lock'**
  String get memoirScheduleTimeSubtitle;

  /// No description provided for @memoirScheduleTimeUpdatedToast.
  ///
  /// In en, this message translates to:
  /// **'Memoir time set to {time}.'**
  String memoirScheduleTimeUpdatedToast(String time);

  /// No description provided for @modelDownloadNotifChannelName.
  ///
  /// In en, this message translates to:
  /// **'AI Model Downloads'**
  String get modelDownloadNotifChannelName;

  /// No description provided for @modelDownloadNotifChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Progress notifications while downloading local AI models'**
  String get modelDownloadNotifChannelDesc;

  /// No description provided for @modelDownloadNotifProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading {model}'**
  String modelDownloadNotifProgressTitle(String model);

  /// No description provided for @modelDownloadNotifStartingBody.
  ///
  /// In en, this message translates to:
  /// **'Starting download...'**
  String get modelDownloadNotifStartingBody;

  /// No description provided for @modelDownloadNotifProgressBody.
  ///
  /// In en, this message translates to:
  /// **'{percent}% • {downloaded} / {total}'**
  String modelDownloadNotifProgressBody(
    int percent,
    String downloaded,
    String total,
  );

  /// No description provided for @modelDownloadNotifCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get modelDownloadNotifCancelAction;

  /// No description provided for @modelDownloadNotifDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'{model} ready'**
  String modelDownloadNotifDoneTitle(String model);

  /// No description provided for @modelDownloadNotifDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Model installed and ready for offline chat.'**
  String get modelDownloadNotifDoneBody;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
