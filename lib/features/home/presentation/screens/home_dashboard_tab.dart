import 'package:flutter/material.dart';

import '../../../../app/navigation/app_routes.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/mandi_price_provider.dart';
import '../../../../core/services/open_meteo_weather_provider.dart';
import '../../../../core/services/proactive_monitor_service.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/models/farm_model.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/models/user_role.dart';
import '../../../../data/repositories/repository_contracts.dart';
import '../../../../data/repositories/sqlite_marketplace_repository.dart';
import '../../../../data/repositories/sqlite_notification_repository.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../ai_companion/presentation/orchestrator_controller.dart';
import '../../../community/data/community_repository.dart';
import '../../../more/presentation/screens/notifications_screen.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../profile/presentation/profile_controller.dart';
import '../../../profile/presentation/widgets/profile_avatar.dart';
import '../dashboard_controller.dart';
import '../widgets/farm_essentials_grid.dart';
import '../widgets/home_mandi_ticker.dart';
import '../widgets/illustrated_weather_card.dart';

/// Approved Home screen following the bright, minimal commercial reference:
/// 1. Profile Header (avatar + greeting + bold name + notification bell)
/// 2. Illustrated Weather Card (real Open-Meteo + View Forecast)
/// 3. Farm Essentials (strictly 6 horizontal cards for Farmer role)
class HomeDashboardTab extends StatefulWidget {
  const HomeDashboardTab({
    super.key,
    required this.authController,
    required this.profileController,
    required this.dashboardController,
    required this.onNavigateTab,
    this.notificationRepository,
    this.proactiveMonitorService,
    this.weatherProvider,
    this.orchestratorController,
    this.marketplaceRepository,
    this.financeRepository,
    this.servicesRepository,
    this.communityRepository,
  });

  final AuthController authController;
  final ProfileController profileController;
  final DashboardController dashboardController;
  final ValueChanged<int> onNavigateTab;
  final SqliteNotificationRepository? notificationRepository;
  final ProactiveMonitorService? proactiveMonitorService;
  final OpenMeteoWeatherProvider? weatherProvider;
  final OrchestratorController? orchestratorController;
  final SqliteMarketplaceRepository? marketplaceRepository;
  final FinanceRepository? financeRepository;
  final SqliteServicesRepository? servicesRepository;
  final SqliteCommunityRepository? communityRepository;

  @override
  State<HomeDashboardTab> createState() => _HomeDashboardTabState();
}

