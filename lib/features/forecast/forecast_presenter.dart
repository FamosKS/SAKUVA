import '../../core/format/rupiah_formatter.dart';
import '../financial/models/financial_models.dart';

const int kMinConfirmedDaysPerWindow = 5;

enum ForecastVisualTone { primary, secondary, tertiary, neutral }

class ForecastDataQualityMeta {
  const ForecastDataQualityMeta({
    required this.label,
    required this.description,
    required this.tone,
  });

  final String label;
  final String description;
  final ForecastVisualTone tone;
}

class ForecastSuppressionNotice {
  const ForecastSuppressionNotice({
    required this.title,
    required this.description,
    required this.isWarning,
  });

  final String title;
  final String description;
  final bool isWarning;
}

class ForecastTrendSummary {
  const ForecastTrendSummary({
    required this.badgeLabel,
    required this.tone,
    required this.formattedPercent,
    required this.directionLabel,
    required this.explanation,
  });

  final String badgeLabel;
  final ForecastVisualTone tone;
  final String? formattedPercent;
  final String? directionLabel;
  final String explanation;
}

class ForecastBudgetVarianceSummary {
  const ForecastBudgetVarianceSummary({
    required this.formattedAmount,
    required this.statusLabel,
    required this.isOverBudget,
  });

  final String formattedAmount;
  final String statusLabel;
  final bool isOverBudget;
}

const List<String> _indonesianShortMonths = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _twoDigits(int value) => value.toString().padLeft(2, '0');

/// Returns `YYYY-MM-DD` for the current `Asia/Jakarta` (`UTC+07:00`) date.
String jakartaTodayIso([DateTime? now]) {
  final DateTime jakarta = (now ?? DateTime.now()).toUtc().add(
    const Duration(hours: 7),
  );
  return '${jakarta.year.toString().padLeft(4, '0')}-'
      '${_twoDigits(jakarta.month)}-'
      '${_twoDigits(jakarta.day)}';
}

/// Validates strict `YYYY-MM-DD` calendar date strings.
bool isValidIsoDateString(String raw) {
  final RegExpMatch? match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$')
      .firstMatch(raw.trim());
  if (match == null) {
    return false;
  }
  final int year = int.parse(match.group(1)!);
  final int month = int.parse(match.group(2)!);
  final int day = int.parse(match.group(3)!);
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return false;
  }
  final DateTime candidate = DateTime.utc(year, month, day);
  return candidate.year == year &&
      candidate.month == month &&
      candidate.day == day;
}

