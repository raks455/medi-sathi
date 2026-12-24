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

/// Forgot password, in three screens that share one [PasswordCubit]:
///   1. email          -> the server emails a 6-digit code
///   2. code           -> checked by the server (not used up yet)
///   3. new password   -> set with the same code, then back to sign-in
class ForgotPasswordPage extends StatefulWidget {
  final String initialEmail;
  const ForgotPasswordPage({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

/// Only the screen on top reacts to the cubit: the screens below it share
/// the same cubit and must not push or show messages twice.
bool _isOnTop(BuildContext context) =>
    ModalRoute.of(context)?.isCurrent ?? false;

void _showFailure(BuildContext context, PasswordState state) =>
    showInfoSnack(context, state.message ?? 'Something went wrong'.tr,
        error: true);

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _sendCode() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<PasswordCubit>().sendCode(_email.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PasswordCubit, PasswordState>(
      listener: (context, state) {
        if (!_isOnTop(context)) return;
        if (state.status == PasswordStatus.codeSent) {
          final cubit = context.read<PasswordCubit>();
          Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: cubit,
              child: _VerifyCodePage(email: _email.text.trim()),
            ),
          ));
        } else if (state.status == PasswordStatus.failure) {
          _showFailure(context, state);
        }
      },
      builder: (context, state) => _StepScaffold(
        step: 1,
        icon: Icons.lock_reset_rounded,
        text:
            'Enter the email you signed up with. We will email you a code to set a new password.'
                .tr,
        children: [
          Form(
            key: _formKey,
            child: AuthTextField(
              controller: _email,
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              enabled: !state.loading,
              validator: Validators.email,
            ),
          ),
          const SizedBox(height: 24),
          AuthSubmitButton(
            label: 'Send code',
            isLoading: state.loading,
            onPressed: _sendCode,
          ),
        ],
      ),
    );
  }
}

/// Step 2: the code from the email.
class _VerifyCodePage extends StatefulWidget {
  final String email;
  const _VerifyCodePage({required this.email});

  @override
  State<_VerifyCodePage> createState() => _VerifyCodePageState();
}

class _VerifyCodePageState extends State<_VerifyCodePage> {
  static const _resendWait = 60; // seconds, the server's limit too

  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  Timer? _timer;
  int _wait = 0;

  @override
  void initState() {
    super.initState();
    _startResendTimer(); // the code was just sent
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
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

  void _verify() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context
        .read<PasswordCubit>()
        .verifyCode(email: widget.email, code: _code.text.trim());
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
        if (!_isOnTop(context)) return;
        switch (state.status) {
          case PasswordStatus.codeSent: // "Send a new code"
            _code.clear();
            _startResendTimer();
            showInfoSnack(context, 'A new code has been sent.'.tr);
          case PasswordStatus.codeVerified:
            final cubit = context.read<PasswordCubit>();
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => BlocProvider.value(
                value: cubit,
                child: _NewPasswordPage(
                    email: widget.email, code: _code.text.trim()),
              ),
            ));
          case PasswordStatus.failure:
            _showFailure(context, state);
          default:
            break;
        }
      },
      builder: (context, state) {
        final loading = state.loading;
        return _StepScaffold(
          step: 2,
          icon: Icons.mark_email_read_outlined,
          text: 'Enter the 6-digit code we emailed to {email}.'
              .trArgs({'email': widget.email}),
          children: [
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _code,
                enabled: !loading,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 24,
                    letterSpacing: 8,
                    fontWeight: FontWeight.w700),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _validateCode,
                onFieldSubmitted: (_) => _verify(),
                decoration: InputDecoration(
                  labelText: 'Code from the email'.tr,
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(height: 24),
            AuthSubmitButton(
              label: 'Verify code',
              isLoading: loading,
              onPressed: _verify,
            ),
            const SizedBox(height: 12),
            Text(
              'No email? Check your spam folder. The code works for 15 minutes.'
                  .tr,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            TextButton(
              onPressed: loading || _wait > 0
                  ? null
                  : () => context.read<PasswordCubit>().sendCode(widget.email),
              child: Text(_wait > 0
                  ? 'Send a new code in {s} s'.trArgs({'s': _wait})
                  : 'Send a new code'.tr),
            ),
          ],
        );
      },
    );
  }
}

/// Step 3: the new password, set with the code checked on step 2.
class _NewPasswordPage extends StatefulWidget {
  final String email;
  final String code;
  const _NewPasswordPage({required this.email, required this.code});

  @override
  State<_NewPasswordPage> createState() => _NewPasswordPageState();
}

class _NewPasswordPageState extends State<_NewPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final _username = TextEditingController(text: widget.email);
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<PasswordCubit>().resetPassword(
          email: widget.email,
          code: widget.code,
          newPassword: _password.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PasswordCubit, PasswordState>(
      listener: (context, state) {
        if (!_isOnTop(context)) return;
        if (state.status == PasswordStatus.done) {
          // Lets the password manager update the saved password.
          TextInput.finishAutofillContext();
          context.go(Uri(path: AppRoutes.signIn, queryParameters: {
            'email': widget.email,
            'reset': '1',
          }).toString());
        } else if (state.status == PasswordStatus.failure) {
          _showFailure(context, state);
        }
      },
      builder: (context, state) {
        final loading = state.loading;
        return _StepScaffold(
          step: 3,
          icon: Icons.password_rounded,
          text:
              'Code verified. Choose a new password with at least 8 characters.'
                  .tr,
          children: [
            AutofillGroup(
              // Saving is decided when the form succeeds (finishAutofillContext), not
              // when the screen closes: leaving it must not offer to save the password.
              onDisposeAction: AutofillContextAction.cancel,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Not shown; tells the password manager the account.
                    Offstage(
                      child: TextField(
                        controller: _username,
                        autofillHints: const [AutofillHints.username],
                        readOnly: true,
                      ),
                    ),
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
                      onSubmitted: _save,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            AuthSubmitButton(
              label: 'Set new password',
              isLoading: loading,
              onPressed: _save,
            ),
          ],
        );
      },
    );
  }
}

/// The frame shared by the three steps: title, "Step n of 3", icon, text.
class _StepScaffold extends StatelessWidget {
  final int step;
  final IconData icon;
  final String text;
  final List<Widget> children;

  const _StepScaffold({
    required this.step,
    required this.icon,
    required this.text,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Forgot password'.tr)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Step {n} of 3'.trArgs({'n': step}),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: step / 3,
                  minHeight: 6,
                  backgroundColor: AppColors.tertiaryLight,
                ),
              ),
              const SizedBox(height: 28),
              Icon(icon, size: 64, color: AppColors.primary),
              const SizedBox(height: 16),
              Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 28),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
