import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/localization/auth_strings.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../profile/presentation/profile_controller.dart';
import '../../domain/auth_state.dart';
import '../auth_controller.dart';
import '../widgets/auth_status_banner.dart';

/// Email and password sign-in screen with visibility toggle and validation.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.authController,
    this.profileController,
  });

  final AuthController authController;
  final ProfileController? profileController;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final bool ok = await widget.authController.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) {
      return;
    }
    if (ok) {
      await widget.profileController?.loadCurrentUser();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.resolvePostAuthRoute(widget.profileController),
        (Route<dynamic> route) => false,
      );
    } else if (widget.authController.state.status ==
        AuthStatus.awaitingEmailVerification) {
      Navigator.of(context).pushNamed(AppRoutes.emailVerification);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AuthStrings.signIn)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListenableBuilder(
                listenable: widget.authController,
                builder: (BuildContext context, _) {
                  final AuthState state = widget.authController.state;
                  return Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (!widget.authController.isSupabaseConfigured)
                          ...[
                            const AuthStatusBanner(
                              message: AuthStrings.configMissingBanner,
                              isWarning: true,
                            ),
                            const SizedBox(height: 16),
                          ],
                        if (state.errorMessage != null) ...<Widget>[
                          AuthStatusBanner(
                            message: state.errorMessage!,
                            isError: true,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (state.infoMessage != null) ...<Widget>[
                          AuthStatusBanner(message: state.infoMessage!),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: InputValidators.validateEmail,
                          decoration: const InputDecoration(
                            labelText: AuthStrings.emailLabel,
                            hintText: AuthStrings.emailHint,
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (String? v) =>
                              InputValidators.validatePassword(v, minLength: 6),
                          decoration: InputDecoration(
                            labelText: AuthStrings.passwordLabel,
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword = !_obscurePassword;
                                });
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: state.isLoading
                                ? null
                                : () {
                                    widget.authController.clearMessages();
                                    Navigator.of(context)
                                        .pushNamed(AppRoutes.forgotPassword);
                                  },
                            child: const Text(AuthStrings.forgotPassword),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: state.isLoading ? null : _submit,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: state.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(AuthStrings.signIn),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: state.isLoading
                              ? null
                              : () {
                                  widget.authController.clearMessages();
                                  Navigator.of(context)
                                      .pushReplacementNamed(AppRoutes.register);
                                },
                          child: const Text(AuthStrings.needAccount),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
