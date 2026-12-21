import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  bool _isResending = false;
  String? _pendingConfirmationEmail;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? theme.colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _friendlyAuthError(Object error) {
    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        return 'Email atau kata sandi salah.';
      }
      if (msg.contains('email not confirmed')) {
        return 'Email belum dikonfirmasi. Cek kotak masuk kamu terlebih dahulu.';
      }
      if (msg.contains('user already registered')) {
        return 'Email ini sudah terdaftar. Silakan langsung masuk.';
      }
      return error.message;
    }
    return 'Gagal memproses autentikasi: $error';
  }

  Future<void> _submitEmailAuth() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      final repo = ref.read(authRepositoryProvider);
      if (_isSignUp) {
        final hasSession = await repo.signUpWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _nameController.text,
        );
        if (!mounted) return;
        if (hasSession) {
          _showMessage('Akun berhasil dibuat. Selamat datang di Loka!');
          if (context.canPop()) context.pop(true);
        } else {
          final email = _emailController.text.trim();
          _showMessage(
            'Link konfirmasi dikirim ke email kamu. Buka dari HP ini agar langsung masuk, atau klik di laptop lalu tekan Masuk.',
          );
          setState(() {
            _pendingConfirmationEmail = email;
            _isSignUp = false;
          });
        }
      } else {
        await repo.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
        if (!mounted) return;
        setState(() => _pendingConfirmationEmail = null);
        _showMessage('Berhasil masuk ke akun Loka.');
        if (context.canPop()) context.pop(true);
      }
    } catch (e) {
      if (e is AuthException &&
          e.message.toLowerCase().contains('email not confirmed') &&
          mounted) {
        setState(
          () => _pendingConfirmationEmail = _emailController.text.trim(),
        );
      }
      _showMessage(_friendlyAuthError(e), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _resendConfirmationEmail() async {
    final email = _pendingConfirmationEmail;
    if (email == null || email.isEmpty || _isResending) return;
    setState(() => _isResending = true);
    try {
      await ref.read(authRepositoryProvider).resendConfirmationEmail(email);
      _showMessage('Email konfirmasi dikirim ulang ke $email.');
    } catch (e) {
      _showMessage(_friendlyAuthError(e), isError: true);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _submitGoogleAuth() async {
    setState(() => _isSubmitting = true);
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      if (!mounted) return;
      final current = ref.read(authRepositoryProvider).currentUser;
      if (current != null && context.canPop()) {
        context.pop(true);
      }
    } catch (e) {
      _showMessage(_friendlyAuthError(e), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    final content = ListView(
      padding: const EdgeInsets.all(LokaSpacing.md),
      children: [
          if (user != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(LokaSpacing.md),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      backgroundImage: user.avatarUrl != null
                          ? NetworkImage(user.avatarUrl!)
                          : null,
                      onBackgroundImageError: user.avatarUrl != null
                          ? (_, _) {}
                          : null,
                      child: user.avatarUrl == null
                          ? Text(
                              user.displayName.isNotEmpty
                                  ? user.displayName[0].toUpperCase()
                                  : 'W',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: LokaSpacing.sm),
                    Text(user.displayName, style: theme.textTheme.titleMedium),
                    if (user.email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(user.email, style: theme.textTheme.bodySmall),
                    ],
                    const SizedBox(height: LokaSpacing.md),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isSubmitting
                            ? null
                            : () async {
                                setState(() => _isSubmitting = true);
                                try {
                                  await ref
                                      .read(authRepositoryProvider)
                                      .signOut();
                                  _showMessage('Berhasil keluar dari akun.');
                                } finally {
                                  if (mounted) {
                                    setState(() => _isSubmitting = false);
                                  }
                                }
                              },
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Keluar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            Text(
              _isSignUp ? 'Daftar Akun Kontributor' : 'Masuk ke Loka',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Kirim hasil speedtest Wi-Fi dan laporan kondisi kafe secara real-time untuk bantu komunitas WFC Semarang.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: LokaSpacing.md),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Masuk')),
                ButtonSegment(value: true, label: Text('Daftar')),
              ],
              selected: {_isSignUp},
              onSelectionChanged: _isSubmitting
                  ? null
                  : (selection) {
                      setState(() => _isSignUp = selection.first);
                    },
            ),
            const SizedBox(height: LokaSpacing.md),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isSubmitting ? null : _submitGoogleAuth,
                icon: const Icon(Icons.g_mobiledata_rounded, size: 28),
                label: const Text('Lanjutkan dengan Google'),
              ),
            ),
            const SizedBox(height: LokaSpacing.md),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LokaSpacing.sm,
                  ),
                  child: Text(
                    'atau pakai email',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: LokaSpacing.md),
            if (_pendingConfirmationEmail != null) ...[
              Card(
                color: theme.colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(LokaSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Konfirmasi Email Diperlukan',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Cek inbox $_pendingConfirmationEmail dan klik link konfirmasi. Buka link dari HP/emulator ini agar langsung masuk otomatis, atau klik dari browser laptop lalu tekan tombol Masuk di bawah.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: LokaSpacing.xs),
                      TextButton.icon(
                        onPressed: (_isResending || _isSubmitting)
                            ? null
                            : _resendConfirmationEmail,
                        icon: const Icon(Icons.mark_email_read_outlined),
                        label: const Text('Kirim Ulang Email Konfirmasi'),
                        style: TextButton.styleFrom(
                          foregroundColor:
                              theme.colorScheme.onSecondaryContainer,
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: LokaSpacing.md),
            ],
            Form(
              key: _formKey,
              child: Column(
                children: [
                  if (_isSignUp) ...[
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (!_isSignUp) return null;
                        if (value == null || value.trim().isEmpty) {
                          return 'Nama lengkap wajib diisi.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: LokaSpacing.sm),
                  ],
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline_rounded),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final trimmed = (value ?? '').trim();
                      if (trimmed.isEmpty || !trimmed.contains('@')) {
                        return 'Masukkan alamat email yang valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: LokaSpacing.sm),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Kata Sandi',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? 'Tampilkan kata sandi'
                            : 'Sembunyikan kata sandi',
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.length < 6) {
                        return 'Kata sandi minimal 6 karakter.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: LokaSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _isSubmitting ? null : _submitEmailAuth,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_isSignUp ? 'Buat Akun' : 'Masuk'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Akun Loka')),
      body: content,
    );
  }
}
