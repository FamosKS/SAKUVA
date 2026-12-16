import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/widgets/sakuva_ui.dart';
import '../financial/data/sakuva_financial_api.dart';
import '../financial/models/financial_models.dart';
import 'guidance_controller.dart';
import 'guidance_presenter.dart';

class GuidancePage extends StatefulWidget {
  const GuidancePage({
    super.key,
    required this.api,
    this.controller,
    this.initialPeriodId,
    this.initialLessonId,
    this.onNavigateToRoute,
  });

  final SakuvaFinancialApi api;
  final GuidanceController? controller;
  final String? initialPeriodId;
  final String? initialLessonId;
  final void Function(String route)? onNavigateToRoute;

  @override
  State<GuidancePage> createState() => _GuidancePageState();
}

class _GuidancePageState extends State<GuidancePage> {
  GuidanceController? _ownedController;
  late GuidanceController _activeController;

  @override
  void initState() {
    super.initState();
    _initController();
    _ensureInitialized();
  }

  void _initController() {
    if (widget.controller != null) {
      _ownedController = null;
      _activeController = widget.controller!;
    } else {
      _ownedController = GuidanceController(api: widget.api);
      _activeController = _ownedController!;
    }
  }

  void _ensureInitialized() {
    if (!_activeController.hasInitialized) {
      _activeController.loadInitial(
        initialPeriodId: widget.initialPeriodId,
        initialLessonId: widget.initialLessonId,
      );
    }
  }

