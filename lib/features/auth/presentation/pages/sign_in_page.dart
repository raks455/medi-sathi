import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/info_widgets.dart';
import '../../data/datasources/remember_me_storage.dart';
import '../bloc/auth_bloc.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_submit_button.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/google_sign_in_button.dart';
import '../widgets/or_divider.dart';
import '../widgets/password_field.dart';
import '../widgets/terms_consent.dart';

class SignInPage extends StatefulWidget {
  final RememberMeStorage rememberMe;

  /// Filled in after "Forgot password" (overrides the remembered email).
  final String? initialEmail;

  /// The password was just reset: says so and asks to sign in.
  final bool passwordReset;

  const SignInPage({
    super.key,
    required this.rememberMe,
    this.initialEmail,
    this.passwordReset = false,
  });

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(
      text: widget.initialEmail ?? widget.rememberMe.email ?? '');
  final _password = TextEditingController();

  /// "Remember me": keep the email for next time and offer the password to
  /// the phone's password manager.
  bool _remember = true;

  /// Set once the email form is sent, so a Google sign-in is not saved.
  bool _viaForm = false;

  @override
  void initState() {
    super.initState();
    _fillRememberedPassword();
    if (widget.passwordReset) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          showInfoSnack(
              context, 'Password changed. Sign in with your new password.'.tr);
        }
      });
    }
  }

  /// "Remember me": the saved password goes with the saved email only.
  Future<void> _fillRememberedPassword() async {
    final saved = widget.rememberMe.email;
    if (saved == null ||
        _email.text.trim().toLowerCase() != saved.toLowerCase()) {
      return;
    }
    final password = await widget.rememberMe.readPassword();
    if (password != null && mounted && _password.text.isEmpty) {
      setState(() => _password.text = password);
    }
  }

  Future<void> _onSignedIn() async {
    if (_viaForm && _remember) {
      await widget.rememberMe.remember(_email.text, _password.text);
    } else if (_viaForm) {
      await widget.rememberMe.forget();
    }
    // Android may also offer to save them in Google Password Manager
    // (only when "Remember me" is ticked).
    TextInput.finishAutofillContext(shouldSave: _viaForm && _remember);
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _viaForm = true;
    context.read<AuthBloc>().add(
          SignInSubmitted(email: _email.text.trim(), password: _password.text),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          _onSignedIn();
          context.go(AppRoutes.home);
        } else if (state.status == AuthStatus.failure) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              content: Text(state.message ?? 'Something went wrong'.tr),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ));
        }
      },
      builder: (context, state) {
        final loading = state.status == AuthStatus.loading;
        return Scaffold(
          body: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: AutofillGroup(
                      // Saving is decided when the form succeeds (finishAutofillContext), not
                      // when the screen closes: leaving it must not offer to save the password.
                      onDisposeAction: AutofillContextAction.cancel,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const AuthHeader(
                              title: 'Welcome back',
                              subtitle:
                                  'Sign in to keep track of your medicines',
                            ),
                            const SizedBox(height: 36),
                            AuthTextField(
                              controller: _email,
                              label: 'Email',
                              icon: Icons.mail_outline_rounded,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              enabled: !loading,
                              validator: Validators.email,
                            ),
                            const SizedBox(height: 16),
                            PasswordField(
                              controller: _password,
                              enabled: !loading,
                              autofillHints: const [AutofillHints.password],
                              validator: Validators.loginPassword,
                              onSubmitted: _submit,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(8),
                                    onTap: loading
                                        ? null
                                        : () => setState(
                                            () => _remember = !_remember),
                                    child: Row(
                                      children: [
                                        Checkbox(
                                          value: _remember,
                                          onChanged: loading
                                              ? null
                                              : (v) => setState(
                                                  () => _remember = v ?? false),
                                        ),
                                        Flexible(
                                          child: Text('Remember me'.tr,
                                              style: TextStyle(
                                                  color:
                                                      AppColors.textPrimary)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: loading
                                      ? null
                                      : () => context.push(Uri(
                                            path: AppRoutes.forgotPassword,
                                            queryParameters: {
                                              'email': _email.text.trim(),
                                            },
                                          ).toString()),
                                  child: Text('Forgot password?'.tr),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            AuthSubmitButton(
                              label: 'Sign in',
                              isLoading: loading && !state.viaGoogle,
                              onPressed: _submit,
                            ),
                            const SizedBox(height: 20),
                            const OrDivider(),
                            const SizedBox(height: 20),
                            GoogleSignInButton(
                              isLoading: loading && state.viaGoogle,
                              onPressed: loading
                                  ? null
                                  : () {
                                      _viaForm = false;
                                      context
                                          .read<AuthBloc>()
                                          .add(const GoogleSignInRequested());
                                    },
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('New to MediSathi?'.tr,
                                    style: TextStyle(
                                        color: AppColors.textSecondary)),
                                TextButton(
                                  onPressed: loading
                                      ? null
                                      : () => context.go(AppRoutes.signUp),
                                  child: Text('Create account'.tr),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const LegalNotice(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Lets the user pick a language before signing in.
                const Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: EdgeInsets.only(top: 4, right: 8),
                    child: LanguageButton(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
