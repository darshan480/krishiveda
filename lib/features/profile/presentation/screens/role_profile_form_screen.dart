import 'package:flutter/material.dart';

import '../../../../data/models/role_profiles.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/models/user_role.dart';
import '../../../auth/presentation/widgets/auth_status_banner.dart';
import '../profile_controller.dart';

/// Role-specific profile editor supporting all 7 KRISHIVEDA ecosystem roles.
class RoleProfileFormScreen extends StatefulWidget {
  const RoleProfileFormScreen({
    super.key,
    required this.profileController,
    required this.role,
  });

  final ProfileController profileController;
  final UserRole role;

  @override
  State<RoleProfileFormScreen> createState() => _RoleProfileFormScreenState();
}

class _RoleProfileFormScreenState extends State<RoleProfileFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _field1;
  late final TextEditingController _field2;
  late final TextEditingController _field3;
  late final TextEditingController _field4;
  late final TextEditingController _field5;
  bool _booleanToggle = true;

  @override
  void initState() {
    super.initState();
    final ProfileState s = widget.profileController.state;
    _field1 = TextEditingController();
    _field2 = TextEditingController();
    _field3 = TextEditingController();
    _field4 = TextEditingController();
    _field5 = TextEditingController();

    switch (widget.role) {
      case UserRole.farmer:
        final FarmerProfile? p = s.farmerProfile;
        _field1.text = p?.experienceYears?.toString() ?? '';
        _field2.text = p?.primaryCrops ?? '';
        _field3.text = p?.approxLandArea?.toString() ?? '';
        _field4.text = p?.primaryFarmingType ?? '';
      case UserRole.farmWorker:
        final WorkerProfile? p = s.workerProfile;
        _field1.text = p?.skillsSummary ?? '';
        _field2.text = p?.experienceYears?.toString() ?? '';
        _field3.text = p?.dailyWagePaise != null
            ? (p!.dailyWagePaise! / 100).toStringAsFixed(0)
            : '';
        _field4.text = p?.preferredLocation ?? '';
        _booleanToggle = p?.isAvailable ?? true;
      case UserRole.buyer:
        final BuyerProfile? p = s.buyerProfile;
        _field1.text = p?.businessName ?? '';
        _field2.text = p?.preferredCommodities ?? '';
        _field3.text = p?.preferredLocation ?? '';
        _field4.text = p?.approxPurchaseQty ?? '';
        _booleanToggle = p?.acceptsAgriWaste ?? false;
      case UserRole.sellerSupplier:
        final SellerProfile? p = s.sellerProfile;
        _field1.text = p?.storeName ?? '';
        _field2.text = p?.supplyCategories ?? '';
        _field3.text = p?.serviceLocations ?? '';
      case UserRole.equipmentProvider:
        final EquipmentProviderProfile? p = s.equipmentProfile;
        _field1.text = p?.fleetSummary ?? '';
        _field2.text = p?.serviceArea ?? '';
        _booleanToggle = p?.isAvailable ?? true;
      case UserRole.coldStorageProvider:
        final ColdStorageProviderProfile? p = s.coldStorageProfile;
        _field1.text = p?.facilityName ?? '';
        _field2.text = p?.totalCapacityTons?.toString() ?? '';
        _field3.text = p?.supportedCommodities ?? '';
        _field4.text = p?.facilityLocation ?? '';
      case UserRole.agriculturalExpert:
        final ExpertProfile? p = s.expertProfile;
        _field1.text = p?.specialization ?? '';
        _field2.text = p?.qualification ?? '';
        _field3.text = p?.experienceYears?.toString() ?? '';
        _field4.text = p?.languagesSpoken ?? '';
    }
  }

  @override
  void dispose() {
    _field1.dispose();
    _field2.dispose();
    _field3.dispose();
    _field4.dispose();
    _field5.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final String? uid = widget.profileController.state.user?.id;
    if (uid == null) {
      return;
    }

    bool ok = false;
    switch (widget.role) {
      case UserRole.farmer:
        ok = await widget.profileController.saveFarmerProfile(
          FarmerProfile(
            userId: uid,
            experienceYears: int.tryParse(_field1.text.trim()),
            primaryCrops: _field2.text.trim(),
            approxLandArea: double.tryParse(_field3.text.trim()),
            primaryFarmingType: _field4.text.trim(),
            district: widget.profileController.state.user?.district,
            state: widget.profileController.state.user?.state,
          ),
        );
      case UserRole.farmWorker:
        final double? wageInr = double.tryParse(_field3.text.trim());
        ok = await widget.profileController.saveWorkerProfile(
          WorkerProfile(
            userId: uid,
            skillsSummary: _field1.text.trim(),
            experienceYears: int.tryParse(_field2.text.trim()),
            dailyWagePaise: wageInr == null ? null : (wageInr * 100).round(),
            preferredLocation: _field4.text.trim(),
            isAvailable: _booleanToggle,
          ),
        );
      case UserRole.buyer:
        ok = await widget.profileController.saveBuyerProfile(
          BuyerProfile(
            userId: uid,
            businessName: _field1.text.trim(),
            preferredCommodities: _field2.text.trim(),
            preferredLocation: _field3.text.trim(),
            approxPurchaseQty: _field4.text.trim(),
            acceptsAgriWaste: _booleanToggle,
          ),
        );
      case UserRole.sellerSupplier:
        ok = await widget.profileController.saveSellerProfile(
          SellerProfile(
            userId: uid,
            storeName: _field1.text.trim(),
            supplyCategories: _field2.text.trim(),
            serviceLocations: _field3.text.trim(),
          ),
        );
      case UserRole.equipmentProvider:
        ok = await widget.profileController.saveEquipmentProfile(
          EquipmentProviderProfile(
            userId: uid,
            fleetSummary: _field1.text.trim(),
            serviceArea: _field2.text.trim(),
            isAvailable: _booleanToggle,
          ),
        );
      case UserRole.coldStorageProvider:
        ok = await widget.profileController.saveColdStorageProfile(
          ColdStorageProviderProfile(
            userId: uid,
            facilityName: _field1.text.trim(),
            totalCapacityTons: double.tryParse(_field2.text.trim()),
            supportedCommodities: _field3.text.trim(),
            facilityLocation: _field4.text.trim(),
          ),
        );
      case UserRole.agriculturalExpert:
        ok = await widget.profileController.saveExpertProfile(
          ExpertProfile(
            userId: uid,
            specialization: _field1.text.trim(),
            qualification: _field2.text.trim(),
            experienceYears: int.tryParse(_field3.text.trim()),
            languagesSpoken: _field4.text.trim(),
          ),
        );
    }

    if (mounted && ok) {
      Navigator.of(context).pop(true);
    }
  }

  String? _nonEmpty(String? v, String label) {
    if ((v ?? '').trim().isEmpty) {
      return 'Please enter $label.';
    }
    return null;
  }

  String? _optionalNonNegativeNum(String? v, String label) {
    final String t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final num? parsed = num.tryParse(t);
    if (parsed == null || parsed < 0) {
      return 'Enter a valid non-negative number for $label.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.role.displayName} Profile')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const AuthStatusBanner(
                  message:
                      'Self-declared role details are saved locally as Unverified until verified in later phases.',
                  isWarning: true,
                ),
                const SizedBox(height: 16),
                ..._buildFields(),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed:
                      widget.profileController.state.isLoading ? null : _save,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Save Role Profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFields() {
    switch (widget.role) {
      case UserRole.farmer:
        return <Widget>[
          TextFormField(
            controller: _field1,
            keyboardType: TextInputType.number,
            validator: (String? v) =>
                _optionalNonNegativeNum(v, 'farming experience'),
            decoration: const InputDecoration(
              labelText: 'Farming Experience (Years)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field2,
            validator: (String? v) => _nonEmpty(v, 'primary crops'),
            decoration: const InputDecoration(
              labelText: 'Primary Crops (e.g., Wheat, Soybean)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field3,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (String? v) =>
                _optionalNonNegativeNum(v, 'approximate land area'),
            decoration: const InputDecoration(
              labelText: 'Approximate Land Area (Acres)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field4,
            decoration: const InputDecoration(
              labelText: 'Farming Method (e.g., Organic, Mixed, Irrigated)',
              border: OutlineInputBorder(),
            ),
          ),
        ];

      case UserRole.farmWorker:
        return <Widget>[
          TextFormField(
            controller: _field1,
            validator: (String? v) => _nonEmpty(v, 'skills'),
            decoration: const InputDecoration(
              labelText: 'Skills (e.g., Harvesting, Drip Setup, Spraying)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field2,
            keyboardType: TextInputType.number,
            validator: (String? v) => _optionalNonNegativeNum(v, 'experience'),
            decoration: const InputDecoration(
              labelText: 'Experience (Years)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field3,
            keyboardType: TextInputType.number,
            validator: (String? v) => _optionalNonNegativeNum(v, 'daily wage'),
            decoration: const InputDecoration(
              labelText: 'Expected Daily Wages (INR)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field4,
            decoration: const InputDecoration(
              labelText: 'Preferred Working Location',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Currently Available for Work'),
            value: _booleanToggle,
            onChanged: (bool val) => setState(() => _booleanToggle = val),
          ),
        ];

      case UserRole.buyer:
        return <Widget>[
          TextFormField(
            controller: _field1,
            validator: (String? v) => _nonEmpty(v, 'buyer or business name'),
            decoration: const InputDecoration(
              labelText: 'Buyer or Business Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field2,
            validator: (String? v) =>
                _nonEmpty(v, 'required agricultural products'),
            decoration: const InputDecoration(
              labelText: 'Required Agricultural Products',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field3,
            decoration: const InputDecoration(
              labelText: 'Preferred Purchasing Location',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field4,
            decoration: const InputDecoration(
              labelText: 'Approximate Purchase Quantity (e.g., 500 kg/week)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Interested in Agricultural Waste / Biomass'),
            value: _booleanToggle,
            onChanged: (bool val) => setState(() => _booleanToggle = val),
          ),
        ];

      case UserRole.sellerSupplier:
        return <Widget>[
          TextFormField(
            controller: _field1,
            validator: (String? v) => _nonEmpty(v, 'business name'),
            decoration: const InputDecoration(
              labelText: 'Business / Store Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field2,
            validator: (String? v) => _nonEmpty(v, 'product categories'),
            decoration: const InputDecoration(
              labelText: 'Product Categories (Seeds, Fertilizers, Tools)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field3,
            decoration: const InputDecoration(
              labelText: 'Service Locations',
              border: OutlineInputBorder(),
            ),
          ),
        ];

      case UserRole.equipmentProvider:
        return <Widget>[
          TextFormField(
            controller: _field1,
            validator: (String? v) => _nonEmpty(v, 'equipment categories'),
            decoration: const InputDecoration(
              labelText: 'Equipment Categories (Tractor, Harvester, Sprayer)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field2,
            decoration: const InputDecoration(
              labelText: 'Service Locations',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Available for Rental'),
            value: _booleanToggle,
            onChanged: (bool val) => setState(() => _booleanToggle = val),
          ),
        ];

      case UserRole.coldStorageProvider:
        return <Widget>[
          TextFormField(
            controller: _field1,
            validator: (String? v) => _nonEmpty(v, 'facility name'),
            decoration: const InputDecoration(
              labelText: 'Facility Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field2,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (String? v) =>
                _optionalNonNegativeNum(v, 'storage capacity'),
            decoration: const InputDecoration(
              labelText: 'Approximate Storage Capacity (Tons)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field3,
            decoration: const InputDecoration(
              labelText: 'Supported Commodities',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field4,
            decoration: const InputDecoration(
              labelText: 'Facility Location',
              border: OutlineInputBorder(),
            ),
          ),
        ];

      case UserRole.agriculturalExpert:
        return <Widget>[
          TextFormField(
            controller: _field1,
            validator: (String? v) => _nonEmpty(v, 'specialization'),
            decoration: const InputDecoration(
              labelText: 'Specialization (e.g., Soil Science, Plant Pathology)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field2,
            validator: (String? v) => _nonEmpty(v, 'qualifications'),
            decoration: const InputDecoration(
              labelText: 'Qualifications (e.g., M.Sc. Agronomy)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field3,
            keyboardType: TextInputType.number,
            validator: (String? v) => _optionalNonNegativeNum(v, 'experience'),
            decoration: const InputDecoration(
              labelText: 'Experience (Years)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _field4,
            decoration: const InputDecoration(
              labelText: 'Preferred Consultation Languages',
              border: OutlineInputBorder(),
            ),
          ),
        ];
    }
  }
}
