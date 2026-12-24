import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../data/datasources/remember_me_storage.dart';
import '../../domain/repositories/auth_repository.dart';

enum PasswordStatus { idle, loading, codeSent, codeVerified, done, failure }

class PasswordState extends Equatable {
  final PasswordStatus status;
  final String? message;

  /// Forgot password: the code has been emailed, so the screen asks for it.
  final bool codeRequested;

  const PasswordState({
    this.status = PasswordStatus.idle,
    this.message,
    this.codeRequested = false,
  });

  bool get loading => status == PasswordStatus.loading;

  PasswordState copyWith({PasswordStatus? status, String? message}) =>
      PasswordState(
        status: status ?? this.status,
        message: message,
        codeRequested: codeRequested || status == PasswordStatus.codeSent,
      );

  @override
  List<Object?> get props => [status, message, codeRequested];
}

/// Forgot password (send code, check it, then set the new password) and
/// change password. One cubit serves the three forgot-password screens.
class PasswordCubit extends Cubit<PasswordState> {
  final AuthRepository repository;

  /// Keeps a remembered login ("Remember me") on the new password.
  final RememberMeStorage? rememberMe;

  PasswordCubit(this.repository, {this.rememberMe})
      : super(const PasswordState());

  Future<void> sendCode(String email) async {
    if (state.loading) return;
    emit(state.copyWith(status: PasswordStatus.loading));
    final result = await repository.requestPasswordReset(email);
    emit(result.fold(
      (f) => state.copyWith(status: PasswordStatus.failure, message: f.message),
      (_) => state.copyWith(status: PasswordStatus.codeSent),
    ));
  }

  Future<void> verifyCode({required String email, required String code}) =>
      _run(() => repository.verifyResetCode(email: email, code: code),
          success: PasswordStatus.codeVerified);

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _run(() async {
        final result = await repository.resetPassword(
            email: email, code: code, newPassword: newPassword);
        if (result.isRight()) {
          await rememberMe?.updatePassword(email, newPassword);
        }
        return result;
      });

  /// [email]: the signed-in account, to update a remembered login.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    String? email,
  }) =>
      _run(() async {
        final result = await repository.changePassword(
            currentPassword: currentPassword, newPassword: newPassword);
        if (result.isRight() && email != null && email.isNotEmpty) {
          await rememberMe?.updatePassword(email, newPassword);
        }
        return result;
      });

  Future<void> _run(Future<Either<Failure, Unit>> Function() call,
      {PasswordStatus success = PasswordStatus.done}) async {
    if (state.loading) return;
    emit(state.copyWith(status: PasswordStatus.loading));
    final result = await call();
    emit(result.fold(
      (f) => state.copyWith(status: PasswordStatus.failure, message: f.message),
      (_) => state.copyWith(status: success),
    ));
  }
}
