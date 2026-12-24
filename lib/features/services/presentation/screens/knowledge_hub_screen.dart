import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';

/// Centralized Knowledge Hub under More separating educational content from
/// operational modules across 6 approved categories.
class KnowledgeHubScreen extends StatefulWidget {
  const KnowledgeHubScreen({super.key});

  @override
  State<KnowledgeHubScreen> createState() => _KnowledgeHubScreenState();
}

class _KnowledgeHubScreenState extends State<KnowledgeHubScreen> {
  static const List<String> _categories = <String>[
    'All',
    'Crop Library',
    'Farming Techniques',
    'Government Scheme Information',
    'Waste Utilization',
    'Farming Videos',
    'Articles and Updates',
  ];

  static const List<_KnowledgeArticle> _articles = <_KnowledgeArticle>[
    _KnowledgeArticle(
      category: 'Crop Library',
      title: 'Kharif & Rabi Crop Calendar (India)',
      summary:
          'Optimal sowing windows, soil pH ranges, and seasonal suitability for rice, wheat, soybean, onion, and tomato.',
      source: 'ICAR Crop Science Reference',
      isOffline: true,
    ),
    _KnowledgeArticle(
      category: 'Crop Library',
      title: 'Pulse & Legume Intercropping Basics',
      summary:
          'Nitrogen-fixing benefits of tur, moong, and gram in cereal crop rotation cycles.',
      source: 'ICAR-IIPR Agronomic Guide',
      isOffline: true,
    ),
    _KnowledgeArticle(
      category: 'Farming Techniques',
      title: 'Drip Irrigation & Mulching Water Savings',
      summary:
          'Reducing root-zone evaporation and improving water-use efficiency in horticulture and row crops.',
      source: 'National Mission on Micro Irrigation',
      isOffline: true,
    ),
    _KnowledgeArticle(
      category: 'Farming Techniques',
      title: 'Integrated Pest Management (IPM) Principles',
      summary:
          'Combining field scouting, pheromone traps, and targeted bio-pesticides before chemical sprays.',
      source: 'Directorate of Plant Protection',
      isOffline: true,
    ),
    _KnowledgeArticle(
      category: 'Government Scheme Information',
      title: 'Understanding PM-KISAN & PMFBY Coverage',
      summary:
          'Overview of farmer income support, crop insurance enrollment windows, and required land/Aadhaar documents.',
      source: 'Ministry of Agriculture & Farmers Welfare',
      isOffline: true,
    ),
    _KnowledgeArticle(
      category: 'Government Scheme Information',
      title: 'Kisan Credit Card (KCC) Overview',
      summary:
          'General eligibility criteria, interest subvention rules, and official bank application procedures.',
      source: 'NABARD / RBI KCC Guidelines',
      isOffline: true,
    ),
    _KnowledgeArticle(
      category: 'Waste Utilization',
      title: 'Safe Composting & Bio-Enzymatic Decomposition',
      summary:
          'Converting healthy paddy straw, sugarcane trash, and fruit waste into nutrient-rich compost without burning.',
      source: 'ICAR-IARI Waste-to-Wealth Advisory',
      isOffline: true,
    ),
    _KnowledgeArticle(
      category: 'Waste Utilization',
      title: 'Biomass & Biogas Feedstock Safety',
      summary:
          'Sorting non-contaminated organic residues for briquettes or anaerobic digesters; keeping diseased foliage isolated.',
      source: 'MNRE Bioenergy Guidelines',
      isOffline: true,
    ),
    _KnowledgeArticle(
      category: 'Farming Videos',
      title: 'Soil Sampling & pH Testing Walkthrough',
      summary:
          'Step-by-step field collection method for accurate Soil Health Card testing (requires internet for video playback).',
      source: 'Krishi Vigyan Kendra (KVK) Video Library',
      isOffline: false,
    ),
    _KnowledgeArticle(
      category: 'Articles and Updates',
      title: 'Climate-Resilient Varieties & Moisture Conservation',
      summary:
          'Summary of drought-tolerant seed adoption and zero-tillage practices for smallholder farms.',
      source: 'NICRA Agricultural Bulletin',
      isOffline: true,
    ),
  ];

  String _selectedCategory = 'All';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final List<_KnowledgeArticle> filtered = _articles.where((_KnowledgeArticle a) {
      if (_selectedCategory != 'All' && a.category != _selectedCategory) {
        return false;
      }
      if (_query.trim().isEmpty) return true;
      final String q = _query.trim().toLowerCase();
      return a.title.toLowerCase().contains(q) ||
          a.summary.toLowerCase().contains(q) ||
          a.category.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Knowledge Hub')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search crops, techniques, schemes, waste guides...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (String v) => setState(() => _query = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (BuildContext context, int i) {
                final String cat = _categories[i];
                return ChoiceChip(
                  label: Text(cat),
                  selected: _selectedCategory == cat,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No educational articles match your search.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int index) {
                      final _KnowledgeArticle item = filtered[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.lightMint,
                                      borderRadius: BorderRadius.circular(
                                        AppRadii.pill,
                                      ),
                                    ),
                                    child: Text(
                                      item.category,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryGreen,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    item.isOffline ? 'Offline' : 'Online Video',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.secondaryText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.summary,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.secondaryText,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Source: ${item.source}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _KnowledgeArticle {
  const _KnowledgeArticle({
    required this.category,
    required this.title,
    required this.summary,
    required this.source,
    required this.isOffline,
  });

  final String category;
  final String title;
  final String summary;
  final String source;
  final bool isOffline;
}
