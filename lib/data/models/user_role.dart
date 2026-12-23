/// Supported ecosystem roles in KRISHIVEDA.
///
/// Users may hold multiple roles simultaneously with role-specific permissions
/// and profile badges.
enum UserRole {
  farmer(id: 'farmer', displayName: 'Farmer', isInitialPriority: true),
  farmWorker(
    id: 'farm_worker',
    displayName: 'Farm Worker',
    isInitialPriority: true,
  ),
  buyer(id: 'buyer', displayName: 'Buyer', isInitialPriority: true),
  sellerSupplier(
    id: 'seller_supplier',
    displayName: 'Seller / Supplier',
    isInitialPriority: false,
  ),
  equipmentProvider(
    id: 'equipment_provider',
    displayName: 'Equipment Provider',
    isInitialPriority: false,
  ),
  coldStorageProvider(
    id: 'cold_storage_provider',
    displayName: 'Cold Storage Provider',
    isInitialPriority: false,
  ),
  agriculturalExpert(
    id: 'agricultural_expert',
    displayName: 'Agricultural Expert',
    isInitialPriority: false,
  );

  const UserRole({
    required this.id,
    required this.displayName,
    required this.isInitialPriority,
  });

  /// Stable identifier for persistence, routing, and backend synchronization.
  final String id;

  /// Human-readable role title.
  final String displayName;

  /// Whether this role is prioritized during initial development phases.
  final bool isInitialPriority;
}
