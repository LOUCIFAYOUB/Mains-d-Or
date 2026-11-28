import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:main_dor/backend_test_main.dart';
import 'package:main_dor/presentation/auth/auth_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'support/fake_auth_service.dart';

void main() {
  late SupabaseClient client;

  setUp(() {
    client = SupabaseClient(
      'https://marketplace.example.test',
      'local-test-key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient(
        (request) async => http.Response(
          '[]',
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
  });
  tearDown(() => client.dispose());

  testWidgets(
    'independent backend screen gates account features and validates IDs',
    (tester) async {
      final service = FakeAuthService();
      final auth = AuthCubit(service);
      addTearDown(() async {
        await auth.close();
        await service.events.close();
      });
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: MaterialApp(home: BackendTestScreen(client: client)),
        ),
      );
      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('My addresses'), findsNothing);
      await tester.tap(find.text('Product reviews'));
      await tester.pumpAndSettle();
      expect(find.text('Check the information you entered.'), findsOneWidget);

      await auth.signIn(
        email: 'fixture@example.test',
        password: 'only a fixture',
      );
      await tester.pumpAndSettle();
      expect(find.text('My addresses'), findsOneWidget);
      expect(find.text('Pending boutiques'), findsNothing);
    },
  );
}
