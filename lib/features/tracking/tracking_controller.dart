import 'package:flutter/foundation.dart';

import '../../core/format/rupiah_formatter.dart';
import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';

const int kTrackingPageSize = 100;
const int kMaxReferencePages = 10;
const int kMaxDailySummaryNoteLength = 500;

/// Backend-supported `PUT /api/v1/tracking/days/{date}` statuses.
///
/// `TrackingStatus.dailySummary` is intentionally excluded because it is
/// created exclusively through `POST /api/v1/tracking/days/{date}/summary`.
const List<TrackingStatus> kTrackingPutStatuses = <TrackingStatus>[
  TrackingStatus.complete,
  TrackingStatus.noSpending,
  TrackingStatus.incomplete,
  TrackingStatus.unknown,
];

final RegExp _kIsoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

typedef _PaginatedPeriodsResult = ({
  List<FinancialPeriod> items,
  bool truncated,
});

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
  final parsed = DateTime.utc(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    return null;
  }
  return parsed;
}

bool _isDefinitiveApiRejection(Object error) {
  return error is SakuvaApiException &&
      error.statusCode >= 400 &&
      error.statusCode < 500;
}

bool _matchesSubmittedSummary(
  DailyTracking tracking, {
  required String periodId,
  required int totalAmount,
  required String? note,
}) {
  final summary = tracking.summary;
  if (tracking.status != TrackingStatus.dailySummary || summary == null) {
    return false;
  }
  return summary.periodId == periodId &&
      summary.totalAmount == totalAmount &&
      summary.note == note;
}

class TrackingController extends ChangeNotifier {
  TrackingController({required this._api, DateTime Function()? now})
    : _now = now ?? _defaultJakartaNow {
    _selectedDate = _formatIsoDate(_now());
  }

  final SakuvaFinancialApi _api;
  final DateTime Function() _now;

  bool _hasInitialized = false;
  bool _disposed = false;

  // Domain 2: Selected-date read/view state (governed by _loadRequestId).
  int _loadRequestId = 0;
  late String _selectedDate;
  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  bool _isPeriodsTruncated = false;
  DailyTracking? _tracking;
  bool _noCoveringPeriod = false;
  bool _isLoading = false;
  String? _loadErrorMessage;

  // Domain 1: Single-flight write state (never blocks date navigation/reads).
  bool _isSubmitting = false;

  // Domain 3: Post-mutation feedback & refresh state (scoped to _selectedDate).
  String? _mutationErrorMessage;
  String? _mutationSuccessMessage;
  String? _refreshWarningMessage;
  bool _needsRefresh = false;

  bool get hasInitialized => _hasInitialized;
  String get selectedDate => _selectedDate;
  List<FinancialPeriod> get periods => _periods;
  bool get isPeriodsTruncated => _isPeriodsTruncated;
  DailyTracking? get tracking => _tracking;
  bool get noCoveringPeriod => _noCoveringPeriod;
  bool get isDailySummaryReadOnly =>
      _tracking?.status == TrackingStatus.dailySummary;
  bool get isLoading => _isLoading;
  String? get loadErrorMessage => _loadErrorMessage;

  bool get isSubmitting => _isSubmitting;
  String? get mutationErrorMessage => _mutationErrorMessage;
  String? get mutationSuccessMessage => _mutationSuccessMessage;
  String? get refreshWarningMessage => _refreshWarningMessage;
  bool get needsRefresh => _needsRefresh;

  FinancialPeriod? get coveringPeriod {
    for (final period in _periods) {
      if (period.startDate.compareTo(_selectedDate) <= 0 &&
          _selectedDate.compareTo(period.endDate) <= 0) {
        return period;
      }
    }
    return null;
  }

  String todayJakartaDate() => _formatIsoDate(_now());

