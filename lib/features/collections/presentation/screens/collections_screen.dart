import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/core/widgets/skeleton_loader.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/collections/domain/spot_collection.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/collections/presentation/screens/collection_detail_screen.dart';
import 'package:loka/features/collections/presentation/widgets/save_to_collection_sheet.dart';

(Color bg, Color fg) _collectionIconColors(
  BuildContext context,
  String iconName,
) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;

  return switch (iconName) {
    'nightlight' => isDark
        ? (const Color(0xFF232B45), const Color(0xFFA5B4FC))
        : (const Color(0xFFEEF1FA), const Color(0xFF47569B)),
    'mosque' => isDark
        ? (const Color(0xFF0E332B), const Color(0xFF5EEAD4))
        : (const Color(0xFFD9F3ED), const Color(0xFF0F766E)),
    'meeting' => isDark
        ? (const Color(0xFF162D3A), const Color(0xFF7DD3FC))
        : (const Color(0xFFE7F2F7), const Color(0xFF1E5F7A)),
    'savings' => isDark
        ? (const Color(0xFF3A2C16), const Color(0xFFFCD34D))
        : (const Color(0xFFFEF1DA), const Color(0xFF9A5B13)),
    _ => (theme.colorScheme.primaryContainer, theme.colorScheme.primary),
  };
}

class CollectionsScreen extends ConsumerStatefulWidget {
  const CollectionsScreen({super.key});

