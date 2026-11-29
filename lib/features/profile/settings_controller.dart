import 'package:flutter/foundation.dart';

import '../../core/format/rupiah_formatter.dart';
import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'consent_gate.dart';
import 'onboarding_controller.dart';

const int kSettingsPageSize = 100;
const int kMaxReferencePages = 10;
const int kMaxProfileOrPeriodNameLength = 120;
const int kMaxCategoryNameLength = 100;

const List<String> kSettingsPeriodStatuses = <String>[
  'ACTIVE',
  'CLOSED',
  'ARCHIVED',
];

final RegExp _kIsoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

typedef _PaginatedResult<T> = ({List<T> items, bool truncated});

enum _ListLoadOutcome { succeeded, failed, superseded }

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
  final parsed = DateTime.utc(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    return null;
  }
  return parsed;
}

bool _isCanonicalEducationLevel(String value) =>
    kOnboardingEducationOptions.any((option) => option.value == value);

bool _isCanonicalAgeGroup(String value) =>
    kOnboardingAgeGroupOptions.any((option) => option.value == value);

class SettingsController extends ChangeNotifier {
  SettingsController({required this._api, required this._consentController});

  final SakuvaFinancialApi _api;
  final ConsentGateController _consentController;

  bool _hasInitialized = false;
  bool _disposed = false;

  // Independent monotonic read-generation counters per read stream.
  int _profileLoadId = 0;
  int _periodsLoadId = 0;
  int _categoriesLoadId = 0;

  // Profile stream
  UserProfile? _profile;
  bool _isLoadingProfile = false;
  String? _profileErrorMessage;

  // Periods stream
  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  bool _isPeriodsTruncated = false;
  bool _isPeriodsStale = false;
  bool _isLoadingPeriods = false;
  String? _periodsErrorMessage;

  // Categories stream
  List<FinancialCategory> _categories = const <FinancialCategory>[];
  bool _isCategoriesTruncated = false;
  bool _isCategoriesStale = false;
  bool _isLoadingCategories = false;
  String? _categoriesErrorMessage;

  // Single-flight mutation and post-mutation refresh state
  bool _isSubmitting = false;
  bool _isRetryingConsentRefresh = false;
  String? _mutationErrorMessage;
  String? _mutationSuccessMessage;
  String? _refreshWarningMessage;
  bool _needsConsentRefresh = false;
  bool _needsPeriodsRefresh = false;
  bool _needsCategoriesRefresh = false;
  bool _requiresGuardianOnboarding = false;

  bool get hasInitialized => _hasInitialized;

  UserProfile? get profile => _profile;
  bool get isLoadingProfile => _isLoadingProfile;
  String? get profileErrorMessage => _profileErrorMessage;

  List<FinancialPeriod> get periods => _periods;
  bool get isPeriodsTruncated => _isPeriodsTruncated;
  bool get isPeriodsStale => _isPeriodsStale;
  bool get isLoadingPeriods => _isLoadingPeriods;
  String? get periodsErrorMessage => _periodsErrorMessage;

  List<FinancialCategory> get categories => _categories;
  bool get isCategoriesTruncated => _isCategoriesTruncated;
  bool get isCategoriesStale => _isCategoriesStale;
  bool get isLoadingCategories => _isLoadingCategories;
  String? get categoriesErrorMessage => _categoriesErrorMessage;

  bool get hasTruncatedData => _isPeriodsTruncated || _isCategoriesTruncated;

  bool get isSubmitting => _isSubmitting;
  bool get isRetryingConsentRefresh => _isRetryingConsentRefresh;
  String? get mutationErrorMessage => _mutationErrorMessage;
  String? get mutationSuccessMessage => _mutationSuccessMessage;
  String? get refreshWarningMessage => _refreshWarningMessage;
  bool get needsConsentRefresh => _needsConsentRefresh;
  bool get needsPeriodsRefresh => _needsPeriodsRefresh;
  bool get needsCategoriesRefresh => _needsCategoriesRefresh;
  bool get needsRefresh =>
      _needsConsentRefresh || _needsPeriodsRefresh || _needsCategoriesRefresh;
  bool get requiresGuardianOnboarding => _requiresGuardianOnboarding;
  bool get hasAcceptedGuardianAcknowledgement =>
      _consentController.gate.hasAcceptedGuardianAcknowledgement;

