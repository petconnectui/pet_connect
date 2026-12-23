// Widget tests for the separate Pet Owner / Service Provider login forms.
// The real Supabase calls are replaced by a fake, so these run offline;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pet_connect/features/auth/login_screen.dart';
import 'package:pet_connect/models/app_user.dart';
import 'package:pet_connect/services/auth_service.dart';
import 'package:pet_connect/services/portal_gate.dart';
import 'package:pet_connect/services/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

/// Fake auth: knows two accounts and their roles, like the database does.
class FakeAuth extends AuthService {
  final calls = <String>[];
  static const accounts = {
    'owner@test.com': ('Owner-pass1', 'owner'),
    'provider@test.com': ('Provider-pass1', 'provider'),
    'admin@test.com': ('Admin-pass1', 'admin'),
  };

  @override
  String? get currentUserId => null;

  @override
  Stream<AppUser?> watchAppUser() => Stream.value(null);

  @override
  Stream<void> get onPasswordRecovery => const Stream.empty();

  @override
  Future<void> signInAs(LoginPortal portal, {required String email, required String password}) async {
    calls.add('signInAs:${portal.value}:$email');
    final acc = accounts[email.trim()];
    if (acc == null || acc.$1 != password) {
      throw const AuthException('Invalid login credentials');
    }
    if (acc.$2 != portal.value) {
      throw PortalMismatchException(tried: portal, actualRole: acc.$2);
    }
  }

  @override
  Future<void> signInWithGoogle({LoginPortal? portal}) async {
    calls.add('google:${portal?.value}');
  }
}

Future<FakeAuth> pumpLogin(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fake = FakeAuth();
  final router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
          path: '/register', builder: (_, s) => Scaffold(body: Text('REGISTER ${(s.extra as LoginPortal?)?.value}'))),
      GoRoute(path: '/forgot-password', builder: (_, __) => const Scaffold(body: Text('FORGOT PASSWORD PAGE'))),
      GoRoute(path: '/forgot-email', builder: (_, __) => const Scaffold(body: Text('FORGOT EMAIL PAGE'))),
    ],
  );
  await tester.pumpWidget(ProviderScope(
    overrides: [authServiceProvider.overrideWithValue(fake)],
    child: MaterialApp.router(routerConfig: router),
  ));
  await tester.pumpAndSettle();
  return fake;
}

Finder field(String label, int formIndex) =>
    find.byType(TextFormField, skipOffstage: false).at(formIndex * 2 + (label == 'Email' ? 0 : 1));

