import 'package:flutter/material.dart';

import '../../../../data/models/user_model.dart';
import '../../../../data/models/user_preferences.dart';
import '../../../../data/models/user_role.dart';
import '../../../auth/presentation/widgets/auth_status_banner.dart';
import '../profile_controller.dart';
import '../role_ui_helpers.dart';

/// Persistent settings for language, theme mode, active role, and alerts.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.profileController});

  final ProfileController profileController;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: profileController,
          builder: (BuildContext context, _) {
            final ProfileState state = profileController.state;
            final UserPreferences? prefs = state.preferences;
            final List<UserRole> roles =
                state.roles.map((UserRoleAssignment r) => r.role).toList();

            return ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                if (state.infoMessage != null) ...<Widget>[
                  AuthStatusBanner(message: state.infoMessage!),
                  const SizedBox(height: 12),
                ],
                Text(
                  'Language',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: prefs?.preferredLocale ?? 'en',
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    helperText:
                        'Full Hindi & Marathi translations will be completed in later phases.',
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
                  onChanged: state.isLoading
                      ? null
                      : (String? value) {
                          if (value != null) {
                            profileController.updatePreferences(
                              preferredLocale: value,
                            );
                          }
                        },
                ),
                const SizedBox(height: 20),
                Text(
                  'Appearance',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: const <ButtonSegment<ThemeMode>>[
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.system,
                      label: Text('System'),
                      icon: Icon(Icons.brightness_auto_outlined),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode_outlined),
                    ),
                    ButtonSegment<ThemeMode>(
                      value: ThemeMode.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode_outlined),
                    ),
                  ],
                  selected: <ThemeMode>{state.themeMode},
                  onSelectionChanged: state.isLoading
                      ? null
                      : (Set<ThemeMode> selection) {
                          profileController.updatePreferences(
                            themeMode: PreferenceMappers.themeModeToString(
                              selection.first,
                            ),
                          );
                        },
                ),
                if (roles.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 20),
                  Text(
                    'Active Role',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<UserRole>(
                    initialValue: state.activeRole,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: roles
                        .map(
                          (UserRole r) => DropdownMenuItem<UserRole>(
                            value: r,
                            child: Text(r.displayName),
                          ),
                        )
                        .toList(),
                    onChanged: state.isLoading
                        ? null
                        : (UserRole? role) {
                            if (role != null) {
                              profileController.switchActiveRole(role);
                            }
                          },
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  'Notifications',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                SwitchListTile(
                  title: const Text('Farming Reminders & Alerts'),
                  subtitle: const Text('Local task & weather alert preferences'),
                  value: prefs?.notificationsEnabled ?? true,
                  onChanged: state.isLoading
                      ? null
                      : (bool val) => profileController.updatePreferences(
                            notificationsEnabled: val,
                          ),
                ),
                SwitchListTile(
                  title: const Text('Voice Assistant Alerts'),
                  subtitle: const Text('Prepared for Phase 4 regional TTS'),
                  value: prefs?.voiceAlertsEnabled ?? true,
                  onChanged: state.isLoading
                      ? null
                      : (bool val) => profileController.updatePreferences(
                            voiceAlertsEnabled: val,
                          ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