  @override
  ConsumerState<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends ConsumerState<CollectionsScreen> {
  bool _isBusy = false;

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _createFromTemplate({
    required String title,
    required String iconName,
    required String subtitle,
  }) async {
    if (_isBusy) return;
    final user = ref.read(currentUserProvider);
    if (user == null) {
      _showSnack('Masuk dulu untuk membuat koleksi spot.');
      return;
    }

    setState(() => _isBusy = true);
    try {
      await ref
          .read(collectionsRepositoryProvider)
          .createCollection(
            user: user,
            title: title,
            iconName: iconName,
            description: subtitle,
          );
      ref.invalidate(userCollectionsProvider);
      _showSnack('Koleksi "$title" dibuat.');
    } catch (e) {
      _showSnack('Gagal membuat koleksi: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _renameCollection(SpotCollection collection) async {
    final result = await showDialog<({String title, String description})>(
      context: context,
      builder: (_) => _RenameCollectionDialog(
        initialTitle: collection.title,
        initialDescription: collection.description,
      ),
    );

    if (result == null || !mounted) return;
    try {
      await ref
          .read(collectionsRepositoryProvider)
          .renameCollection(
            collectionId: collection.id,
            title: result.title,
            description: result.description,
          );
      ref.invalidate(userCollectionsProvider);
      _showSnack('Koleksi diperbarui.');
    } catch (e) {
      _showSnack('Gagal memperbarui koleksi: $e', isError: true);
    }
  }

  Future<void> _deleteCollection(SpotCollection collection) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Koleksi?'),
        content: Text(
          'Koleksi "${collection.title}" beserta daftar spot di dalamnya akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(collectionsRepositoryProvider)
          .deleteCollection(collection.id);
      ref.invalidate(userCollectionsProvider);
      _showSnack('Koleksi "${collection.title}" dihapus.');
    } catch (e) {
      _showSnack('Gagal menghapus koleksi: $e', isError: true);
    }
  }

  RoundedRectangleBorder _cardShape(ThemeData theme) {
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: theme.colorScheme.outlineVariant),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                LokaSpacing.md,
                LokaSpacing.md,
                LokaSpacing.md,
                LokaSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Koleksi Spot',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  if (user != null)
                    Tooltip(
                      message: 'Buat koleksi baru',
                      child: Material(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => showCreateCollectionDialog(context, ref),
                          child: SizedBox(
                            width: 46,
                            height: 46,
                            child: Icon(
                              Icons.add_rounded,
                              color: theme.colorScheme.onPrimary,
                              size: 26,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: user == null
                  ? _LoggedOutCollectionsView(
                      onSignIn: () => GoRouter.maybeOf(context)?.push('/auth'),
                      onTapTemplate: (title) => _showSnack(
                        'Masuk dulu untuk menyimpan spot ke "$title".',
                      ),
                    )
                  : _buildLoggedInBody(theme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoggedInBody(ThemeData theme) {
    final collectionsAsync = ref.watch(userCollectionsProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(userCollectionsProvider);
        await ref.read(userCollectionsProvider.future);
      },
      child: collectionsAsync.when(
        loading: () => ListView(
          padding: EdgeInsets.fromLTRB(
            LokaSpacing.md,
            LokaSpacing.md,
            LokaSpacing.md,
            MediaQuery.paddingOf(context).bottom + LokaSpacing.xl,
          ),
          children: const [
            SkeletonBox(height: 84, borderRadius: 20),
            SizedBox(height: LokaSpacing.sm),
            SkeletonBox(height: 76, borderRadius: 20),
            SizedBox(height: LokaSpacing.sm),
            SkeletonBox(height: 76, borderRadius: 20),
          ],
        ),
        error: (e, _) => ListView(
          padding: EdgeInsets.fromLTRB(
            LokaSpacing.md,
            LokaSpacing.md,
            LokaSpacing.md,
            MediaQuery.paddingOf(context).bottom + LokaSpacing.xl,
          ),
          children: [
            Card(
              shape: _cardShape(theme),
              child: Padding(
                padding: const EdgeInsets.all(LokaSpacing.md),
                child: Column(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: LokaSpacing.xs),
                    Text(
                      'Gagal memuat koleksi: $e',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: LokaSpacing.sm),
                    FilledButton(
                      onPressed: () => ref.invalidate(userCollectionsProvider),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        data: (collections) {
          final existingTitles = collections
              .map((c) => c.title.toLowerCase())
              .toSet();
          final availableTemplates = kCollectionTemplates
              .where((tpl) => !existingTitles.contains(tpl.title.toLowerCase()))
              .toList();

          return ListView(
            padding: EdgeInsets.fromLTRB(
              LokaSpacing.md,
              LokaSpacing.xs,
              LokaSpacing.md,
              MediaQuery.paddingOf(context).bottom + LokaSpacing.xl,
            ),
            children: [
              if (collections.isEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(LokaSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface.withValues(
                            alpha: 0.72,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.bookmark_border_rounded,
                          color: theme.colorScheme.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: LokaSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Belum Ada Koleksi Pribadi',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Buat koleksi sendiri lewat tombol +, atau pilih salah satu template Semarang.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer
                                    .withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: LokaSpacing.lg),
              ] else ...[
                ...collections.map((col) {
                  final (bg, fg) = _collectionIconColors(context, col.iconName);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: LokaSpacing.sm),
                    child: Card(
                      shape: _cardShape(theme),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  CollectionDetailScreen(collectionId: col.id),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            LokaSpacing.md,
                            14,
                            6,
                            14,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: bg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(col.iconData, color: fg, size: 22),
                              ),
                              const SizedBox(width: LokaSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      col.title,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      (col.description != null &&
                                              col.description!
                                                  .trim()
                                                  .isNotEmpty)
                                          ? col.description!
                                          : '${col.itemCount} spot tersimpan',
                                      style: theme.textTheme.bodySmall,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(
                                    LokaRadii.pill,
                                  ),
                                ),
                                child: Text(
                                  '${col.itemCount} spot',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color:
                                        theme.colorScheme.onSecondaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Opsi koleksi',
                                onSelected: (value) {
                                  if (value == 'rename') {
                                    _renameCollection(col);
                                  } else if (value == 'delete') {
                                    _deleteCollection(col);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'rename',
                                    child: Text('Ubah Nama'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Hapus Koleksi'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                if (availableTemplates.isNotEmpty)
                  const SizedBox(height: LokaSpacing.md),
              ],
              if (availableTemplates.isNotEmpty) ...[
                Text(
                  'Template Koleksi Semarang',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: LokaSpacing.sm),
                ...availableTemplates.map((tpl) {
                  final (bg, fg) = _collectionIconColors(context, tpl.iconName);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: LokaSpacing.sm),
                    child: Card(
                      shape: _cardShape(theme),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _isBusy
                            ? null
                            : () => _createFromTemplate(
                                title: tpl.title,
                                iconName: tpl.iconName,
                                subtitle: tpl.subtitle,
                              ),
                        child: Padding(
                          padding: const EdgeInsets.all(LokaSpacing.md),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: bg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  collectionIconFromName(tpl.iconName),
                                  color: fg,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: LokaSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tpl.title,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      tpl.subtitle,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: LokaSpacing.xs),
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surfaceContainerLow,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  color: theme.colorScheme.primary,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RenameCollectionDialog extends StatefulWidget {
  const _RenameCollectionDialog({
    required this.initialTitle,
    this.initialDescription,
  });

  final String initialTitle;
  final String? initialDescription;

  @override
  State<_RenameCollectionDialog> createState() =>
      _RenameCollectionDialogState();
}

class _RenameCollectionDialogState extends State<_RenameCollectionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _descController = TextEditingController(
      text: widget.initialDescription ?? '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Nama Koleksi'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _titleController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nama Koleksi',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama koleksi wajib diisi.';
                }
                return null;
              },
            ),
            const SizedBox(height: LokaSpacing.sm),
            TextFormField(
              controller: _descController,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop((
                title: _titleController.text,
                description: _descController.text,
              ));
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

class _LoggedOutCollectionsView extends StatelessWidget {
  const _LoggedOutCollectionsView({
    required this.onSignIn,
    required this.onTapTemplate,
  });

  final VoidCallback onSignIn;
  final ValueChanged<String> onTapTemplate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        LokaSpacing.md,
        LokaSpacing.xs,
        LokaSpacing.md,
        MediaQuery.paddingOf(context).bottom + LokaSpacing.xl,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(LokaSpacing.md),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface.withValues(alpha: 0.72),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.bookmark_border_rounded,
                      color: theme.colorScheme.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: LokaSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Simpan Spot WFC Favoritmu',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Masuk ke akun Loka untuk menyimpan kafe favorit ke koleksi pribadi dan mengaksesnya kapan saja.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer
                                .withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LokaSpacing.sm),
              FilledButton.icon(
                onPressed: onSignIn,
                icon: const Icon(Icons.login_rounded),
                label: const Text('Masuk / Daftar'),
              ),
            ],
          ),
        ),
        const SizedBox(height: LokaSpacing.lg),
        Text(
          'Template Koleksi Semarang',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: LokaSpacing.sm),
        ...kCollectionTemplates.map((tpl) {
          final (bg, fg) = _collectionIconColors(context, tpl.iconName);
          return Padding(
            padding: const EdgeInsets.only(bottom: LokaSpacing.sm),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: theme.colorScheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onTapTemplate(tpl.title),
                child: Padding(
                  padding: const EdgeInsets.all(LokaSpacing.md),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: bg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          collectionIconFromName(tpl.iconName),
                          color: fg,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: LokaSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tpl.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(tpl.subtitle, style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const SizedBox(width: LokaSpacing.xs),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerLow,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          color: theme.colorScheme.primary,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
