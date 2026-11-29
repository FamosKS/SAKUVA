import 'package:flutter/foundation.dart';

import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';

const String kConsentPolicyVersion = '1.0';
const int kConsentPageSize = 100;
const int kMaxConsentPages = 5;

const Set<String> kUnder18AgeGroups = <String>{'17-18', 'under-18', '<18'};

const String kUnder18PolicyValidationNote =
    'Kebijakan persetujuan pengguna di bawah 18 tahun memerlukan validasi '
    'legal dan institusional sebelum pilot pengguna nyata.';

enum ConsentGateFailureReason {
  profileMissing,
  consentMissing,
  apiError,
  invalidData,
  truncatedHistory,
}

enum ConsentLoadPhase { idle, loading, loaded }

class ConsentGateStatus {
  const ConsentGateStatus({
    required this.isSatisfied,
    required this.profileMissing,
    required this.requiresGuardianAcknowledgement,
    required this.hasAcceptedPrivacyNotice,
    required this.hasAcceptedGuardianAcknowledgement,
    required this.missingConsents,
    required this.failureReason,
    this.requiresInstitutionalLegalValidation = true,
    this.validationNote = kUnder18PolicyValidationNote,
  });

  final bool isSatisfied;
  final bool profileMissing;
  final bool requiresGuardianAcknowledgement;
  final bool hasAcceptedPrivacyNotice;
  final bool hasAcceptedGuardianAcknowledgement;
  final List<String> missingConsents;
  final ConsentGateFailureReason? failureReason;
  final bool requiresInstitutionalLegalValidation;
  final String validationNote;

  factory ConsentGateStatus.failClosed(
    ConsentGateFailureReason reason, {
    UserProfile? profile,
  }) {
    final requiresGuardian = isUnder18AgeGroup(profile?.ageGroup);
    return ConsentGateStatus(
      isSatisfied: false,
      profileMissing: profile == null,
      requiresGuardianAcknowledgement: requiresGuardian,
      hasAcceptedPrivacyNotice: false,
      hasAcceptedGuardianAcknowledgement: false,
      missingConsents: requiresGuardian
          ? const <String>['privacy_notice', 'guardian_acknowledgement']
          : const <String>['privacy_notice'],
      failureReason: reason,
    );
  }
}

final RegExp _isoTimestampPattern = RegExp(
  r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,9}))?(?:Z|([+-])(\d{2}):(\d{2}))$',
);

bool isUnder18AgeGroup(String? ageGroup) {
  if (ageGroup == null) {
    return false;
  }
  return kUnder18AgeGroups.contains(ageGroup.trim().toLowerCase());
}

/// Validates strict ISO-8601 syntax and real calendar values.
/// Used solely for data integrity, never for record ordering.
bool isValidIsoTimestamp(String value) {
  final match = _isoTimestampPattern.firstMatch(value.trim());
  if (match == null) {
    return false;
  }

  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = int.parse(match.group(6)!);

  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return false;
  }
  if (hour > 23 || minute > 59 || second > 59) {
    return false;
  }

  final probe = DateTime.utc(year, month, day);
  if (probe.year != year || probe.month != month || probe.day != day) {
    return false;
  }

  if (match.group(8) != null) {
    final offsetHour = int.parse(match.group(9)!);
    final offsetMinute = int.parse(match.group(10)!);
    if (offsetHour > 23 || offsetMinute > 59) {
      return false;
    }
  }
  return true;
}

bool isValidConsentRecordData(ConsentRecord record) {
  return record.id.trim().isNotEmpty &&
      record.consentType.trim().isNotEmpty &&
      record.status.trim().isNotEmpty &&
      record.policyVersion.trim().isNotEmpty &&
      isValidIsoTimestamp(record.recordedAt);
}

/// Evaluates the fail-closed consent gate per P11-D08.
///
/// Preserves the official backend ordering of `GET /api/v1/consents`
/// (`recorded_at DESC, id DESC`) by taking the first encountered record per
/// normalized `consent_type` without timestamp re-sorting.
ConsentGateStatus evaluateConsentGate(
  UserProfile? profile,
  List<ConsentRecord> consentsInBackendOrder, {
  bool truncated = false,
}) {
  final latestByType = <String, ConsentRecord>{};

  for (final record in consentsInBackendOrder) {
    if (!isValidConsentRecordData(record)) {
      return ConsentGateStatus.failClosed(
        ConsentGateFailureReason.invalidData,
        profile: profile,
      );
    }
    final key = record.consentType.trim().toLowerCase();
    latestByType.putIfAbsent(key, () => record);
  }

  final profileMissing = profile == null;
  final requiresGuardian = isUnder18AgeGroup(profile?.ageGroup);

  final privacyRecord = latestByType['privacy_notice'];
  final guardianRecord = latestByType['guardian_acknowledgement'];

  if (truncated) {
    final privacyUnresolved = privacyRecord == null;
    final guardianUnresolved = requiresGuardian && guardianRecord == null;
    if (privacyUnresolved || guardianUnresolved) {
      return ConsentGateStatus.failClosed(
        ConsentGateFailureReason.truncatedHistory,
        profile: profile,
      );
    }
  }

  final hasAcceptedPrivacy =
      privacyRecord != null &&
      privacyRecord.status.trim().toLowerCase() == 'accepted';
  final hasAcceptedGuardian =
      guardianRecord != null &&
      guardianRecord.status.trim().toLowerCase() == 'accepted';

  final missing = <String>[
    if (!hasAcceptedPrivacy) 'privacy_notice',
    if (requiresGuardian && !hasAcceptedGuardian) 'guardian_acknowledgement',
  ];

  final isSatisfied = !profileMissing && missing.isEmpty;
  final ConsentGateFailureReason? failureReason = isSatisfied
      ? null
      : (profileMissing
            ? ConsentGateFailureReason.profileMissing
            : ConsentGateFailureReason.consentMissing);

  return ConsentGateStatus(
    isSatisfied: isSatisfied,
    profileMissing: profileMissing,
    requiresGuardianAcknowledgement: requiresGuardian,
    hasAcceptedPrivacyNotice: hasAcceptedPrivacy,
    hasAcceptedGuardianAcknowledgement: hasAcceptedGuardian,
    missingConsents: List<String>.unmodifiable(missing),
    failureReason: failureReason,
  );
}

