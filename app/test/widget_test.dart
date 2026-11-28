import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:main_dor/presentation/auth/auth_test_app.dart';
import 'package:main_dor/presentation/auth/auth_cubit.dart';

import 'support/fake_auth_service.dart';

void main() {
  testWidgets('temporary login shows the role and supports logout', (
    tester,
  ) async {
    final service = FakeAuthService();
    final cubit = AuthCubit(service);
    addTearDown(() async {
      await cubit.close();
      await service.events.close();
    });
    await tester.pumpWidget(
      BlocProvider.value(value: cubit, child: const AuthTestApp()),
    );

    expect(find.text("Main d'Or"), findsOneWidget);
    expect(find.text('Not logged in'), findsOneWidget);

    await tester.tap(find.text('Test Login'));
    await tester.pumpAndSettle();
    expect(find.text('Logged in\nRole: client'), findsOneWidget);

    await tester.tap(find.text('Test Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Not logged in'), findsOneWidget);
  });
}