  Future<_PaginatedPeriodsResult?> _fetchAllPeriods({
    required bool Function() isStale,
  }) async {
    final collected = <FinancialPeriod>[];
    final seenIds = <String>{};
    var truncated = false;

    for (var page = 1; page <= kMaxReferencePages; page++) {
      final batch = await _api.listPeriods(
        page: page,
        pageSize: kTrackingPageSize,
      );
      if (isStale()) {
        return null;
      }
      for (final period in batch) {
        if (seenIds.add(period.id)) {
          collected.add(period);
        }
      }
      if (batch.length < kTrackingPageSize) {
        truncated = false;
        break;
      }
      if (page == kMaxReferencePages) {
        truncated = true;
      }
    }

    return (
      items: List<FinancialPeriod>.unmodifiable(collected),
      truncated: truncated,
    );
  }

  Future<void> loadInitial() async {
    if (_disposed) {
      return;
    }
    _hasInitialized = true;
    await _loadForSelectedDate();
  }

  /// Navigates to [isoDate] and loads its tracking state.
  ///
  /// Deliberately independent of [_isSubmitting] so a pending write on another
  /// date never blocks date navigation or read lifecycle.
  Future<bool> loadForDate(String isoDate) async {
    if (_disposed) {
      return false;
    }
    final normalized = isoDate.trim();
    if (_parseIsoDate(normalized) == null) {
      _mutationErrorMessage = 'Tanggal harus berformat YYYY-MM-DD yang valid.';
      _mutationSuccessMessage = null;
      _safeNotify();
      return false;
    }

    _selectedDate = normalized;
    _tracking = null;
    _noCoveringPeriod = false;
    _loadErrorMessage = null;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _refreshWarningMessage = null;
    _needsRefresh = false;
    _safeNotify();

    await _loadForSelectedDate();
    return true;
  }

  Future<bool> stepDate(int deltaDays) async {
    final current = _parseIsoDate(_selectedDate) ?? _now();
    final next = current.add(Duration(days: deltaDays));
    return loadForDate(_formatIsoDate(next));
  }

  Future<bool> selectToday() => loadForDate(todayJakartaDate());

  Future<void> refresh() async {
    if (_disposed) {
      return;
    }
    await _loadForSelectedDate();
  }

