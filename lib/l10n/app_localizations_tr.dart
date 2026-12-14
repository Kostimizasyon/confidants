// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Confidants';

  @override
  String get navChat => 'Sohbet';

  @override
  String get navProfiles => 'Confidants';

  @override
  String get navMemoir => 'Memoir';

  @override
  String get navSettings => 'Ayarlar';

  @override
  String get navKeypad => 'Klavye';

  @override
  String get settingsTooltip => 'Ayarlar';

  @override
  String get dialerTitle => 'Klavye';

  @override
  String get dialerSubtitle => 'Numara çevirin veya kişilerinizde arayın';

  @override
  String get dialerEmptyHint => 'Numara ve isim eşleştirmek için rakam yazın';

  @override
  String get dialerNoMatches => 'Eşleşen kişi yok';

  @override
  String get dialerCallTooltip => 'Ara';

  @override
  String get dialerBackspaceTooltip => 'Sil';

  @override
  String get dialerCallFailed => 'Bu cihazda telefon çeviricisi açılamadı.';

  @override
  String get dialerCreateProfile => 'Bu numarayla Confidant oluştur';

  @override
  String get dialerOpenKeypad => 'Klavyeyi aç';

  @override
  String get dialerHideKeypad => 'Klavyeyi kapat';

  @override
  String get recentCallsTitle => 'Son Aramalar';

  @override
  String get recentCallsEmpty => 'Henüz son arama yok';

  @override
  String get recentCallsPermissionTitle => 'Arama Geçmişi İzni';

  @override
  String get recentCallsPermissionSubtitle =>
      'Son aramaları görüntülemek için Confidants\'ın cihaz arama geçmişine erişmesine izin verin.';

  @override
  String get recentCallsPermissionButton => 'İzin Ver';

  @override
  String get callTypeIncoming => 'Gelen';

  @override
  String get callTypeOutgoing => 'Giden';

  @override
  String get callTypeMissed => 'Cevapsız';

  @override
  String get callTypeRejected => 'Reddedilen';

  @override
  String get callTypeBlocked => 'Engellenen';

  @override
  String callNowTooltip(String name) {
    return '$name ara';
  }

  @override
  String get favoritesSectionTitle => 'Favorilerim';

  @override
  String favoriteAddedToast(String name) {
    return '$name favorilere eklendi.';
  }

  @override
  String favoriteRemovedToast(String name) {
    return '$name favorilerden çıkarıldı.';
  }

  @override
  String get chatTitle => 'Confidants AI';

  @override
  String get chatSubtitle => 'Çevrimdışı kişisel bağlam asistanı';

  @override
  String get chatPlaceholderTitle => 'Yerel Yapay Zeka Sohbet Arayüzü';

  @override
  String get chatPlaceholderMessage =>
      'Kayıtlı Confidant\'larınız hakkında sorular sorun. Bağlam parçaları cihazınızda tamamen yerel olarak işlenir.';

  @override
  String get profilesTitle => 'Confidants';

  @override
  String get profilesSubtitle => 'Confidants ve kişisel bilgi tabanı';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsSubtitle => 'Güvenlik, görünüm ve yapay zeka';

  @override
  String get detailSubtitle => 'Confidant detayları ve özel nitelikler';

  @override
  String get newProfileTitle => 'Yeni Confidant';

  @override
  String get unnamedProfile => 'İsimsiz Confidant';

  @override
  String get authVaultLockedTitle => 'Confidants Kasası Kilitli';

  @override
  String get authVaultLockedMessage =>
      'Devam etmek için biyometrik doğrulama veya cihaz parolanız ile kimliğinizi onaylayın.';

  @override
  String get authVaultFailedMessage =>
      'Kimlik doğrulama iptal edildi veya başarısız oldu. Çevrimdışı Confidant\'lara erişmek için kimliğinizi doğrulayın.';

  @override
  String get authUnlockButton => 'Confidants Kilidini Aç';

  @override
  String get authUnlockReason =>
      'Confidants kilidini açmak için kimliğinizi doğrulayın';

  @override
  String get authEnableReason =>
      'Açılışta biyometrik kilit özelliğini etkinleştirmek için kimliğinizi onaylayın';

  @override
  String get biometricsUnavailable =>
      'Bu cihazda biyometrik kimlik doğrulama kullanılamıyor.';

  @override
  String get languageTitle => 'Uygulama Dili';

  @override
  String get languageSubtitle => 'Tercih ettiğiniz görüntüleme dilini seçin';

  @override
  String get languageSystem => 'Sistem Varsayılanı';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageTurkish => 'Türkçe';

  @override
  String languageSwitchedToast(String language) {
    return 'Uygulama dili $language olarak ayarlandı.';
  }

  @override
  String get darkModeTitle => 'Koyu Tema';

  @override
  String get darkModeSubtitleOn => 'Koyu mavi ve karbon teması aktif';

  @override
  String get darkModeSubtitleOff => 'Yüksek kontrastlı açık tema aktif';

  @override
  String get biometricLockTitle => 'Biyometrik Başlangıç Kilidi';

  @override
  String get biometricLockSubtitle =>
      'Uygulama açılışında parmak izi veya cihaz kimlik doğrulaması iste';

  @override
  String get trainingTitle => 'Yapay Zeka Bilgi Tabanına Dahil Et';

  @override
  String get trainingSubtitle =>
      'Bu Confidant\'ı yerel mini-LLM bağlam parçalarına dışa aktar';

  @override
  String get aiOptInTitle => 'Yerel Yapay Zekayı Etkinleştir';

  @override
  String get aiOptInSubtitle =>
      'Confidant\'larınızı cihaz içi mini-LLM ile sorgulamak için izin verin';

  @override
  String get aiModelSectionTitle => 'Yapay Zeka Model Yapılandırması';

  @override
  String get aiModelDropdownLabel => 'Cihaz İçi Modeli Seçin';

  @override
  String get aiModelSmolTitle => 'SmolLM2 360M Instruct';

  @override
  String get aiModelSmolSpecs => 'Depolama: ~250 MB • RAM: ~450 MB';

  @override
  String get aiModelSmolWarning =>
      'Tüy kadar hafif boyut. Minimum pil tüketimiyle neredeyse her cihazda akıcı çalışır; basit anahtar kelime sorguları için en iyisidir.';

  @override
  String get aiModelQwenHalfTitle => 'Qwen 2.5 0.5B Instruct (Varsayılan)';

  @override
  String get aiModelQwenHalfSpecs => 'Depolama: ~350 MB • RAM: ~600 MB';

  @override
  String get aiModelQwenHalfWarning =>
      'Düşük depolama ve bellek kullanımı. Çoğu telefonda hızlı yanıt verir ve temel İngilizce bağlam hatırlamayı güvenle yürütür.';

  @override
  String get aiModelLlamaOneTitle => 'Llama 3.2 1B Instruct';

  @override
  String get aiModelLlamaOneSpecs => 'Depolama: ~750 MB • RAM: ~1.3 GB';

  @override
  String get aiModelLlamaOneWarning =>
      'Orta düzey indirme boyutu ve RAM kullanımı. Daha güçlü konuşma mantığı sunar, ancak eski cihazları ısıtabilir.';

  @override
  String get aiModelQwenOneHalfTitle => 'Qwen 2.5 1.5B Instruct';

  @override
  String get aiModelQwenOneHalfSpecs => 'Depolama: ~1.0 GB • RAM: ~1.8 GB';

  @override
  String get aiModelQwenOneHalfWarning =>
      '~1 GB depolama ve yaklaşık 2 GB boş RAM gerektirir. Çoklu Confidant çıkarımı için daha iyidir, orta ve üst segment cihazlar için önerilir.';

  @override
  String get aiModelLlamaThreeTitle => 'Llama 3.2 3B Instruct';

  @override
  String get aiModelLlamaThreeSpecs => 'Depolama: ~2.0 GB • RAM: ~3.2 GB';

  @override
  String get aiModelLlamaThreeWarning =>
      'Yüksek depolama ve RAM uyarısı: 2 GB disk alanı ve 3 GB\'tan fazla boş RAM gerektirir. Bütçe dostu telefonlarda yavaşlamalara veya bellek yetersizliği çökmelerine yol açabilir.';

  @override
  String aiModelSwitchedToast(String modelName) {
    return 'Aktif model $modelName olarak ayarlandı.';
  }

  @override
  String get chatOptInRequiredTitle => 'Yerel Yapay Zeka Devre Dışı';

  @override
  String get chatOptInRequiredSubtitle =>
      'Ayarlar\'dan Yerel Yapay Zekayı etkinleştirin veya cihaz içi Confidant sorgulama için aşağıya dokunun.';

  @override
  String get chatOptInButton => 'Yerel Yapay Zekayı Etkinleştir';

  @override
  String get chatEmptyTitle => 'Confidant\'larınız Hakkında Soru Sorun';

  @override
  String chatEmptySubtitle(String modelName, int chunkCount) {
    String _temp0 = intl.Intl.pluralLogic(
      chunkCount,
      locale: localeName,
      other: 'Bellekte $chunkCount Confidant parçası',
      one: 'Bellekte 1 Confidant parçası',
      zero: 'Henüz dizine eklenmiş Confidant yok',
    );
    return 'Aktif model: $modelName • $_temp0';
  }

  @override
  String get chatInputHint =>
      'Doğum günleri, kahve siparişleri, hobiler hakkında sorun...';

  @override
  String get chatClearTooltip => 'Sohbeti Temizle';

  @override
  String get chatClearedToast => 'Sohbet temizlendi.';

  @override
  String get chatGeneratingStatus => 'Düşünülüyor...';

  @override
  String get chatErrorResponse =>
      'Yerel yapay zeka bağlamından yanıt üretilemedi.';

  @override
  String get chatNoContextResponse =>
      'Henüz yapay zekaya dahil edilmiş Confidant parçası bulunmuyor. Önce Confidants sekmesinden bir Confidant ekleyin.';

  @override
  String chatMockPrefix(String modelName, int chunkCount, String summary) {
    return '[$modelName • Bağlamda $chunkCount parça]\n$summary';
  }

  @override
  String get chatNoMatchSummary =>
      'Dışa aktarılan Confidant bağlam parçalarını inceledim ancak bu sorguyla doğrudan eşleşen bir bilgi bulamadım. Kişi adı, takma adı, doğum günü, sevdikleri veya özel nitelikleri belirterek sormayı deneyin.';

  @override
  String get searchProfilesHint =>
      'İsim, telefon veya notlara göre Confidant ara...';

  @override
  String get importFromContactsTooltip => 'Rehberden İçe Aktar';

  @override
  String get newProfileTooltip => 'Yeni Confidant';

  @override
  String get addProfileButton => 'Confidant Ekle';

  @override
  String get noContactsFound => 'Kişi bulunamadı veya rehber izni verilmedi.';

  @override
  String get emptyInitialTitle => 'Henüz Confidant Yok';

  @override
  String get emptyInitialSubtitle =>
      'Rehberinizden bir kişi içe aktarın veya manuel olarak zengin bir kişisel Confidant oluşturun.';

  @override
  String get importContactButton => 'Kişi İçe Aktar';

  @override
  String get createManuallyButton => 'Manuel Oluştur';

  @override
  String get emptySearchTitle => 'Eşleşen Confidant Bulunamadı';

  @override
  String get emptySearchSubtitle =>
      'Arama sözcüklerinizi veya telefon filtresini değiştirmeyi deneyin.';

  @override
  String get importDeviceContactTitle => 'Cihaz Kişisi İçe Aktar';

  @override
  String get searchContactsHint => 'İsim veya telefona göre kişi ara...';

  @override
  String get noMatchingContacts => 'Eşleşen kişi bulunamadı.';

  @override
  String get enterNameError => 'Lütfen bu Confidant için bir isim girin.';

  @override
  String profileSaved(String name) {
    return '$name için Confidant kaydedildi.';
  }

  @override
  String profileDeleted(String name) {
    return '$name silindi.';
  }

  @override
  String get deleteProfileTooltip => 'Confidant\'ı Sil';

  @override
  String get noPhoneNumber => 'Telefon numarası yok';

  @override
  String sha256Label(String hash) {
    return 'SHA-256: $hash';
  }

  @override
  String customAttributesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count özel nitelik',
      one: '1 özel nitelik',
      zero: 'Özel nitelik yok',
    );
    return '$_temp0';
  }

  @override
  String get sectionBasicInfo => 'Temel Bilgiler';

  @override
  String get sectionBasicInfoSubtitle =>
      'İsim, Confidant simgesi ve favori durumu';

  @override
  String get sectionContactDetails => 'İletişim Bilgileri';

  @override
  String get sectionContactDetailsSubtitle => 'Telefon, e-posta ve doğum günü';

  @override
  String get sectionPersonalContext => 'Kişisel Bağlam';

  @override
  String get sectionPersonalContextSubtitle =>
      'Notlar, sevdikleri, sevmedikleri ve hobiler';

  @override
  String get sectionCustomAttributes => 'Özel Nitelikler';

  @override
  String get sectionCustomAttributesSubtitle =>
      'Dinamik anahtar-değer çiftleri';

  @override
  String get chooseAvatarTitle => 'Confidant Simgesi Seç';

  @override
  String get favoriteTooltip => 'Favorilere Ekle/Çıkar';

  @override
  String get favoriteLabel => 'Favori Confidant';

  @override
  String get favoriteSubtitle => 'Confidants listenizin en üstüne sabitleyin';

  @override
  String get favoritesOnlyFilter => 'Favoriler';

  @override
  String get allProfilesFilter => 'Tümü';

  @override
  String get fieldFullName => 'Ad Soyad';

  @override
  String get hintFullName => 'Kişinin adını girin';

  @override
  String get fieldNickname => 'Takma Ad (İsteğe Bağlı)';

  @override
  String get hintNickname => 'Ona nasıl hitap ediyorsunuz?';

  @override
  String get fieldPhone => 'Telefon Numarası';

  @override
  String get hintPhone => '+90 555 010 9999';

  @override
  String get fieldEmail => 'E-posta Adresi (İsteğe Bağlı)';

  @override
  String get hintEmail => 'kisi@ornek.com';

  @override
  String get fieldNotes => 'Hatırlanacak Notlar';

  @override
  String get hintNotes =>
      'Önemli kişisel bağlam, hikâyeler ve hatırlatmalar...';

  @override
  String get fieldLikes => 'Sevdikleri';

  @override
  String get hintLikes => 'ör. Matcha';

  @override
  String get fieldDislikes => 'Sevmedikleri';

  @override
  String get hintDislikes => 'ör. Kalabalık yerler';

  @override
  String get fieldHobbies => 'Hobiler ve İlgi Alanları';

  @override
  String get hintHobbies => 'ör. Analog fotoğrafçılık';

  @override
  String get fieldImportantDates => 'Önemli Tarihler';

  @override
  String get hintImportantDates => 'ör. 2026-05-14 — Yıldönümü';

  @override
  String get fieldImportantEvents => 'Önemli Olaylar';

  @override
  String get hintImportantEvents => 'ör. Üniversiteden mezuniyet';

  @override
  String get pickDateTooltip => 'Tarih Seç';

  @override
  String get callDateToday => 'Bugün';

  @override
  String get callDateYesterday => 'Dün';

  @override
  String get selectBirthday => 'Doğum Günü Seç';

  @override
  String get birthdayStoredHint => 'ör. 15041998 veya 1998-04-15';

  @override
  String get saveProfileButton => 'Confidant\'ı Kaydet';

  @override
  String get customAttributesTitle => 'Özel Nitelikler';

  @override
  String get addRowButton => 'Satır Ekle';

  @override
  String get customAttributesEmptyHint =>
      'Dinamik anahtar-değer çiftleri ekleyin (ör. Favori Kahve, Alerjiler, Evcil Hayvan Adı).';

  @override
  String get attributeLabel => 'Nitelik';

  @override
  String get attributeHint => 'ör. Kahve';

  @override
  String get valueLabel => 'Değer';

  @override
  String get valueHint => 'ör. Yulaflı Cortado';

  @override
  String get removeAttributeTooltip => 'Niteliği kaldır';

  @override
  String get addAnotherButton => 'Bir Tane Daha Ekle';

  @override
  String get addToPhonebookTitle => 'Telefon Rehberine Ekle';

  @override
  String get addToPhonebookSubtitle =>
      'Bu kişiyi cihazınızın rehberine de kaydedin';

  @override
  String get phonebookSaveFailed => 'Kişi cihaz rehberine kaydedilemedi.';

  @override
  String profileAndPhonebookSaved(String name) {
    return '$name için Confidant ve telefon kişisi kaydedildi.';
  }

  @override
  String get editProfileButton => 'Düzenle';

  @override
  String get cancelButton => 'İptal';

  @override
  String get deleteButton => 'Sil';

  @override
  String get messageTooltip => 'Mesaj';

  @override
  String importAllContactsButton(int count) {
    return 'Tümünü İçe Aktar ($count)';
  }

  @override
  String importedContactsToast(int count) {
    return '$count Confidant içe aktarıldı.';
  }

  @override
  String get profileSavedGeneric => 'Confidant kaydedildi!';

  @override
  String get profileDeletedGeneric => 'Confidant silindi!';

  @override
  String get profileAndPhonebookSavedGeneric =>
      'Confidant ve telefon kişisi kaydedildi!';

  @override
  String get favoriteAddedToastGeneric => 'Favorilere eklendi!';

  @override
  String get favoriteRemovedToastGeneric => 'Favorilerden çıkarıldı!';

  @override
  String get phoneCopiedToast => 'Telefon numarası kopyalandı!';

  @override
  String get aiModelInstallButton => 'Modeli Yükle';

  @override
  String get aiModelDeleteButton => 'Modeli Sil';

  @override
  String get aiModelInstalledBadge => 'Yüklü';

  @override
  String get aiModelNotInstalledBadge => 'Yüklü Değil';

  @override
  String aiModelInstallingLabel(int percent) {
    return 'Model indiriliyor... %$percent';
  }

  @override
  String aiModelDownloadingDetailedLabel(
    int percent,
    String downloadedMb,
    String totalMb,
  ) {
    return 'İndiriliyor... %$percent ($downloadedMb / $totalMb)';
  }

  @override
  String get aiModelCancelDownloadButton => 'İptal';

  @override
  String get aiModelDownloadCancelledToast =>
      'Model indirme işlemi iptal edildi.';

  @override
  String get wifiWarningTitle => 'Wi-Fi Bağlantısı Yok';

  @override
  String get wifiWarningBody =>
      'Şu anda mobil veri kullanıyorsunuz. Bu yapay zeka modelini indirmek yüksek miktarda veri harcayabilir. Devam etmek istiyor musunuz?';

  @override
  String get wifiWarningConfirm => 'Yine de İndir';

  @override
  String get swapModelDeleteOldTitle => 'Önceki Model Silinsin mi?';

  @override
  String swapModelDeleteOldBody(String oldModel) {
    return 'Depolama alanı açmak için $oldModel modelini silmek ister misiniz?';
  }

  @override
  String get keepOldModelButton => 'İkisini de Tut';

  @override
  String get deleteOldModelButton => 'Eski Modeli Sil';

  @override
  String get aiModelInstalledToast => 'Model yüklendi!';

  @override
  String get aiModelInstallFailedToast => 'Model indirilemedi!';

  @override
  String aiModelInstallFailedWithReasonToast(String reason) {
    return 'Model indirilemedi: $reason';
  }

  @override
  String get aiModelDeletedToast => 'Model silindi!';

  @override
  String get aiModelAlreadyInstalledToast =>
      'Model zaten yüklü — aktif model değiştirildi!';

  @override
  String get chatModelRequiredTitle => 'Yüklü Yapay Zeka Modeli Yok';

  @override
  String chatModelRequiredSubtitle(String modelName) {
    return 'Yerel yapay zeka asistanınızla sohbet etmeden önce lütfen Ayarlar\'dan $modelName modelini yükleyin.';
  }

  @override
  String get chatInstallModelButton => 'Ayarlar\'da Model Yükle';

  @override
  String get memoirTitle => 'Memoir';

  @override
  String get memoirPreviousDateTooltip => 'Önceki tarih';

  @override
  String get memoirNextDateTooltip => 'Sonraki tarih';

  @override
  String get memoirPreviousMonthTooltip => 'Önceki ay';

  @override
  String get memoirNextMonthTooltip => 'Sonraki ay';

  @override
  String get memoirPreviousYearTooltip => 'Önceki yıl';

  @override
  String get memoirNextYearTooltip => 'Sonraki yıl';

  @override
  String get memoirScoreSheetTitle => 'Aylık Puan Tablosu';

  @override
  String get memoirScoreSheetHint =>
      'Okumak için puanlanmış bir güne veya geriye dönük yazmak için boş bir geçmiş güne dokunun.';

  @override
  String get memoirSelectMonthTitle => 'Ay Seç';

  @override
  String get memoirCalendarStartHint => 'Memoir 01.12.2026 tarihinde başlar';

  @override
  String get memoirLegendFilled => 'Puanlandı';

  @override
  String get memoirLegendMissed => 'Boş';

  @override
  String get memoirLegendFuture => 'Gelecek';

  @override
  String memoirMonthStatsFilled(int count) {
    return '$count kayıt';
  }

  @override
  String memoirMonthStatsAverage(int average) {
    return 'Ort. $average/100';
  }

  @override
  String get memoirLockedBadge => 'Kilitli';

  @override
  String get memoirDraftBadge => 'Taslak';

  @override
  String get memoirTodayBadge => 'Bugün';

  @override
  String memoirScoreOutOfHundred(int score) {
    return '$score / 100';
  }

  @override
  String get memoirInteractionsHeading => 'Etkileşimler';

  @override
  String get memoirEmptyDayTitle => 'Memoir kaydınız için hazır';

  @override
  String get memoirEmptyDaySubtitle =>
      'Bugüne dair düşüncelerinizi, anılarınızı ve kişileri kaydedin.';

  @override
  String get memoirOpenScoreSheetTooltip => 'Aylık puan tablosunu aç';

  @override
  String get memoirWriteMode => 'Yaz';

  @override
  String get memoirPreviewMode => 'Önizle';

  @override
  String get memoirEditorHint =>
      'Memoir kaydınızı Markdown ile yazın... **kalın**, *italik* veya bir Confidant etiketlemek için @ kullanın.';

  @override
  String get memoirDraftSaved => 'Kaydedildi';

  @override
  String get memoirDraftSaving => 'Kaydediliyor...';

  @override
  String get memoirPreviewEmptyHint =>
      'Henüz önizlenecek bir içerik yok. Başlamak için Yaz moduna geçin.';

  @override
  String get memoirFmtBoldTooltip => 'Kalın';

  @override
  String get memoirFmtItalicTooltip => 'İtalik';

  @override
  String get memoirFmtHeadingTooltip => 'Başlık';

  @override
  String get memoirFmtBulletTooltip => 'Madde işareti';

  @override
  String get memoirFmtQuoteTooltip => 'Alıntı';

  @override
  String get memoirFmtStrikeTooltip => 'Üstü çizili';

  @override
  String get memoirFmtMentionTooltip => 'Confidant Etiketle';

  @override
  String get memoirShareTooltip => '.md Dışa Aktar / Paylaş';

  @override
  String get memoirShareEmptyToast =>
      'Bu Memoir kaydını dışa aktarmadan önce bir şeyler yazın.';

  @override
  String get memoirShareFailedToast => 'Memoir dosyası paylaşılamadı.';

  @override
  String memoirShareSubject(String date) {
    return 'Memoir — $date';
  }

  @override
  String get memoirFinalizeButton => 'Tamamla';

  @override
  String get memoirFinalizeEmptyToast => 'Tamamlamadan önce bir kayıt yazın.';

  @override
  String get memoirInteractionMapTitle => 'Etkileşim Haritası';

  @override
  String get memoirInteractionMapSubtitle =>
      'İsteğe bağlı — bugün görüştüğünüz kişiler hakkında kısa notlar ekleyin veya doğrudan puanlamaya geçin.';

  @override
  String get memoirInteractionMapEmpty =>
      'Kaydınızda tespit edilen bir Confidant yok. Manuel olarak kişi ekleyebilir veya bu adımı atlayabilirsiniz.';

  @override
  String get memoirInteractionNoteHint =>
      'Bu kişi hakkındaki düşünceleriniz veya notunuz...';

  @override
  String get memoirInteractionConfidantTag => 'Confidant';

  @override
  String get memoirAddPersonButton => 'Kişi Ekle';

  @override
  String get memoirAddPersonDialogTitle => 'Haritaya Kişi Ekle';

  @override
  String get memoirAddPersonCustomHint => 'Veya özel bir isim yazın...';

  @override
  String get memoirAddPersonConfirm => 'Ekle';

  @override
  String get memoirSkipButton => 'Atla';

  @override
  String get memoirContinueButton => 'Devam Et';

  @override
  String get memoirBackButton => 'Geri';

  @override
  String get memoirScoreStepTitle => 'Gününüzü Puanlayın';

  @override
  String get memoirScoreStepSubtitle =>
      'Bu günü değerlendirmek için 0 ile 100 arasında bir tam sayı girin.';

  @override
  String get memoirScoreInputHint => '0–100';

  @override
  String get memoirScoreOutOfSuffix => '/ 100';

  @override
  String get memoirScoreValidationError => '0 ile 100 arasında bir sayı girin.';

  @override
  String get memoirReviewLockButton => 'İncele ve Kilitle';

  @override
  String get memoirLockWarningTitle =>
      'Bu Memoir Kalıcı Olarak Kilitlensin mi?';

  @override
  String get memoirLockWarningBody =>
      'Tamamlandıktan sonra bu günün Memoir kaydı, puanı ve etkileşimleri kalıcı olarak kilitlenir ve düzenlenemez.';

  @override
  String memoirLockSummaryInteractions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kişi notu eklendi',
      one: '1 kişi notu eklendi',
      zero: 'Etkileşim eklenmedi',
    );
    return '$_temp0';
  }

  @override
  String get memoirLockConfirmButton => 'Tamamla ve Kilitle';

  @override
  String get memoirFinalizedToast => 'Memoir tamamlandı ve kilitlendi!';

  @override
  String get memoirReminderTitle => 'Memoir Günlük Hatırlatıcı';

  @override
  String get memoirReminderSubtitle =>
      'Bugünün Memoir kaydı boşsa beni günlük bilgilendir';

  @override
  String get memoirReminderTimeLabel => 'Hatırlatma Saati';

  @override
  String memoirReminderEnabledToast(String time) {
    return 'Memoir hatırlatıcısı $time için ayarlandı.';
  }

  @override
  String get memoirReminderDisabledToast =>
      'Memoir günlük hatırlatıcısı kapatıldı.';

  @override
  String get memoirReminderPermissionDeniedToast =>
      'Bildirim izni reddedildi. Sistem ayarlarından bildirimleri etkinleştirin.';

  @override
  String get memoirReminderNotifChannelName => 'Memoir Hatırlatıcıları';

  @override
  String get memoirReminderNotifChannelDesc =>
      'Günlük Memoir kaydınızı doldurmanız için hatırlatıcılar';

  @override
  String get memoirReminderNotifTitle => 'Memoir zamanı';

  @override
  String get memoirReminderNotifBody =>
      'Bugünün Memoir kaydını henüz doldurmadınız. Gününüzü değerlendirmek ve puanlamak için bir dakikanızı ayırın.';

  @override
  String get memoirMentionSectionFavorites => 'Favoriler';

  @override
  String get memoirMentionSectionAll => 'Confidants';

  @override
  String get memoirMentionPickerHint => 'Bir Confidant etiketle';

  @override
  String get memoirMentionNoMatches => 'Eşleşen Confidant yok';

  @override
  String get memoirTimeLockTitle => 'Memoir Saat Kilidi';

  @override
  String get memoirTimeLockSubtitle =>
      'Bugünün Memoir girişini belirlediğiniz saate kadar kilitleyin';

  @override
  String get memoirTimeLockTimeLabel => 'Açılış Saati';

  @override
  String memoirTimeLockEnabledToast(String time) {
    return 'Memoir her gün $time saatinde açılacak.';
  }

  @override
  String get memoirTimeLockDisabledToast => 'Memoir saat kilidi kapatıldı.';

  @override
  String memoirTimeLockedCardTitle(String time) {
    return 'Memoir $time Saatinde Açılır';
  }

  @override
  String get memoirTimeLockedCardBody =>
      'Bugünün Memoir kaydı değerlendirme saatinize kadar kilitli. Puan tablonuza göz atabilir veya boş geçmiş günleri doldurabilirsiniz.';

  @override
  String memoirTimeLockedCountdownHours(int hours, int minutes) {
    return '$hours sa $minutes dk sonra açılır';
  }

  @override
  String memoirTimeLockedCountdownMinutes(int minutes) {
    return '$minutes dk sonra açılır';
  }

  @override
  String get memoirTimeLockedViewCalendarButton => 'Puan Tablosunu Aç';

  @override
  String get memoirShareSheetTitle => 'Memoir Paylaş';

  @override
  String get memoirShareSheetSubtitle =>
      'Markdown dosyanızı dışa aktarmadan önce gizlemek istediklerinizi seçin.';

  @override
  String get memoirShareHideScoreTitle => 'Puanı gizle';

  @override
  String memoirShareHideScoreSubtitle(int score) {
    return '$score / 100 puanınızı paylaşılan dosyadan çıkar';
  }

  @override
  String get memoirShareNoScoreSubtitle => 'Bu kayıtta henüz puan yok';

  @override
  String get memoirShareHideInteractionsTitle => 'Kişi düşüncelerini gizle';

  @override
  String memoirShareHideInteractionsSubtitle(int count) {
    return '$count kişi hakkındaki düşüncelerinizi çıkar';
  }

  @override
  String get memoirShareNoInteractionsSubtitle =>
      'Bu kayıtta kişi düşüncesi yok';

  @override
  String get memoirShareConfirmButton => 'Markdown Paylaş';

  @override
  String get memoirScheduleTimeLabel => 'Memoir Saati';

  @override
  String get memoirScheduleTimeSubtitle =>
      'Hem günlük hatırlatıcı hem saat kilidi için ortak saat';

  @override
  String memoirScheduleTimeUpdatedToast(String time) {
    return 'Memoir saati $time olarak ayarlandı.';
  }

  @override
  String get modelDownloadNotifChannelName => 'Yapay Zeka Model İndirmeleri';

  @override
  String get modelDownloadNotifChannelDesc =>
      'Yerel yapay zeka modelleri indirilirken ilerleme bildirimleri';

  @override
  String modelDownloadNotifProgressTitle(String model) {
    return '$model indiriliyor';
  }

  @override
  String get modelDownloadNotifStartingBody => 'İndirme başlatılıyor...';

  @override
  String modelDownloadNotifProgressBody(
    int percent,
    String downloaded,
    String total,
  ) {
    return '$percent% • $downloaded / $total';
  }

  @override
  String get modelDownloadNotifCancelAction => 'İptal';

  @override
  String modelDownloadNotifDoneTitle(String model) {
    return '$model hazır';
  }

  @override
  String get modelDownloadNotifDoneBody =>
      'Model yüklendi ve çevrimdışı sohbete hazır.';
}
