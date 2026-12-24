import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/repositories/auth_repository.dart';

enum PasswordStatus { idle, loading, codeSent, done, failure }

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

/// Forgot password (send code, then reset) and change password.
class PasswordCubit extends Cubit<PasswordState> {
  final AuthRepository repository;
  PasswordCubit(this.repository) : super(const PasswordState());

  Future<void> sendCode(String email) async {
    if (state.loading) return;
    emit(state.copyWith(status: PasswordStatus.loading));
    final result = await repository.requestPasswordReset(email);
    emit(result.fold(
      (f) => state.copyWith(status: PasswordStatus.failure, message: f.message),
      (_) => state.copyWith(status: PasswordStatus.codeSent),
    ));
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _run(() => repository.resetPassword(
          email: email, code: code, newPassword: newPassword));

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _run(() => repository.changePassword(
          currentPassword: currentPassword, newPassword: newPassword));

  Future<void> _run(Future<Either<Failure, Unit>> Function() call) async {
    if (state.loading) return;
    emit(state.copyWith(status: PasswordStatus.loading));
    final result = await call();
    emit(result.fold(
      (f) => state.copyWith(status: PasswordStatus.failure, message: f.message),
      (_) => state.copyWith(status: PasswordStatus.done),
    ));
  }
}
