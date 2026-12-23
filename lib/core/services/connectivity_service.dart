/// Connectivity state used to track offline-first availability and stale cache
/// indicators across repositories and agents.
enum NetworkStatus { online, offline, unknown }

/// Contract for observing device connectivity without blocking offline paths.
abstract interface class ConnectivityService {
  /// Returns the current connectivity state.
  Future<NetworkStatus> currentStatus();

  /// Broadcasts connectivity transitions as device network state changes.
  Stream<NetworkStatus> get onStatusChanged;
}
