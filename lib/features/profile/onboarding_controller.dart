import 'package:flutter/foundation.dart';

import '../../core/format/rupiah_formatter.dart';
import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'consent_gate.dart';

typedef OnboardingOption = ({String value, String label});

const List<OnboardingOption> kOnboardingAgeGroupOptions = <OnboardingOption>[
  (value: '17-18', label: '17–18 tahun'),
  (value: '19-20', label: '19–20 tahun'),
  (value: '21+', label: '21 tahun ke atas'),
];

const List<OnboardingOption> kOnboardingEducationOptions = <OnboardingOption>[
  (value: 'SMA/SMK', label: 'SMA / SMK / Sederajat'),
  (value: 'Mahasiswa', label: 'Mahasiswa (D3 / S1)'),
  (value: 'Lainnya', label: 'Lainnya'),
];

const Set<String> _kCanonicalAgeGroupValues = <String>{'17-18', '19-20', '21+'};

const int _kMaxShortTextLength = 120;

final RegExp _kIsoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Separates initial preflight read failures from ambiguous consent writes.
enum OnboardingConsentSyncState {
  /// Ready for normal submission; no unresolved preflight failure or ambiguous write.
  ready,

  /// Preflight consent verification failed before any consent POST was attempted.
  /// A subsequent authoritative refresh returns to [ready] for normal first submission.
  preflightFailed,

  /// A consent POST ended with an ambiguous outcome (e.g. network drop or 5xx).
  /// Further consent POSTs remain strictly prohibited until an authoritative refresh
  /// confirms all required consents are accepted for [kConsentPolicyVersion].
  ambiguousWrite,
}

DateTime _defaultJakartaNow() =>
    DateTime.now().toUtc().add(const Duration(hours: 7));

String _formatIsoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime? _parseIsoDate(String raw) {
  final match = _kIsoDatePattern.firstMatch(raw.trim());
  if (match == null) {
    return null;
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return null;
  }
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}

class OnboardingController extends ChangeNotifier {
  OnboardingController({
    required this._api,
    required this._consentController,
    DateTime Function()? now,
  }) : _now = now ?? _defaultJakartaNow;

  final SakuvaFinancialApi _api;
  final ConsentGateController _consentController;
  final DateTime Function() _now;

  final Set<String> _recordedConsentTypes = <String>{};

  OnboardingConsentSyncState _consentSyncState =
      OnboardingConsentSyncState.ready;
  bool _hasInitialized = false;
  bool _isSubmittingProfile = false;
  bool _isRefreshingConsent = false;
  bool _isSubmittingPeriod = false;
  bool _profileAndConsentSaved = false;
  FinancialPeriod? _createdPeriod;
  Map<String, String> _validationErrors = const <String, String>{};
  String? _errorMessage;
  String? _infoMessage;
  bool _disposed = false;

  bool get hasInitialized => _hasInitialized;
  OnboardingConsentSyncState get consentSyncState => _consentSyncState;
  bool get hasPreflightFailure =>
      _consentSyncState == OnboardingConsentSyncState.preflightFailed;
  bool get hasAmbiguousConsentWrite =>
      _consentSyncState == OnboardingConsentSyncState.ambiguousWrite;
  bool get isSubmittingProfile => _isSubmittingProfile;
  bool get isRefreshingConsent => _isRefreshingConsent;
  bool get isSubmittingPeriod => _isSubmittingPeriod;
  bool get profileAndConsentSaved =>
      _profileAndConsentSaved || _consentController.isSatisfied;
  FinancialPeriod? get createdPeriod => _createdPeriod;
  Map<String, String> get validationErrors => _validationErrors;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;
  UserProfile? get existingProfile => _consentController.profile;

  /// Default initial period dates for the current Asia/Jakarta calendar month.
  ({String startDate, String endDate}) defaultInitialPeriodDates() {
    final today = _now();
    final start = DateTime.utc(today.year, today.month, 1);
    final end = DateTime.utc(today.year, today.month + 1, 0);
    return (startDate: _formatIsoDate(start), endDate: _formatIsoDate(end));
  }

  /// Synchronizes initial controller state once without issuing any consent POST.
  Future<void> initialize() async {
    if (_disposed || _hasInitialized) {
      return;
    }
    _hasInitialized = true;
    if (_consentController.phase == ConsentLoadPhase.idle) {
      await _consentController.refresh();
      if (_disposed) {
        return;
      }
      if (!_isSnapshotAuthoritative) {
        _consentSyncState = OnboardingConsentSyncState.preflightFailed;
        _errorMessage =
            'Status persetujuan awal belum dapat dimuat. Muat ulang status '
            'persetujuan sebelum menyimpan.';
      }
    } else if (!_isSnapshotAuthoritative &&
        _consentController.phase == ConsentLoadPhase.loaded) {
      _consentSyncState = OnboardingConsentSyncState.preflightFailed;
    }
    _safeNotify();
  }

