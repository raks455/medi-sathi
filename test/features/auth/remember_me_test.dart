import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:medisathi/core/l10n/l10n.dart';
import 'package:medisathi/core/router/app_routes.dart';
import 'package:medisathi/features/auth/data/datasources/remember_me_storage.dart';
import 'package:medisathi/features/auth/domain/entities/user.dart';
import 'package:medisathi/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:medisathi/features/auth/presentation/pages/sign_in_page.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

/// The sign-in screen with "Remember me": what it fills in, what it keeps
/// after a sign-in, and what it tells the phone's password manager.
void main() {
  setUpAll(() => registerFallbackValue(const SignOutRequested()));
  late MockAuthBloc bloc;
  late RememberMeStorage storage;
  late LanguageCubit language;

  /// What the screen told the password manager (true: offer to save).
  List<Object?> autofillSaves(WidgetTester tester) => tester.testTextInput.log
      .where((c) => c.method == 'TextInput.finishAutofillContext')
      .map((c) => c.arguments)
      .toList();

  Future<void> pumpSignIn(WidgetTester tester, {String? initialEmail}) async {
    final router = GoRouter(
      initialLocation: AppRoutes.signIn,
      routes: [
        GoRoute(
          path: AppRoutes.signIn,
          builder: (_, __) => BlocProvider<AuthBloc>.value(
            value: bloc,
            child: SignInPage(rememberMe: storage, initialEmail: initialEmail),
          ),
        ),
        GoRoute(path: AppRoutes.home, builder: (_, __) => const Text('HOME')),
      ],
    );
    await tester.pumpWidget(BlocProvider.value(
      value: language,
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
  }

  /// Types the password, sets the tick box, taps "Sign in" and lets the
  /// bloc answer "signed in".
  Future<void> signIn(WidgetTester tester, {required bool remember}) async {
    await tester.enterText(find.byType(TextFormField).last, 'secret-pass');
    final box = tester.widget<Checkbox>(find.byType(Checkbox));
    if (box.value != remember) await tester.tap(find.byType(Checkbox));
    await tester.pump();
    final button = find.widgetWithText(ElevatedButton, 'Sign in');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pump();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    storage = RememberMeStorage(prefs);
    language = LanguageCubit(prefs);
    bloc = MockAuthBloc();
  });

  /// The bloc says "signed in" only once the form is sent, like the real one.
  void signedInAfterSubmit() {
    final states = StreamController<AuthState>();
    whenListen(bloc, states.stream, initialState: const AuthState());
    when(() => bloc.add(any())).thenAnswer((call) {
      if (call.positionalArguments.first is SignInSubmitted) {
        states
          ..add(const AuthState(status: AuthStatus.loading))
          ..add(const AuthState(
            status: AuthStatus.authenticated,
            user: User(id: '1', email: 'sita@example.com', fullName: 'Sita'),
          ));
      }
    });
  }

  testWidgets('fills in the remembered email and password', (tester) async {
    await storage.remember('sita@example.com', 'secret-pass');
    when(() => bloc.state).thenReturn(const AuthState());
    await pumpSignIn(tester);
    expect(find.text('sita@example.com'), findsOneWidget);
    expect(find.text('secret-pass'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });

  testWidgets('another email does not get the remembered password',
      (tester) async {
    await storage.remember('sita@example.com', 'secret-pass');
    when(() => bloc.state).thenReturn(const AuthState());
    await pumpSignIn(tester, initialEmail: 'ram@example.com');
    expect(find.text('secret-pass'), findsNothing);
  });

  testWidgets('ticked: keeps the email and password', (tester) async {
    signedInAfterSubmit();
    await pumpSignIn(tester, initialEmail: 'sita@example.com');
    await signIn(tester, remember: true);
    await tester.pumpAndSettle();

    expect(storage.email, 'sita@example.com');
    expect(await storage.readPassword(), 'secret-pass');
    // The decision at sign-in comes first; closing the screen only cancels.
    expect(autofillSaves(tester).first, true);
    expect(find.text('HOME'), findsOneWidget);
    // Not in plain shared preferences, only in secure storage.
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      expect('${prefs.get(key)}', isNot(contains('secret-pass')));
    }
  });

  testWidgets('unticked: forgets the email and password', (tester) async {
    await storage.remember('sita@example.com', 'old-pass');
    signedInAfterSubmit();
    await pumpSignIn(tester);
    await signIn(tester, remember: false);
    await tester.pumpAndSettle();

    expect(storage.email, isNull);
    expect(await storage.readPassword(), isNull);
    expect(autofillSaves(tester), isNot(contains(true)));
  });
}
