import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/widgets/sakuva_ui.dart';
import '../financial/data/sakuva_financial_api.dart';
import 'consent_gate.dart';
import 'onboarding_controller.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({
    super.key,
    required this.api,
    required this.consentController,
    this.controller,
    this.now,
    this.onNavigateToDashboard,
  });

  final SakuvaFinancialApi api;
  final ConsentGateController consentController;
  final OnboardingController? controller;
  final DateTime Function()? now;
  final VoidCallback? onNavigateToDashboard;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  OnboardingController? _ownedController;
  late OnboardingController _activeController;

  late final TextEditingController _displayNameController;
  late final TextEditingController _periodNameController;
  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;
  late final TextEditingController _openingBalanceController;

  String _educationLevel = kOnboardingEducationOptions[1].value;
  String _ageGroup = kOnboardingAgeGroupOptions[1].value;
  bool _privacyNoticeAccepted = false;
  bool _guardianAcknowledgementAccepted = false;

  @override
  void initState() {
    super.initState();
    _initController();
    final existing = _activeController.existingProfile;
    _displayNameController = TextEditingController(
      text: existing?.displayName ?? '',
    );
    if (existing?.educationLevel != null &&
        kOnboardingEducationOptions.any(
          (option) => option.value == existing!.educationLevel,
        )) {
      _educationLevel = existing!.educationLevel!;
    }
    if (existing?.ageGroup != null &&
        kOnboardingAgeGroupOptions.any(
          (option) => option.value == existing!.ageGroup,
        )) {
      _ageGroup = existing!.ageGroup!;
    }

    final defaultDates = _activeController.defaultInitialPeriodDates();
    _periodNameController = TextEditingController(text: 'Periode Bulan Ini');
    _startDateController = TextEditingController(text: defaultDates.startDate);
    _endDateController = TextEditingController(text: defaultDates.endDate);
    _openingBalanceController = TextEditingController(text: '0');

    _ensureInitialized();
  }

  void _initController() {
    if (widget.controller != null) {
      _ownedController = null;
      _activeController = widget.controller!;
    } else {
      _ownedController = OnboardingController(
        api: widget.api,
        consentController: widget.consentController,
        now: widget.now,
      );
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.initialize();
    }
  }

  @override
  void didUpdateWidget(covariant OnboardingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerSwapped = widget.controller != oldWidget.controller;
    final ownedDepsChanged =
        widget.controller == null &&
        (widget.api != oldWidget.api ||
            widget.consentController != oldWidget.consentController);

    if (controllerSwapped || ownedDepsChanged) {
      _ownedController?.dispose();
      _ownedController = null;
      _initController();
      _ensureInitialized();
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _periodNameController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    _openingBalanceController.dispose();
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  void _goToDashboard() {
    if (widget.onNavigateToDashboard != null) {
      widget.onNavigateToDashboard!();
      return;
    }
    if (mounted) {
      context.go('/app');
    }
  }

  Future<void> _handleSubmitProfileAndConsent() async {
    await _activeController.submitProfileAndConsent(
      displayName: _displayNameController.text,
      educationLevel: _educationLevel,
      ageGroup: _ageGroup,
      privacyNoticeAccepted: _privacyNoticeAccepted,
      guardianAcknowledgementAccepted: _guardianAcknowledgementAccepted,
    );
  }

  Future<void> _handleCreateInitialPeriod() async {
    final created = await _activeController.createInitialPeriod(
      name: _periodNameController.text,
      startDate: _startDateController.text,
      endDate: _endDateController.text,
      openingBalanceInput: _openingBalanceController.text,
    );
    if (created && mounted) {
      _goToDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final requiresGuardian = isUnder18AgeGroup(_ageGroup);

    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final errors = _activeController.validationErrors;
        final isBusy =
            _activeController.isSubmittingProfile ||
            _activeController.isRefreshingConsent;

        return SingleChildScrollView(
          child: SakuvaPageFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Onboarding & Persetujuan',
                  style: theme.textTheme.headlineSmall,
                ),
              const SizedBox(height: 6),
              Text(
                'Lengkapi profil singkat dan persetujuan privasi agar Anda '
                'dapat mulai mencatat keuangan dengan aman.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              if (_activeController.errorMessage != null) ...<Widget>[
                _StatusBanner(
                  message: _activeController.errorMessage!,
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                  icon: Icons.info_outline,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.infoMessage != null) ...<Widget>[
                _StatusBanner(
                  message: _activeController.infoMessage!,
                  backgroundColor: colorScheme.secondaryContainer,
                  foregroundColor: colorScheme.onSecondaryContainer,
                  icon: Icons.check_circle_outline,
                ),
                const SizedBox(height: 12),
              ],
              if (_activeController.hasPreflightFailure ||
                  _activeController.hasAmbiguousConsentWrite) ...<Widget>[
                _ConsentRecoveryCard(
                  isAmbiguousWrite: _activeController.hasAmbiguousConsentWrite,
                  isRefreshing: _activeController.isRefreshingConsent,
                  onRefresh: () {
                    _activeController.refreshConsentStatus(
                      selectedAgeGroup: _ageGroup,
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        '1. Profil & Persetujuan Privasi',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('onboarding_display_name'),
                        controller: _displayNameController,
                        decoration: InputDecoration(
                          labelText: 'Nama Panggilan',
                          errorText: errors['display_name'],
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: const Key('onboarding_education_level'),
                        initialValue: _educationLevel,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Jenjang Pendidikan',
                          errorText: errors['education_level'],
                          border: const OutlineInputBorder(),
                        ),
                        selectedItemBuilder: (context) =>
                            kOnboardingEducationOptions
                                .map(
                                  (option) => Text(
                                    option.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )
                                .toList(),
                        items: kOnboardingEducationOptions
                            .map(
                              (option) => DropdownMenuItem<String>(
                                value: option.value,
                                child: Text(option.label),
                              ),
                            )
                            .toList(),
                        onChanged: isBusy
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() {
                                    _educationLevel = value;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: const Key('onboarding_age_group'),
                        initialValue: _ageGroup,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Kelompok Usia',
                          helperText:
                              'Kelompok usia 17–18 tahun memerlukan '
                              'persetujuan orang tua/wali.',
                          helperMaxLines: 2,
                          errorText: errors['age_group'],
                          border: const OutlineInputBorder(),
                        ),
                        selectedItemBuilder: (context) =>
                            kOnboardingAgeGroupOptions
                                .map(
                                  (option) => Text(
                                    option.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )
                                .toList(),
                        items: kOnboardingAgeGroupOptions
                            .map(
                              (option) => DropdownMenuItem<String>(
                                value: option.value,
                                child: Text(option.label),
                              ),
                            )
                            .toList(),
                        onChanged: isBusy
                            ? null
                            : (value) {
                                if (value != null) {
                                  setState(() {
                                    _ageGroup = value;
                                    if (!isUnder18AgeGroup(value)) {
                                      _guardianAcknowledgementAccepted = false;
                                    }
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 16),
                      CheckboxListTile(
                        key: const Key('onboarding_privacy_checkbox'),
                        value: _privacyNoticeAccepted,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Saya memahami dan menyetujui Pemberitahuan Privasi '
                          'SAKUVA (versi $kConsentPolicyVersion).',
                        ),
                        subtitle: errors['privacy_notice'] != null
                            ? Text(
                                errors['privacy_notice']!,
                                style: TextStyle(color: colorScheme.error),
                              )
                            : null,
                        onChanged: isBusy
                            ? null
                            : (value) {
                                setState(() {
                                  _privacyNoticeAccepted = value ?? false;
                                });
                              },
                      ),
                      if (requiresGuardian) ...<Widget>[
                        const SizedBox(height: 8),
                        _StatusBanner(
                          message: kUnder18PolicyValidationNote,
                          backgroundColor: colorScheme.tertiaryContainer,
                          foregroundColor: colorScheme.onTertiaryContainer,
                          icon: Icons.verified_user_outlined,
                        ),
                        const SizedBox(height: 8),
                        CheckboxListTile(
                          key: const Key('onboarding_guardian_checkbox'),
                          value: _guardianAcknowledgementAccepted,
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Untuk kelompok usia 17–18 tahun, saya menyatakan '
                            'penggunaan SAKUVA diketahui dan disetujui orang '
                            'tua/wali.',
                          ),
                          subtitle: errors['guardian_acknowledgement'] != null
                              ? Text(
                                  errors['guardian_acknowledgement']!,
                                  style: TextStyle(color: colorScheme.error),
                                )
                              : null,
                          onChanged: isBusy
                              ? null
                              : (value) {
                                  setState(() {
                                    _guardianAcknowledgementAccepted =
                                        value ?? false;
                                  });
                                },
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('onboarding_submit_profile'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                        ),
                        onPressed:
                            isBusy || _activeController.hasAmbiguousConsentWrite
                            ? null
                            : _handleSubmitProfileAndConsent,
                        child: _activeController.isSubmittingProfile
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Simpan Profil & Persetujuan'),
                      ),
                    ],
                  ),
                ),
              ),
              if (_activeController.profileAndConsentSaved) ...<Widget>[
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          '2. Periode Keuangan Awal (Opsional)',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Buat periode keuangan pertama Anda atau langsung '
                          'lanjutkan ke Dashboard jika sudah memiliki periode.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('onboarding_period_name'),
                          controller: _periodNameController,
                          decoration: InputDecoration(
                            labelText: 'Nama Periode',
                            errorText: errors['period_name'],
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('onboarding_period_start'),
                          controller: _startDateController,
                          decoration: InputDecoration(
                            labelText: 'Tanggal Mulai (YYYY-MM-DD)',
                            errorText: errors['period_start_date'],
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('onboarding_period_end'),
                          controller: _endDateController,
                          decoration: InputDecoration(
                            labelText: 'Tanggal Selesai (YYYY-MM-DD)',
                            errorText: errors['period_end_date'],
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          key: const Key('onboarding_opening_balance'),
                          controller: _openingBalanceController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Saldo Awal (Rupiah)',
                            errorText: errors['opening_balance'],
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          key: const Key('onboarding_create_period'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                          ),
                          onPressed: _activeController.isSubmittingPeriod
                              ? null
                              : _handleCreateInitialPeriod,
                          child: _activeController.isSubmittingPeriod
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Simpan Periode Awal'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          key: const Key('onboarding_continue_dashboard'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                          ),
                          onPressed: _goToDashboard,
                          child: const Text('Lanjut ke Dashboard'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          ),
        );
      },
    );
  }
}

class _ConsentRecoveryCard extends StatelessWidget {
  const _ConsentRecoveryCard({
    required this.isAmbiguousWrite,
    required this.isRefreshing,
    required this.onRefresh,
  });

  final bool isAmbiguousWrite;
  final bool isRefreshing;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = isAmbiguousWrite
        ? 'Periksa Ulang Status Persetujuan'
        : 'Muat Ulang Status Persetujuan';
    final description = isAmbiguousWrite
        ? 'Pengiriman ulang persetujuan ditahan sementara agar tidak membuat '
              'catatan ganda. Periksa ulang status terbaru dari server.'
        : 'Status persetujuan awal gagal dimuat. Muat ulang status sebelum '
              'melanjutkan pengiriman pertama.';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(description, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            OutlinedButton(
              key: const Key('onboarding_refresh_consent_status'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: isRefreshing ? null : onRefresh,
              child: isRefreshing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(label),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
  });

  final String message;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: foregroundColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: foregroundColor),
            ),
          ),
        ],
      ),
    );
  }
}
