import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/session_controller.dart';
import 'router.dart';
import 'theme/sakuva_theme.dart';

class SakuvaApp extends StatefulWidget {
  const SakuvaApp({super.key, this.sessionController, this.router});

  final SessionController? sessionController;
  final GoRouter? router;

  @override
  State<SakuvaApp> createState() => _SakuvaAppState();
}

class _SakuvaAppState extends State<SakuvaApp> {
  GoRouter? _ownedRouter;

  GoRouter? get _activeRouter => widget.router ?? _ownedRouter;

  @override
  void initState() {
    super.initState();
    if (widget.router == null && widget.sessionController != null) {
      _ownedRouter = createAppRouter(widget.sessionController!);
    }
  }

  @override
  void didUpdateWidget(covariant SakuvaApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.router != null) {
      _disposeOwnedRouter();
      return;
    }

    final bool controllerChanged =
        oldWidget.sessionController != widget.sessionController;
    final bool externalRouterRemoved = oldWidget.router != null;
    if (controllerChanged || externalRouterRemoved) {
      _disposeOwnedRouter();
      if (widget.sessionController != null) {
        _ownedRouter = createAppRouter(widget.sessionController!);
      }
    }
  }

  void _disposeOwnedRouter() {
    _ownedRouter?.dispose();
    _ownedRouter = null;
  }

  @override
  void dispose() {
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