  Future<void> _loadForSelectedDate() async {
    if (_disposed) {
      return;
    }
    final requestId = ++_loadRequestId;
    final targetDate = _selectedDate;
    _isLoading = true;
    _loadErrorMessage = null;
    _safeNotify();

    bool isStale() => _disposed || requestId != _loadRequestId;

    try {
      final periodsResult = await _fetchAllPeriods(isStale: isStale);
      if (periodsResult == null || isStale()) {
        return;
      }
      _periods = periodsResult.items;
      _isPeriodsTruncated = periodsResult.truncated;

      try {
        final loadedTracking = await _api.getDailyTracking(targetDate);
        if (isStale()) {
          return;
        }
        _tracking = loadedTracking;
        _noCoveringPeriod = false;
        _loadErrorMessage = null;
        _needsRefresh = false;
        _refreshWarningMessage = null;
      } on SakuvaApiException catch (error) {
        if (isStale()) {
          return;
        }
        if (error.statusCode == 404) {
          _tracking = null;
          _noCoveringPeriod = true;
          _loadErrorMessage = null;
          _needsRefresh = false;
          _refreshWarningMessage = null;
        } else {
          _tracking = null;
          _noCoveringPeriod = false;
          _loadErrorMessage = formatApiErrorMessage(error);
        }
      }
    } catch (error) {
      if (isStale()) {
        return;
      }
      _tracking = null;
      _noCoveringPeriod = false;
      _loadErrorMessage = formatApiErrorMessage(error);
    } finally {
      if (!isStale()) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  void _setValidationError(String message) {
    _mutationErrorMessage = message;
    _mutationSuccessMessage = null;
    _refreshWarningMessage = null;
    _needsRefresh = false;
    _safeNotify();
  }

  Future<bool> updateStatus(TrackingStatus status) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    if (status == TrackingStatus.dailySummary) {
      _setValidationError(
        'Status Ringkasan Harian hanya dapat dicatat melalui formulir Ringkasan Harian.',
      );
      return false;
    }
    if (_noCoveringPeriod) {
      _setValidationError(
        'Tanggal ini belum tercakup periode keuangan. Buat periode terlebih dahulu di Pengaturan.',
      );
      return false;
    }
    if (isDailySummaryReadOnly) {
      _setValidationError(
        'Tanggal ini sudah memiliki Ringkasan Harian yang bersifat baca-saja untuk mencegah penghapusan ringkasan.',
      );
      return false;
    }

    // Immutable request snapshot captured before network I/O.
    final targetDate = _selectedDate;
    final targetStatus = status;

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _refreshWarningMessage = null;
    _needsRefresh = false;
    _safeNotify();

    var persisted = false;
    try {
      final updated = await _api.updateDailyTracking(
        trackingDate: targetDate,
        status: targetStatus,
      );
      persisted = true;
      if (_disposed) {
        return true;
      }
      if (_selectedDate == targetDate) {
        _loadRequestId += 1;
        _isLoading = false;
        _tracking = updated;
        _noCoveringPeriod = false;
        _loadErrorMessage = null;
        _mutationSuccessMessage =
            'Status harian tanggal $targetDate berhasil diperbarui.';
        _mutationErrorMessage = null;
        _needsRefresh = false;
        _refreshWarningMessage = null;
      }
      return true;
    } catch (error) {
      if (persisted) {
        return true;
      }
      if (_disposed) {
        return false;
      }
      if (_selectedDate == targetDate) {
        _mutationErrorMessage = formatApiErrorMessage(error);
        _mutationSuccessMessage = null;
      }
      return false;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        _safeNotify();
      }
    }
  }