  Future<_PaginatedResult<T>?> _fetchAllPages<T>({
    required Future<List<T>> Function(int page) fetchPage,
    required String Function(T item) keyOf,
    required bool Function() isStale,
  }) async {
    final collected = <T>[];
    final seenKeys = <String>{};
    var truncated = false;

    for (var page = 1; page <= kMaxReferencePages; page++) {
      final batch = await fetchPage(page);
      if (isStale()) {
        return null;
      }
      for (final item in batch) {
        if (seenKeys.add(keyOf(item))) {
          collected.add(item);
        }
      }
      if (batch.length < kSettingsPageSize) {
        truncated = false;
        break;
      }
      if (page == kMaxReferencePages) {
        truncated = true;
      }
    }

    return (items: List<T>.unmodifiable(collected), truncated: truncated);
  }

  Future<void> loadInitial() async {
    if (_disposed) {
      return;
    }
    _hasInitialized = true;
    await Future.wait<void>(<Future<void>>[
      loadProfile(),
      loadPeriods(),
      loadCategories(),
    ]);
  }

  Future<void> refresh() async {
    if (_disposed) {
      return;
    }
    await Future.wait<void>(<Future<void>>[
      loadProfile(),
      loadPeriods(),
      loadCategories(),
    ]);
  }

  Future<bool> loadProfile() async {
    if (_disposed) {
      return false;
    }
    final requestId = ++_profileLoadId;
    _isLoadingProfile = true;
    _profileErrorMessage = null;
    _safeNotify();

    bool isStale() => _disposed || requestId != _profileLoadId;

    try {
      final loaded = await _api.getProfile();
      if (isStale()) {
        return false;
      }
      _profile = loaded;
      return true;
    } catch (error) {
      if (isStale()) {
        return false;
      }
      _profileErrorMessage = formatApiErrorMessage(error);
      return false;
    } finally {
      if (!isStale()) {
        _isLoadingProfile = false;
        _safeNotify();
      }
    }
  }

  /// Independently loads/retries financial periods without reloading profile
  /// or categories. Retains prior snapshot and explicit stale indicator until
  /// the full paginated fetch succeeds atomically.
  Future<bool> loadPeriods() async {
    final outcome = await _loadPeriodsInternal();
    return outcome == _ListLoadOutcome.succeeded;
  }

  Future<_ListLoadOutcome> _loadPeriodsInternal() async {
    if (_disposed) {
      return _ListLoadOutcome.superseded;
    }
    final requestId = ++_periodsLoadId;
    _isLoadingPeriods = true;
    _safeNotify();

    bool isStale() => _disposed || requestId != _periodsLoadId;

    try {
      final result = await _fetchAllPages<FinancialPeriod>(
        fetchPage: (page) =>
            _api.listPeriods(page: page, pageSize: kSettingsPageSize),
        keyOf: (period) => period.id,
        isStale: isStale,
      );
      if (result == null || isStale()) {
        return _ListLoadOutcome.superseded;
      }

      _periods = result.items;
      _isPeriodsTruncated = result.truncated;
      _isPeriodsStale = false;
      _periodsErrorMessage = null;
      _needsPeriodsRefresh = false;
      if (!needsRefresh) {
        _refreshWarningMessage = null;
      }
      return _ListLoadOutcome.succeeded;
    } catch (error) {
      if (isStale()) {
        return _ListLoadOutcome.superseded;
      }
      // Fail closed: never commit partial pages; mark any retained snapshot stale.
      _isPeriodsStale = _periods.isNotEmpty;
      _periodsErrorMessage = formatApiErrorMessage(error);
      return _ListLoadOutcome.failed;
    } finally {
      if (!isStale()) {
        _isLoadingPeriods = false;
        _safeNotify();
      }
    }
  }