  bool get _isSnapshotAuthoritative {
    if (_consentController.phase != ConsentLoadPhase.loaded) {
      return false;
    }
    final reason = _consentController.gate.failureReason;
    return reason != ConsentGateFailureReason.apiError &&
        reason != ConsentGateFailureReason.invalidData &&
        reason != ConsentGateFailureReason.truncatedHistory;
  }

  bool _isServerConsentAccepted(String consentType) {
    if (!_isSnapshotAuthoritative) {
      return false;
    }
    final normalizedType = consentType.trim().toLowerCase();
    for (final record in _consentController.consents) {
      if (record.consentType.trim().toLowerCase() == normalizedType) {
        return record.status.trim().toLowerCase() == 'accepted' &&
            record.policyVersion.trim() == kConsentPolicyVersion;
      }
    }
    return false;
  }

  bool _isConsentConfirmedPersisted(String consentType) {
    final normalized = consentType.trim().toLowerCase();
    return _recordedConsentTypes.contains(normalized) ||
        _isServerConsentAccepted(normalized);
  }

  bool _areAllRequiredConsentsConfirmedOnServer({
    required bool requiresGuardian,
  }) {
    if (!_isSnapshotAuthoritative) {
      return false;
    }
    if (!_isServerConsentAccepted('privacy_notice')) {
      return false;
    }
    if (requiresGuardian &&
        !_isServerConsentAccepted('guardian_acknowledgement')) {
      return false;
    }
    return true;
  }

  bool _isAmbiguousConsentError(Object error) {
    if (error is SakuvaApiException) {
      // Definite 4xx client rejections did not commit a consent row.
      if (error.statusCode >= 400 && error.statusCode < 500) {
        return false;
      }
      return true;
    }
    return true;
  }

  /// Validates all profile and consent inputs upfront before any API mutation.
  Map<String, String> validateProfileAndConsent({
    required String displayName,
    required String educationLevel,
    required String ageGroup,
    required bool privacyNoticeAccepted,
    required bool guardianAcknowledgementAccepted,
  }) {
    final errors = <String, String>{};
    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) {
      errors['display_name'] = 'Nama tampilan wajib diisi.';
    } else if (trimmedName.length > _kMaxShortTextLength) {
      errors['display_name'] =
          'Nama tampilan maksimal $_kMaxShortTextLength karakter.';
    }

    final trimmedEducation = educationLevel.trim();
    if (trimmedEducation.isEmpty) {
      errors['education_level'] = 'Jenjang pendidikan wajib dipilih.';
    } else if (trimmedEducation.length > _kMaxShortTextLength) {
      errors['education_level'] =
          'Jenjang pendidikan maksimal $_kMaxShortTextLength karakter.';
    }

    final trimmedAgeGroup = ageGroup.trim();
    if (!_kCanonicalAgeGroupValues.contains(trimmedAgeGroup)) {
      errors['age_group'] = 'Kelompok usia wajib dipilih dari daftar tersedia.';
    }

    if (!privacyNoticeAccepted) {
      errors['privacy_notice'] =
          'Anda perlu menyetujui Pemberitahuan Privasi untuk melanjutkan.';
    }

    if (isUnder18AgeGroup(trimmedAgeGroup) &&
        !guardianAcknowledgementAccepted) {
      errors['guardian_acknowledgement'] =
          'Untuk kelompok usia 17–18 tahun, persetujuan orang tua/wali '
          'wajib dicentang.';
    }

