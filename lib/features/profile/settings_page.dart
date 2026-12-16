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
    this.onNavigateToTeam,
  });

  final SakuvaFinancialApi api;
  final ConsentGateController consentController;
  final SettingsController? controller;
  final VoidCallback? onNavigateToOnboarding;
  final VoidCallback? onNavigateToTeam;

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
  bool _isDialogOpen = false;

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

  void _goToTeam() {
    if (widget.onNavigateToTeam != null) {
      widget.onNavigateToTeam!();
      return;
    }
    if (mounted) {
      context.push('/app/team');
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
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
    _isDialogOpen = true;
    final initialStatus =
        existing != null &&
            kSettingsPeriodStatuses.contains(existing.status.toUpperCase())
        ? existing.status.toUpperCase()
        : kSettingsPeriodStatuses.first;

    final _PeriodDialogResult? result;
    try {
      result = await showDialog<_PeriodDialogResult>(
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
    } finally {
      _isDialogOpen = false;
    }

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
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
    _isDialogOpen = true;

    final bool? confirmed;
    try {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => _SettingsConfirmDialog(
          title: 'Hapus Periode Keuangan',
          content:
              'Penghapusan periode "${period.name}" bersifat permanen untuk periode tanpa data terkait. Jika masih ada transaksi, anggaran, atau tracking terkait, server akan menolak penghapusan (ON DELETE NO ACTION) — ubah status menjadi CLOSED atau ARCHIVED sebagai gantinya.',
          cancelKey: const Key('period_delete_cancel_button'),
          confirmKey: const Key('period_delete_confirm_button'),
          confirmLabel: 'Hapus',
        ),
      );
    } finally {
      _isDialogOpen = false;
    }

    if (confirmed == true && mounted) {
      await _activeController.deletePeriod(period.id);
    }
  }

  Future<void> _showCategoryDialog({FinancialCategory? existing}) async {
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
    _isDialogOpen = true;

    final _CategoryDialogResult? result;
    try {
      result = await showDialog<_CategoryDialogResult>(
        context: context,
        builder: (dialogContext) => _CategoryDialog(
          isEditing: existing != null,
          initialName: existing?.name ?? '',
          initialTransactionType:
              existing?.transactionType ?? CategoryTransactionType.expense,
          initialIsActive: existing?.isActive ?? true,
        ),
      );
    } finally {
      _isDialogOpen = false;
    }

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
    if (_isDialogOpen || _activeController.isSubmitting) {
      return;
    }
    _isDialogOpen = true;

    final bool? confirmed;
    try {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => _SettingsConfirmDialog(
          title: 'Nonaktifkan Kategori',
          content:
              'Kategori "${category.name}" akan dinonaktifkan sehingga tidak lagi muncul untuk pencatatan baru. Kategori bawaan sistem tidak dapat dinonaktifkan.',
          cancelKey: const Key('category_deactivate_cancel_button'),
          confirmKey: const Key('category_deactivate_confirm_button'),
          confirmLabel: 'Nonaktifkan',
        ),
      );
    } finally {
      _isDialogOpen = false;
    }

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
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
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
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Ruang pribadimu di SAKUVA.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: SakuvaTheme.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('settings_refresh_button'),
                      tooltip: 'Muat ulang pengaturan',
                      color: SakuvaTheme.deepForest,
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      onPressed: _activeController.refresh,
                      icon: const Icon(Icons.refresh_rounded, size: 22),
                    ),
                  ],
                ),
                if (currentProfile != null) ...<Widget>[
                  const SizedBox(height: 14),
                  Container(
                    key: const Key('settings_profile_hero_card'),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: SakuvaTheme.border),
                        bottom: BorderSide(color: SakuvaTheme.border),
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: SakuvaTheme.deepForest,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            sakuvaInitials(currentProfile.displayName),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: SakuvaTheme.freshMint,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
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
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                <String>[
                                  if (currentProfile.educationLevel
                                          ?.trim()
                                          .isNotEmpty ??
                                      false)
                                    currentProfile.educationLevel!.trim(),
                                  if (currentProfile.ageGroup
                                          ?.trim()
                                          .isNotEmpty ??
                                      false)
                                    '${currentProfile.ageGroup!.trim()} tahun',
                                ].join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: SakuvaTheme.mutedForeground,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                profileNeedsGuardian
                                    ? 'Perlu persetujuan wali'
                                    : 'Profil terverifikasi',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: profileNeedsGuardian
                                      ? semantic.warningSoftForeground
                                      : semantic.success,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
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
                const SizedBox(height: 24),
                const Divider(height: 1, color: SakuvaTheme.border),
                const SizedBox(height: 20),
                _buildPeriodsSection(context),
                const SizedBox(height: 24),
                const Divider(height: 1, color: SakuvaTheme.border),
                const SizedBox(height: 20),
                _buildCategoriesSection(context),
                const SizedBox(height: 24),
                const Divider(height: 1, color: SakuvaTheme.border),
                const SizedBox(height: 20),
                _buildAboutSection(context),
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

    return KeyedSubtree(
      key: const Key('settings_profile_section'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Profil & Persetujuan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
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
              decoration: InputDecoration(
                labelText: 'Nama Tampilan',
                filled: true,
                fillColor: SakuvaTheme.surface,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    SakuvaTheme.radiusControl,
                  ),
                  borderSide: const BorderSide(color: SakuvaTheme.border),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    SakuvaTheme.radiusControl,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('settings_education_dropdown'),
              initialValue: _educationLevel,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Jenjang Pendidikan',
                filled: true,
                fillColor: SakuvaTheme.surface,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    SakuvaTheme.radiusControl,
                  ),
                  borderSide: const BorderSide(color: SakuvaTheme.border),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    SakuvaTheme.radiusControl,
                  ),
                ),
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
              decoration: InputDecoration(
                labelText: 'Kelompok Usia',
                filled: true,
                fillColor: SakuvaTheme.surface,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    SakuvaTheme.radiusControl,
                  ),
                  borderSide: const BorderSide(color: SakuvaTheme.border),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    SakuvaTheme.radiusControl,
                  ),
                ),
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
            const SizedBox(height: 14),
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
    );
  }

  Widget _buildPeriodsSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final periods = _activeController.periods;

    return KeyedSubtree(
      key: const Key('settings_periods_section'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Periode Keuangan',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Rentang periode keuangan tidak boleh saling tumpang tindih.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakuvaTheme.mutedForeground,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('settings_add_period_button'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 46),
            ),
            onPressed: _activeController.isSubmitting
                ? null
                : () => _showPeriodDialog(),
            icon: const Icon(Icons.add_rounded, size: 19),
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
            Text(
              'Belum ada periode keuangan.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: SakuvaTheme.mutedForeground,
              ),
            )
          else
            DecoratedBox(
              decoration: BoxDecoration(
                color: SakuvaTheme.surface,
                borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
                border: Border.all(color: SakuvaTheme.border),
              ),
              child: Column(
                children: periods.asMap().entries.map((entry) {
                  final bool isLast = entry.key == periods.length - 1;
                  return _buildPeriodRow(
                    context,
                    entry.value,
                    showBottomDivider: !isLast,
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPeriodRow(
    BuildContext context,
    FinancialPeriod period, {
    required bool showBottomDivider,
  }) {
    final theme = Theme.of(context);
    return Container(
      key: Key('settings_period_item_${period.id}'),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: showBottomDivider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: SakuvaTheme.border)),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  period.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${period.startDate} – ${period.endDate} • ${period.status}',
                  style: SakuvaTheme.tabularNumStyle(
                    theme.textTheme.bodySmall,
                    color: SakuvaTheme.mutedForeground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Saldo awal: ${RupiahFormatter.format(period.openingBalance)}',
                  style: SakuvaTheme.tabularNumStyle(
                    theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('settings_edit_period_${period.id}'),
            tooltip: 'Edit periode',
            color: SakuvaTheme.mutedForeground,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: _activeController.isSubmitting
                ? null
                : () => _showPeriodDialog(existing: period),
            icon: const Icon(Icons.edit_outlined, size: 19),
          ),
          IconButton(
            key: Key('settings_delete_period_${period.id}'),
            tooltip: 'Hapus periode',
            color: SakuvaTheme.mutedForeground,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: _activeController.isSubmitting
                ? null
                : () => _confirmDeletePeriod(period),
            icon: const Icon(Icons.delete_outline, size: 19),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesSection(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final categories = _activeController.categories;

    return KeyedSubtree(
      key: const Key('settings_categories_section'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Kategori Transaksi',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Kategori bawaan sistem bersifat baca-saja dan dilindungi oleh server. Anda dapat menambah, mengubah, atau menonaktifkan kategori kustom.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakuvaTheme.mutedForeground,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('settings_add_category_button'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 46),
            ),
            onPressed: _activeController.isSubmitting
                ? null
                : () => _showCategoryDialog(),
            icon: const Icon(Icons.add_rounded, size: 19),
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
            Text(
              'Belum ada kategori transaksi.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: SakuvaTheme.mutedForeground,
              ),
            )
          else
            DecoratedBox(
              decoration: BoxDecoration(
                color: SakuvaTheme.surface,
                borderRadius: BorderRadius.circular(SakuvaTheme.radiusControl),
                border: Border.all(color: SakuvaTheme.border),
              ),
              child: Column(
                children: categories.asMap().entries.map((entry) {
                  final bool isLast = entry.key == categories.length - 1;
                  return _buildCategoryRow(
                    context,
                    entry.value,
                    showBottomDivider: !isLast,
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryRow(
    BuildContext context,
    FinancialCategory category, {
    required bool showBottomDivider,
  }) {
    final theme = Theme.of(context);
    final typeLabel =
        category.transactionType == CategoryTransactionType.expense
        ? 'Pengeluaran'
        : 'Pemasukan';
    final activeLabel = category.isActive ? 'Aktif' : 'Nonaktif';

    return Container(
      key: Key('settings_category_item_${category.id}'),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: showBottomDivider
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: SakuvaTheme.border)),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  category.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$typeLabel • $activeLabel',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: SakuvaTheme.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          if (category.isSystem)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SakuvaStatusPill(
                key: Key('settings_system_category_badge_${category.id}'),
                label: 'Bawaan',
                backgroundColor: SakuvaTheme.surfaceMuted,
                foregroundColor: SakuvaTheme.mutedForeground,
              ),
            )
          else ...<Widget>[
            IconButton(
              key: Key('settings_edit_category_${category.id}'),
              tooltip: 'Edit kategori',
              color: SakuvaTheme.mutedForeground,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              onPressed: _activeController.isSubmitting
                  ? null
                  : () => _showCategoryDialog(existing: category),
              icon: const Icon(Icons.edit_outlined, size: 19),
            ),
            IconButton(
              key: Key('settings_deactivate_category_${category.id}'),
              tooltip: 'Nonaktifkan kategori',
              color: SakuvaTheme.mutedForeground,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              onPressed: _activeController.isSubmitting || !category.isActive
                  ? null
                  : () => _confirmDeactivateCategory(category),
              icon: const Icon(Icons.block_outlined, size: 19),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAboutSection(BuildContext context) {
    final theme = Theme.of(context);

    return KeyedSubtree(
      key: const Key('settings_about_section'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Tentang SAKUVA',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Informasi tim pengembang di balik aplikasi web dan Android SAKUVA.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: SakuvaTheme.mutedForeground,
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: SakuvaTheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: SakuvaTheme.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const Key('settings_team_entry_button'),
              onTap: _goToTeam,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: SakuvaTheme.deepForest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.groups_outlined,
                          size: 20,
                          color: SakuvaTheme.freshMint,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Tim Pengembang',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Lihat profil dan kontribusi tim Informatika SAKUVA',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: SakuvaTheme.mutedForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: SakuvaTheme.mutedForeground,
                      ),
                    ],
                  ),
                ),
              ),
            ),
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

class _SettingsConfirmDialog extends StatefulWidget {
  const _SettingsConfirmDialog({
    required this.title,
    required this.content,
    required this.cancelKey,
    required this.confirmKey,
    required this.confirmLabel,
  });

  final String title;
  final String content;
  final Key cancelKey;
  final Key confirmKey;
  final String confirmLabel;

  @override
  State<_SettingsConfirmDialog> createState() => _SettingsConfirmDialogState();
}

class _SettingsConfirmDialogState extends State<_SettingsConfirmDialog> {
  bool _isClosing = false;

  void _close(bool confirmed) {
    if (_isClosing) {
      return;
    }
    setState(() {
      _isClosing = true;
    });
    Navigator.of(context).pop(confirmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Text(widget.content),
      actions: <Widget>[
        TextButton(
          key: widget.cancelKey,
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : () => _close(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: widget.confirmKey,
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : () => _close(true),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _PeriodDialogState extends State<_PeriodDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;
  late final TextEditingController _openingBalanceController;
  late String _status;
  bool _isClosing = false;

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

  void _cancel() {
    if (_isClosing) {
      return;
    }
    setState(() {
      _isClosing = true;
    });
    Navigator.of(context).pop();
  }

  void _submit() {
    if (_isClosing) {
      return;
    }
    setState(() {
      _isClosing = true;
    });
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
              enabled: !_isClosing,
              decoration: const InputDecoration(
                labelText: 'Nama Periode',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('period_dialog_start_date'),
              controller: _startDateController,
              enabled: !_isClosing,
              decoration: const InputDecoration(
                labelText: 'Tanggal Mulai (YYYY-MM-DD)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('period_dialog_end_date'),
              controller: _endDateController,
              enabled: !_isClosing,
              decoration: const InputDecoration(
                labelText: 'Tanggal Selesai (YYYY-MM-DD)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('period_dialog_opening_balance'),
              controller: _openingBalanceController,
              enabled: !_isClosing,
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
                onChanged: _isClosing
                    ? null
                    : (value) {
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
          onPressed: _isClosing ? null : _cancel,
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('period_dialog_save'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _submit,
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
  String? _nameError;
  bool _isClosing = false;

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

  void _cancel() {
    if (_isClosing) {
      return;
    }
    setState(() {
      _isClosing = true;
    });
    Navigator.of(context).pop();
  }

  void _submit() {
    if (_isClosing) {
      return;
    }
    final trimmedName = _nameController.text.trim();
    if (trimmedName.isEmpty) {
      setState(() {
        _nameError = 'Nama kategori wajib diisi.';
      });
      return;
    }
    if (trimmedName.length > kMaxCategoryNameLength) {
      setState(() {
        _nameError = 'Nama kategori maksimal $kMaxCategoryNameLength karakter.';
      });
      return;
    }
    setState(() {
      _nameError = null;
      _isClosing = true;
    });
    final result = _CategoryDialogResult(
      name: trimmedName,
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
              enabled: !_isClosing,
              onChanged: (_) {
                if (_nameError != null) {
                  setState(() => _nameError = null);
                }
              },
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Nama Kategori',
                helperText: 'Maksimal $kMaxCategoryNameLength karakter.',
                errorText: _nameError,
                border: const OutlineInputBorder(),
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
              onChanged: _isClosing
                  ? null
                  : (value) {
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
                onChanged: _isClosing
                    ? null
                    : (value) => setState(() => _isActive = value),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('category_dialog_cancel'),
          style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _cancel,
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('category_dialog_save'),
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: _isClosing ? null : _submit,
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