class _HomeDashboardTabState extends State<HomeDashboardTab> {
  int _unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    final String? uid = widget.authController.state.session?.user.id ??
        widget.authController.state.localUser?.id;
    if (uid == null || widget.notificationRepository == null) return;
    try {
      final list = await widget.notificationRepository!.listUnreadForUser(uid);
      if (!mounted) return;
      setState(() => _unreadNotifications = list.length);
    } catch (_) {
      // Keep zero safely if database is not ready yet.
    }
  }

  String _greeting(AppStrings strings) {
    final int hour = DateTime.now().hour;
    if (hour < 12) return strings.goodMorning;
    if (hour < 17) return strings.goodAfternoon;
    return strings.goodEvening;
  }

  Future<void> _showSetLocationDialog(
    Farm? selectedFarm,
    UserModel? user,
  ) async {
    final String? uid = user?.id ?? widget.authController.state.activeUserId;
    if (uid == null) return;

    const List<(String, String, double, double)> presets =
        <(String, String, double, double)>[
      ('Pune', 'Maharashtra', 18.5204, 73.8567),
      ('Nashik', 'Maharashtra', 19.9975, 73.7898),
      ('Nagpur', 'Maharashtra', 21.1458, 79.0882),
      ('Kolhapur', 'Maharashtra', 16.7050, 74.2433),
      ('Satara', 'Maharashtra', 17.6805, 74.0183),
      ('Jalgaon', 'Maharashtra', 21.0077, 75.5626),
    ];

    final TextEditingController locCtrl = TextEditingController(
      text: selectedFarm?.locationName ?? user?.villageOrCity ?? 'Pune',
    );
    final TextEditingController latCtrl = TextEditingController(
      text: selectedFarm?.latitude?.toStringAsFixed(4) ?? '18.5204',
    );
    final TextEditingController lngCtrl = TextEditingController(
      text: selectedFarm?.longitude?.toStringAsFixed(4) ?? '73.8567',
    );
    String? district = selectedFarm?.district ?? user?.district ?? 'Pune';
    String? stateName = selectedFarm?.state ?? user?.state ?? 'Maharashtra';

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Set Farm Location'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Quick Select Agricultural Hub:',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: presets.map((p) {
                  return ActionChip(
                    label: Text(p.$1),
                    onPressed: () {
                      locCtrl.text = p.$1;
                      district = p.$1;
                      stateName = p.$2;
                      latCtrl.text = p.$3.toStringAsFixed(4);
                      lngCtrl.text = p.$4.toStringAsFixed(4);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: locCtrl,
                decoration: const InputDecoration(
                  labelText: 'Village / City / Farm Location *',
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: latCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Latitude *'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: lngCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: const InputDecoration(labelText: 'Longitude *'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final double? lat = double.tryParse(latCtrl.text.trim());
              final double? lng = double.tryParse(lngCtrl.text.trim());
              final String loc = locCtrl.text.trim();
              if (loc.isEmpty ||
                  lat == null ||
                  lng == null ||
                  lat < -90 ||
                  lat > 90 ||
                  lng < -180 ||
                  lng > 180) {
                return;
              }
              if (selectedFarm != null) {
                await widget.dashboardController.farmRepository.updateFarm(
                  selectedFarm.copyWith(
                    locationName: loc,
                    district: district,
                    state: stateName,
                    latitude: lat,
                    longitude: lng,
                  ),
                );
              } else {
                await widget.dashboardController.farmRepository.createFarm(
                  Farm(
                    ownerId: uid,
                    name: 'My Farm',
                    locationName: loc,
                    district: district,
                    state: stateName,
                    latitude: lat,
                    longitude: lng,
                    totalArea: 2.0,
                  ),
                );
              }
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            child: const Text('Save & Load Weather'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      await widget.dashboardController.loadDashboardData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.authController,
        widget.profileController,
        widget.dashboardController,
      ]),
      builder: (BuildContext context, _) {
        final ProfileState profileState = widget.profileController.state;
        final DashboardState dashState = widget.dashboardController.state;
        final UserModel? user =
            profileState.user ?? widget.authController.state.localUser;
        final UserRole activeRole = profileState.activeRole;

        final List<Farm> activeFarms = dashState.activeFarms;
        final String? selectedId = dashState.selectedFarmId;
        final Farm? selectedFarm = activeFarms.isEmpty
            ? null
            : activeFarms.cast<Farm?>().firstWhere(
                  (Farm? f) => f?.id == selectedId,
                  orElse: () => activeFarms.first,
                );
        final String locationLabel = <String?>[
          selectedFarm?.locationName ?? user?.villageOrCity,
          selectedFarm?.district ?? user?.district,
          selectedFarm?.state ?? user?.state,
        ].where((String? s) => s != null && s.trim().isNotEmpty).join(', ');

        return RefreshIndicator(
          onRefresh: () async {
            await widget.dashboardController.loadDashboardData();
            await _loadUnreadCount();
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
            children: <Widget>[
              _buildProfileHeader(context, user, strings),
              const SizedBox(height: 12),
              IllustratedWeatherCard(
                farm: selectedFarm,
                locationLabel: locationLabel,
                weatherProvider: widget.weatherProvider,
                ownerId: user?.id,
                onSetLocation: () => _showSetLocationDialog(selectedFarm, user),
              ),
              const SizedBox(height: 14),
              HomeMandiTicker(
                servicesRepository: widget.servicesRepository,
                mandiProvider: widget.servicesRepository == null
                    ? null
                    : DataGovMandiPriceProvider(
                        servicesRepository: widget.servicesRepository,
                        notificationRepository: widget.notificationRepository,
                      ),
                state: selectedFarm?.state ?? user?.state,
                district: selectedFarm?.district ?? user?.district,
                prioritizeCommodities: dashState.activeCrops
                    .map((c) => c.cropName)
                    .toList(),
                ownerId: user?.id,
              ),
              const SizedBox(height: 14),
              if (activeRole == UserRole.farmer)
                FarmEssentialsGrid(
                  dashboardController: widget.dashboardController,
                  onOpenMyFarmTab: () => widget.onNavigateTab(1),
                  orchestratorController: widget.orchestratorController,
                  marketplaceRepository: widget.marketplaceRepository,
                  servicesRepository: widget.servicesRepository,
                )
              else ...<Widget>[
                _buildNonFarmerRoleCard(context, activeRole, profileState),
                const SizedBox(height: AppSpacing.lg),
                FarmEssentialsGrid(
                  dashboardController: widget.dashboardController,
                  onOpenMyFarmTab: () => widget.onNavigateTab(1),
                  orchestratorController: widget.orchestratorController,
                  marketplaceRepository: widget.marketplaceRepository,
                  servicesRepository: widget.servicesRepository,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileHeader(
    BuildContext context,
    UserModel? user,
    AppStrings strings,
  ) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color primaryText =
        isDark ? AppColors.darkPrimaryText : AppColors.primaryText;
    final Color secondaryText =
        isDark ? AppColors.darkSecondaryText : AppColors.secondaryText;
    final Color borderColor = isDark ? AppColors.darkBorder : AppColors.border;
    final Color cardBg = isDark ? AppColors.darkCard : AppColors.cardBackground;

    final String displayName = (user?.fullName.trim().isNotEmpty ?? false)
        ? user!.fullName.trim()
        : 'Farmer';

    return Row(
      children: <Widget>[
        InkWell(
          onTap: () => Navigator.of(context).pushNamed(AppRoutes.myProfile),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: ProfileAvatar(
            photoPath: user?.photoPath,
            fullName: displayName,
            radius: 21,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.myProfile),
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${_greeting(strings)},',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: secondaryText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '$displayName 👋',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: cardBg,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor),
              ),
              child: IconButton(
                tooltip: 'Notifications',
                padding: EdgeInsets.zero,
                onPressed: () async {
                  if (widget.notificationRepository != null) {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => NotificationsScreen(
                          notificationRepository:
                              widget.notificationRepository!,
                          dashboardController: widget.dashboardController,
                          proactiveMonitorService:
                              widget.proactiveMonitorService,
                        ),
                      ),
                    );
                    await _loadUnreadCount();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Smart Notification Center is unavailable in this view.',
                        ),
                      ),
                    );
                  }
                },
                icon: Icon(
                  Icons.notifications_none_rounded,
                  size: 21,
                  color: primaryText,
                ),
              ),
            ),
            if (_unreadNotifications > 0)
              Positioned(
                right: 3,
                top: 3,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildNonFarmerRoleCard(
    BuildContext context,
    UserRole role,
    ProfileState profileState,
  ) {
    final String summary = switch (role) {
      UserRole.farmWorker => profileState.workerProfile == null
          ? 'Complete your Farm Worker profile for skills & availability.'
          : 'Skills: ${profileState.workerProfile!.skillsSummary ?? 'General'}',
      UserRole.buyer => profileState.buyerProfile == null
          ? 'Complete your Buyer profile to publish commodity demand.'
          : 'Seeking: ${profileState.buyerProfile!.preferredCommodities ?? 'Produce'}',
      UserRole.sellerSupplier =>
        profileState.sellerProfile?.storeName ?? 'Manage supplier catalog.',
      UserRole.equipmentProvider =>
        profileState.equipmentProfile?.fleetSummary ??
            'Manage machinery rental availability.',
      UserRole.coldStorageProvider =>
        profileState.coldStorageProfile?.facilityName ??
            'Manage cold storage capacity.',
      UserRole.agriculturalExpert =>
        profileState.expertProfile?.specialization ??
            'Respond to farmer community questions.',
      UserRole.farmer => '',
    };

    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.lightMint,
          child: Icon(Icons.badge_outlined, color: AppColors.primaryGreen),
        ),
        title: Text(
          '${role.displayName} Workspace',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(summary),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.manageRoles),
      ),
    );
  }
}
