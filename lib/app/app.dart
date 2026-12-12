import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_state.dart';
import '../features/auth/session_controller.dart';
import '../features/financial/data/sakuva_financial_api.dart';
import '../features/profile/consent_gate.dart';
import 'router.dart';
import 'theme/sakuva_theme.dart';

class SakuvaApp extends StatefulWidget {
  const SakuvaApp({
    super.key,
    this.sessionController,
    this.router,
    this.financialApi,
    this.consentController,
  });

  final SessionController? sessionController;
  final GoRouter? router;
  final SakuvaFinancialApi? financialApi;
  final ConsentGateController? consentController;

  @override
  State<SakuvaApp> createState() => _SakuvaAppState();
}

class _SakuvaAppState extends State<SakuvaApp> {
  GoRouter? _ownedRouter;
  int _lastObservedRefreshGeneration = 0;
  int _lastRecoveredRefreshGeneration = -1;

  GoRouter? get _activeRouter => widget.router ?? _ownedRouter;

  @override
  void initState() {
    super.initState();
    _attachSessionListener(widget.sessionController);
    if (widget.router == null && widget.sessionController != null) {
      _ownedRouter = createAppRouter(
        widget.sessionController!,
        financialApi: widget.financialApi,
        consentController: widget.consentController,
      );
    }
    _syncConsentForSession();
  }

  @override
  void didUpdateWidget(covariant SakuvaApp oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.sessionController != widget.sessionController) {
      _detachSessionListener(oldWidget.sessionController);
      _attachSessionListener(widget.sessionController);
    }

    if (widget.router != null) {
      _disposeOwnedRouter();
      _syncConsentForSession();
      return;
    }

    final bool controllerChanged =
        oldWidget.sessionController != widget.sessionController;
    final bool apiChanged =
        oldWidget.financialApi != widget.financialApi ||
        oldWidget.consentController != widget.consentController;
    final bool externalRouterRemoved = oldWidget.router != null;

    if (controllerChanged || apiChanged || externalRouterRemoved) {
      _disposeOwnedRouter();
      if (widget.sessionController != null) {
        _ownedRouter = createAppRouter(
          widget.sessionController!,
          financialApi: widget.financialApi,
          consentController: widget.consentController,
        );
      }
    }
    _syncConsentForSession();
  }

  void _attachSessionListener(SessionController? controller) {
    controller?.addListener(_syncConsentForSession);
  }

  void _detachSessionListener(SessionController? controller) {
    controller?.removeListener(_syncConsentForSession);
  }

  void _syncConsentForSession() {
    final session = widget.sessionController;
    final consent = widget.consentController;
    if (session == null || consent == null) {
      return;
    }

    final int refreshGen = session.tokenRefreshGeneration;

    if (session.state.status == AuthStatus.signedIn) {
      if (consent.phase == ConsentLoadPhase.idle) {
        _lastObservedRefreshGeneration = refreshGen;
        consent.refresh();
      } else if (consent.phase == ConsentLoadPhase.loaded &&
          consent.gate.failureReason == ConsentGateFailureReason.apiError &&
          refreshGen > _lastObservedRefreshGeneration &&
          refreshGen != _lastRecoveredRefreshGeneration) {
        _lastObservedRefreshGeneration = refreshGen;
        _lastRecoveredRefreshGeneration = refreshGen;
        consent.refresh();
      } else if (refreshGen > _lastObservedRefreshGeneration) {
        _lastObservedRefreshGeneration = refreshGen;
      }
    } else if (session.state.status == AuthStatus.signedOut ||
        session.state.status == AuthStatus.failure) {
      _lastObservedRefreshGeneration = refreshGen;
      _lastRecoveredRefreshGeneration = -1;
      if (consent.phase != ConsentLoadPhase.idle) {
        consent.reset();
      }
    }
  }

  void _disposeOwnedRouter() {
    _ownedRouter?.dispose();
    _ownedRouter = null;
  }

  @override
  void dispose() {
    _detachSessionListener(widget.sessionController);
    _disposeOwnedRouter();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final GoRouter? router = _activeRouter;
    if (router == null) {
      return MaterialApp(
        title: 'SAKUVA',
        theme: SakuvaTheme.light(),
        home: const Scaffold(body: Center(child: Text('SAKUVA'))),
      );
    }

    return MaterialApp.router(
      title: 'SAKUVA',
      theme: SakuvaTheme.light(),
      routerConfig: router,
    );
  }
}
