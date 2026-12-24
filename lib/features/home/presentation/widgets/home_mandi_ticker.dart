import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/services/mandi_price_provider.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../data/models/service_models.dart';
import '../../../../data/repositories/sqlite_services_repository.dart';
import '../../../services/presentation/screens/services_hub_screens.dart';

/// Compact financial-style moving mandi price ticker placed between the
/// Weather Card and Farm Essentials on the Home screen.
class HomeMandiTicker extends StatefulWidget {
  const HomeMandiTicker({
    super.key,
    required this.servicesRepository,
    this.mandiProvider,
    this.state,
    this.district,
    this.prioritizeCommodities = const <String>[],
    this.ownerId,
    this.initialItems,
  });

  final SqliteServicesRepository? servicesRepository;
  final DataGovMandiPriceProvider? mandiProvider;
  final String? state;
  final String? district;
  final List<String> prioritizeCommodities;
  final String? ownerId;
  final List<MandiPriceCache>? initialItems;

  @override
  State<HomeMandiTicker> createState() => _HomeMandiTickerState();
}

class _HomeMandiTickerState extends State<HomeMandiTicker> {
  final ScrollController _scrollController = ScrollController();
  Timer? _scrollTimer;
  List<MandiPriceCache> _items = <MandiPriceCache>[];
  final Map<String, double?> _changePctById = <String, double?>{};
  bool _userPaused = false;
  bool _touchPaused = false;
  bool _loading = true;
  String? _statusHint;

  @override
  void initState() {
    super.initState();
    if (widget.initialItems != null) {
      _items = widget.initialItems!;
      _loading = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _syncAutoScroll());
    } else {
      _loadCachedThenRefreshIfDue();
    }
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadCachedThenRefreshIfDue() async {
    final SqliteServicesRepository? repo = widget.servicesRepository;
    if (repo == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final List<MandiPriceCache> cached = await repo.listCachedMandiPrices();
      await _computeChanges(repo, cached);
      if (mounted) {
        setState(() {
          _items = cached;
          _loading = false;
        });
        _syncAutoScroll();
      }

      final DateTime now = DateTime.now().toUtc();
      final bool needsRefresh =
          cached.isEmpty || cached.every((MandiPriceCache c) => c.isStaleAt(now));
      if (needsRefresh && widget.mandiProvider != null) {
        final MandiFetchResult res = await widget.mandiProvider!.fetchPrices(
          state: widget.state,
          district: widget.district,
          prioritizeCommodities: widget.prioritizeCommodities,
          ownerId: widget.ownerId,
        );
        if (!mounted) return;
        if (res.prices.isNotEmpty) {
          await _computeChanges(repo, res.prices);
          if (!mounted) return;
          setState(() {
            _items = res.prices;
            _statusHint = res.message;
          });
          _syncAutoScroll();
        } else if (res.message != null) {
          setState(() => _statusHint = res.message);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _computeChanges(
    SqliteServicesRepository repo,
    List<MandiPriceCache> items,
  ) async {
    _changePctById.clear();
    for (final MandiPriceCache item in items.take(20)) {
      final List<MandiPriceCache> hist = await repo.listHistoricalMandiPrices(
        commodity: item.commodity,
        marketName: item.marketName,
      );
      _changePctById[item.id] = repo.computeMandiPriceChangePct(item, hist);
    }
  }

  void _syncAutoScroll() {
    _scrollTimer?.cancel();
    if (!mounted) return;
    final bool reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bool visible = TickerMode.valuesOf(context).enabled;
    if (_userPaused || _touchPaused || reduceMotion || !visible || _items.length < 2) {
      return;
    }
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!mounted || !_scrollController.hasClients) return;
      final ScrollPosition pos = _scrollController.position;
      if (pos.maxScrollExtent <= 0) return;
      final double next = pos.pixels + 1.0;
      if (next >= pos.maxScrollExtent) {
        _scrollController.jumpTo(0);
      } else {
        _scrollController.jumpTo(next);
      }
    });
  }

  void _openMandiScreen({String? initialCommodity}) {
    final SqliteServicesRepository? repo = widget.servicesRepository;
    if (repo == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MandiAndKnowledgeScreen(
          servicesRepository: repo,
          mandiProvider: widget.mandiProvider,
          initialCommodity: initialCommodity,
          ownerId: widget.ownerId,
          defaultState: widget.state,
          defaultDistrict: widget.district,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color cardBg = isDark ? AppColors.darkCard : AppColors.cardBackground;
    final Color border = isDark ? AppColors.darkBorder : AppColors.border;
    final Color textPrimary =
        isDark ? AppColors.darkPrimaryText : AppColors.primaryText;
    final Color textSecondary =
        isDark ? AppColors.darkSecondaryText : AppColors.secondaryText;

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.trending_up_rounded,
                size: 16,
                color: AppColors.primaryGreen,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Mandi Prices (AGMARKNET)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
              ),
              if (_items.length >= 2)
                IconButton(
                  tooltip: _userPaused ? 'Resume ticker' : 'Pause ticker',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  icon: Icon(
                    _userPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    size: 18,
                    color: textSecondary,
                  ),
                  onPressed: () {
                    setState(() => _userPaused = !_userPaused);
                    _syncAutoScroll();
                  },
                ),
              TextButton(
                onPressed: () => _openMandiScreen(),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'View All',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_loading)
            const SizedBox(
              height: 44,
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (_items.isEmpty)
            InkWell(
              onTap: () => _openMandiScreen(),
              borderRadius: BorderRadius.circular(AppRadii.md),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBackground : AppColors.lightMint,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.storefront_outlined, size: 18, color: textSecondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _statusHint ??
                            'No mandi prices cached yet. Tap View All to sync AGMARKNET.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 52,
              child: Listener(
                onPointerDown: (_) {
                  _touchPaused = true;
                  _syncAutoScroll();
                },
                onPointerUp: (_) {
                  _touchPaused = false;
                  _syncAutoScroll();
                },
                onPointerCancel: (_) {
                  _touchPaused = false;
                  _syncAutoScroll();
                },
                child: ListView.separated(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (BuildContext context, int index) {
                    final MandiPriceCache item = _items[index];
                    final double? pct = _changePctById[item.id];
                    final int modalInr = (item.modalPricePaise / 100).round();
                    final Color changeColor = pct == null
                        ? textSecondary
                        : (pct > 0
                            ? AppColors.primaryGreen
                            : (pct < 0 ? Colors.red.shade600 : textSecondary));
                    final String changeLabel = pct == null
                        ? '—'
                        : '${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%';
                    final String dateLabel = item.reportedDate ??
                        '${item.fetchedAt.toLocal().day}/${item.fetchedAt.toLocal().month}';

                    return InkWell(
                      onTap: () => _openMandiScreen(initialCommodity: item.commodity),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkBackground
                              : AppColors.lightMint.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  item.commodity,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '₹$modalInr/${item.unitName}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryGreen,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  changeLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: changeColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${item.marketName} • $dateLabel',
                              style: TextStyle(
                                fontSize: 11,
                                color: textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
