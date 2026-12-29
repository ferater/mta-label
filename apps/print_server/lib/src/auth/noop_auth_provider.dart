/// Phase 1 open-LAN NoOpAuthProvider and Shelf auth middleware hook.
library;

import 'package:mta_core_contracts/mta_core_contracts.dart';
import 'package:shelf/shelf.dart';

const String _principalContextKey = 'mta.auth.principal';

/// Phase 1 open-LAN provider allowing all trusted LAN requests without login.
///
/// Replace this in the Composition Root with a JWT/PIN/LDAP [AuthProvider]
/// plugin without modifying any REST controller or domain service (OCP).
class NoOpAuthProvider implements AuthProvider {
  const NoOpAuthProvider();

  @override
  Future<AuthPrincipal?> authenticate(Map<String, String> headers) async =>
      AuthPrincipal.anonymousLan;

  @override
  bool isAuthorized(AuthPrincipal principal, String permission) => true;
}

/// Shelf middleware authenticating every request through [authProvider].
Middleware createAuthMiddleware(AuthProvider authProvider) {
  return (Handler innerHandler) {
    return (Request request) async {
      final principal = await authProvider.authenticate(request.headers);
      if (principal == null) {
        return Response.unauthorized('{"error":"Unauthorized"}');
      }
      return innerHandler(
        request.change(context: {_principalContextKey: principal}),
      );
    };
  };
}

/// Reads the authenticated [AuthPrincipal] attached by [createAuthMiddleware].
AuthPrincipal principalOf(Request request) =>
    (request.context[_principalContextKey] as AuthPrincipal?) ??
    AuthPrincipal.anonymousLan;
