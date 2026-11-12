import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:payroll_flutter/data/models/app_user.dart';
import 'package:payroll_flutter/data/repositories/user_repository.dart';
import 'package:payroll_flutter/state/auth_controller.dart';
import 'package:payroll_flutter/state/repository_providers.dart';
import 'package:payroll_flutter/ui/login/login_screen.dart';

class _FakeUserRepository implements UserRepository {
  @override
  Future<AppUser?> authenticate(String email, String password) async => null;

  @override
  Future<List<AppUser>> all() async => const [];
}

Widget _app() => ProviderScope(
      overrides: [
        userRepositoryProvider.overrideWithValue(_FakeUserRepository()),
      ],
      child: const MaterialApp(home: LoginScreen()),
    );

void main() {
  testWidgets('shows validation errors for empty fields', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('rejects malformed email', (tester) async {
    await tester.pumpWidget(_app());

    await tester.enterText(find.byKey(const ValueKey('login-email')), 'not-an-email');
    await tester.enterText(find.byKey(const ValueKey('login-password')), 'secret');
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pump();

    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('shows an error for wrong credentials', (tester) async {
    await tester.pumpWidget(_app());

    await tester.enterText(find.byKey(const ValueKey('login-email')), 'admin@acme.test');
    await tester.enterText(find.byKey(const ValueKey('login-password')), 'wrong');
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('login-error')), findsOneWidget);
    expect(find.text('Invalid email or password.'), findsOneWidget);
  });

  testWidgets('demo account shortcut fills the form', (tester) async {
    await tester.pumpWidget(_app());
    await tester.ensureVisible(find.byKey(const ValueKey('demo-Manager')));
    await tester.tap(find.byKey(const ValueKey('demo-Manager')));
    await tester.pump();

    final email = tester.widget<TextFormField>(find.byKey(const ValueKey('login-email')));
    expect(email.controller?.text, 'manager@acme.test');
  });

  test('auth controller starts signed out', () {
    final container = ProviderContainer(overrides: [
      userRepositoryProvider.overrideWithValue(_FakeUserRepository()),
    ]);
    addTearDown(container.dispose);
    expect(container.read(authControllerProvider), isNull);
  });
}
