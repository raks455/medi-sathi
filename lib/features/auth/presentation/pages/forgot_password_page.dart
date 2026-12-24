import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/info_widgets.dart';
import '../cubit/password_cubit.dart';
import '../widgets/auth_submit_button.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/password_field.dart';

/// Forgot password: the user enters their email, gets a 6-digit code by
/// email, then enters the code and a new password on the same screen.
class ForgotPasswordPage extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  static const _resendWait = 60; // seconds, the server's limit too

  final _emailForm = GlobalKey<FormState>();
  final _resetForm = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  Timer? _timer;
  int _wait = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _timer?.cancel();
    setState(() => _wait = _resendWait);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _wait <= 1) {
        t.cancel();
        if (mounted) setState(() => _wait = 0);
        return;
      }
      setState(() => _wait--);
    });
  }

  void _sendCode() {
    FocusScope.of(context).unfocus();
    if (!(_emailForm.currentState?.validate() ?? false)) return;
    context.read<PasswordCubit>().sendCode(_email.text.trim());
  }

  void _reset() {
    FocusScope.of(context).unfocus();
    if (!(_resetForm.currentState?.validate() ?? false)) return;
    context.read<PasswordCubit>().resetPassword(
          email: _email.text.trim(),
          code: _code.text.trim(),
          newPassword: _password.text,
        );
  }

  static String? _validateCode(String? v) {
    final code = v?.trim() ?? '';
    if (code.isEmpty) return 'Enter the code from the email'.tr;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) return 'The code has 6 digits'.tr;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PasswordCubit, PasswordState>(
      listener: (context, state) {
        switch (state.status) {
          case PasswordStatus.codeSent:
            _startResendTimer();
            showInfoSnack(context,
                'If an account uses this email, we sent a code to it.'.tr);
          case PasswordStatus.done:
            // Lets the password manager update the saved password.
            TextInput.finishAutofillContext();
            context.go(Uri(path: AppRoutes.signIn, queryParameters: {
              'email': _email.text.trim(),
              'reset': '1',
            }).toString());
          case PasswordStatus.failure:
            showInfoSnack(context, state.message ?? 'Something went wrong'.tr,
                error: true);
          case PasswordStatus.idle:
          case PasswordStatus.loading:
            break;
        }
      },
      builder: (context, state) {
        final loading = state.loading;
        final step2 = state.codeRequested;
        return Scaffold(
          appBar: AppBar(title: Text('Forgot password'.tr)),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.lock_reset_rounded,
                      size: 64, color: AppColors.primary),
                  const SizedBox(height: 16),
                  Text(
                    step2
                        ? 'Enter the 6-digit code we emailed to {email} and choose a new password.'
                            .trArgs({'email': _email.text.trim()})
                        : 'Enter the email you signed up with. We will email you a code to set a new password.'
                            .tr,
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: AppColors.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 28),
                  Form(
                    key: _emailForm,
                    child: AuthTextField(
                      controller: _email,
                      label: 'Email',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      // Changing the email needs a new code.
                      enabled: !loading && !step2,
                      validator: Validators.email,
                    ),
                  ),
                  if (!step2) ...[
                    const SizedBox(height: 24),
                    AuthSubmitButton(
                      label: 'Send code',
                      isLoading: loading,
                      onPressed: _sendCode,
                    ),
                  ] else ...[
                    const SizedBox(height: 16),
                    AutofillGroup(
                      child: Form(
                        key: _resetForm,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _code,
                              enabled: !loading,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.oneTimeCode],
                              maxLength: 6,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: _validateCode,
                              decoration: InputDecoration(
                                labelText: 'Code from the email'.tr,
                                prefixIcon: const Icon(Icons.pin_outlined),
                                counterText: '',
                              ),
                            ),
                            const SizedBox(height: 16),
                            PasswordField(
                              controller: _password,
                              label: 'New password',
                              enabled: !loading,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.newPassword],
                              validator: Validators.newPassword,
                            ),
                            const SizedBox(height: 16),
                            PasswordField(
                              controller: _confirm,
                              label: 'Confirm new password',
                              enabled: !loading,
                              validator: (v) =>
                                  Validators.confirmPassword(v, _password.text),
                              onSubmitted: _reset,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    AuthSubmitButton(
                      label: 'Set new password',
                      isLoading: loading,
                      onPressed: _reset,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No email? Check your spam folder. The code works for 15 minutes.'
                          .tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13),
                    ),
                    TextButton(
                      onPressed: loading || _wait > 0 ? null : _sendCode,
                      child: Text(_wait > 0
                          ? 'Send a new code in {s} s'.trArgs({'s': _wait})
                          : 'Send a new code'.tr),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
