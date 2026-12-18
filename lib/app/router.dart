import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'theme/sakuva_theme.dart';
import 'widgets/sakuva_ui.dart';

import '../features/auth/auth_state.dart';
import '../features/auth/login_page.dart';
import '../features/auth/logout_confirmation_dialog.dart';
import '../features/auth/register_page.dart';
import '../features/auth/session_controller.dart';
import '../features/budgets/budgets_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/financial/data/sakuva_financial_api.dart';
import '../features/forecast/forecast_page.dart';
import '../features/guidance/guidance_page.dart';
import '../features/health_check/health_check_page.dart';
import '../features/insights/insights_page.dart';
import '../features/profile/consent_gate.dart';
import '../features/profile/onboarding_page.dart';
import '../features/profile/settings_page.dart';
import '../features/scenario_lab/scenario_lab_page.dart';
import '../features/team/team_page.dart';
import '../features/tracking/tracking_page.dart';
import '../features/transactions/quick_add_page.dart';
import '../features/transactions/transactions_page.dart';
import '../features/what_if/what_if_page.dart';

String? authRedirect(AuthStatus status, String location) {
  final bool isAuthRoute = location == '/login' || location == '/register';
  final bool isProtectedRoute = location.startsWith('/app');
  final bool isLoadingRoute = location == '/auth/loading';
  final bool isRootRoute = location == '/';

  if (status == AuthStatus.loading) {
    if (isLoadingRoute) {
      return null;
    }
    return '/auth/loading';
  }
  if (status == AuthStatus.signedOut) {
    if (isProtectedRoute || isLoadingRoute || isRootRoute) {
      return '/login';
    }
    return null;
  }
  if (status == AuthStatus.failure) {
    if (isProtectedRoute || isLoadingRoute || isRootRoute) {
      return '/login';
    }
    return null;
  }
  if (status == AuthStatus.signedIn) {
    if (isAuthRoute || isLoadingRoute || isRootRoute) {
      return '/app';
    }
    return null;
  }
  return null;
}

/// Fail-closed consent redirect for authenticated `/app/*` routes.
///
/// `/app/onboarding` is always reachable by signed-in users (no redirect loops
/// and supports under-18 guardian acknowledgement recovery from Settings).
String? consentRedirect({
  required ConsentLoadPhase phase,
  required ConsentGateStatus gate,
  required String location,
}) {
  if (!location.startsWith('/app') || location == '/app/onboarding') {
    return null;
  }
  if (phase != ConsentLoadPhase.loaded) {
    return null;
  }
  if (gate.isSatisfied) {
    return null;
  }
  if (gate.failureReason == ConsentGateFailureReason.apiError) {
    return null;
  }
  return '/app/onboarding';
}

