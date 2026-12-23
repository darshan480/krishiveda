/// Verification status for self-declared user roles.
///
/// Self-declared roles always default to [unverified] so privileged or
/// expert badges are never auto-granted without explicit verification.
enum RoleVerificationStatus {
  unverified('unverified', 'Unverified'),
  pending('pending', 'Verification Pending'),
  verified('verified', 'Verified');

  const RoleVerificationStatus(this.id, this.label);

  final String id;
  final String label;

  static RoleVerificationStatus fromString(String? raw) {
    return RoleVerificationStatus.values.firstWhere(
      (RoleVerificationStatus s) => s.id == raw,
      orElse: () => RoleVerificationStatus.unverified,
    );
  }
}

/// Supported ecosystem roles in KRISHIVEDA.
///
/// Users may hold multiple roles simultaneously with role-specific permissions
/// and profile badges.
enum UserRole {
  farmer(
    id: 'farmer',
    displayName: 'Farmer',
    description: 'Manage farms, plots, crops, tasks, and AI farm insights.',
    isInitialPriority: true,
  ),
  farmWorker(
    id: 'farm_worker',
    displayName: 'Farm Worker',
    description: 'Find agricultural work, manage schedules, and track wages.',
    isInitialPriority: true,
  ),
  buyer(
    id: 'buyer',
    displayName: 'Buyer',
    description: 'Source fresh produce and agricultural waste-to-wealth.',
    isInitialPriority: true,
  ),
  sellerSupplier(
    id: 'seller_supplier',
    displayName: 'Seller / Supplier',
    description: 'Supply quality seeds, fertilizers, and farm inputs.',
    isInitialPriority: false,
  ),
  equipmentProvider(
    id: 'equipment_provider',
    displayName: 'Equipment Provider',
    description: 'Offer tractors, sprayers, and machinery for local rental.',
    isInitialPriority: false,
  ),
  coldStorageProvider(
    id: 'cold_storage_provider',
    displayName: 'Cold Storage Provider',
    description: 'Provide temperature-controlled storage to reduce spoilage.',
    isInitialPriority: false,
  ),
  agriculturalExpert(
    id: 'agricultural_expert',
    displayName: 'Agricultural Expert',
    description: 'Share agronomic guidance, disease advice, and best practices.',
    isInitialPriority: false,
  );

  const UserRole({
    required this.id,
    required this.displayName,
    required this.description,
    required this.isInitialPriority,
  });

  /// Stable identifier for persistence, routing, and backend synchronization.
  final String id;

  /// Human-readable role title.
  final String displayName;

  /// Concise description shown during role selection and management.
  final String description;

  /// Whether this role is prioritized during initial development phases.
  final bool isInitialPriority;

  static UserRole fromId(String? id) {
    return UserRole.values.firstWhere(
      (UserRole r) => r.id == id,
      orElse: () => UserRole.farmer,
    );
  }
}