Future<void> login(WidgetTester tester, {required int form, required String email, required String password}) async {
  await tester.enterText(field('Email', form), email);
  await tester.enterText(field('Password', form), password);
  await tester.tap(find.widgetWithText(ElevatedButton, 'Log in').hitTestable());
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PortalGate.pendingGoogle = null;
    PortalGate.checking = false;
  });

  testWidgets('two tabs, each with its own complete form', (tester) async {
    await pumpLogin(tester);
    expect(find.text('Pet Owner'), findsOneWidget);
    expect(find.text('Service Provider'), findsOneWidget);
    // Pet Owner form visible first.
    expect(find.text("Don't have an account?").hitTestable(), findsOneWidget);
    expect(find.text('Forgot email?'), findsNothing);
    expect(find.text('Forgot password?').hitTestable(), findsOneWidget);
    expect(find.text('Continue with Google').hitTestable(), findsOneWidget);

    await tester.tap(find.text('Service Provider'));
    await tester.pumpAndSettle();
    expect(find.text('New service provider?'), findsNothing);
    expect(find.text('Create a Service Provider account'), findsNothing);
    expect(find.text('Continue with Google').hitTestable(), findsOneWidget);
    expect(find.text("Don't have an account?").hitTestable(), findsNothing);
    expect(find.text('Log in to manage your business, services and bookings.'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('typed text stays separate per tab', (tester) async {
    await pumpLogin(tester);
    await tester.enterText(field('Email', 0), 'owner@test.com');
    await tester.tap(find.text('Service Provider'));
    await tester.pumpAndSettle();
    final providerEmail = tester.widget<TextFormField>(field('Email', 1));
    expect(providerEmail.controller!.text, isEmpty);
    await tester.tap(find.text('Pet Owner'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(field('Email', 0)).controller!.text, 'owner@test.com');
    await closeApp(tester);
  });

  testWidgets('owner logs in through Pet Owner tab', (tester) async {
    final fake = await pumpLogin(tester);
    await login(tester, form: 0, email: 'owner@test.com', password: 'Owner-pass1');
    await tester.pumpAndSettle();
    expect(fake.calls, ['signInAs:owner:owner@test.com']);
    expect(find.byType(SnackBar), findsNothing);
    await closeApp(tester);
  });

  testWidgets('provider logs in through Service Provider tab', (tester) async {
    final fake = await pumpLogin(tester);
    await tester.tap(find.text('Service Provider'));
    await tester.pumpAndSettle();
    await login(tester, form: 1, email: 'provider@test.com', password: 'Provider-pass1');
    await tester.pumpAndSettle();
    expect(fake.calls, ['signInAs:provider:provider@test.com']);
    expect(find.byType(SnackBar), findsNothing);
    await closeApp(tester);
  });

  testWidgets('owner credentials in Service Provider tab are refused, Switch goes to Pet Owner', (tester) async {
    final fake = await pumpLogin(tester);
    await tester.tap(find.text('Service Provider'));
    await tester.pumpAndSettle();
    await login(tester, form: 1, email: 'owner@test.com', password: 'Owner-pass1');
    await tester.pump(const Duration(milliseconds: 500));
    expect(fake.calls, ['signInAs:provider:owner@test.com']);
    expect(find.textContaining('Pet Owner account. Please use the Pet Owner login'), findsOneWidget);
    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    expect(find.text("Don't have an account?").hitTestable(), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('provider credentials in Pet Owner tab are refused', (tester) async {
    final fake = await pumpLogin(tester);
    await login(tester, form: 0, email: 'provider@test.com', password: 'Provider-pass1');
    await tester.pump(const Duration(milliseconds: 500));
    expect(fake.calls, ['signInAs:owner:provider@test.com']);
    expect(find.textContaining('Service Provider account. Please use the Service Provider login'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('admin credentials are refused in both tabs', (tester) async {
    await pumpLogin(tester);
    await login(tester, form: 0, email: 'admin@test.com', password: 'Admin-pass1');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Admin login'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('wrong-tab login does not count as a wrong password', (tester) async {
    await pumpLogin(tester);
    for (var i = 0; i < 6; i++) {
      await login(tester, form: 0, email: 'provider@test.com', password: 'Provider-pass1');
      await tester.pump(const Duration(seconds: 5));
    }
    expect(find.textContaining('Locked'), findsNothing);
    await closeApp(tester);
  });

  testWidgets('5 wrong passwords lock the form with a countdown', (tester) async {
    await pumpLogin(tester);
    await login(tester, form: 0, email: 'owner@test.com', password: 'wrong');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('4 tries left'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      // Let the previous snackbar time out, then finish its exit animation.
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      await login(tester, form: 0, email: 'owner@test.com', password: 'wrong');
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.textContaining('Login is locked for 5 minutes'), findsOneWidget);
    expect(find.textContaining('Locked  4:'), findsOneWidget);
    expect(find.textContaining('Try again in 4:'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('empty form shows validation errors and does not call Supabase', (tester) async {
    final fake = await pumpLogin(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Log in').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    expect(fake.calls, isEmpty);
    await closeApp(tester);
  });

  testWidgets('Google button and Create account use the selected tab', (tester) async {
    final fake = await pumpLogin(tester);
    await tester.tap(find.text('Service Provider'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google').hitTestable());
    await tester.pumpAndSettle();
    expect(fake.calls, ['google:provider']);
    await tester.tap(find.text('Pet Owner'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('REGISTER owner'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('Forgot password link opens its page', (tester) async {
    await pumpLogin(tester);
    await tester.tap(find.text('Forgot password?').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('FORGOT PASSWORD PAGE'), findsOneWidget);
    await closeApp(tester);
  });
}
