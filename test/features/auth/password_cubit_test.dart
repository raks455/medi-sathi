import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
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
  setUp(() => repository = MockAuthRepository());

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

  test('remember me keeps only the email, and forgets it on request', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = RememberMeStorage(prefs);
    expect(store.email, isNull);
    await store.remember('  sita@example.com ');
    expect(store.email, 'sita@example.com');
    expect(prefs.getKeys(), {'remembered_email'});
    await store.forget();
    expect(store.email, isNull);
  });
}