const List<({String path, String label, IconData icon, IconData selectedIcon})>
_shellDestinations =
    <({String path, String label, IconData icon, IconData selectedIcon})>[
      (
        path: '/app',
        label: 'Beranda',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
      ),
      (
        path: '/app/transactions',
        label: 'Transaksi',
        icon: Icons.swap_horiz_rounded,
        selectedIcon: Icons.swap_horiz_rounded,
      ),
      (
        path: '/app/budgets',
        label: 'Anggaran',
        icon: Icons.pie_chart_outline_rounded,
        selectedIcon: Icons.pie_chart_rounded,
      ),
      (
        path: '/app/insights',
        label: 'Insight',
        icon: Icons.bar_chart_rounded,
        selectedIcon: Icons.bar_chart_rounded,
      ),
      (
        path: '/app/settings',
        label: 'Profil',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ];

int _selectedDestinationIndex(String location) {
  if (location.startsWith('/app/transactions') ||
      location.startsWith('/app/quick-add')) {
    return 1;
  }
  if (location.startsWith('/app/budgets') ||
      location.startsWith('/app/what-if') ||
      location.startsWith('/app/scenario-lab')) {
    return 2;
  }
  if (location.startsWith('/app/insights') ||
      location.startsWith('/app/forecast') ||
      location.startsWith('/app/guidance') ||
      location.startsWith('/app/health-check')) {
    return 3;
  }
  if (location.startsWith('/app/settings') ||
      location.startsWith('/app/team')) {
    return 4;
  }
  return 0;
}

class _AppShellScaffold extends StatefulWidget {
  const _AppShellScaffold({
    required this.location,
    required this.session,
    required this.consentController,
    required this.child,
  });

  final String location;
  final SessionController session;
  final ConsentGateController? consentController;
  final Widget child;

  @override
  State<_AppShellScaffold> createState() => _AppShellScaffoldState();
}

class _AppShellScaffoldState extends State<_AppShellScaffold> {
  bool _isLogoutDialogOpen = false;

  Future<void> _handleLogoutPressed() async {
    if (_isLogoutDialogOpen || !mounted) {
      return;
    }
    _isLogoutDialogOpen = true;
    try {
      await showLogoutConfirmationDialog(
        context,
        onConfirmLogout: () => widget.session.signOut(),
      );
    } finally {
      _isLogoutDialogOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ConsentGateController? consent = widget.consentController;
    if (consent == null) {
      return _buildScaffold(context);
    }
    return ListenableBuilder(
      listenable: consent,
      builder: (context, _) => _buildScaffold(context),
    );
  }

  Widget _buildScaffold(BuildContext context) {
    final ConsentGateController? consent = widget.consentController;
    final bool isOnboarding = widget.location == '/app/onboarding';
    final bool showNavBar =
        !isOnboarding && (consent == null || consent.isSatisfied);

    Widget body = widget.child;
    if (consent != null && !isOnboarding && !consent.isSatisfied) {
      if (consent.phase != ConsentLoadPhase.loaded) {
        body = const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Memverifikasi profil dan persetujuan...'),
              ],
            ),
          ),
        );
      } else if (consent.gate.failureReason ==
          ConsentGateFailureReason.apiError) {
        body = Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  consent.errorMessage ??
                      'Status persetujuan belum dapat diverifikasi saat ini.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(140, 48),
                  ),
                  onPressed: () {
                    consent.refresh();
                  },
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const SakuvaBrandMark(showWordmark: true, size: 34),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: OutlinedButton(
              key: const Key('app_shell_logout_button'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(84, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                side: const BorderSide(color: SakuvaTheme.border),
                foregroundColor: SakuvaTheme.darkNeutral,
              ),
              onPressed: _handleLogoutPressed,
              child: const Text('Keluar'),
            ),
          ),
        ],
      ),
      body: SafeArea(top: false, child: body),
      bottomNavigationBar: showNavBar
          ? Builder(
              builder: (BuildContext context) {
                final double screenWidth = MediaQuery.sizeOf(context).width;
                final bool isNarrow = screenWidth < 400;
                final NavigationBarThemeData baseNavTheme = Theme.of(context)
                    .navigationBarTheme;
                return DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(color: SakuvaTheme.border, width: 1),
                    ),
                  ),
                  child: NavigationBarTheme(
                    data: baseNavTheme.copyWith(
                      labelPadding: const EdgeInsets.symmetric(horizontal: 2),
                      labelTextStyle: isNarrow
                          ? WidgetStateProperty.resolveWith<TextStyle>((
                              states,
                            ) {
                              final bool selected = states.contains(
                                WidgetState.selected,
                              );
                              return TextStyle(
                                fontFamily: SakuvaTheme.fontFamily,
                                fontSize: 10.5,
                                height: 14 / 10.5,
                                letterSpacing: -0.25,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? SakuvaTheme.deepForest
                                    : SakuvaTheme.mutedForeground,
                                overflow: TextOverflow.ellipsis,
                              );
                            })
                          : baseNavTheme.labelTextStyle,
                    ),
                    child: NavigationBar(
                      selectedIndex: _selectedDestinationIndex(widget.location),
                      onDestinationSelected: (int index) {
                        context.go(_shellDestinations[index].path);
                      },
                      destinations: _shellDestinations
                          .map(
                            (dest) => NavigationDestination(
                              icon: Icon(dest.icon),
                              selectedIcon: Icon(dest.selectedIcon),
                              label: dest.label,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                );
              },
            )
          : null,
    );
  }
}