class ConsentGateController extends ChangeNotifier {
  ConsentGateController(this._api);

  final SakuvaFinancialApi _api;

  ConsentLoadPhase _phase = ConsentLoadPhase.idle;
  UserProfile? _profile;
  List<ConsentRecord> _consents = const <ConsentRecord>[];
  ConsentGateStatus _gate = ConsentGateStatus.failClosed(
    ConsentGateFailureReason.profileMissing,
  );
  String? _errorMessage;
  int _requestId = 0;
  bool _disposed = false;

  ConsentLoadPhase get phase => _phase;
  UserProfile? get profile => _profile;
  List<ConsentRecord> get consents => _consents;
  ConsentGateStatus get gate => _gate;
  String? get errorMessage => _errorMessage;
  bool get isSatisfied =>
      _phase == ConsentLoadPhase.loaded && _gate.isSatisfied;

  bool _isStale(int requestId) => _disposed || requestId != _requestId;

  Future<ConsentGateStatus> refresh() async {
    if (_disposed) {
      return _gate;
    }
    final requestId = ++_requestId;
    _phase = ConsentLoadPhase.loading;
    _errorMessage = null;
    _safeNotify();

    UserProfile? profile;
    try {
      profile = await _api.getProfile();
    } on ProfileNotFoundException {
      if (_isStale(requestId)) {
        return _gate;
      }
      profile = null;
    } on InvalidResponseApiException catch (error) {
      if (_isStale(requestId)) {
        return _gate;
      }
      return _finishFailClosed(
        ConsentGateFailureReason.invalidData,
        errorMessage: formatApiErrorMessage(error),
      );
    } catch (error) {
      if (_isStale(requestId)) {
        return _gate;
      }
      return _finishFailClosed(
        ConsentGateFailureReason.apiError,
        errorMessage: formatApiErrorMessage(error),
      );
    }

    if (_isStale(requestId)) {
      return _gate;
    }

    final requiresGuardian = isUnder18AgeGroup(profile?.ageGroup);
    final collected = <ConsentRecord>[];
    final seenTypes = <String>{};
    var truncated = false;

    try {
      for (var page = 1; page <= kMaxConsentPages; page++) {
        final batch = await _api.listConsents(
          page: page,
          pageSize: kConsentPageSize,
        );
        if (_isStale(requestId)) {
          return _gate;
        }
        for (final record in batch) {
          if (!isValidConsentRecordData(record)) {
            return _finishFailClosed(
              ConsentGateFailureReason.invalidData,
              profile: profile,
              consents: collected,
              errorMessage: 'Data riwayat persetujuan tidak valid.',
            );
          }
          collected.add(record);
          seenTypes.add(record.consentType.trim().toLowerCase());
        }

        final resolvedRequired =
            seenTypes.contains('privacy_notice') &&
            (!requiresGuardian ||
                seenTypes.contains('guardian_acknowledgement'));

        if (batch.length < kConsentPageSize || resolvedRequired) {
          break;
        }
        if (page == kMaxConsentPages) {
          truncated = true;
        }
      }
    } on InvalidResponseApiException catch (error) {
      if (_isStale(requestId)) {
        return _gate;
      }
      return _finishFailClosed(
        ConsentGateFailureReason.invalidData,
        profile: profile,
        consents: collected,
        errorMessage: formatApiErrorMessage(error),
      );
    } catch (error) {
      if (_isStale(requestId)) {
        return _gate;
      }
      return _finishFailClosed(
        ConsentGateFailureReason.apiError,
        profile: profile,
        consents: collected,
        errorMessage: formatApiErrorMessage(error),
      );
    }

    if (_isStale(requestId)) {
      return _gate;
    }

    _profile = profile;
    _consents = List<ConsentRecord>.unmodifiable(collected);
    _gate = evaluateConsentGate(profile, collected, truncated: truncated);
    _phase = ConsentLoadPhase.loaded;
    _errorMessage = null;
    _safeNotify();
    return _gate;
  }

  void reset() {
    _requestId += 1;
    if (_disposed) {
      return;
    }
    _phase = ConsentLoadPhase.idle;
    _profile = null;
    _consents = const <ConsentRecord>[];
    _gate = ConsentGateStatus.failClosed(
      ConsentGateFailureReason.profileMissing,
    );
    _errorMessage = null;
    _safeNotify();
  }

  ConsentGateStatus _finishFailClosed(
    ConsentGateFailureReason reason, {
    UserProfile? profile,
    List<ConsentRecord> consents = const <ConsentRecord>[],
    required String errorMessage,
  }) {
    _profile = profile;
    _consents = List<ConsentRecord>.unmodifiable(consents);
    _gate = ConsentGateStatus.failClosed(reason, profile: profile);
    _phase = ConsentLoadPhase.loaded;
    _errorMessage = errorMessage;
    _safeNotify();
    return _gate;
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _requestId += 1;
    super.dispose();
  }
}
