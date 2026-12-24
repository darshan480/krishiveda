import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/localization/auth_strings.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../data/models/user_role.dart';
import '../../../profile/presentation/profile_controller.dart';
import '../../domain/auth_state.dart';
import '../auth_controller.dart';
import '../widgets/auth_status_banner.dart';

/// Registration screen collecting email, password, optional phone (no OTP),
/// and initial ecosystem role (prioritizing Farmer, Farm Worker, Buyer).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    required this.authController,
    this.profileController,
  });

  final AuthController authController;
  final ProfileController? profileController;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  UserRole _selectedRole = UserRole.farmer;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  static const List<UserRole> _initialRoles = <UserRole>[
    UserRole.farmer,
    UserRole.farmWorker,
    UserRole.buyer,
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final bool ok = await widget.authController.register(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      primaryRole: _selectedRole,
      phone: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
    );

    if (!mounted || !ok) {
      return;
    }

    final AuthState state = widget.authController.state;
    if (state.status == AuthStatus.awaitingEmailVerification) {
      Navigator.of(context).pushReplacementNamed(AppRoutes.emailVerification);
    } else if (state.isAuthenticated) {
      await widget.profileController?.loadCurrentUser();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.resolvePostAuthRoute(widget.profileController),
        (Route<dynamic> route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AuthStrings.createAccount)),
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
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          validator: InputValidators.validateFullName,
                          decoration: const InputDecoration(
                            labelText: AuthStrings.fullNameLabel,
                            prefixIcon: Icon(Icons.person_outline_rounded),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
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
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          validator: InputValidators.validateOptionalPhone,
                          decoration: const InputDecoration(
                            labelText: AuthStrings.phoneOptionalLabel,
                            helperText: AuthStrings.phoneHelperText,
                            prefixIcon: Icon(Icons.phone_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<UserRole>(
                          initialValue: _selectedRole,
                          decoration: const InputDecoration(
                            labelText: AuthStrings.primaryRoleLabel,
                            prefixIcon: Icon(Icons.badge_outlined),
                            border: OutlineInputBorder(),
                          ),
                          items: _initialRoles
                              .map(
                                (UserRole role) => DropdownMenuItem<UserRole>(
                                  value: role,
                                  child: Text(role.displayName),
                                ),
                              )
                              .toList(),
                          onChanged: state.isLoading
                              ? null
                              : (UserRole? value) {
                                  if (value != null) {
                                    setState(() => _selectedRole = value);
                                  }
                                },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          validator: InputValidators.validatePassword,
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
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (String? v) =>
                              InputValidators.validateConfirmPassword(
                            v,
                            _passwordController.text,
                          ),
                          decoration: InputDecoration(
                            labelText: AuthStrings.confirmPasswordLabel,
                            prefixIcon: const Icon(Icons.lock_reset_rounded),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: _obscureConfirm
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _obscureConfirm
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscureConfirm = !_obscureConfirm,
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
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
                              : const Text(AuthStrings.createAccount),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: state.isLoading
                              ? null
                              : () {
                                  widget.authController.clearMessages();
                                  Navigator.of(context)
                                      .pushReplacementNamed(AppRoutes.login);
                                },
                          child: const Text(AuthStrings.alreadyHaveAccount),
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