    return errors;
  }

  /// Validates optional initial period inputs upfront before any API mutation.
  Map<String, String> validateInitialPeriod({
    required String name,
    required String startDate,
    required String endDate,
    required String openingBalanceInput,
  }) {
    final errors = <String, String>{};
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      errors['period_name'] = 'Nama periode wajib diisi.';
    } else if (trimmedName.length > _kMaxShortTextLength) {
      errors['period_name'] =
          'Nama periode maksimal $_kMaxShortTextLength karakter.';
    }

    final parsedStart = _parseIsoDate(startDate);
    if (parsedStart == null) {
      errors['period_start_date'] =
          'Tanggal mulai harus berformat YYYY-MM-DD yang valid.';
    }

    final parsedEnd = _parseIsoDate(endDate);
    if (parsedEnd == null) {
      errors['period_end_date'] =
          'Tanggal selesai harus berformat YYYY-MM-DD yang valid.';
    }

    if (parsedStart != null &&
        parsedEnd != null &&
        parsedEnd.isBefore(parsedStart)) {
      errors['period_end_date'] =
          'Tanggal selesai tidak boleh lebih awal dari tanggal mulai.';
    }

    final parsedBalance = RupiahFormatter.parse(
      openingBalanceInput,
      allowZero: true,
    );
    if (parsedBalance == null) {
      errors['opening_balance'] =
          'Saldo awal harus berupa angka Rupiah bulat (minimal Rp0).';
    }

    return errors;
  }

  /// Refresh-only recovery action. Never issues any POST /api/v1/consents call.
  Future<bool> refreshConsentStatus({String? selectedAgeGroup}) async {
    if (_disposed || _isRefreshingConsent || _isSubmittingProfile) {
      return false;
    }

    _isRefreshingConsent = true;
    _errorMessage = null;
    _infoMessage = null;
    _safeNotify();

    try {
      await _consentController.refresh();
      if (_disposed) {
        return false;
      }

      final effectiveAgeGroup =
          selectedAgeGroup ?? _consentController.profile?.ageGroup;
      final requiresGuardian = isUnder18AgeGroup(effectiveAgeGroup);

      if (_consentSyncState == OnboardingConsentSyncState.ambiguousWrite) {
        return _evaluateAmbiguousWriteSnapshot(
          requiresGuardian: requiresGuardian,
        );
      }

      if (!_isSnapshotAuthoritative) {
        _consentSyncState = OnboardingConsentSyncState.preflightFailed;
        _errorMessage =
            'Status persetujuan belum dapat diverifikasi dari server. '
            'Silakan muat ulang kembali saat koneksi stabil.';
        return false;
      }

      _consentSyncState = OnboardingConsentSyncState.ready;
      if (_consentController.profile != null &&
          _areAllRequiredConsentsConfirmedOnServer(
            requiresGuardian: requiresGuardian,
          )) {
        _profileAndConsentSaved = true;
        _infoMessage = 'Profil dan persetujuan Anda sudah tersinkronisasi.';
      } else {
        _infoMessage =
            'Status persetujuan berhasil dimuat. Anda dapat melanjutkan '
            'menyimpan profil dan persetujuan.';
      }
      return true;
    } finally {
      if (!_disposed) {
        _isRefreshingConsent = false;
        _safeNotify();
      }
    }
  }

  Future<bool> submitProfileAndConsent({
    required String displayName,
    required String educationLevel,
    required String ageGroup,
    required bool privacyNoticeAccepted,
    required bool guardianAcknowledgementAccepted,
  }) async {
    if (_disposed || _isSubmittingProfile || _isRefreshingConsent) {
      return false;
    }

    final errors = validateProfileAndConsent(
      displayName: displayName,
      educationLevel: educationLevel,
      ageGroup: ageGroup,
      privacyNoticeAccepted: privacyNoticeAccepted,
      guardianAcknowledgementAccepted: guardianAcknowledgementAccepted,
    );
    if (errors.isNotEmpty) {
      _validationErrors = Map<String, String>.unmodifiable(errors);
      _errorMessage = 'Lengkapi semua kolom wajib dan centang persetujuan.';
      _infoMessage = null;
      _safeNotify();
      return false;
    }

    final trimmedName = displayName.trim();
    final trimmedEducation = educationLevel.trim();
    final trimmedAgeGroup = ageGroup.trim();
    final requiresGuardian = isUnder18AgeGroup(trimmedAgeGroup);

    _isSubmittingProfile = true;
    _validationErrors = const <String, String>{};
    _errorMessage = null;
    _infoMessage = null;
    _safeNotify();

    try {
      // Fail-closed rule: once a consent POST had an ambiguous outcome, never
      // issue another POST blindly; only perform authoritative refresh checks.
      if (_consentSyncState == OnboardingConsentSyncState.ambiguousWrite) {
        await _consentController.refresh();
        if (_disposed) {
          return false;
        }
        return _evaluateAmbiguousWriteSnapshot(
          requiresGuardian: requiresGuardian,
        );
      }

      // Preflight verification before any consent POST. Failure here enters
      // preflightFailed (not ambiguousWrite) so a first-time user is never deadlocked.
      if (!_isSnapshotAuthoritative ||
          _consentSyncState == OnboardingConsentSyncState.preflightFailed) {
        await _consentController.refresh();
        if (_disposed) {
          return false;
        }
        if (!_isSnapshotAuthoritative) {
          _consentSyncState = OnboardingConsentSyncState.preflightFailed;
          _errorMessage =
              'Status persetujuan awal belum dapat diverifikasi. Muat ulang '
              'status persetujuan terlebih dahulu sebelum menyimpan.';
          return false;
        }
        _consentSyncState = OnboardingConsentSyncState.ready;
      }

      try {
        await _api.updateProfile(
          displayName: trimmedName,
          educationLevel: trimmedEducation,
          ageGroup: trimmedAgeGroup,
        );
      } catch (error) {
        if (_disposed) {
          return false;
        }
        _errorMessage =
            'Profil belum berhasil disimpan: ${formatApiErrorMessage(error)}';
        return false;
      }
      if (_disposed) {
        return false;
      }

      final requiredTypes = <String>[
        'privacy_notice',
        if (requiresGuardian) 'guardian_acknowledgement',
      ];

      for (final consentType in requiredTypes) {
        if (_isConsentConfirmedPersisted(consentType)) {
          continue;
        }
        try {
          await _api.recordConsent(
            consentType: consentType,
            status: 'accepted',
            policyVersion: kConsentPolicyVersion,
          );
        } catch (error) {
          if (_disposed) {
            return false;
          }
          if (_isAmbiguousConsentError(error)) {
            _consentSyncState = OnboardingConsentSyncState.ambiguousWrite;
            await _consentController.refresh();
            if (_disposed) {
              return false;
            }
            return _evaluateAmbiguousWriteSnapshot(
              requiresGuardian: requiresGuardian,
            );
          }
          _errorMessage =
              'Persetujuan belum dapat dicatat: ${formatApiErrorMessage(error)}';
          return false;
        }
        if (_disposed) {
          return false;
        }
        _recordedConsentTypes.add(consentType);
      }

      await _consentController.refresh();
      if (_disposed) {
        return false;
      }

      if (_consentController.isSatisfied) {
        _consentSyncState = OnboardingConsentSyncState.ready;
        _profileAndConsentSaved = true;
        _infoMessage =
            'Profil dan persetujuan tersimpan. Anda bisa membuat periode awal '
            'atau langsung menuju Dashboard.';
        return true;
      }

      _errorMessage =
          'Profil dan persetujuan sudah dikirim, tetapi sinkronisasi status '
          'belum lengkap. Gunakan tombol periksa ulang status.';
      return false;
    } finally {
      if (!_disposed) {
        _isSubmittingProfile = false;
        _safeNotify();
      }
    }
  }

  bool _evaluateAmbiguousWriteSnapshot({required bool requiresGuardian}) {
    if (_areAllRequiredConsentsConfirmedOnServer(
      requiresGuardian: requiresGuardian,
    )) {
      _consentSyncState = OnboardingConsentSyncState.ready;
      _profileAndConsentSaved = true;
      _errorMessage = null;
      _infoMessage =
          'Server mengonfirmasi seluruh persetujuan Anda sudah tercatat.';
      return true;
    }

    // Fail closed: the current append-only API cannot guarantee full history
    // completeness or rule out an in-flight commit, so keep ambiguousWrite set.
    _consentSyncState = OnboardingConsentSyncState.ambiguousWrite;
    _errorMessage =
        'Hasil pencatatan persetujuan sebelumnya belum dapat dipastikan oleh '
        'server. Untuk mencegah duplikasi catatan, pengiriman ulang dinonaktifkan '
        'sementara. Gunakan tombol "Periksa Ulang Status Persetujuan".';
    return false;
  }

  Future<bool> createInitialPeriod({
    required String name,
    required String startDate,
    required String endDate,
    required String openingBalanceInput,
  }) async {
    if (_disposed || _isSubmittingPeriod) {
      return false;
    }

    final errors = validateInitialPeriod(
      name: name,
      startDate: startDate,
      endDate: endDate,
      openingBalanceInput: openingBalanceInput,
    );
    if (errors.isNotEmpty) {
      _validationErrors = Map<String, String>.unmodifiable(errors);
      _errorMessage = 'Periksa kembali data periode keuangan awal Anda.';
      _infoMessage = null;
      _safeNotify();
      return false;
    }

    final openingBalance = RupiahFormatter.parse(
      openingBalanceInput,
      allowZero: true,
    )!;

    _isSubmittingPeriod = true;
    _validationErrors = const <String, String>{};
    _errorMessage = null;
    _infoMessage = null;
    _safeNotify();

    try {
      final period = await _api.createPeriod(
        name: name.trim(),
        startDate: startDate.trim(),
        endDate: endDate.trim(),
        openingBalance: openingBalance,
      );
      if (_disposed) {
        return false;
      }
      _createdPeriod = period;
      _infoMessage = 'Periode "${period.name}" berhasil dibuat.';
      return true;
    } catch (error) {
      if (_disposed) {
        return false;
      }
      _errorMessage = formatApiErrorMessage(error);
      return false;
    } finally {
      if (!_disposed) {
        _isSubmittingPeriod = false;
        _safeNotify();
      }
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
