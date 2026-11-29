import 'package:flutter/foundation.dart';

import '../../core/network/api_error.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';

const String kSafeToSpendUnavailableMessage =
    'Belum tersedia — anggaran fleksibel belum dikonfigurasi';

class DashboardController extends ChangeNotifier {
  DashboardController({required this._api});

  final SakuvaFinancialApi _api;

  bool _hasInitialized = false;
  bool _disposed = false;
  int _loadRequestId = 0;

  bool _isLoading = false;
  String? _errorMessage;
  List<FinancialPeriod> _periods = const <FinancialPeriod>[];
  String? _selectedPeriodId;
  DashboardSummary? _summary;
  List<CategoryExpenseTotal> _categoryTotals = const <CategoryExpenseTotal>[];
  List<TrendPoint> _trends = const <TrendPoint>[];
  Map<String, String> _categoryNamesById = const <String, String>{};

  bool get hasInitialized => _hasInitialized;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<FinancialPeriod> get periods => _periods;
  String? get selectedPeriodId => _selectedPeriodId;
  DashboardSummary? get summary => _summary;
  List<CategoryExpenseTotal> get categoryTotals => _categoryTotals;
  List<TrendPoint> get trends => _trends;
  Map<String, String> get categoryNamesById => _categoryNamesById;

  bool get hasNoPeriod =>
      _summary != null && _summary!.periodId == null && _periods.isEmpty;

  String budgetLabelFor(BudgetStatus status) {
    if (status.categoryId == null) {
      return 'Total Periode';
    }
    return _categoryNamesById[status.categoryId!] ?? 'Kategori';
  }

  Future<void> load({String? periodId}) async {
    if (_disposed) {
      return;
    }
    _hasInitialized = true;
    final requestId = ++_loadRequestId;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        _api.listPeriods(page: 1, pageSize: 100),
        _api.listCategories(page: 1, pageSize: 100),
        _api.getDashboardSummary(periodId: periodId),
        _api.listDashboardCategories(
          periodId: periodId,
          page: 1,
          pageSize: 100,
        ),
        _api.listDashboardTrends(periodId: periodId, page: 1, pageSize: 100),
      ]);
      if (_disposed || requestId != _loadRequestId) {
        return;
      }

      final periods = results[0] as List<FinancialPeriod>;
      final categories = results[1] as List<FinancialCategory>;
      final summary = results[2] as DashboardSummary;
      final categoryTotals = results[3] as List<CategoryExpenseTotal>;
      final trends = results[4] as List<TrendPoint>;

      _periods = List<FinancialPeriod>.unmodifiable(periods);
      _categoryNamesById = Map<String, String>.unmodifiable(<String, String>{
        for (final category in categories) category.id: category.name,
      });
      _summary = summary;
      _selectedPeriodId = periodId ?? summary.periodId;
      _categoryTotals = List<CategoryExpenseTotal>.unmodifiable(categoryTotals);
      _trends = List<TrendPoint>.unmodifiable(trends);
      _errorMessage = null;
    } catch (error) {
      if (_disposed || requestId != _loadRequestId) {
        return;
      }
      _errorMessage = formatApiErrorMessage(error);
    } finally {
      if (!_disposed && requestId == _loadRequestId) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  Future<void> selectPeriod(String periodId) => load(periodId: periodId);

  Future<void> refresh() => load(periodId: _selectedPeriodId);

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
