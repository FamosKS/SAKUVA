import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'SDK emits initialSession and starts with no synthetic session',
    () async {
      await Supabase.initialize(
        url: 'https://synthetic-project.supabase.co',
        publishableKey: 'synthetic-publishable-key',
        authOptions: const FlutterAuthClientOptions(
          persistSession: false,
          autoRefreshToken: false,
        ),
      );

      final initial =
          await Supabase.instance.client.auth.onAuthStateChange.first;

      expect(initial.event, AuthChangeEvent.initialSession);
      expect(initial.session, isNull);
      expect(Supabase.instance.client.auth.currentSession, isNull);
    },
  );
}
