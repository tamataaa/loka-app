import 'package:flutter/material.dart';

import 'package:loka/app/theme/loka_tokens.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';

Future<CafeSpot?> showCafePickerSheet(
  BuildContext context, {
  required List<CafeSpot> cafes,
  required String? selectedCafeId,
}) {
  return showModalBottomSheet<CafeSpot>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _CafePickerSheet(
      cafes: cafes,
      selectedCafeId: selectedCafeId,
    ),
  );
}

class _CafePickerSheet extends StatefulWidget {
  const _CafePickerSheet({required this.cafes, required this.selectedCafeId});

  final List<CafeSpot> cafes;
  final String? selectedCafeId;

  @override
  State<_CafePickerSheet> createState() => _CafePickerSheetState();
}

class _CafePickerSheetState extends State<_CafePickerSheet> {
  final _queryController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final normalized = _query.trim().toLowerCase();
    final filtered = normalized.isEmpty
        ? widget.cafes
        : widget.cafes
              .where(
                (c) =>
                    c.name.toLowerCase().contains(normalized) ||
                    c.district.toLowerCase().contains(normalized),
              )
              .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: LokaSpacing.xs),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(LokaRadii.pill),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(LokaSpacing.md),
              child: TextField(
                controller: _queryController,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Cari nama kafe atau kecamatan...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: const OutlineInputBorder(),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _queryController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: scrollController,
                itemCount: filtered.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) {
                  final cafe = filtered[index];
                  final isSelected = cafe.id == widget.selectedCafeId;
                  return ListTile(
                    title: Text(cafe.name),
                    subtitle: Text(cafe.district),
                    trailing: isSelected
                        ? Icon(
                            Icons.check_rounded,
                            color: theme.colorScheme.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(cafe),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
