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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Koleksi Spot'),
        actions: [
          if (user != null)
            IconButton(
              tooltip: 'Buat koleksi baru',
              onPressed: () => showCreateCollectionDialog(context, ref),
              icon: const Icon(Icons.add_rounded),
            ),
        ],
      ),
      body: user == null
          ? _LoggedOutCollectionsView(
              onSignIn: () => GoRouter.maybeOf(context)?.push('/auth'),
              onTapTemplate: (title) => _showSnack(
                'Masuk dulu untuk menyimpan spot ke "$title".',
              ),
            )
          : _buildLoggedInBody(theme),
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
          padding: const EdgeInsets.all(LokaSpacing.md),
          children: const [
            SkeletonBox(height: 76),
            SizedBox(height: LokaSpacing.sm),
            SkeletonBox(height: 76),
            SizedBox(height: LokaSpacing.sm),
            SkeletonBox(height: 76),
          ],
        ),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(LokaSpacing.md),
          children: [
            Card(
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
            padding: const EdgeInsets.all(LokaSpacing.md),
            children: [
              if (collections.isEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(LokaSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(LokaRadii.lg),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.bookmarks_outlined,
                        color: theme.colorScheme.onPrimaryContainer,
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
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Buat koleksi sendiri lewat tombol + di atas, atau pilih salah satu template Semarang di bawah ini.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: LokaSpacing.md),
              ] else ...[
                ...collections.map(
                  (col) => Padding(
                    padding: const EdgeInsets.only(bottom: LokaSpacing.sm),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.surfaceContainer,
                          child: Icon(
                            col.iconData,
                            color: theme.colorScheme.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          col.title,
                          style: theme.textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          (col.description != null &&
                                  col.description!.trim().isNotEmpty)
                              ? col.description!
                              : '${col.itemCount} spot tersimpan',
                          style: theme.textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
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
                                  color: theme.colorScheme.onSecondaryContainer,
                                  fontWeight: FontWeight.w600,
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
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => CollectionDetailScreen(
                                collectionId: col.id,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
              if (availableTemplates.isNotEmpty) ...[
                const SizedBox(height: LokaSpacing.sm),
                Text(
                  'Template Koleksi Semarang',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: LokaSpacing.xs),
                ...availableTemplates.map(
                  (tpl) => Padding(
                    padding: const EdgeInsets.only(bottom: LokaSpacing.sm),
                    child: Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.surfaceContainer,
                          child: Icon(
                            collectionIconFromName(tpl.iconName),
                            color: theme.colorScheme.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          tpl.title,
                          style: theme.textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          tpl.subtitle,
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: const Icon(Icons.add_circle_outline_rounded),
                        onTap: _isBusy
                            ? null
                            : () => _createFromTemplate(
                                title: tpl.title,
                                iconName: tpl.iconName,
                                subtitle: tpl.subtitle,
                              ),
                      ),
                    ),
                  ),
                ),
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
      padding: const EdgeInsets.all(LokaSpacing.md),
      children: [
        Container(
          padding: const EdgeInsets.all(LokaSpacing.md),
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(LokaRadii.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.bookmarks_outlined,
                    color: theme.colorScheme.onPrimaryContainer,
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
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Masuk ke akun Loka untuk menyimpan kafe favorit ke koleksi pribadi dan mengaksesnya kapan saja.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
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
        const SizedBox(height: LokaSpacing.md),
        ...kCollectionTemplates.map(
          (tpl) => Padding(
            padding: const EdgeInsets.only(bottom: LokaSpacing.sm),
            child: Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.surfaceContainer,
                  child: Icon(
                    collectionIconFromName(tpl.iconName),
                    color: theme.colorScheme.primary,
                    size: 20,
                  ),
                ),
                title: Text(tpl.title, style: theme.textTheme.titleSmall),
                subtitle: Text(tpl.subtitle, style: theme.textTheme.bodySmall),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => onTapTemplate(tpl.title),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