  /// Independently loads/retries transaction categories without reloading
  /// profile or periods. Retains prior snapshot and explicit stale indicator
  /// until the full paginated fetch succeeds atomically.
  Future<bool> loadCategories() async {
    final outcome = await _loadCategoriesInternal();
    return outcome == _ListLoadOutcome.succeeded;
  }

  Future<_ListLoadOutcome> _loadCategoriesInternal() async {
    if (_disposed) {
      return _ListLoadOutcome.superseded;
    }
    final requestId = ++_categoriesLoadId;
    _isLoadingCategories = true;
    _safeNotify();

    bool isStale() => _disposed || requestId != _categoriesLoadId;

    try {
      final result = await _fetchAllPages<FinancialCategory>(
        fetchPage: (page) =>
            _api.listCategories(page: page, pageSize: kSettingsPageSize),
        keyOf: (category) => category.id,
        isStale: isStale,
      );
      if (result == null || isStale()) {
        return _ListLoadOutcome.superseded;
      }

      _categories = result.items;
      _isCategoriesTruncated = result.truncated;
      _isCategoriesStale = false;
      _categoriesErrorMessage = null;
      _needsCategoriesRefresh = false;
      if (!needsRefresh) {
        _refreshWarningMessage = null;
      }
      return _ListLoadOutcome.succeeded;
    } catch (error) {
      if (isStale()) {
        return _ListLoadOutcome.superseded;
      }
      // Fail closed: never commit partial pages; mark any retained snapshot stale.
      _isCategoriesStale = _categories.isNotEmpty;
      _categoriesErrorMessage = formatApiErrorMessage(error);
      return _ListLoadOutcome.failed;
    } finally {
      if (!isStale()) {
        _isLoadingCategories = false;
        _safeNotify();
      }
    }
  }

  void _setValidationError(String message) {
    _mutationErrorMessage = message;
    _mutationSuccessMessage = null;
    _safeNotify();
  }

  /// Updates the user profile and unconditionally triggers app-scoped
  /// [ConsentGateController.refresh] after every confirmed `200 PUT /profile`
  /// — even when this [SettingsController] was disposed while `PUT` was pending.
  Future<bool> updateProfile({
    required String displayName,
    required String educationLevel,
    required String ageGroup,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }

    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty ||
        trimmedName.length > kMaxProfileOrPeriodNameLength) {
      _setValidationError(
        'Nama tampilan wajib diisi (maksimal $kMaxProfileOrPeriodNameLength karakter).',
      );
      return false;
    }

    final trimmedEducation = educationLevel.trim();
    if (!_isCanonicalEducationLevel(trimmedEducation)) {
      _setValidationError(
        'Jenjang pendidikan wajib dipilih dari daftar yang tersedia.',
      );
      return false;
    }

    final trimmedAgeGroup = ageGroup.trim();
    if (!_isCanonicalAgeGroup(trimmedAgeGroup)) {
      _setValidationError(
        'Kelompok usia wajib dipilih dari daftar yang tersedia.',
      );
      return false;
    }

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _needsConsentRefresh = false;
    _requiresGuardianOnboarding = false;
    if (!needsRefresh) {
      _refreshWarningMessage = null;
    }
    _safeNotify();

    var persisted = false;
    UserProfile? updatedProfile;
    try {
      updatedProfile = await _api.updateProfile(
        displayName: trimmedName,
        educationLevel: trimmedEducation,
        ageGroup: trimmedAgeGroup,
      );
      persisted = true;
    } catch (error) {
      if (_disposed) {
        return false;
      }
      _mutationErrorMessage = formatApiErrorMessage(error);
      _mutationSuccessMessage = null;
      return false;
    } finally {
      if (!persisted && !_disposed) {
        _isSubmitting = false;
        _safeNotify();
      }
    }

    // Revision 4 mandatory security invariant: ALWAYS refresh app-scoped
    // ConsentGateController after a confirmed 200 PUT /profile, even if this
    // SettingsController has already been disposed.
    final gateStatus = await _consentController.refresh();
    if (_disposed) {
      return true;
    }

