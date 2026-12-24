import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/user.dart';

abstract class AuthRepository {
  Future<Either<Failure, User>> signIn({
    required String email,
    required String password,
  });

  Future<Either<Failure, User>> signUp({
    required String email,
    required String password,
    required String fullName,
  });

  Future<Either<Failure, User>> signInWithGoogle();

  Future<Either<Failure, Unit>> signOut();
  Future<Either<Failure, bool>> isSignedIn();
  Future<Either<Failure, User?>> getCurrentUser();

  /// Forgot password: emails a 6-digit code.
  Future<Either<Failure, Unit>> requestPasswordReset(String email);

  /// Checks the emailed code before the new password is asked for.
  Future<Either<Failure, Unit>> verifyResetCode({
    required String email,
    required String code,
  });

  /// Sets a new password with the emailed code. Signs out every phone.
  Future<Either<Failure, Unit>> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  /// Signed in: this phone stays signed in, other phones are signed out.
  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
