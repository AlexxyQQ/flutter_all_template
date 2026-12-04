/// Domain view of an OS permission status.
///
/// Mirrors the platform states without leaking `permission_handler` types
/// into the domain/presentation layers.
enum AppPermissionStatus {
  /// Not requested yet, or denied once (can ask again).
  denied(3),

  /// Fully granted.
  granted(0),

  /// Granted with limitations (e.g. iOS limited photo library).
  limited(2),

  /// iOS provisional notifications.
  provisional(1),

  /// Blocked by the OS (parental controls etc.); the user cannot change it.
  restricted(4),

  /// Denied with "don't ask again": only the system settings can grant it.
  permanentlyDenied(5);

  const AppPermissionStatus(this.restrictionRank);

  /// Higher ranks are more restrictive.
  final int restrictionRank;

  /// Whether the feature guarded by this permission can be used.
  bool get isGranted =>
      this == granted || this == limited || this == provisional;

  /// Whether asking again is pointless and the user must open settings.
  bool get requiresSettings => this == permanentlyDenied || this == restricted;
}
