import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/features/auth/domain/loka_user.dart';

const String kAuthRedirectUrl = 'id.loka.loka://login-callback';

abstract class AuthRepository {
  LokaUser? get currentUser;

  Stream<LokaUser?> authStateChanges();

  Future<void> signInWithEmail({
    required String email,
    required String password,
  });

  /// Returns `true` if a session is immediately active, or `false` if email
  /// confirmation is required before signing in.
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  });

  Future<void> resendConfirmationEmail(String email);

  Future<void> signInWithGoogle();

  Future<void> signOut();

  Future<void> ensureProfileExists(LokaUser user);
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  LokaUser? get currentUser {
    final user = _client.auth.currentUser;
    return user != null ? LokaUser.fromSupabaseUser(user) : null;
  }

  @override
  Stream<LokaUser?> authStateChanges() {
    return _client.auth.onAuthStateChange.map((event) {
      final user = event.session?.user;
      return user != null ? LokaUser.fromSupabaseUser(user) : null;
    });
  }

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = response.user;
    if (user != null) {
      await ensureProfileExists(LokaUser.fromSupabaseUser(user));
    }
  }

  @override
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: kIsWeb ? null : kAuthRedirectUrl,
      data: {'full_name': displayName.trim()},
    );
    if (response.session != null && response.user != null) {
      await ensureProfileExists(LokaUser.fromSupabaseUser(response.user!));
      return true;
    }
    return false;
  }

  @override
  Future<void> resendConfirmationEmail(String email) async {
    await _client.auth.resend(
      type: OtpType.signup,
      email: email.trim(),
      emailRedirectTo: kIsWeb ? null : kAuthRedirectUrl,
    );
  }

  @override
  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: kIsWeb ? null : kAuthRedirectUrl,
      authScreenLaunchMode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
    );
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  @override
  Future<void> ensureProfileExists(LokaUser user) async {
    try {
      await _client.from('profiles').upsert({
        'id': user.id,
        'display_name': user.displayName,
        'avatar_url': user.avatarUrl,
      });
    } catch (_) {
      // Trigger on auth.users handles profile creation; ignore offline/RLS noise here.
    }
  }
}

class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    LokaUser? initialUser,
    this.requireEmailConfirmation = false,
  }) : _currentUser = initialUser;

  final bool requireEmailConfirmation;
  int resendCount = 0;
  LokaUser? _currentUser;
  final _controller = StreamController<LokaUser?>.broadcast();

  @override
  LokaUser? get currentUser => _currentUser;

  @override
  Stream<LokaUser?> authStateChanges() => _controller.stream;

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final trimmed = email.trim();
    final name = trimmed.contains('@') ? trimmed.split('@').first : 'Warga WFC';
    _currentUser = LokaUser(
      id: 'mock-user-1',
      email: trimmed,
      displayName: name.isNotEmpty ? name : 'Warga WFC',
    );
    _controller.add(_currentUser);
  }

  @override
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    if (requireEmailConfirmation) {
      return false;
    }
    _currentUser = LokaUser(
      id: 'mock-user-1',
      email: email.trim(),
      displayName: displayName.trim().isNotEmpty
          ? displayName.trim()
          : 'Warga WFC',
    );
    _controller.add(_currentUser);
    return true;
  }

  @override
  Future<void> resendConfirmationEmail(String email) async {
    resendCount += 1;
  }

  @override
  Future<void> signInWithGoogle() async {
    _currentUser = const LokaUser(
      id: 'mock-google-user',
      email: 'wfc.demo@gmail.com',
      displayName: 'Warga WFC (Demo)',
    );
    _controller.add(_currentUser);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<void> ensureProfileExists(LokaUser user) async {}

  void dispose() {
    _controller.close();
  }
}