    try {
      _profileLoadId += 1;
      _isLoadingProfile = false;
      _profile = updatedProfile;
      _profileErrorMessage = null;
      _mutationErrorMessage = null;

      if (_consentController.isSatisfied) {
        _requiresGuardianOnboarding = false;
        _needsConsentRefresh = false;
        if (!needsRefresh) {
          _refreshWarningMessage = null;
        }
        _mutationSuccessMessage = 'Profil berhasil diperbarui.';
      } else if (gateStatus.failureReason ==
          ConsentGateFailureReason.consentMissing) {
        _requiresGuardianOnboarding = true;
        _needsConsentRefresh = false;
        if (!needsRefresh) {
          _refreshWarningMessage = null;
        }
        _mutationSuccessMessage = 'Profil berhasil diperbarui. Kelompok usia 17–18 tahun memerlukan persetujuan orang tua/wali di halaman Onboarding.';
      } else {
        // Clarification 2: Profile persistence succeeded; consent remains
        // fail-closed while Settings surfaces a descriptive refresh warning.
        _requiresGuardianOnboarding = false;
        _needsConsentRefresh = true;
        _mutationSuccessMessage = 'Profil berhasil disimpan di server.';
        _refreshWarningMessage = 'Profil Anda sudah tersimpan, tetapi verifikasi ulang status persetujuan gagal. Coba verifikasi ulang status persetujuan tanpa menyimpan ulang profil.';
      }
      return true;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        _safeNotify();
      }
    }
  }

  /// Retries ONLY app-scoped [ConsentGateController.refresh] with zero
  /// `PUT /api/v1/profile` requests and zero unrelated section reloads.
  ///
  /// Returns `true` strictly when consent is verified as satisfied
  /// ([ConsentGateController.isSatisfied]); returns `false` for both
  /// `consentMissing` (fail-closed, onboarding required) and refresh errors
  /// (`apiError`, `invalidData`, `truncatedHistory`).
  Future<bool> retryConsentRefresh() async {
    if (_disposed || _isSubmitting || _isRetryingConsentRefresh) {
      return false;
    }

    _isRetryingConsentRefresh = true;
    _safeNotify();

    try {
      final gateStatus = await _consentController.refresh();
      if (_disposed) {
        return false;
      }

      if (_consentController.isSatisfied) {
        _requiresGuardianOnboarding = false;
        _needsConsentRefresh = false;
        _mutationErrorMessage = null;
        if (!needsRefresh) {
          _refreshWarningMessage = null;
        }
        _mutationSuccessMessage = 'Status persetujuan berhasil diverifikasi.';
        return true;
      }

      if (gateStatus.failureReason == ConsentGateFailureReason.consentMissing) {
        // Distinct from satisfied consent: keep fail-closed and surface
        // outstanding guardian-consent requirement without misleading success.
        _requiresGuardianOnboarding = true;
        _needsConsentRefresh = false;
        _mutationSuccessMessage = null;
        _mutationErrorMessage = null;
        if (!needsRefresh) {
          _refreshWarningMessage = null;
        }
        return false;
      }

      _requiresGuardianOnboarding = false;
      _needsConsentRefresh = true;
      _mutationErrorMessage = null;
      _refreshWarningMessage = 'Profil Anda sudah tersimpan, tetapi verifikasi ulang status persetujuan masih gagal. Periksa koneksi Anda lalu coba lagi tanpa menyimpan ulang profil.';
      return false;
    } finally {
      if (!_disposed) {
        _isRetryingConsentRefresh = false;
        _safeNotify();
      }
    }
  }

  String? _validatePeriodInputs({
    required String name,
    required String startDate,
    required String endDate,
    required String openingBalanceInput,
    String? status,
  }) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty ||
        trimmedName.length > kMaxProfileOrPeriodNameLength) {
      return 'Nama periode wajib diisi (maksimal $kMaxProfileOrPeriodNameLength karakter).';
    }
    final parsedStart = _parseIsoDate(startDate);
    if (parsedStart == null) {
      return 'Tanggal mulai harus berformat YYYY-MM-DD yang valid.';
    }
    final parsedEnd = _parseIsoDate(endDate);
    if (parsedEnd == null) {
      return 'Tanggal selesai harus berformat YYYY-MM-DD yang valid.';
    }
    if (parsedEnd.isBefore(parsedStart)) {
      return 'Tanggal selesai tidak boleh lebih awal dari tanggal mulai.';
    }
    final parsedBalance = RupiahFormatter.parse(
      openingBalanceInput,
      allowZero: true,
      allowNegative: false,
    );
    if (parsedBalance == null) {
      return 'Saldo awal harus berupa angka Rupiah bulat minimal Rp0.';
    }
    if (status != null) {
      final normalizedStatus = status.trim().toUpperCase();
      if (!kSettingsPeriodStatuses.contains(normalizedStatus)) {
        return 'Status periode harus ACTIVE, CLOSED, atau ARCHIVED.';
      }
    }
    return null;
  }

  Future<bool> _runPeriodsMutation({
    required Future<void> Function() action,
    required String successMessage,
    String? Function(Object error)? customErrorMapper,
  }) async {
    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _needsPeriodsRefresh = false;
    if (!needsRefresh) {
      _refreshWarningMessage = null;
    }
    _safeNotify();

    var persisted = false;
    try {
      await action();
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = successMessage;
      _periodsLoadId += 1;
      final outcome = await _loadPeriodsInternal();
      if (_disposed) {
        return true;
      }
      if (outcome == _ListLoadOutcome.failed) {
        _needsPeriodsRefresh = true;
        _refreshWarningMessage = 'Perubahan periode sudah tersimpan di server, tetapi daftar periode gagal dimuat ulang. Coba muat ulang daftar periode.';
        _mutationErrorMessage = null;
      }
      return true;
    } catch (error) {
      if (persisted) {
        if (!_disposed) {
          _needsPeriodsRefresh = true;
          _refreshWarningMessage = 'Perubahan periode sudah tersimpan di server, tetapi daftar periode gagal dimuat ulang. Coba muat ulang daftar periode.';
          _mutationErrorMessage = null;
        }
        return true;
      }
      if (_disposed) {
        return false;
      }
      _mutationErrorMessage =
          customErrorMapper?.call(error) ?? formatApiErrorMessage(error);
      return false;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        _safeNotify();
      }
    }
  }

  Future<bool> createPeriod({
    required String name,
    required String startDate,
    required String endDate,
    required String openingBalanceInput,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final error = _validatePeriodInputs(
      name: name,
      startDate: startDate,
      endDate: endDate,
      openingBalanceInput: openingBalanceInput,
    );
    if (error != null) {
      _setValidationError(error);
      return false;
    }

    final openingBalance = RupiahFormatter.parse(
      openingBalanceInput,
      allowZero: true,
      allowNegative: false,
    )!;

    return _runPeriodsMutation(
      action: () => _api.createPeriod(
        name: name.trim(),
        startDate: startDate.trim(),
        endDate: endDate.trim(),
        openingBalance: openingBalance,
      ),
      successMessage: 'Periode keuangan berhasil ditambahkan.',
    );
  }

  Future<bool> updatePeriod({
    required String periodId,
    required String name,
    required String startDate,
    required String endDate,
    required String openingBalanceInput,
    String? status,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final normalizedId = periodId.trim();
    if (normalizedId.isEmpty) {
      _setValidationError('Periode yang dipilih tidak valid.');
      return false;
    }
    final error = _validatePeriodInputs(
      name: name,
      startDate: startDate,
      endDate: endDate,
      openingBalanceInput: openingBalanceInput,
      status: status,
    );
    if (error != null) {
      _setValidationError(error);
      return false;
    }

    final openingBalance = RupiahFormatter.parse(
      openingBalanceInput,
      allowZero: true,
      allowNegative: false,
    )!;
    final normalizedStatus = status?.trim().toUpperCase();

    return _runPeriodsMutation(
      action: () => _api.updatePeriod(
        periodId: normalizedId,
        name: name.trim(),
        startDate: startDate.trim(),
        endDate: endDate.trim(),
        openingBalance: openingBalance,
        status: normalizedStatus,
      ),
      successMessage: 'Periode keuangan berhasil diperbarui.',
    );
  }

  Future<bool> deletePeriod(String periodId) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final normalizedId = periodId.trim();
    if (normalizedId.isEmpty) {
      _setValidationError('Periode yang dipilih tidak valid.');
      return false;
    }

    return _runPeriodsMutation(
      action: () => _api.deletePeriod(normalizedId),
      successMessage: 'Periode keuangan berhasil dihapus.',
      customErrorMapper: (error) {
        if (error is SakuvaApiException && error.statusCode == 422) {
          return 'Periode ini tidak dapat dihapus karena masih memiliki data transaksi, anggaran, atau tracking terkait. Ubah status periode menjadi CLOSED atau ARCHIVED sebagai gantinya.';
        }
        return null;
      },
    );
  }

  Future<bool> _runCategoriesMutation({
    required Future<void> Function() action,
    required String successMessage,
  }) async {
    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _needsCategoriesRefresh = false;
    if (!needsRefresh) {
      _refreshWarningMessage = null;
    }
    _safeNotify();

    var persisted = false;
    try {
      await action();
      persisted = true;
      if (_disposed) {
        return true;
      }
      _mutationSuccessMessage = successMessage;
      _categoriesLoadId += 1;
      final outcome = await _loadCategoriesInternal();
      if (_disposed) {
        return true;
      }
      if (outcome == _ListLoadOutcome.failed) {
        _needsCategoriesRefresh = true;
        _refreshWarningMessage = 'Perubahan kategori sudah tersimpan di server, tetapi daftar kategori gagal dimuat ulang. Coba muat ulang daftar kategori.';
        _mutationErrorMessage = null;
      }
      return true;
    } catch (error) {
      if (persisted) {
        if (!_disposed) {
          _needsCategoriesRefresh = true;
          _refreshWarningMessage = 'Perubahan kategori sudah tersimpan di server, tetapi daftar kategori gagal dimuat ulang. Coba muat ulang daftar kategori.';
          _mutationErrorMessage = null;
        }
        return true;
      }
      if (_disposed) {
        return false;
      }
      if (error is SakuvaApiException && error.statusCode == 403) {
        _mutationErrorMessage =
            'Kategori bawaan sistem tidak dapat diubah atau dinonaktifkan.';
      } else {
        _mutationErrorMessage = formatApiErrorMessage(error);
      }
      return false;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        _safeNotify();
      }
    }
  }

  Future<bool> createCategory({
    required String name,
    required CategoryTransactionType transactionType,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > kMaxCategoryNameLength) {
      _setValidationError(
        'Nama kategori wajib diisi (maksimal $kMaxCategoryNameLength karakter).',
      );
      return false;
    }

    return _runCategoriesMutation(
      action: () => _api.createCategory(
        name: trimmedName,
        transactionType: transactionType,
      ),
      successMessage: 'Kategori berhasil ditambahkan.',
    );
  }

  Future<bool> updateCategory({
    required String categoryId,
    required String name,
    required CategoryTransactionType transactionType,
    bool? isActive,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final normalizedId = categoryId.trim();
    if (normalizedId.isEmpty) {
      _setValidationError('Kategori yang dipilih tidak valid.');
      return false;
    }
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > kMaxCategoryNameLength) {
      _setValidationError(
        'Nama kategori wajib diisi (maksimal $kMaxCategoryNameLength karakter).',
      );
      return false;
    }

    return _runCategoriesMutation(
      action: () => _api.updateCategory(
        categoryId: normalizedId,
        name: trimmedName,
        transactionType: transactionType,
        isActive: isActive,
      ),
      successMessage: 'Kategori berhasil diperbarui.',
    );
  }

  Future<bool> deactivateCategory(String categoryId) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final normalizedId = categoryId.trim();
    if (normalizedId.isEmpty) {
      _setValidationError('Kategori yang dipilih tidak valid.');
      return false;
    }

    return _runCategoriesMutation(
      action: () => _api.deleteCategory(normalizedId),
      successMessage: 'Kategori berhasil dinonaktifkan.',
    );
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _profileLoadId += 1;
    _periodsLoadId += 1;
    _categoriesLoadId += 1;
    super.dispose();
  }
}
