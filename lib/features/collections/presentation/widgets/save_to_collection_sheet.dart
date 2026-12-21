import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/auth/presentation/providers/auth_provider.dart';
import 'package:loka/features/collections/domain/spot_collection.dart';
import 'package:loka/features/collections/presentation/providers/collections_provider.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

Future<SpotCollection?> showCreateCollectionDialog(
  BuildContext context,
  WidgetRef ref, {
  String? initialTitle,
  String? initialDescription,
  String initialIcon = 'bookmark',
}) {
  return showDialog<SpotCollection>(
    context: context,
    builder: (dialogContext) => _CreateCollectionDialog(
      initialTitle: initialTitle,
      initialDescription: initialDescription,
      initialIcon: initialIcon,
    ),
  );
}

class _CreateCollectionDialog extends ConsumerStatefulWidget {
  const _CreateCollectionDialog({
    this.initialTitle,
    this.initialDescription,
    this.initialIcon = 'bookmark',
  });

  final String? initialTitle;
  final String? initialDescription;
  final String initialIcon;

  @override
  ConsumerState<_CreateCollectionDialog> createState() =>
      _CreateCollectionDialogState();
}

class _CreateCollectionDialogState
    extends ConsumerState<_CreateCollectionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late String _selectedIcon;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _descriptionController = TextEditingController(
      text: widget.initialDescription ?? '',
    );
    _selectedIcon = widget.initialIcon;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _isSaving = true);
    try {
      final created = await ref
          .read(collectionsRepositoryProvider)
          .createCollection(
            user: user,
            title: _titleController.text,
            iconName: _selectedIcon,
            description: _descriptionController.text,
          );
      ref.invalidate(userCollectionsProvider);
      if (mounted) Navigator.of(context).pop(created);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal membuat koleksi: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Buat Koleksi Baru'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama Koleksi',
                  hintText: 'Mis. Favorit WFC Tembalang',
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
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Kriteria atau kegunaan daftar ini',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: LokaSpacing.sm),
              Text('Pilih Ikon', style: theme.textTheme.labelMedium),
              const SizedBox(height: LokaSpacing.xs),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: kCollectionIconOptions.map((option) {
                  final selected = _selectedIcon == option.name;
                  return ChoiceChip(
                    avatar: Icon(option.icon, size: 16),
                    label: Text(option.label),
                    selected: selected,
                    onSelected: _isSaving
                        ? null
                        : (_) => setState(() => _selectedIcon = option.name),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}

Future<void> showSaveToCollectionSheet(
  BuildContext context,
  WidgetRef ref,
  CafeSpot cafe,
) async {
  final user = ref.read(currentUserProvider);
  if (user == null) {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              LokaSpacing.md,
              0,
              LokaSpacing.md,
              LokaSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Masuk untuk Menyimpan Spot',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: LokaSpacing.xs),
                Text(
                  'Masuk ke akun Loka agar "${cafe.name}" bisa tersimpan di koleksi pribadimu dan tersinkron di semua perangkat.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: LokaSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      GoRouter.maybeOf(context)?.push('/auth');
                    },
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Masuk / Daftar'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _SaveToCollectionSheet(cafe: cafe),
  );
}

class _SaveToCollectionSheet extends ConsumerStatefulWidget {
  const _SaveToCollectionSheet({required this.cafe});

  final CafeSpot cafe;

  @override
  ConsumerState<_SaveToCollectionSheet> createState() =>
      _SaveToCollectionSheetState();
}

class _SaveToCollectionSheetState
    extends ConsumerState<_SaveToCollectionSheet> {
  final Set<String> _busyCollectionIds = {};
  bool _isQuickCreating = false;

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

  Future<bool> _toggleCollection(SpotCollection col, bool shouldSave) async {
    if (_busyCollectionIds.contains(col.id)) return false;
    setState(() => _busyCollectionIds.add(col.id));
    try {
      final repo = ref.read(collectionsRepositoryProvider);
      if (shouldSave) {
        await repo.addCafeToCollection(
          collectionId: col.id,
          cafeId: widget.cafe.id,
        );
      } else {
        await repo.removeCafeFromCollection(
          collectionId: col.id,
          cafeId: widget.cafe.id,
        );
      }
      ref.invalidate(userCollectionsProvider);
      await ref.read(userCollectionsProvider.future);
      return true;
    } catch (e) {
      _showSnack('Gagal memperbarui koleksi: $e', isError: true);
      return false;
    } finally {
      if (mounted) setState(() => _busyCollectionIds.remove(col.id));
    }
  }

  Future<void> _quickCreateAndSave({
    required String title,
    required String iconName,
    String? description,
  }) async {
    if (_isQuickCreating) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _isQuickCreating = true);
    try {
      final repo = ref.read(collectionsRepositoryProvider);
      final created = await repo.createCollection(
        user: user,
        title: title,
        iconName: iconName,
        description: description,
      );
      await repo.addCafeToCollection(
        collectionId: created.id,
        cafeId: widget.cafe.id,
      );
      ref.invalidate(userCollectionsProvider);
      await ref.read(userCollectionsProvider.future);
      _showSnack('"${widget.cafe.name}" disimpan ke "$title".');
    } catch (e) {
      _showSnack('Gagal membuat koleksi: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isQuickCreating = false);
    }
  }

  Future<void> _handleCreateCustom() async {
    final created = await showCreateCollectionDialog(context, ref);
    if (created == null || !mounted) return;
    final saved = await _toggleCollection(created, true);
    if (saved) {
      _showSnack('"${widget.cafe.name}" disimpan ke "${created.title}".');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final collectionsAsync = ref.watch(userCollectionsProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          LokaSpacing.md,
          0,
          LokaSpacing.md,
          LokaSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Simpan ke Koleksi', style: theme.textTheme.titleLarge),
            const SizedBox(height: 2),
            Text(
              widget.cafe.name,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: LokaSpacing.sm),
            collectionsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: LokaSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: LokaSpacing.md),
                child: Text(
                  'Gagal memuat koleksi: $e',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
              data: (collections) {
                if (collections.isEmpty) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belum ada koleksi. Pilih koleksi cepat di bawah untuk langsung menyimpan spot ini:',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: LokaSpacing.sm),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ActionChip(
                            avatar: const Icon(
                              Icons.favorite_rounded,
                              size: 16,
                            ),
                            label: const Text('Favorit WFC'),
                            onPressed: _isQuickCreating
                                ? null
                                : () => _quickCreateAndSave(
                                    title: 'Favorit WFC',
                                    iconName: 'favorite',
                                    description: 'Spot andalan buat kerja',
                                  ),
                          ),
                          ...kCollectionTemplates.map(
                            (tpl) => ActionChip(
                              avatar: Icon(
                                collectionIconFromName(tpl.iconName),
                                size: 16,
                              ),
                              label: Text(tpl.title),
                              onPressed: _isQuickCreating
                                  ? null
                                  : () => _quickCreateAndSave(
                                      title: tpl.title,
                                      iconName: tpl.iconName,
                                      description: tpl.subtitle,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }

                return ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: collections.length,
                    itemBuilder: (context, index) {
                      final col = collections[index];
                      final isSaved = col.containsCafe(widget.cafe.id);
                      final isBusy = _busyCollectionIds.contains(col.id);
                      return CheckboxListTile(
                        value: isSaved,
                        contentPadding: EdgeInsets.zero,
                        secondary: CircleAvatar(
                          backgroundColor: theme.colorScheme.surfaceContainer,
                          child: Icon(
                            col.iconData,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        title: Text(col.title),
                        subtitle: Text('${col.itemCount} spot'),
                        onChanged: isBusy
                            ? null
                            : (checked) =>
                                  _toggleCollection(col, checked ?? false),
                      );
                    },
                  ),
                );
              },
            ),
            const Divider(height: LokaSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: _isQuickCreating ? null : _handleCreateCustom,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Buat Koleksi Baru'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Selesai'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
