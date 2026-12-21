import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@immutable
class LokaUser {
  const LokaUser({
    required this.id,
    required this.email,
    required this.displayName,
    this.avatarUrl,
  });

  final String id;
  final String email;
  final String displayName;
  final String? avatarUrl;

  factory LokaUser.fromSupabaseUser(User user) {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final fullName = (metadata['full_name'] as String?)?.trim();
    final name = (metadata['name'] as String?)?.trim();
    final email = (user.email ?? '').trim();
    final emailPrefix = email.contains('@') ? email.split('@').first.trim() : '';

    final displayName = (fullName != null && fullName.isNotEmpty)
        ? fullName
        : (name != null && name.isNotEmpty)
            ? name
            : (emailPrefix.isNotEmpty ? emailPrefix : 'Warga WFC');

    final avatar =
        (metadata['avatar_url'] as String?) ?? (metadata['picture'] as String?);

    return LokaUser(
      id: user.id,
      email: email,
      displayName: displayName,
      avatarUrl: (avatar != null && avatar.trim().isNotEmpty) ? avatar : null,
    );
  }
}
