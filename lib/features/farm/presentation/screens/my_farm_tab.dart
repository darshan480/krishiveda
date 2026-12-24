import 'package:flutter/material.dart';

import '../../../../data/models/crop_model.dart';
import '../../../../data/models/farm_model.dart';
import '../../../home/presentation/dashboard_controller.dart';
import '../../../tasks/presentation/screens/farming_tasks_screen.dart';
import 'farm_detail_screen.dart';
import 'farm_form_screen.dart';

/// Complete Phase 5 My Farm Dashboard backed by real SQLite repositories.
class MyFarmTab extends StatefulWidget {
  const MyFarmTab({super.key, required this.dashboardController});

  final DashboardController dashboardController;

  @override
  State<MyFarmTab> createState() => _MyFarmTabState();
}

class _MyFarmTabState extends State<MyFarmTab> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _showArchived = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: widget.dashboardController,
      builder: (BuildContext context, _) {
        final DashboardState state = widget.dashboardController.state;
        final List<Farm> filteredFarms = state.farms.where((Farm f) {
          if (!_showArchived && f.isArchived) return false;
          if (_query.isEmpty) return true;
          final String q = _query.toLowerCase();
          return f.name.toLowerCase().contains(q) ||
              f.locationName.toLowerCase().contains(q) ||
              (f.district ?? '').toLowerCase().contains(q);
        }).toList();

        return Scaffold(
          body: state.isLoading && state.farms.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: widget.dashboardController.loadDashboardData,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                    children: <Widget>[
                      _buildStatsHeader(context, colorScheme, state),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => FarmingTasksScreen(
                              dashboardController: widget.dashboardController,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.task_alt_rounded, size: 18),
                        label: Text(
                          'Daily Tasks & Worker Assignments (${state.pendingTasks.length})',
                        ),
                      ),
                      if (state.upcomingHarvests.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        _buildUpcomingHarvestsCard(
                          context,
                          colorScheme,
                          state.upcomingHarvests,
                        ),
                      ],
                      if (state.activeFarms.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 14),
                        _buildFarmSelector(state),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (String v) =>
                                  setState(() => _query = v.trim()),
                              decoration: InputDecoration(
                                hintText: 'Search farms by name or location...',
                                prefixIcon: const Icon(Icons.search_rounded),
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Archived'),
                            selected: _showArchived,
                            onSelected: (bool v) =>
                                setState(() => _showArchived = v),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (filteredFarms.isEmpty)
                        _buildEmptyState(context, colorScheme, state)
                      else
                        ...filteredFarms.map(
                          (Farm farm) =>
                              _buildFarmCard(context, colorScheme, state, farm),
                        ),
                    ],
                  ),
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAddFarm(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Farm'),
          ),
        );
      },
    );
  }

  Widget _buildStatsHeader(
    BuildContext context,
    ColorScheme colorScheme,
    DashboardState state,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Digital Farm Profile',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                _statCell(
                  context,
                  colorScheme,
                  'Farms',
                  '${state.activeFarms.length}',
                ),
                _statCell(
                  context,
                  colorScheme,
                  'Acres',
                  state.totalAreaAcres.toStringAsFixed(1),
                ),
                _statCell(
                  context,
                  colorScheme,
                  'Plots',
                  '${state.activePlots.length}',
                ),
                _statCell(
                  context,
                  colorScheme,
                  'Crops',
                  '${state.activeCrops.length}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCell(
    BuildContext context,
    ColorScheme colorScheme,
    String label,
    String value,
  ) {
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.primary,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingHarvestsCard(
    BuildContext context,
    ColorScheme colorScheme,
    List<CropRecord> harvests,
  ) {
    final CropRecord next = harvests.first;
    final String dateStr =
        next.expectedHarvestDate!.toLocal().toIso8601String().split('T').first;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colorScheme.secondaryContainer,
          child: Icon(
            Icons.event_available_outlined,
            color: colorScheme.onSecondaryContainer,
          ),
        ),
        title: Text('Next Expected Harvest: ${next.cropName}'),
        subtitle: Text('Target date: $dateStr (${harvests.length} upcoming)'),
      ),
    );
  }

  Widget _buildFarmSelector(DashboardState state) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: state.activeFarms.map((Farm f) {
          final bool selected = f.id == state.selectedFarmId;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(f.name),
              selected: selected,
              onSelected: (_) => widget.dashboardController.selectFarm(f.id),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFarmCard(
    BuildContext context,
    ColorScheme colorScheme,
    DashboardState state,
    Farm farm,
  ) {
    final int plotCount = state.plotsForFarm(farm.id).length;
    final int cropCount = state
        .cropsForFarm(farm.id)
        .where((CropRecord c) => c.status == 'active')
        .length;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          foregroundColor: colorScheme.onPrimaryContainer,
          child: const Icon(Icons.landscape_rounded),
        ),
        title: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                farm.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (farm.isArchived) const Chip(label: Text('Archived')),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${farm.locationName} • ${farm.totalArea} ${farm.areaUnit}\n'
            '$plotCount plot(s) • $cropCount active crop(s)',
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => FarmDetailScreen(
              dashboardController: widget.dashboardController,
              farmId: farm.id,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    ColorScheme colorScheme,
    DashboardState state,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: <Widget>[
            Icon(
              Icons.landscape_outlined,
              size: 44,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              state.farms.isEmpty
                  ? 'No Farms Registered Yet'
                  : 'No matching farms',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              state.farms.isEmpty
                  ? 'Add your farm, plots, soil, and water records locally offline.'
                  : 'Try clearing your search filter.',
              textAlign: TextAlign.center,
            ),
            if (state.farms.isEmpty) ...<Widget>[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _openAddFarm(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add First Farm'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openAddFarm(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FarmFormScreen(
          dashboardController: widget.dashboardController,
        ),
      ),
    );
  }
}
