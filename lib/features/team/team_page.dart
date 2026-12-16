import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/sakuva_theme.dart';
import '../../app/widgets/sakuva_ui.dart';
import 'team_data.dart';

/// Dedicated SAKUVA development team page accessible from Profil (/app/settings).
class DevelopmentTeamPage extends StatelessWidget {
  const DevelopmentTeamPage({super.key, this.onBack});

  final VoidCallback? onBack;

  void _handleBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
      return;
    }
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go('/app/settings');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ColoredBox(
      color: SakuvaTheme.background,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool useTwoColumns = constraints.maxWidth >= 720;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        key: const Key('team_back_button'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(100, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          side: const BorderSide(color: SakuvaTheme.border),
                          foregroundColor: SakuvaTheme.darkNeutral,
                          backgroundColor: SakuvaTheme.surface,
                        ),
                        onPressed: () => _handleBack(context),
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Kembali'),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildHeaderBanner(theme),
                    const SizedBox(height: 20),
                    if (useTwoColumns)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          for (
                            int i = 0;
                            i < kSakuvaTeamMembers.length;
                            i++
                          ) ...<Widget>[
                            if (i > 0) const SizedBox(width: 16),
                            Expanded(
                              child: _TeamMemberCard(
                                member: kSakuvaTeamMembers[i],
                              ),
                            ),
                          ],
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (
                            int i = 0;
                            i < kSakuvaTeamMembers.length;
                            i++
                          ) ...<Widget>[
                            if (i > 0) const SizedBox(height: 14),
                            _TeamMemberCard(member: kSakuvaTeamMembers[i]),
                          ],
                        ],
                      ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: SakuvaTheme.surfaceMuted,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: SakuvaTheme.border),
                      ),
                      child: Text(
                        'SAKUVA — "Uangmu, Lebih Terarah." Alat edukasi dan pencatatan keuangan pribadi untuk pelajar dan mahasiswa.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: SakuvaTheme.mutedForeground,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeaderBanner(ThemeData theme) {
    return Container(
      key: const Key('team_header_banner'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SakuvaTheme.deepForest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            kSakuvaTeamEyebrow.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: SakuvaTheme.freshMint,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            kSakuvaTeamTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            kSakuvaTeamDescription,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
              ),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.school_outlined,
                        size: 16,
                        color: SakuvaTheme.freshMint,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Program Studi Informatika',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: SakuvaTheme.freshMint,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${kSakuvaTeamMembers.length} Anggota Tim',
                  style: SakuvaTheme.tabularNumStyle(
                    theme.textTheme.bodySmall,
                    color: Colors.white.withValues(alpha: 0.80),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamMemberCard extends StatelessWidget {
  const _TeamMemberCard({required this.member});

  final SakuvaTeamMember member;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      key: Key('team_member_card_${member.nim}'),
      decoration: BoxDecoration(
        color: SakuvaTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SakuvaTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(
            height: 3,
            child: ColoredBox(color: SakuvaTheme.deepForest),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: SakuvaTheme.deepForest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.school_outlined,
                        size: 26,
                        color: SakuvaTheme.freshMint,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          SakuvaStatusPill(
                            label: member.role,
                            backgroundColor: SakuvaTheme.secondary,
                            foregroundColor: SakuvaTheme.deepForest,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            member.fullName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: SakuvaTheme.darkNeutral,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 2,
                            children: <Widget>[
                              Text(
                                'NIM ${member.nim}',
                                style: SakuvaTheme.tabularNumStyle(
                                  theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                  color: SakuvaTheme.deepForest,
                                ),
                              ),
                              Text(
                                '•',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: SakuvaTheme.mutedForeground,
                                ),
                              ),
                              Text(
                                'Program Studi ${member.studyProgram}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: SakuvaTheme.mutedForeground,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: SakuvaTheme.border),
                const SizedBox(height: 14),
                Text(
                  'KONTRIBUSI PENGEMBANGAN',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: SakuvaTheme.deepForest,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  member.contribution,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: SakuvaTheme.darkNeutral.withValues(alpha: 0.88),
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
