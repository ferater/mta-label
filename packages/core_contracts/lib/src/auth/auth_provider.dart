/// Modular authentication & authorization hook (Phase 1 uses NoOpAuthProvider).
library;

/// Authenticated identity for a request (anonymous in Phase 1 open-LAN mode).
class AuthPrincipal {
  const AuthPrincipal({
    required this.id,
    required this.displayName,
    required this.roles,
  });

  static const AuthPrincipal anonymousLan = AuthPrincipal(
    id: 'lan-anonymous',
    displayName: 'Yerel Ağ Kullanıcısı',
    roles: {'admin', 'designer', 'operator'},
  );

  final String id;
  final String displayName;
  final Set<String> roles;
}

/// Extensible authentication & authorization provider port.
abstract interface class AuthProvider {
  Future<AuthPrincipal?> authenticate(Map<String, String> headers);

  bool isAuthorized(AuthPrincipal principal, String permission);
}
