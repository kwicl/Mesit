import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/sync_engine.dart';

/// Compte en ligne et copie distante des habitudes.
abstract interface class Cloud implements SyncRemote {
  String? get userId;
  String? get email;

  /// Émet à chaque connexion et déconnexion.
  Stream<void> get changes;

  Future<void> signIn(String email, String password);

  /// Déconnecte cet appareil seulement.
  Future<void> signOut();
}

/// Adresse ou mot de passe refusé.
class WrongCredentialsException implements Exception {
  const WrongCredentialsException();
}

class SupabaseCloud implements Cloud {
  SupabaseCloud(this._client);

  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  final SupabaseClient _client;

  /// Null si l'app est construite sans les variables d'environnement.
  static Future<SupabaseCloud?> connect() async {
    if (_url.isEmpty || _key.isEmpty) return null;
    final supabase = await Supabase.initialize(url: _url, publishableKey: _key);
    return SupabaseCloud(supabase.client);
  }

  @override
  String? get userId => _client.auth.currentUser?.id;

  @override
  String? get email => _client.auth.currentUser?.email;

  @override
  Stream<void> get changes => _client.auth.onAuthStateChange
      .where(
        (state) =>
            state.event == AuthChangeEvent.signedIn ||
            state.event == AuthChangeEvent.signedOut,
      )
      // Une session non renouvelée hors ligne n'est pas une déconnexion.
      .handleError((_) {});

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } on AuthApiException catch (error) {
      if (error.code == 'invalid_credentials') {
        throw const WrongCredentialsException();
      }
      rethrow;
    }
  }

  @override
  Future<void> signOut() => _client.auth.signOut(scope: SignOutScope.local);

  @override
  Future<void> push(String table, List<SyncRow> rows) =>
      _client.from(table).upsert(rows, onConflict: 'user_id,id');

  @override
  Future<List<SyncRow>> pull(String table, int after, int limit) => _client
      .from(table)
      .select()
      .gt('revision', after)
      .order('revision', ascending: true)
      .limit(limit);
}
