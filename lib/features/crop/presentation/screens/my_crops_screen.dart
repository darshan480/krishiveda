import 'package:flutter/material.dart';

import '../../../../agents/services/farm_context_service.dart';
import '../../../../core/database/sqlite_database_service.dart';
import '../../../../data/models/crop_model.dart';
import '../../../../data/models/farm_model.dart';
import '../../../../data/repositories/sqlite_finance_repository.dart';
import '../../../../data/repositories/sqlite_soil_water_repository.dart';
import '../../../../data/repositories/sqlite_user_repository.dart';
import '../../../home/presentation/dashboard_controller.dart';
import 'crop_detail_screen.dart';
import 'crop_form_screen.dart';
import 'crop_recommendation_screen.dart';

/// List, search, and filter all locally stored crops for the authenticated user.
class MyCropsScreen extends StatefulWidget {
  const MyCropsScreen({
    super.key,
    required this.dashboardController,
    this.initialFarmId,
  });

  final DashboardController dashboardController;
  final String? initialFarmId;

  @override
  State<MyCropsScreen> createState() => _MyCropsScreenState();
}

class _MyCropsScreenState extends State<MyCropsScreen> {
  String _searchQuery = '';
  String? _farmFilter;
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    _farmFilter = widget.initialFarmId;
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: widget.dashboardController,
      builder: (BuildContext context, _) {
        final DashboardState state = widget.dashboardController.state;
        final List<CropRecord> filtered = state.crops.where((CropRecord c) {
          if (_farmFilter != null && c.farmId != _farmFilter) {
            return false;
          }
          if (_statusFilter != 'all' && c.status != _statusFilter) {
            return false;
          }
          if (_searchQuery.trim().isNotEmpty) {
            final String q = _searchQuery.trim().toLowerCase();
            final bool matches = c.cropName.toLowerCase().contains(q) ||
                (c.variety?.toLowerCase().contains(q) ?? false);
            if (!matches) {
              return false;
            }
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('My Crop'),
            actions: <Widget>[
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CropRecommendationScreen(
                      dashboardController: widget.dashboardController,
                      farmContextService: FarmContextService(
                        userRepository:
                            SqliteUserRepository(SqliteDatabaseService.instance),
                        farmRepository:
                            widget.dashboardController.farmRepository,
                        plotRepository:
                            widget.dashboardController.plotRepository,
                        soilAndWaterRepository:
                            widget.dashboardController.soilAndWaterRepository ??
                                SqliteSoilAndWaterRepository(
                                  SqliteDatabaseService.instance,
                                ),
                        cropRepository:
                            widget.dashboardController.cropRepository,
                        taskRepository:
                            widget.dashboardController.taskRepository,
                        financeRepository: SqliteFinanceRepository(
                          SqliteDatabaseService.instance,
                        ),
                      ),
                    ),
                  ),
                ),
                icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                label: const Text('Crop Advisor'),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: state.activeFarms.isEmpty
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CropFormScreen(
                          dashboardController: widget.dashboardController,
                          initialFarmId: _farmFilter,
                        ),
                      ),
                    );
                  },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Crop'),
          ),
          body: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: <Widget>[
                    TextField(
                      decoration: const InputDecoration(
                        hintText: 'Search crops or varieties...',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                      onChanged: (String v) => setState(() => _searchQuery = v),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: DropdownButtonFormField<String?>(
                            initialValue: _farmFilter,
                            decoration: const InputDecoration(
                              labelText: 'Farm',
                              isDense: true,
                            ),
                            items: <DropdownMenuItem<String?>>[
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('All Farms'),
                              ),
                              ...state.activeFarms.map(
                                (Farm f) => DropdownMenuItem<String?>(
                                  value: f.id,
                                  child: Text(f.name),
                                ),
                              ),
                            ],
                            onChanged: (String? v) =>
                                setState(() => _farmFilter = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _statusFilter,
                            decoration: const InputDecoration(
                              labelText: 'Status',
                              isDense: true,
                            ),
                            items: const <String>[
                              'all',
                              'active',
                              'planned',
                              'harvested',
                              'failed',
                              'archived',
                            ]
                                .map(
                                  (String s) => DropdownMenuItem<String>(
                                    value: s,
                                    child: Text(
                                      s[0].toUpperCase() + s.substring(1),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (String? v) {
                              if (v != null) {
                                setState(() => _statusFilter = v);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            state.activeFarms.isEmpty
                                ? 'Add a farm and plot in My Farm before adding crops.'
                                : 'No crops match the selected filter.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                        itemCount: filtered.length,
                        itemBuilder: (BuildContext context, int index) {
                          final CropRecord crop = filtered[index];
                          final Farm? farm = state.farms
                              .where((Farm f) => f.id == crop.farmId)
                              .firstOrNull;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: colorScheme.primaryContainer,
                                child: Icon(
                                  Icons.grass_rounded,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              title: Text(
                                crop.cropName +
                                    (crop.variety != null
                                        ? ' (${crop.variety})'
                                        : ''),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${farm?.name ?? 'Farm'} • Stage: ${crop.growthStage} • ${crop.status.toUpperCase()}',
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CropDetailScreen(
                                      dashboardController:
                                          widget.dashboardController,
                                      cropId: crop.id,
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
