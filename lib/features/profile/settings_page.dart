import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import '../../core/format/rupiah_formatter.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'consent_gate.dart';
import 'onboarding_controller.dart';
import 'settings_controller.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.api,
    required this.consentController,
    this.controller,
    this.onNavigateToOnboarding,
  });

  final SakuvaFinancialApi api;
  final ConsentGateController consentController;
  final SettingsController? controller;
  final VoidCallback? onNavigateToOnboarding;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  SettingsController? _ownedController;
  late SettingsController _activeController;

  late final TextEditingController _displayNameController;
  String _educationLevel = kOnboardingEducationOptions[1].value;
  String _ageGroup = kOnboardingAgeGroupOptions[1].value;
  String? _hydratedProfileFingerprint;

  @override
  void initState() {
    super.initState();
    _initController();
    _displayNameController = TextEditingController();
    _activeController.addListener(_hydrateProfileIfLoaded);
    _hydrateProfileIfLoaded();
    _ensureInitialized();
  }

  void _initController() {
    if (widget.controller != null) {
      _ownedController = null;
      _activeController = widget.controller!;
    } else {
      _ownedController = SettingsController(
        api: widget.api,
        consentController: widget.consentController,
      );
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.loadInitial();
    }
  }

  void _hydrateProfileIfLoaded() {
    final profile = _activeController.profile;
    if (profile == null) {
      return;
    }
    final fingerprint =
        '${profile.id}|${profile.displayName}|${profile.educationLevel}|${profile.ageGroup}';
    if (fingerprint == _hydratedProfileFingerprint) {
      return;
    }
    _hydratedProfileFingerprint = fingerprint;
    _displayNameController.text = profile.displayName ?? '';
    final candidateEdu = profile.educationLevel;
    if (candidateEdu != null &&
        kOnboardingEducationOptions.any((o) => o.value == candidateEdu)) {
      _educationLevel = candidateEdu;
    }
    final candidateAge = profile.ageGroup;
    if (candidateAge != null &&
        kOnboardingAgeGroupOptions.any((o) => o.value == candidateAge)) {
      _ageGroup = candidateAge;
    }
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerSwapped = widget.controller != oldWidget.controller;
    final ownedDepsChanged =
        widget.controller == null &&
        (widget.api != oldWidget.api ||
            widget.consentController != oldWidget.consentController);

    if (controllerSwapped || ownedDepsChanged) {
      _activeController.removeListener(_hydrateProfileIfLoaded);
      _ownedController?.dispose();
      _ownedController = null;
      _hydratedProfileFingerprint = null;
      _initController();
      _activeController.addListener(_hydrateProfileIfLoaded);
      _hydrateProfileIfLoaded();
      _ensureInitialized();
    }
  }

  @override
  void dispose() {
    _activeController.removeListener(_hydrateProfileIfLoaded);
    _displayNameController.dispose();
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  void _goToOnboarding() {
    if (widget.onNavigateToOnboarding != null) {
      widget.onNavigateToOnboarding!();
      return;
    }
    if (mounted) {
      context.go('/app/onboarding');
    }
  }

  Future<void> _saveProfile() async {
    await _activeController.updateProfile(
      displayName: _displayNameController.text,
      educationLevel: _educationLevel,
      ageGroup: _ageGroup,
    );
  }

  Future<void> _showPeriodDialog({FinancialPeriod? existing}) async {
    final initialStatus =
        existing != null &&
            kSettingsPeriodStatuses.contains(existing.status.toUpperCase())
        ? existing.status.toUpperCase()
        : kSettingsPeriodStatuses.first;

    final result = await showDialog<_PeriodDialogResult>(
      context: context,
      builder: (dialogContext) => _PeriodDialog(
        isEditing: existing != null,
        initialName: existing?.name ?? '',
        initialStartDate: existing?.startDate ?? '',
        initialEndDate: existing?.endDate ?? '',
        initialOpeningBalance: existing != null
            ? existing.openingBalance.toString()
            : '0',
        initialStatus: initialStatus,
      ),
    );

    if (result == null || !mounted) {
      return;
    }

    if (existing == null) {
      await _activeController.createPeriod(
        name: result.name,
        startDate: result.startDate,
        endDate: result.endDate,
        openingBalanceInput: result.openingBalanceInput,
      );
    } else {
      await _activeController.updatePeriod(
        periodId: existing.id,
        name: result.name,
        startDate: result.startDate,
        endDate: result.endDate,
        openingBalanceInput: result.openingBalanceInput,
        status: result.status,
      );
    }
  }

  Future<void> _confirmDeletePeriod(FinancialPeriod period) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Periode Keuangan'),
        content: Text(
          'Penghapusan periode "${period.name}" bersifat permanen untuk periode tanpa data terkait. Jika masih ada transaksi, anggaran, atau tracking terkait, server akan menolak penghapusan (ON DELETE NO ACTION) — ubah status menjadi CLOSED atau ARCHIVED sebagai gantinya.',
        ),
        actions: <Widget>[
          TextButton(
            key: const Key('period_delete_cancel_button'),
            style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('period_delete_confirm_button'),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _activeController.deletePeriod(period.id);
    }
  }

  Future<void> _showCategoryDialog({FinancialCategory? existing}) async {
    final result = await showDialog<_CategoryDialogResult>(
      context: context,
      builder: (dialogContext) => _CategoryDialog(
        isEditing: existing != null,
        initialName: existing?.name ?? '',
        initialTransactionType:
            existing?.transactionType ?? CategoryTransactionType.expense,
        initialIsActive: existing?.isActive ?? true,
      ),
    );

    if (result == null || !mounted) {
      return;
    }

    if (existing == null) {
      await _activeController.createCategory(
        name: result.name,
        transactionType: result.transactionType,
      );
    } else {
      await _activeController.updateCategory(
        categoryId: existing.id,
        name: result.name,
        transactionType: result.transactionType,
        isActive: result.isActive,
      );
    }
  }

  Future<void> _confirmDeactivateCategory(FinancialCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nonaktifkan Kategori'),
        content: Text(
          'Kategori "${category.name}" akan dinonaktifkan sehingga tidak lagi muncul untuk pencatatan baru. Kategori bawaan sistem tidak dapat dinonaktifkan.',
        ),
        actions: <Widget>[
          TextButton(
            key: const Key('category_deactivate_cancel_button'),
            style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('category_deactivate_confirm_button'),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Nonaktifkan'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _activeController.deactivateCategory(category.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final UserProfile? currentProfile = _activeController.profile;
        final SakuvaSemanticColors semantic = SakuvaTheme.semanticOf(context);
        final bool profileNeedsGuardian =
            _activeController.requiresGuardianOnboarding ||
            (isUnder18AgeGroup(_ageGroup) &&
                !_activeController.hasAcceptedGuardianAcknowledgement);

        return SingleChildScrollView(
          child: SakuvaPageFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Pengaturan',
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Ruang pribadimu di SAKUVA.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('settings_refresh_button'),
                      tooltip: 'Muat ulang pengaturan',
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      onPressed: _activeController.refresh,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (currentProfile != null) ...<Widget>[
                  Card(
                    key: const Key('settings_profile_hero_card'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: SakuvaTheme.secondary,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              sakuvaInitials(currentProfile.displayName),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: SakuvaTheme.deepForest,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  (currentProfile.displayName
                                              ?.trim()
                                              .isNotEmpty ??
                                          false)
                                      ? currentProfile.displayName!.trim()
                                      : 'Pengguna SAKUVA',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${currentProfile.educationLevel} • ${currentProfile.ageGroup} tahun',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 4),
                                SakuvaStatusPill(
                                  label: profileNeedsGuardian
                                      ? 'Perlu persetujuan wali'
                                      : 'Profil terverifikasi',
                                  backgroundColor: profileNeedsGuardian
                                      ? semantic.warningSoft
                                      : semantic.successSoft,
                                  foregroundColor: profileNeedsGuardian
                                      ? semantic.warningSoftForeground
                                      : semantic.successSoftForeground,
                                  icon: profileNeedsGuardian
                                      ? Icons.shield_outlined
                                      : Icons.check_circle_outline,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_activeController.mutationErrorMessage != null) ...<Widget>[
                  _SettingsBanner(
                    key: const Key('settings_mutation_error_banner'),
                    message: _activeController.mutationErrorMessage!,
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.mutationSuccessMessage !=
                    null) ...<Widget>[
                  _SettingsBanner(
                    key: const Key('settings_mutation_success_banner'),
                    message: _activeController.mutationSuccessMessage!,
                    backgroundColor: colorScheme.secondaryContainer,
                    foregroundColor: colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.needsConsentRefresh &&
                    _activeController.refreshWarningMessage !=
                        null) ...<Widget>[
                  _SettingsActionBanner(
                    key: const Key('settings_consent_refresh_warning_banner'),
                    message: _activeController.refreshWarningMessage!,
                    actionLabel: 'Coba Lagi',
                    actionKey: const Key('settings_retry_consent_button'),
                    backgroundColor: colorScheme.tertiaryContainer,
                    foregroundColor: colorScheme.onTertiaryContainer,
                    onAction:
                        _activeController.isSubmitting ||
                            _activeController.isRetryingConsentRefresh
                        ? null
                        : _activeController.retryConsentRefresh,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.hasTruncatedData) ...<Widget>[
                  _SettingsBanner(
                    key: const Key('settings_truncation_banner'),
                    message: 'Sebagian daftar dibatasi pada 1.000 data terbaru. Beberapa data lama mungkin tidak ditampilkan.',
                    backgroundColor: colorScheme.tertiaryContainer,
                    foregroundColor: colorScheme.onTertiaryContainer,
                  ),
                  const SizedBox(height: 12),
                ],
                _buildProfileSection(context),
                const SizedBox(height: 16),
                _buildPeriodsSection(context),
                const SizedBox(height: 16),
                _buildCategoriesSection(context),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final showUnder18Notice =
        _activeController.requiresGuardianOnboarding ||
        (isUnder18AgeGroup(_ageGroup) &&
            !_activeController.hasAcceptedGuardianAcknowledgement);

    return Card(
      key: const Key('settings_profile_section'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Profil & Persetujuan', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_activeController.profileErrorMessage != null) ...<Widget>[
              _SettingsActionBanner(
                key: const Key('settings_profile_error_banner'),
                message: _activeController.profileErrorMessage!,
                actionLabel: 'Coba Lagi',
                actionKey: const Key('settings_retry_profile_button'),
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
                onAction: _activeController.loadProfile,
              ),
              const SizedBox(height: 12),
            ],
            if (_activeController.isLoadingProfile &&
                _activeController.profile == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_activeController.profile != null) ...<Widget>[
              TextField(
                key: const Key('settings_display_name_input'),
                controller: _displayNameController,
                decoration: const InputDecoration(
                  labelText: 'Nama Tampilan',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('settings_education_dropdown'),
                initialValue: _educationLevel,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Jenjang Pendidikan',
                  border: OutlineInputBorder(),
                ),
                selectedItemBuilder: (context) => kOnboardingEducationOptions
                    .map((option) => _collapsedDropdownText(option.label))
                    .toList(),
                items: kOnboardingEducationOptions
                    .map(
                      (option) => DropdownMenuItem<String>(
                        value: option.value,
                        child: Text(option.label),
                      ),
                    )
                    .toList(),
                onChanged: _activeController.isSubmitting
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _educationLevel = value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('settings_age_group_dropdown'),
                initialValue: _ageGroup,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Kelompok Usia',
                  border: OutlineInputBorder(),
                ),
                selectedItemBuilder: (context) => kOnboardingAgeGroupOptions
                    .map((option) => _collapsedDropdownText(option.label))
                    .toList(),
                items: kOnboardingAgeGroupOptions
                    .map(
                      (option) => DropdownMenuItem<String>(
                        value: option.value,
                        child: Text(option.label),
                      ),
                    )
                    .toList(),
                onChanged: _activeController.isSubmitting
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _ageGroup = value);
                        }
                      },
              ),
              if (showUnder18Notice) ...<Widget>[
                const SizedBox(height: 12),
                _SettingsActionBanner(
                  key: const Key('settings_under18_notice'),
                  message:
                      'Kelompok usia 17–18 tahun memerlukan persetujuan orang tua/wali melalui halaman Onboarding. $kUnder18PolicyValidationNote',
                  actionLabel: 'Buka Onboarding',
                  actionKey: const Key('settings_go_onboarding_button'),
                  backgroundColor: colorScheme.tertiaryContainer,
                  foregroundColor: colorScheme.onTertiaryContainer,
                  onAction: _goToOnboarding,
                ),
              ],
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('settings_save_profile_button'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: _activeController.isSubmitting ? null : _saveProfile,
                child: const Text('Simpan Profil'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodsSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final periods = _activeController.periods;

    return Card(
      key: const Key('settings_periods_section'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Periode Keuangan', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Rentang periode keuangan tidak boleh saling tumpang tindih.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('settings_add_period_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _activeController.isSubmitting
                  ? null
                  : () => _showPeriodDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Periode'),
            ),
            const SizedBox(height: 12),
            if (_activeController.isPeriodsStale) ...<Widget>[
              _SettingsActionBanner(
                key: const Key('settings_periods_stale_banner'),
                message:
                    'Data periode yang ditampilkan mungkin sudah tidak terbaru karena pembaruan gagal: ${_activeController.periodsErrorMessage ?? ''}',
                actionLabel: 'Coba Lagi',
                actionKey: const Key('settings_retry_periods_button'),
                backgroundColor: colorScheme.tertiaryContainer,
                foregroundColor: colorScheme.onTertiaryContainer,
                onAction: _activeController.loadPeriods,
              ),
              const SizedBox(height: 12),
            ] else if (_activeController.periodsErrorMessage != null ||
                _activeController.needsPeriodsRefresh) ...<Widget>[
              _SettingsActionBanner(
                key: const Key('settings_periods_error_banner'),
                message: _activeController.periodsErrorMessage ?? 'Daftar periode gagal dimuat ulang setelah perubahan disimpan.',
                actionLabel: 'Coba Lagi',
                actionKey: const Key('settings_retry_periods_button'),
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
                onAction: _activeController.loadPeriods,
              ),
              const SizedBox(height: 12),
            ],
            if (_activeController.isLoadingPeriods && periods.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (periods.isEmpty &&
                _activeController.periodsErrorMessage == null)
              const Text('Belum ada periode keuangan.')
            else
              ...periods.map((period) => _buildPeriodRow(context, period)),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodRow(BuildContext context, FinancialPeriod period) {
    final theme = Theme.of(context);
    return Padding(
      key: Key('settings_period_item_${period.id}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Divider(height: 1),
          const SizedBox(height: 10),
          Text(period.name, style: theme.textTheme.titleSmall),
          const SizedBox(height: 2),
          Text(
            '${period.startDate} – ${period.endDate} • ${period.status}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 2),
          Text(
            'Saldo awal: ${RupiahFormatter.format(period.openingBalance)}',
            style: theme.textTheme.bodyMedium,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              IconButton(
                key: Key('settings_edit_period_${period.id}'),
                tooltip: 'Edit periode',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: _activeController.isSubmitting
                    ? null
                    : () => _showPeriodDialog(existing: period),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                key: Key('settings_delete_period_${period.id}'),
                tooltip: 'Hapus periode',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: _activeController.isSubmitting
                    ? null
                    : () => _confirmDeletePeriod(period),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final categories = _activeController.categories;

    return Card(
      key: const Key('settings_categories_section'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Kategori Transaksi', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Kategori bawaan sistem bersifat baca-saja dan dilindungi oleh server. Anda dapat menambah, mengubah, atau menonaktifkan kategori kustom.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('settings_add_category_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _activeController.isSubmitting
                  ? null
                  : () => _showCategoryDialog(),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Kategori'),
            ),
            const SizedBox(height: 12),
            if (_activeController.isCategoriesStale) ...<Widget>[
              _SettingsActionBanner(
                key: const Key('settings_categories_stale_banner'),
                message:
                    'Data kategori yang ditampilkan mungkin sudah tidak terbaru karena pembaruan gagal: ${_activeController.categoriesErrorMessage ?? ''}',
                actionLabel: 'Coba Lagi',
                actionKey: const Key('settings_retry_categories_button'),
                backgroundColor: colorScheme.tertiaryContainer,
                foregroundColor: colorScheme.onTertiaryContainer,
                onAction: _activeController.loadCategories,
              ),
              const SizedBox(height: 12),
            ] else if (_activeController.categoriesErrorMessage != null ||
                _activeController.needsCategoriesRefresh) ...<Widget>[
              _SettingsActionBanner(
                key: const Key('settings_categories_error_banner'),
                message: _activeController.categoriesErrorMessage ?? 'Daftar kategori gagal dimuat ulang setelah perubahan disimpan.',
                actionLabel: 'Coba Lagi',
                actionKey: const Key('settings_retry_categories_button'),
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
                onAction: _activeController.loadCategories,
              ),
              const SizedBox(height: 12),
            ],
            if (_activeController.isLoadingCategories && categories.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (categories.isEmpty &&
                _activeController.categoriesErrorMessage == null)
              const Text('Belum ada kategori transaksi.')
            else
              ...categories.map(
                (category) => _buildCategoryRow(context, category),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryRow(BuildContext context, FinancialCategory category) {
    final theme = Theme.of(context);
    final typeLabel =
        category.transactionType == CategoryTransactionType.expense
        ? 'Pengeluaran'
        : 'Pemasukan';
    final activeLabel = category.isActive ? 'Aktif' : 'Nonaktif';

    return Padding(
      key: Key('settings_category_item_${category.id}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const Divider(height: 1),
          const SizedBox(height: 10),
          Text(category.name, style: theme.textTheme.titleSmall),
          const SizedBox(height: 2),
          Text('$typeLabel • $activeLabel', style: theme.textTheme.bodySmall),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: <Widget>[
              IconButton(
                key: Key('settings_edit_category_${category.id}'),
                tooltip: 'Edit kategori',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: _activeController.isSubmitting
                    ? null
                    : () => _showCategoryDialog(existing: category),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                key: Key('settings_deactivate_category_${category.id}'),
                tooltip: 'Nonaktifkan kategori',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: _activeController.isSubmitting || !category.isActive
                    ? null
                    : () => _confirmDeactivateCategory(category),
                icon: const Icon(Icons.block_outlined),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Widget _collapsedDropdownText(String label) =>
    Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);

final class _PeriodDialogResult {
  const _PeriodDialogResult({
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.openingBalanceInput,
    required this.status,
  });

  final String name;
  final String startDate;
  final String endDate;
  final String openingBalanceInput;
  final String? status;
}

class _PeriodDialog extends StatefulWidget {
  const _PeriodDialog({
    required this.isEditing,
    required this.initialName,
    required this.initialStartDate,
    required this.initialEndDate,
    required this.initialOpeningBalance,
    required this.initialStatus,
  });

  final bool isEditing;
  final String initialName;
  final String initialStartDate;
  final String initialEndDate;
  final String initialOpeningBalance;
  final String initialStatus;

  @override
  State<_PeriodDialog> createState() => _PeriodDialogState();
}

class _PeriodDialogState extends State<_PeriodDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;
  late final TextEditingController _openingBalanceController;
  late String _status;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _startDateController = TextEditingController(text: widget.initialStartDate);
    _endDateController = TextEditingController(text: widget.initialEndDate);
    _openingBalanceController = TextEditingController(
      text: widget.initialOpeningBalance,
    );
    _status = widget.initialStatus;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _openingBalanceController.dispose();
    super.dispose();
  }

  void _submit() {
    final result = _PeriodDialogResult(
      name: _nameController.text,
      startDate: _startDateController.text,
      endDate: _endDateController.text,
      openingBalanceInput: _openingBalanceController.text,
      status: widget.isEditing ? _status : null,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Periode' : 'Tambah Periode'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              key: const Key('period_dialog_name'),
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Periode',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('period_dialog_start_date'),
              controller: _startDateController,
              decoration: const InputDecoration(
                labelText: 'Tanggal Mulai (YYYY-MM-DD)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('period_dialog_end_date'),
              controller: _endDateController,
              decoration: const InputDecoration(
                labelText: 'Tanggal Selesai (YYYY-MM-DD)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('period_dialog_opening_balance'),
              controller: _openingBalanceController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Saldo Awal (Rupiah)',
                helperText: 'Angka Rupiah bulat minimal Rp0.',
                border: OutlineInputBorder(),
              ),
            ),
            if (widget.isEditing) ...<Widget>[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('period_dialog_status'),
                initialValue: _status,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Status Periode',
                  border: OutlineInputBorder(),
                ),
                selectedItemBuilder: (context) => kSettingsPeriodStatuses
                    .map(_collapsedDropdownText)
                    .toList(),
                items: kSettingsPeriodStatuses
                    .map(
                      (status) => DropdownMenuItem<String>(
                        value: status,
                        child: Text(status),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _status = value);
                  }
                },
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('period_dialog_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('period_dialog_save'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

final class _CategoryDialogResult {
  const _CategoryDialogResult({
    required this.name,
    required this.transactionType,
    required this.isActive,
  });

  final String name;
  final CategoryTransactionType transactionType;
  final bool? isActive;
}

const List<({CategoryTransactionType value, String label})>
_kCategoryTypeOptions = <({CategoryTransactionType value, String label})>[
  (value: CategoryTransactionType.expense, label: 'Pengeluaran (EXPENSE)'),
  (value: CategoryTransactionType.income, label: 'Pemasukan (INCOME)'),
];

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({
    required this.isEditing,
    required this.initialName,
    required this.initialTransactionType,
    required this.initialIsActive,
  });

  final bool isEditing;
  final String initialName;
  final CategoryTransactionType initialTransactionType;
  final bool initialIsActive;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _nameController;
  late CategoryTransactionType _transactionType;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _transactionType = widget.initialTransactionType;
    _isActive = widget.initialIsActive;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final result = _CategoryDialogResult(
      name: _nameController.text,
      transactionType: _transactionType,
      isActive: widget.isEditing ? _isActive : null,
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Kategori' : 'Tambah Kategori'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              key: const Key('category_dialog_name'),
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Kategori',
                helperText: 'Maksimal 100 karakter.',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<CategoryTransactionType>(
              key: const Key('category_dialog_type'),
              initialValue: _transactionType,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Jenis Transaksi',
                border: OutlineInputBorder(),
              ),
              selectedItemBuilder: (context) => _kCategoryTypeOptions
                  .map((option) => _collapsedDropdownText(option.label))
                  .toList(),
              items: _kCategoryTypeOptions
                  .map(
                    (option) => DropdownMenuItem<CategoryTransactionType>(
                      value: option.value,
                      child: Text(option.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _transactionType = value);
                }
              },
            ),
            if (widget.isEditing) ...<Widget>[
              const SizedBox(height: 8),
              SwitchListTile(
                key: const Key('category_dialog_active'),
                contentPadding: EdgeInsets.zero,
                title: const Text('Kategori Aktif'),
                value: _isActive,
                onChanged: (value) => setState(() => _isActive = value),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('category_dialog_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('category_dialog_save'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _SettingsBanner extends StatelessWidget {
  const _SettingsBanner({
    super.key,
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String message;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message, style: TextStyle(color: foregroundColor)),
    );
  }
}

class _SettingsActionBanner extends StatelessWidget {
  const _SettingsActionBanner({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.actionKey,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final Key actionKey;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(message, style: TextStyle(color: foregroundColor)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              key: actionKey,
              style: OutlinedButton.styleFrom(minimumSize: const Size(88, 44)),
              onPressed: onAction,
              child: Text(actionLabel),
            ),
          ),
        ],
      ),
    );
  }
}
