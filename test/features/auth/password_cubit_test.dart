import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medisathi/core/error/failures.dart';
import 'package:medisathi/features/auth/data/datasources/remember_me_storage.dart';
import 'package:medisathi/features/auth/domain/repositories/auth_repository.dart';
import 'package:medisathi/features/auth/presentation/cubit/password_cubit.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;
  late RememberMeStorage remembered;
  setUp(() async {
    repository = MockAuthRepository();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    remembered = RememberMeStorage(await SharedPreferences.getInstance());
  });

  group('forgot password', () {
    blocTest<PasswordCubit, PasswordState>(
      'asks for the code once it is sent, and stays there after a wrong code',
      setUp: () {
        when(() => repository.requestPasswordReset('sita@example.com'))
            .thenAnswer((_) async => Right(unit));
        when(() => repository.resetPassword(
                  email: 'sita@example.com',
                  code: '000000',
                  newPassword: 'new-password',
                ))
            .thenAnswer((_) async =>
                const Left(ServerFailure('The code is wrong or has expired.')));
      },
      build: () => PasswordCubit(repository),
      act: (c) async {
        await c.sendCode('sita@example.com');
        await c.resetPassword(
            email: 'sita@example.com',
            code: '000000',
            newPassword: 'new-password');
      },
      expect: () => const [
        PasswordState(status: PasswordStatus.loading),
        PasswordState(status: PasswordStatus.codeSent, codeRequested: true),
        PasswordState(status: PasswordStatus.loading, codeRequested: true),
        PasswordState(
            status: PasswordStatus.failure,
            message: 'The code is wrong or has expired.',
            codeRequested: true),
      ],
    );

    blocTest<PasswordCubit, PasswordState>(
      'a failed send keeps the email step',
      setUp: () => when(() => repository.requestPasswordReset(any()))
          .thenAnswer((_) async => const Left(NetworkFailure('No internet'))),
      build: () => PasswordCubit(repository),
      act: (c) => c.sendCode('sita@example.com'),
      expect: () => const [
        PasswordState(status: PasswordStatus.loading),
        PasswordState(status: PasswordStatus.failure, message: 'No internet'),
      ],
    );
  });

  blocTest<PasswordCubit, PasswordState>(
    'change password reports done',
    setUp: () => when(() => repository.changePassword(
          currentPassword: 'old-password',
          newPassword: 'new-password',
        )).thenAnswer((_) async => Right(unit)),
    build: () => PasswordCubit(repository),
    act: (c) => c.changePassword(
        currentPassword: 'old-password', newPassword: 'new-password'),
    expect: () => const [
      PasswordState(status: PasswordStatus.loading),
      PasswordState(status: PasswordStatus.done),
    ],
  );

  test('remember me keeps the email, and the password in secure storage',
      () async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = RememberMeStorage(prefs);
    expect(store.email, isNull);
    expect(await store.readPassword(), isNull);

    await store.remember('  sita@example.com ', 'secret-pass');
    expect(store.email, 'sita@example.com');
    expect(await store.readPassword(), 'secret-pass');
    // The password is not in plain shared preferences.
    expect(prefs.getKeys(), {'remembered_email'});

    // A password change for another account leaves it alone.
    await store.updatePassword('ram@example.com', 'other');
    expect(await store.readPassword(), 'secret-pass');
    await store.updatePassword('Sita@Example.com', 'new-pass');
    expect(await store.readPassword(), 'new-pass');

    await store.forget();
    expect(store.email, isNull);
    expect(await store.readPassword(), isNull);
  });

  blocTest<PasswordCubit, PasswordState>(
    'a successful change updates the remembered password',
    setUp: () async {
      await remembered.remember('sita@example.com', 'old-password');
      when(() => repository.changePassword(
            currentPassword: 'old-password',
            newPassword: 'new-password',
          )).thenAnswer((_) async => Right(unit));
    },
    build: () => PasswordCubit(repository, rememberMe: remembered),
    act: (c) => c.changePassword(
        currentPassword: 'old-password',
        newPassword: 'new-password',
        email: 'sita@example.com'),
    verify: (_) async =>
        expect(await remembered.readPassword(), 'new-password'),
  );
}
