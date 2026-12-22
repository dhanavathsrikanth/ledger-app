import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/constants/supabase_config.dart';

class AuthService {
  SupabaseClient? get _safeClient {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  SupabaseClient get _client => Supabase.instance.client;

  User? get currentUser => _safeClient?.auth.currentUser;
  Stream<AuthState> get authStateChanges =>
      _safeClient?.auth.onAuthStateChange ?? const Stream.empty();

  Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) async {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: displayName != null ? {'full_name': displayName.trim()} : null,
      emailRedirectTo: SupabaseConfig.redirectUrl,
    );
  }

  Future<bool> signInWithGoogleOAuth() async {
    return _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : SupabaseConfig.redirectUrl,
      authScreenLaunchMode:
          kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: SupabaseConfig.redirectUrl,
    );
  }

  Future<UserResponse> updatePassword(String newPassword) async {
    return _client.auth.updateUser(UserAttributes(password: newPassword));
  }

  Future<void> signOut() async {
    await _safeClient?.auth.signOut();
  }
}