  Future<bool> recordDailySummary({
    required String totalAmountInput,
    String? note,
  }) async {
    if (_disposed || _isSubmitting) {
      return false;
    }
    final period = coveringPeriod;
    if (_noCoveringPeriod || period == null) {
      _setValidationError(
        'Tanggal ini belum tercakup periode keuangan. Buat periode terlebih dahulu di Pengaturan.',
      );
      return false;
    }
    if (isDailySummaryReadOnly) {
      _setValidationError(
        'Ringkasan harian untuk tanggal ini sudah tercatat dan bersifat baca-saja.',
      );
      return false;
    }

    final amount = RupiahFormatter.parse(totalAmountInput);
    if (amount == null) {
      _setValidationError(
        'Masukkan total pengeluaran harian berupa angka Rupiah bulat lebih dari Rp0.',
      );
      return false;
    }

    final trimmedNote = note?.trim();
    final normalizedNote = (trimmedNote == null || trimmedNote.isEmpty)
        ? null
        : trimmedNote;
    if (normalizedNote != null &&
        normalizedNote.length > kMaxDailySummaryNoteLength) {
      _setValidationError(
        'Catatan maksimal $kMaxDailySummaryNoteLength karakter.',
      );
      return false;
    }

    // Immutable request snapshot captured before network I/O.
    final targetDate = _selectedDate;
    final targetPeriodId = period.id;
    final targetAmount = amount;
    final targetNote = normalizedNote;

    _isSubmitting = true;
    _mutationErrorMessage = null;
    _mutationSuccessMessage = null;
    _refreshWarningMessage = null;
    _needsRefresh = false;
    _safeNotify();

    var persisted = false;
    try {
      await _api.createDailySummary(
        trackingDate: targetDate,
        periodId: targetPeriodId,
        totalAmount: targetAmount,
        note: targetNote,
      );
      persisted = true;
      if (_disposed || _selectedDate != targetDate) {
        return true;
      }

      // Invalidate older in-flight reads for targetDate BEFORE follow-up GET so
      // stale pre-POST responses cannot temporarily overwrite the UI.
      final syncRequestId = ++_loadRequestId;
      _isLoading = false;
      _mutationSuccessMessage =
          'Ringkasan harian tanggal $targetDate berhasil disimpan.';
      _mutationErrorMessage = null;
      _safeNotify();

      try {
        final synced = await _api.getDailyTracking(targetDate);
        if (_disposed ||
            _selectedDate != targetDate ||
            _loadRequestId != syncRequestId) {
          return true;
        }
        _tracking = synced;
        _noCoveringPeriod = false;
        _loadErrorMessage = null;
        _needsRefresh = false;
        _refreshWarningMessage = null;
        return true;
      } catch (_) {
        if (_disposed ||
            _selectedDate != targetDate ||
            _loadRequestId != syncRequestId) {
          return true;
        }
        _needsRefresh = true;
        _refreshWarningMessage =
            'Ringkasan harian tanggal $targetDate sudah tersimpan, tetapi tampilan gagal dimuat ulang. Tekan "Muat Ulang" untuk menyegarkan data tanpa mengirim ulang.';
        _mutationErrorMessage = null;
        return true;
      }
    } catch (error) {
      if (persisted) {
        return true;
      }
      if (_disposed) {
        return false;
      }

      // Outcome 1A: Definitive 4xx API rejection (definitively not persisted).
      if (_isDefinitiveApiRejection(error)) {
        if (_selectedDate == targetDate) {
          _mutationErrorMessage = formatApiErrorMessage(error);
          _mutationSuccessMessage = null;
        }
        return false;
      }

      // Outcome 1B: Ambiguous outcome (5xx, transport drop, invalid envelope).
      // Never auto-retry POST; reconcile with at most one read-only GET when
      // still viewing targetDate.
      if (_selectedDate != targetDate) {
        return false;
      }

      final preReconLoadId = _loadRequestId;
      try {
        final reconciled = await _api.getDailyTracking(targetDate);
        final matched = _matchesSubmittedSummary(
          reconciled,
          periodId: targetPeriodId,
          totalAmount: targetAmount,
          note: targetNote,
        );
        if (_disposed ||
            _selectedDate != targetDate ||
            _loadRequestId != preReconLoadId) {
          return matched;
        }

        _loadRequestId += 1;
        _isLoading = false;
        _tracking = reconciled;
        _noCoveringPeriod = false;
        _loadErrorMessage = null;

        if (matched) {
          _mutationSuccessMessage =
              'Ringkasan harian tanggal $targetDate sudah tercatat di server.';
          _mutationErrorMessage = null;
          _needsRefresh = false;
          _refreshWarningMessage = null;
          return true;
        }

        if (reconciled.status == TrackingStatus.dailySummary) {
          _mutationSuccessMessage = null;
          _mutationErrorMessage = null;
          _needsRefresh = false;
          _refreshWarningMessage =
              'Ringkasan harian berbeda sudah tercatat di server untuk tanggal $targetDate. Periksa ringkasan yang ditampilkan sebelum mengambil tindakan.';
          return false;
        }

        _mutationSuccessMessage = null;
        _needsRefresh = false;
        _refreshWarningMessage = null;
        _mutationErrorMessage =
            'Ringkasan harian tanggal $targetDate belum tersimpan di server. Periksa kembali lalu coba lagi.';
        return false;
      } catch (_) {
        if (_disposed ||
            _selectedDate != targetDate ||
            _loadRequestId != preReconLoadId) {
          return false;
        }
        _mutationSuccessMessage = null;
        _mutationErrorMessage = null;
        _needsRefresh = true;
        _refreshWarningMessage =
            'Status penyimpanan ringkasan harian tanggal $targetDate belum dapat dipastikan karena kendala koneksi atau server. Tekan "Muat Ulang" terlebih dahulu untuk memeriksa data sebelum mencoba lagi.';
        return false;
      }
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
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
    _loadRequestId += 1;
    super.dispose();
  }
}