/// Parses a valid `YYYY-MM-DD` date string into a UTC [DateTime].
DateTime? parseIsoDate(String raw) {
  if (!isValidIsoDateString(raw)) {
    return null;
  }
  final List<String> parts = raw.trim().split('-');
  return DateTime.utc(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

/// Formats a [DateTime] calendar date into `YYYY-MM-DD`.
String formatIsoDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${_twoDigits(date.month)}-'
      '${_twoDigits(date.day)}';
}

/// Computes the default `as_of_date`, clamped cleanly to `period.startDate`
/// when today in `Asia/Jakarta` precedes the selected period's start date.
String defaultAsOfDateForPeriod(FinancialPeriod? period, {String? todayIso}) {
  final String effectiveToday = todayIso ?? jakartaTodayIso();
  if (period == null) {
    return effectiveToday;
  }
  if (effectiveToday.compareTo(period.startDate) < 0) {
    return period.startDate;
  }
  return effectiveToday;
}

/// Returns `true` ONLY when all REM-01 / REM-02 eligibility conditions and
/// backend projection outputs are genuinely present. Never infers eligibility
/// from [ForecastResult.dataQuality] alone.
bool hasEligibleProjections(ForecastResult forecast) {
  final int prevDays = forecast.confirmedDaysPreviousWindow ?? 0;
  return forecast.confirmedDaysCurrentWindow >= kMinConfirmedDaysPerWindow &&
      prevDays >= kMinConfirmedDaysPerWindow &&
      forecast.currentMa7 != null &&
      forecast.currentMa7! > 0 &&
      forecast.projectedPeriodExpenses != null &&
      forecast.projectedEndingBalance != null &&
      forecast.cashRunwayDays != null;
}

ForecastDataQualityMeta presentDataQuality(ForecastDataQuality quality) {
  return switch (quality) {
    ForecastDataQuality.high => const ForecastDataQualityMeta(
      label: 'Kualitas Tinggi (HIGH)',
      description: 'Seluruh 7 hari pada jendela terkini telah dikonfirmasi.',
      tone: ForecastVisualTone.secondary,
    ),
    ForecastDataQuality.medium => const ForecastDataQualityMeta(
      label: 'Kualitas Sedang (MEDIUM)',
      description: '6 dari 7 hari pada jendela terkini telah dikonfirmasi.',
      tone: ForecastVisualTone.primary,
    ),
    ForecastDataQuality.low => const ForecastDataQualityMeta(
      label: 'Kualitas Rendah (LOW)',
      description: '5 dari 7 hari pada jendela terkini telah dikonfirmasi. Gunakan estimasi secara hati-hati.',
      tone: ForecastVisualTone.tertiary,
    ),
    ForecastDataQuality.insufficient => const ForecastDataQualityMeta(
      label: 'Data Belum Cukup (INSUFFICIENT)',
      description: 'Kurang dari 5 hari terkonfirmasi pada jendela 7 hari terkini. Hari yang belum dicatat tidak dianggap Rp0.',
      tone: ForecastVisualTone.neutral,
    ),
  };
}

/// Explains why forecast projections are suppressed under REM-01 or REM-02
/// Case B, or returns `null` when projections are eligible and available.
ForecastSuppressionNotice? presentSuppressionNotice(ForecastResult forecast) {
  if (hasEligibleProjections(forecast)) {
    return null;
  }

  if (forecast.confirmedDaysCurrentWindow < kMinConfirmedDaysPerWindow) {
    return ForecastSuppressionNotice(
      title: 'Proyeksi Belum Tersedia — Data Jendela Terkini Belum Cukup',
      description:
          'Baru ${forecast.confirmedDaysCurrentWindow} dari 7 hari terkonfirmasi pada jendela terkini (minimal 5 hari terkonfirmasi di kedua jendela 7 hari). Hari berstatus Belum Lengkap atau Belum Dicatat tidak dihitung sebagai Rp0.',
      isWarning: true,
    );
  }

  final int prevDays = forecast.confirmedDaysPreviousWindow ?? 0;
  if (prevDays < kMinConfirmedDaysPerWindow ||
      forecast.trendStatus == ForecastTrendStatus.insufficientHistory) {
    return ForecastSuppressionNotice(
      title: 'Proyeksi Belum Tersedia — Riwayat Jendela Pembanding Belum Cukup',
      description:
          'Jendela terkini memiliki ${forecast.confirmedDaysCurrentWindow}/7 hari terkonfirmasi, tetapi jendela 7 hari sebelumnya baru memiliki $prevDays/7 hari terkonfirmasi (minimal 5 hari di masing-masing jendela). Angka aktualmu tetap ditampilkan pada bagian Data Aktual.',
      isWarning: true,
    );
  }

  if (forecast.currentMa7 == 0) {
    final bool isBothZero = forecast.previousMa7 == 0;
    return ForecastSuppressionNotice(
      title: 'Proyeksi Ditahan — Rata-Rata Jendela Terkini Rp0',
      description: isBothZero
          ? 'Rata-rata pengeluaran terkonfirmasi pada kedua jendela 7 hari adalah Rp0 (NEW_BASELINE). Proyeksi akhir periode dan daya tahan kas tidak ditampilkan agar tidak memberi gambaran keliru, sementara saldo aktual tetap tersedia.'
          : 'Rata-rata pengeluaran terkonfirmasi pada jendela 7 hari terkini adalah Rp0 sehingga proyeksi akhir periode dan daya tahan kas tidak dihitung. Angka aktualmu tetap ditampilkan dengan lengkap.',
      isWarning: false,
    );
  }

  return const ForecastSuppressionNotice(
    title: 'Proyeksi Belum Tersedia',
    description: 'Angka proyeksi belum dapat ditampilkan untuk tanggal acuan ini. Data aktual tetap tersedia sebagai bahan refleksi.',
    isWarning: true,
  );
}

/// Formats signed percentage values with Indonesian comma decimal separator.
String formatSignedPercent(double value) {
  final String fixed = value.abs().toStringAsFixed(1).replaceAll('.', ',');
  if (value > 0) {
    return '+$fixed%';
  }
  if (value < 0) {
    return '-$fixed%';
  }
  return '$fixed%';
}

/// Maps trend fields onto non-judgmental Indonesian copy without ever
/// inventing a direction when [ForecastResult.trendChangePercent] is `null`.
ForecastTrendSummary presentTrendSummary(ForecastResult forecast) {
  if (forecast.trendStatus == ForecastTrendStatus.newBaseline) {
    return ForecastTrendSummary(
      badgeLabel: 'Baseline Baru (NEW_BASELINE)',
      tone: ForecastVisualTone.secondary,
      formattedPercent: null,
      directionLabel: null,
      explanation: forecast.currentMa7 == 0
          ? 'Rata-rata pengeluaran kedua jendela terkonfirmasi Rp0. Perubahan persentase tidak dihitung dari baseline nol.'
          : 'Rata-rata pengeluaran jendela sebelumnya adalah Rp0, sehingga periode ini menjadi baseline baru tanpa persentase perubahan.',
    );
  }

  if (forecast.trendStatus == ForecastTrendStatus.insufficient) {
    return const ForecastTrendSummary(
      badgeLabel: 'Tren Belum Tersedia (INSUFFICIENT)',
      tone: ForecastVisualTone.neutral,
      formattedPercent: null,
      directionLabel: null,
      explanation: 'Perbandingan tren membutuhkan minimal 5 hari terkonfirmasi pada jendela terkini dan jendela sebelumnya.',
    );
  }

  if (forecast.trendStatus == ForecastTrendStatus.insufficientHistory) {
    return const ForecastTrendSummary(
      badgeLabel: 'Riwayat Pembanding Belum Cukup (INSUFFICIENT_HISTORY)',
      tone: ForecastVisualTone.neutral,
      formattedPercent: null,
      directionLabel: null,
      explanation: 'Jendela 7 hari sebelumnya memiliki kurang dari 5 hari terkonfirmasi, sehingga perbandingan tren tidak dihitung.',
    );
  }

  final double? pct = forecast.trendChangePercent;
  if (pct == null || !pct.isFinite) {
    return const ForecastTrendSummary(
      badgeLabel: 'Tren Tidak Tersedia',
      tone: ForecastVisualTone.neutral,
      formattedPercent: null,
      directionLabel: null,
      explanation:
          'Persentase perubahan tren belum tersedia untuk perhitungan ini.',
    );
  }

  final String formattedPercent = formatSignedPercent(pct);
  if (pct > 0) {
    return ForecastTrendSummary(
      badgeLabel: 'Naik $formattedPercent',
      tone: ForecastVisualTone.tertiary,
      formattedPercent: formattedPercent,
      directionLabel:
          'Rata-rata pengeluaran meningkat dibanding jendela sebelumnya',
      explanation: 'Rata-rata harian jendela terkini lebih tinggi dibanding 7 hari sebelumnya. Ini adalah gambaran ritme belanja, bukan penilaian boros.',
    );
  }

  if (pct < 0) {
    return ForecastTrendSummary(
      badgeLabel: 'Turun $formattedPercent',
      tone: ForecastVisualTone.secondary,
      formattedPercent: formattedPercent,
      directionLabel:
          'Rata-rata pengeluaran menurun dibanding jendela sebelumnya',
      explanation: 'Rata-rata harian jendela terkini lebih rendah dibanding 7 hari sebelumnya.',
    );
  }

  return ForecastTrendSummary(
    badgeLabel: 'Stabil $formattedPercent',
    tone: ForecastVisualTone.primary,
    formattedPercent: formattedPercent,
    directionLabel: 'Rata-rata pengeluaran stabil dibanding jendela sebelumnya',
    explanation: 'Rata-rata harian jendela terkini sama dengan jendela 7 hari sebelumnya.',
  );
}

String? formatRunwayDays(double? days) {
  if (days == null || !days.isFinite || days < 0) {
    return null;
  }
  final double rounded = (days * 10).roundToDouble() / 10;
  if (rounded == rounded.truncateToDouble()) {
    return '${rounded.toInt()} hari';
  }
  return '${rounded.toStringAsFixed(1).replaceAll('.', ',')} hari';
}

ForecastBudgetVarianceSummary? presentBudgetVariance(int? variance) {
  if (variance == null) {
    return null;
  }
  final String absFormatted = RupiahFormatter.format(variance.abs());
  if (variance > 0) {
    return ForecastBudgetVarianceSummary(
      formattedAmount: '+$absFormatted',
      statusLabel: 'Estimasi $absFormatted di atas anggaran',
      isOverBudget: true,
    );
  }
  if (variance < 0) {
    return ForecastBudgetVarianceSummary(
      formattedAmount: '-$absFormatted',
      statusLabel: 'Estimasi $absFormatted di bawah anggaran',
      isOverBudget: false,
    );
  }
  return ForecastBudgetVarianceSummary(
    formattedAmount: RupiahFormatter.format(0),
    statusLabel: 'Estimasi tepat sesuai batas anggaran',
    isOverBudget: false,
  );
}

String? formatOptionalRupiah(int? amount) {
  if (amount == null) {
    return null;
  }
  return RupiahFormatter.format(amount);
}

/// Derives recorded actual income up to `as_of_date` from period opening
/// balance, actual expenses, and actual available balance when consistent.
int? deriveActualIncomeForPeriod(
  ForecastResult forecast,
  FinancialPeriod? period,
) {
  if (period == null || period.id != forecast.periodId) {
    return null;
  }
  final int derived =
      forecast.currentAvailableBalance +
      forecast.actualExpensesToDate -
      period.openingBalance;
  return derived >= 0 ? derived : null;
}

/// Formats an ISO-8601 timestamp into `Asia/Jakarta` (`UTC+07:00`) WIB text.
String formatForecastTimestampWib(String iso) {
  final DateTime? parsed = DateTime.tryParse(iso);
  if (parsed == null) {
    return iso;
  }
  final DateTime wib = parsed.toUtc().add(const Duration(hours: 7));
  final String month = _indonesianShortMonths[wib.month - 1];
  return '${wib.day} $month ${wib.year}, '
      '${_twoDigits(wib.hour)}:${_twoDigits(wib.minute)} WIB';
}
