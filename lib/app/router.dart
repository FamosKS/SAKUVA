import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_state.dart';
import '../features/auth/session_controller.dart';
import '../features/auth/login_page.dart';
import '../features/auth/register_page.dart';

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

GoRouter createAppRouter(SessionController session) {
  return GoRouter(
    initialLocation: '/app',
    refreshListenable: session,
    redirect: (context, state) =>
        authRedirect(session.state.status, state.uri.path),
    routes: [
      GoRoute(
        path: '/auth/loading',
        builder: (context, state) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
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
      GoRoute(
        path: '/app',
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('SAKUVA')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('SAKUVA'),
                const SizedBox(height: 16),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(120, 48),
                  ),
                  onPressed: () {
                    session.signOut();
                  },
                  child: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