  @override
  void didUpdateWidget(covariant GuidancePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool controllerSwapped = widget.controller != oldWidget.controller;
    final bool ownedApiChanged =
        widget.controller == null && widget.api != oldWidget.api;
    if (controllerSwapped || ownedApiChanged) {
      _ownedController?.dispose();
      _ownedController = null;
      _initController();
      _ensureInitialized();
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    _ownedController = null;
    super.dispose();
  }

  void _navigateToInternalRoute(String route) {
    if (widget.onNavigateToRoute != null) {
      widget.onNavigateToRoute!(route);
      return;
    }
    if (mounted) {
      context.go(route);
    }
  }

  String _periodSelectorLabel(FinancialPeriod period) =>
      '${period.name} (${period.startDate} – ${period.endDate})';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _activeController,
      builder: (context, _) {
        final List<FinancialPeriod> periods = _activeController.periods;
        final List<ContextualGuidanceItem> items =
            _activeController.contextualGuidance;
        final List<LearningModuleItem> modules = _activeController.modules;
        final LessonDetailItem? selectedLesson =
            _activeController.selectedLesson;

        return SingleChildScrollView(
          child: SakuvaPageFrame(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Panduan Saku',
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Panduan finansial kontekstual yang disesuaikan dengan Ritme Saku dan Prediksi Saku untuk refleksi mandiri, bukan nasihat keuangan profesional.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('guidance_refresh_button'),
                      tooltip: 'Muat ulang panduan',
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      onPressed:
                          (_activeController.isLoadingPeriods ||
                              _activeController.isLoadingGuidance)
                          ? null
                          : _activeController.refresh,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (periods.isNotEmpty) ...<Widget>[
                  DropdownButtonFormField<String>(
                    key: const Key('guidance_period_selector'),
                    initialValue:
                        periods.any(
                          (p) => p.id == _activeController.selectedPeriodId,
                        )
                        ? _activeController.selectedPeriodId
                        : periods.first.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Periode Acuan',
                      border: OutlineInputBorder(),
                    ),
                    selectedItemBuilder: (context) => periods
                        .map(
                          (period) => Text(
                            _periodSelectorLabel(period),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                        .toList(),
                    items: periods
                        .map(
                          (period) => DropdownMenuItem<String>(
                            value: period.id,
                            child: Text(_periodSelectorLabel(period)),
                          ),
                        )
                        .toList(),
                    onChanged: _activeController.isLoadingGuidance
                        ? null
                        : (value) {
                            if (value != null) {
                              _activeController.selectPeriod(value);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                ],
                _buildProgressSummaryRow(theme, colorScheme, items.length),
                const SizedBox(height: 12),
                if (_activeController.feedbackMessage != null) ...<Widget>[
                  _BannerCard(
                    key: const Key('guidance_feedback_banner'),
                    backgroundColor: colorScheme.secondary.withValues(
                      alpha: 0.2,
                    ),
                    foregroundColor: colorScheme.onSurface,
                    icon: Icons.check_circle_outline,
                    message: _activeController.feedbackMessage!,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.mutationErrorMessage != null) ...<Widget>[
                  _BannerCard(
                    key: const Key('guidance_mutation_error_banner'),
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                    icon: Icons.error_outline,
                    message: _activeController.mutationErrorMessage!,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.loadErrorMessage != null) ...<Widget>[
                  _BannerCard(
                    key: const Key('guidance_load_error_banner'),
                    backgroundColor: colorScheme.errorContainer,
                    foregroundColor: colorScheme.onErrorContainer,
                    icon: Icons.error_outline,
                    message: _activeController.loadErrorMessage!,
                    actionLabel: 'Coba Lagi',
                    onAction: () => _activeController.loadInitial(
                      initialPeriodId: _activeController.selectedPeriodId,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.lessonErrorMessage != null) ...<Widget>[
                  _BannerCard(
                    key: const Key('guidance_lesson_error_banner'),
                    backgroundColor: colorScheme.tertiary.withValues(
                      alpha: 0.2,
                    ),
                    foregroundColor: colorScheme.onSurface,
                    icon: Icons.info_outline,
                    message: _activeController.lessonErrorMessage!,
                  ),
                  const SizedBox(height: 12),
                ],
                if (_activeController.isLoadingLesson)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (selectedLesson != null) ...<Widget>[
                  _buildSelectedLessonCard(theme, colorScheme, selectedLesson),
                  const SizedBox(height: 16),
                ],
                if (_activeController.isLoadingPeriods ||
                    (_activeController.isLoadingGuidance &&
                        items.isEmpty &&
                        modules.isEmpty))
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else ...<Widget>[
                  Text(
                    'Panduan yang Relevan untuk Kondisimu (${items.length})',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (items.isEmpty &&
                      _activeController.loadErrorMessage == null)
                    _buildEmptyContextualCard(theme, colorScheme)
                  else
                    ...items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildContextualItemCard(
                          theme,
                          colorScheme,
                          item,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    'Modul Panduan Terpublikasi (${modules.length})',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (modules.isEmpty &&
                      _activeController.loadErrorMessage == null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Belum ada modul panduan terpublikasi yang tersedia saat ini.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else
                    ...modules.map((mod) {
                      final bool isExpanded =
                          _activeController.expandedModuleId == mod.id;
                      final List<ModuleLessonItem> moduleLessons =
                          _activeController.lessonsForModule(mod.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          key: Key('guidance_module_${mod.id}'),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            mod.title,
                                            style: theme.textTheme.titleSmall,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            mod.description ?? 'Panduan ringkas pengelolaan uang saku untuk pelajar.',
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton(
                                      key: Key(
                                        'guidance_module_toggle_${mod.id}',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(96, 44),
                                      ),
                                      onPressed: () => _activeController
                                          .toggleModuleLessons(mod.id),
                                      child: Text(
                                        isExpanded ? 'Tutup' : 'Lihat Materi',
                                      ),
                                    ),
                                  ],
                                ),
                                if (isExpanded) ...<Widget>[
                                  const Divider(height: 20),
                                  if (_activeController.isLoadingModuleLessons)
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Center(
                                        child: CircularProgressIndicator(),
                                      ),
                                    )
                                  else if (_activeController
                                          .moduleLessonsErrorMessage !=
                                      null)
                                    Text(
                                      _activeController
                                          .moduleLessonsErrorMessage!,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: colorScheme.error),
                                    )
                                  else if (moduleLessons.isEmpty)
                                    Text(
                                      'Belum ada materi dalam modul ini.',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    )
                                  else
                                    ...moduleLessons.map((lesson) {
                                      final LearningCompletionStatus? status =
                                          _activeController.statusForLesson(
                                            lesson.id,
                                            fallback: lesson.completionStatus,
                                          );
                                      return ListTile(
                                        key: Key(
                                          'guidance_module_lesson_${lesson.id}',
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          '${lesson.sequenceNumber}. ${lesson.title}',
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                        subtitle: Text(
                                          completionStatusLabel(status),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                        trailing: TextButton(
                                          key: Key(
                                            'guidance_module_lesson_open_${lesson.id}',
                                          ),
                                          style: TextButton.styleFrom(
                                            minimumSize: const Size(64, 44),
                                          ),
                                          onPressed: () => _activeController
                                              .openLesson(lesson.id),
                                          child: const Text('Baca'),
                                        ),
                                      );
                                    }),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProgressSummaryRow(
    ThemeData theme,
    ColorScheme colorScheme,
    int contextualCount,
  ) {
    return Row(
      children: <Widget>[
        Expanded(
          child: _SummaryMetricTile(
            label: 'Relevan',
            value: '$contextualCount',
            highlightColor: colorScheme.primary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryMetricTile(
            label: 'Dibaca',
            value: '${_activeController.readCount}',
            highlightColor: colorScheme.onSurface,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryMetricTile(
            label: 'Selesai',
            value: '${_activeController.completedCount}',
            highlightColor: colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyContextualCard(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      key: const Key('guidance_empty_contextual'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Belum ada panduan kontekstual yang perlu perhatian khusus',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Panduan kontekstual akan muncul otomatis ketika Ritme Saku menemukan pola pengeluaran aktif atau Prediksi Saku mendeteksi kualitas data yang perlu dilengkapi.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 44),
                  ),
                  onPressed: () => _navigateToInternalRoute('/app/insights'),
                  child: const Text('Buka Ritme Saku'),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 44),
                  ),
                  onPressed: () => _navigateToInternalRoute('/app/forecast'),
                  child: const Text('Buka Prediksi Saku'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContextualItemCard(
    ThemeData theme,
    ColorScheme colorScheme,
    ContextualGuidanceItem item,
  ) {
    final LearningCompletionStatus? status = _activeController.statusForLesson(
      item.lessonId,
      fallback: item.completionStatus,
    );
    final GuidanceActionRoute? actionRoute = resolveGuidanceActionRoute(
      item.actionTarget,
      periodId: _activeController.selectedPeriodId,
    );
    final bool isBusy = _activeController.mutatingLessonId == item.lessonId;
    final String source = guidanceContextSourceLabel(
      item.matchedContext.contextType,
    );
    final String keyLabel = guidanceContextKeyLabel(
      item.matchedContext.contextType,
      item.matchedContext.contextKey,
    );

    return Card(
      key: Key('guidance_card_${item.lessonId}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                Chip(
                  label: Text('$source · $keyLabel'),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  label: Text(completionStatusLabel(status)),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(item.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Alasan tampil: ${item.matchedContext.reason}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(item.summary, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  key: Key('guidance_open_${item.lessonId}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 44),
                  ),
                  onPressed: () => _activeController.openLesson(item.lessonId),
                  icon: const Icon(Icons.menu_book_outlined, size: 18),
                  label: const Text('Baca Panduan'),
                ),
                if (actionRoute != null)
                  OutlinedButton.icon(
                    key: Key('guidance_action_${item.lessonId}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 44),
                    ),
                    onPressed: () =>
                        _navigateToInternalRoute(actionRoute.route),
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: Text(actionRoute.label),
                  ),
                if (status != LearningCompletionStatus.completed) ...<Widget>[
                  if (status != LearningCompletionStatus.read)
                    OutlinedButton(
                      key: Key('guidance_mark_read_${item.lessonId}'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(120, 44),
                      ),
                      onPressed: isBusy
                          ? null
                          : () => _activeController.markProgress(
                              lessonId: item.lessonId,
                              status: LearningCompletionStatus.read,
                            ),
                      child: Text(isBusy ? 'Menyimpan...' : 'Tandai Dibaca'),
                    ),
                  FilledButton(
                    key: Key('guidance_mark_complete_${item.lessonId}'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(120, 44),
                    ),
                    onPressed: isBusy
                        ? null
                        : () => _activeController.markProgress(
                            lessonId: item.lessonId,
                            status: LearningCompletionStatus.completed,
                          ),
                    child: Text(isBusy ? 'Menyimpan...' : 'Tandai Selesai'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedLessonCard(
    ThemeData theme,
    ColorScheme colorScheme,
    LessonDetailItem lesson,
  ) {
    final LearningCompletionStatus? status = _activeController.statusForLesson(
      lesson.id,
    );
    final GuidanceActionRoute? actionRoute = resolveGuidanceActionRoute(
      lesson.actionTarget,
      periodId: _activeController.selectedPeriodId,
    );
    final bool isBusy = _activeController.mutatingLessonId == lesson.id;

    return Card(
      key: const Key('guidance_detail_card'),
      color: colorScheme.secondary.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.28)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Detail Panduan',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('guidance_close_detail_button'),
                  style: TextButton.styleFrom(minimumSize: const Size(64, 44)),
                  onPressed: _activeController.closeLesson,
                  child: const Text('Tutup'),
                ),
              ],
            ),
            Text(lesson.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Status: ${completionStatusLabel(status)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  lesson.content,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (status != LearningCompletionStatus.read &&
                    status != LearningCompletionStatus.completed)
                  OutlinedButton(
                    key: const Key('guidance_detail_mark_read'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 44),
                    ),
                    onPressed: isBusy
                        ? null
                        : () => _activeController.markProgress(
                            lessonId: lesson.id,
                            status: LearningCompletionStatus.read,
                          ),
                    child: Text(isBusy ? 'Menyimpan...' : 'Tandai Dibaca'),
                  ),
                if (status != LearningCompletionStatus.completed)
                  FilledButton(
                    key: const Key('guidance_detail_mark_complete'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(120, 44),
                    ),
                    onPressed: isBusy
                        ? null
                        : () => _activeController.markProgress(
                            lessonId: lesson.id,
                            status: LearningCompletionStatus.completed,
                          ),
                    child: Text(isBusy ? 'Menyimpan...' : 'Tandai Selesai'),
                  )
                else
                  Chip(
                    key: const Key('guidance_detail_completed_badge'),
                    avatar: Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    label: const Text('Selesai dipelajari'),
                  ),
                if (actionRoute != null)
                  FilledButton.tonalIcon(
                    key: const Key('guidance_detail_action_target'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(120, 44),
                    ),
                    onPressed: () =>
                        _navigateToInternalRoute(actionRoute.route),
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: Text(actionRoute.label),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetricTile extends StatelessWidget {
  const _SummaryMetricTile({
    required this.label,
    required this.value,
    required this.highlightColor,
  });

  final String label;
  final String value;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label, style: theme.textTheme.labelSmall),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: highlightColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    super.key,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      color: backgroundColor,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(icon, color: foregroundColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foregroundColor,
                    ),
                  ),
                ),
              ],
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(110, 44),
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
