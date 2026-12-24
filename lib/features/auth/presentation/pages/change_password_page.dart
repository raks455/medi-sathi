import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/info_widgets.dart';
import '../cubit/password_cubit.dart';
import '../widgets/auth_submit_button.dart';
import '../widgets/password_field.dart';

/// Change password, opened from the profile menu. This phone stays signed
/// in; the server signs out every other phone.
class ChangePasswordPage extends StatefulWidget {
  /// Hidden field so the password manager knows which saved login to update.
  final String email;
  const ChangePasswordPage({super.key, this.email = ''});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late final _username = TextEditingController(text: widget.email);

  @override
  void dispose() {
    _username.dispose();
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<PasswordCubit>().changePassword(
          currentPassword: _current.text,
          newPassword: _password.text,
          email: widget.email,
        );
  }

  String? _validateNew(String? v) {
    final basic = Validators.newPassword(v);
    if (basic != null) return basic;
    return v == _current.text
        ? 'New password must be different from the current one'.tr
        : null;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PasswordCubit, PasswordState>(
      listener: (context, state) {
        if (state.status == PasswordStatus.done) {
          // Lets the password manager update the saved password.
          TextInput.finishAutofillContext();
          showInfoSnack(
              context,
              'Password changed. Other phones signed in to your account are signed out.'
                  .tr);
          Navigator.of(context).pop();
        } else if (state.status == PasswordStatus.failure) {
          showInfoSnack(context, state.message ?? 'Something went wrong'.tr,
              error: true);
        }
      },
      builder: (context, state) {
        final loading = state.loading;
        return Scaffold(
          appBar: AppBar(title: Text('Change password'.tr)),
          body: SafeArea(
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
                      Text(
                        'Use at least 8 characters. After the change, other phones signed in to your account will need the new password.'
                            .tr,
                        style: TextStyle(
                            color: AppColors.textSecondary, height: 1.4),
                      ),
                      const SizedBox(height: 24),
                      if (widget.email.isNotEmpty)
                        // Not shown; tells the password manager the account.
                        Offstage(
                          child: TextField(
                            controller: _username,
                            autofillHints: const [AutofillHints.username],
                            readOnly: true,
                          ),
                        ),
                      PasswordField(
                        controller: _current,
                        label: 'Current password',
                        enabled: !loading,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.password],
                        validator: Validators.loginPassword,
                      ),
                      const SizedBox(height: 16),
                      PasswordField(
                        controller: _password,
                        label: 'New password',
                        enabled: !loading,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: _validateNew,
                      ),
                      const SizedBox(height: 16),
                      PasswordField(
                        controller: _confirm,
                        label: 'Confirm new password',
                        enabled: !loading,
                        validator: (v) =>
                            Validators.confirmPassword(v, _password.text),
                        onSubmitted: _submit,
                      ),
                      const SizedBox(height: 28),
                      AuthSubmitButton(
                        label: 'Change password',
                        isLoading: loading,
                        onPressed: _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
