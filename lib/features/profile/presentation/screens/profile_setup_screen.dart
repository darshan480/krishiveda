import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/models/user_role.dart';
import '../../../auth/presentation/widgets/auth_status_banner.dart';
import '../profile_controller.dart';
import '../role_ui_helpers.dart';
import '../widgets/profile_avatar.dart';
import 'role_profile_form_screen.dart';

/// Shared common profile form used for both onboarding [ProfileSetupScreen]
/// and [EditProfileScreen].
class CommonProfileForm extends StatefulWidget {
  const CommonProfileForm({
    super.key,
    required this.profileController,
    required this.isOnboarding,
  });

  final ProfileController profileController;
  final bool isOnboarding;

  @override
  State<CommonProfileForm> createState() => _CommonProfileFormState();
}

class _CommonProfileFormState extends State<CommonProfileForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _stateController;
  late final TextEditingController _districtController;
  late final TextEditingController _villageController;
  String _selectedLanguage = 'en';
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    final UserModel? user = widget.profileController.state.user;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _stateController = TextEditingController(text: user?.state ?? '');
    _districtController = TextEditingController(text: user?.district ?? '');
    _villageController =
        TextEditingController(text: user?.villageOrCity ?? '');
    _selectedLanguage = user?.preferredLanguage ?? 'en';
    _photoPath = user?.photoPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _stateController.dispose();
    _districtController.dispose();
    _villageController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 720,
        imageQuality: 85,
      );
      if (picked == null) {
        return;
      }
      final String? savedPath =
          await widget.profileController.storeProfilePhoto(picked.path);
      if (mounted && savedPath != null) {
        setState(() => _photoPath = savedPath);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick photo: $error')),
      );
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final bool ok = await widget.profileController.saveCommonProfile(
      fullName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      stateName: _stateController.text.trim(),
      district: _districtController.text.trim(),
      villageOrCity: _villageController.text.trim(),
      preferredLanguage: _selectedLanguage,
      photoPath: _photoPath,
      markCompleted: true,
    );

    if (!mounted || !ok) {
      return;
    }

    if (widget.isOnboarding) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.authenticatedHome,
        (Route<dynamic> route) => false,
      );
    } else {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.profileController,
      builder: (BuildContext context, _) {
        final ProfileState state = widget.profileController.state;
        final UserModel? user = state.user;
        final List<UserRole> roles =
            state.roles.map((UserRoleAssignment r) => r.role).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: ProfileAvatar(
                    fullName: _nameController.text,
                    photoPath: _photoPath,
                    radius: 44,
                    onTapEdit: _pickPhoto,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap camera icon to set profile photo',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (state.errorMessage != null) ...<Widget>[
                  const SizedBox(height: 12),
                  AuthStatusBanner(message: state.errorMessage!, isError: true),
                ],
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nameController,
                  validator: InputValidators.validateFullName,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  initialValue: user?.email ?? '',
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  validator: InputValidators.validateOptionalPhone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number (Optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _stateController,
                  decoration: const InputDecoration(
                    labelText: 'State',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _districtController,
                  decoration: const InputDecoration(
                    labelText: 'District',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _villageController,
                  decoration: const InputDecoration(
                    labelText: 'Village or City',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedLanguage,
                  decoration: const InputDecoration(
                    labelText: 'Preferred Language',
                    border: OutlineInputBorder(),
                  ),
                  items: const <String>['en', 'hi', 'mr']
                      .map(
                        (String code) => DropdownMenuItem<String>(
                          value: code,
                          child: Text(
                            PreferenceMappers.languageDisplayName(code),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (String? value) {
                    if (value != null) {
                      setState(() => _selectedLanguage = value);
                    }
                  },
                ),
                if (roles.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 20),
                  Text(
                    'Role-Specific Profiles',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 8),
                  ...roles.map((UserRole role) {
                    final bool done = state.hasRoleProfile(role);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(role.icon),
                        title: Text(role.displayName),
                        subtitle: Text(
                          done ? 'Details saved' : 'Tap to add role details',
                        ),
                        trailing: Icon(
                          done
                              ? Icons.check_circle_rounded
                              : Icons.arrow_forward_ios_rounded,
                          size: 18,
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RoleProfileFormScreen(
                              profileController: widget.profileController,
                              role: role,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: state.isLoading ? null : _save,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    widget.isOnboarding ? 'Complete Setup' : 'Save Changes',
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

/// First-time profile setup screen following role selection.
class ProfileSetupScreen extends StatelessWidget {
  const ProfileSetupScreen({super.key, required this.profileController});

  final ProfileController profileController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Complete Your Profile')),
      body: SafeArea(
        child: CommonProfileForm(
          profileController: profileController,
          isOnboarding: true,
        ),
      ),
    );
  }
}

/// Profile editor reachable from My Profile.
class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key, required this.profileController});

  final ProfileController profileController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: CommonProfileForm(
          profileController: profileController,
          isOnboarding: false,
        ),
      ),
    );
  }
}