class _StageOneRouteSlot extends StatelessWidget {
  const _StageOneRouteSlot({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

GoRouter createAppRouter(
  SessionController session, {
  SakuvaFinancialApi? financialApi,
  ConsentGateController? consentController,
}) {
  final Listenable refreshListenable = consentController != null
      ? Listenable.merge(<Listenable>[session, consentController])
      : session;

  return GoRouter(
    initialLocation: '/app',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final path = state.uri.path;
      final authTarget = authRedirect(session.state.status, path);
      if (authTarget != null) {
        return authTarget;
      }

      if (session.state.status == AuthStatus.signedIn &&
          consentController != null) {
        return consentRedirect(
          phase: consentController.phase,
          gate: consentController.gate,
          location: path,
        );
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/auth/loading',
        builder: (context, state) => const Scaffold(
          backgroundColor: SakuvaTheme.background,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    SakuvaBrandMark(showWordmark: true, size: 54),
                    SizedBox(height: 24),
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        color: SakuvaTheme.deepForest,
                      ),
                    ),
                    SizedBox(height: 14),
                    Text(
                      'Menyiapkan sesi SAKUVA...',
                      style: TextStyle(
                        color: SakuvaTheme.mutedForeground,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginPage(
          error: session.state.status == AuthStatus.failure
              ? session.state.error
              : null,
          onSubmit: (email, password) =>
              session.signIn(email: email, password: password),
          onNavigateToRegister: () => context.go('/register'),
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => RegisterPage(
          onSubmit: (email, password) =>
              session.signUp(email: email, password: password),
          onNavigateToLogin: () => context.go('/login'),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) => _AppShellScaffold(
          location: state.uri.path,
          session: session,
          consentController: consentController,
          child: child,
        ),
        routes: <RouteBase>[
          GoRoute(
            path: '/app',
            builder: (context, state) => financialApi != null
                ? DashboardPage(api: financialApi)
                : const _StageOneRouteSlot(
                    title: 'Dashboard SAKUVA',
                    subtitle: 'SAKUVA — Uangmu, Lebih Terarah.',
                  ),
          ),
          GoRoute(
            path: '/app/insights',
            builder: (context, state) => financialApi != null
                ? InsightsPage(
                    api: financialApi,
                    initialPeriodId: state.uri.queryParameters['period_id'],
                  )
                : const _StageOneRouteSlot(
                    title: 'Ritme Saku',
                    subtitle: 'Wawasan pola pengeluaran berbasis aturan.',
                  ),
          ),
          GoRoute(
            path: '/app/health-check',
            builder: (context, state) => financialApi != null
                ? HealthCheckPage(
                    api: financialApi,
                    initialPeriodId: state.uri.queryParameters['period_id'],
                  )
                : const _StageOneRouteSlot(
                    title: 'Cek Kesehatan Keuangan',
                    subtitle: 'Evaluasi kebiasaan uang saku secara transparan dan hanya-baca.',
                  ),
          ),
          GoRoute(
            path: '/app/forecast',
            builder: (context, state) => financialApi != null
                ? ForecastPage(
                    api: financialApi,
                    initialPeriodId: state.uri.queryParameters['period_id'],
                  )
                : const _StageOneRouteSlot(
                    title: 'Prediksi Saku',
                    subtitle: 'Estimasi pengeluaran dan proyeksi saldo berbasis SMA-7.',
                  ),
          ),
          GoRoute(
            path: '/app/guidance',
            builder: (context, state) => financialApi != null
                ? GuidancePage(
                    api: financialApi,
                    initialPeriodId: state.uri.queryParameters['period_id'],
                    initialLessonId: state.uri.queryParameters['lesson'],
                  )
                : const _StageOneRouteSlot(
                    title: 'Panduan Saku',
                    subtitle: 'Panduan finansial kontekstual untuk mengelola uang saku.',
                  ),
          ),
          GoRoute(
            path: '/app/onboarding',
            builder: (context, state) =>
                financialApi != null && consentController != null
                ? OnboardingPage(
                    api: financialApi,
                    consentController: consentController,
                  )
                : const _StageOneRouteSlot(
                    title: 'Onboarding & Persetujuan',
                    subtitle: 'Lengkapi profil dan persetujuan privasi SAKUVA.',
                  ),
          ),
          GoRoute(
            path: '/app/transactions',
            builder: (context, state) => financialApi != null
                ? TransactionsPage(api: financialApi)
                : const _StageOneRouteSlot(
                    title: 'Transaksi',
                    subtitle: 'Pencatatan pemasukan dan pengeluaran.',
                  ),
          ),
          GoRoute(
            path: '/app/quick-add',
            builder: (context, state) => financialApi != null
                ? QuickAddPage(api: financialApi)
                : const _StageOneRouteSlot(
                    title: 'Catat Cepat',
                    subtitle:
                        'Input cepat pengeluaran dengan nominal dan kategori.',
                  ),
          ),
          GoRoute(
            path: '/app/budgets',
            builder: (context, state) => financialApi != null
                ? BudgetsPage(api: financialApi)
                : const _StageOneRouteSlot(
                    title: 'Anggaran',
                    subtitle: 'Pengelolaan anggaran periode dan kategori.',
                  ),
          ),
          GoRoute(
            path: '/app/what-if',
            builder: (context, state) => financialApi != null
                ? WhatIfPage(
                    api: financialApi,
                    initialPeriodId: state.uri.queryParameters['period_id'],
                  )
                : const _StageOneRouteSlot(
                    title: 'Simulasi What If?',
                    subtitle: 'Uji dampak keputusan keuangan secara simulasi sebelum bertindak.',
                  ),
          ),
          GoRoute(
            path: '/app/scenario-lab',
            builder: (context, state) => const ScenarioLabPage(),
          ),
          GoRoute(
            path: '/app/tracking',
            builder: (context, state) => financialApi != null
                ? TrackingPage(api: financialApi)
                : const _StageOneRouteSlot(
                    title: 'Tracking Harian',
                    subtitle: 'Check-in harian dan ringkasan pengeluaran.',
                  ),
          ),
          GoRoute(
            path: '/app/settings',
            builder: (context, state) =>
                financialApi != null && consentController != null
                ? SettingsPage(
                    api: financialApi,
                    consentController: consentController,
                  )
                : const _StageOneRouteSlot(
                    title: 'Pengaturan',
                    subtitle: 'Profil, periode keuangan, dan kategori.',
                  ),
          ),
          GoRoute(
            path: '/app/team',
            builder: (context, state) => const DevelopmentTeamPage(),
          ),
        ],
      ),
    ],
  );
}
