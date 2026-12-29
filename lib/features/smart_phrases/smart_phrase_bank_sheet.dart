import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/bullet_library_item.dart';
import '../editor/presentation/editor_providers.dart';

const _phraseCategories = [
  'Software Engineering',
  'Mobile Development',
  'Data & Analytics',
  'Product / General',
];

final _phraseSearchProvider =
FutureProvider.family<
    List<BulletLibraryItem>,
    ({String? roleCategory, String query})
>((ref, filter) async {
  final repository = await ref.watch(
    bulletLibraryRepositoryProvider.future,
  );
  return repository.search(
    roleCategory: filter.roleCategory,
    query: filter.query,
  );
});

class SmartPhraseBankSheet extends ConsumerStatefulWidget {
  const SmartPhraseBankSheet({required this.onPhraseSelected, super.key});

  final Future<void> Function(BulletLibraryItem phrase) onPhraseSelected;

  static Future<BulletLibraryItem?> show(
      BuildContext context, {
        required Future<void> Function(BulletLibraryItem phrase) onPhraseSelected,
      }) {
    return showModalBottomSheet<BulletLibraryItem>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) =>
          SmartPhraseBankSheet(onPhraseSelected: onPhraseSelected),
    );
  }

  @override
  ConsumerState<SmartPhraseBankSheet> createState() =>
      _SmartPhraseBankSheetState();
}

class _SmartPhraseBankSheetState extends ConsumerState<SmartPhraseBankSheet> {
  final TextEditingController _searchController = TextEditingController();
  String? _selectedCategory;
  int? _selectingPhraseId;
  String? _selectionError;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = (
    roleCategory: _selectedCategory,
    query: _searchController.text,
    );
    final phrases = ref.watch(_phraseSearchProvider(filter));
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.78,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 18),
                decoration: BoxDecoration(
                  color: AppColors.secondaryText,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: AppColors.aiAccent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Smart phrases',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                key: const ValueKey('phrase_search_field'),
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search phrases or skills',
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _CategoryChip(
                    label: 'All',
                    selected: _selectedCategory == null,
                    onSelected: () => setState(() {
                      _selectedCategory = null;
                      _selectionError = null;
                    }),
                  ),
                  for (final category in _phraseCategories)
                    _CategoryChip(
                      label: category,
                      selected: _selectedCategory == category,
                      onSelected: () => setState(() {
                        _selectedCategory = category;
                        _selectionError = null;
                      }),
                    ),
                ],
              ),
            ),
            if (_selectionError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                  _selectionError!,
                  style: const TextStyle(color: AppColors.aiAccent),
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: phrases.when(
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.aiAccent),
                ),
                error: (error, stackTrace) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Could not load the offline phrase library: $error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.secondaryText),
                    ),
                  ),
                ),
                data: (items) => items.isEmpty
                    ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          color: AppColors.secondaryText,
                          size: 32,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'No phrases match this search.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Try shorter word prefixes or select All to clear the category filter.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.secondaryText),
                        ),
                      ],
                    ),
                  ),
                )
                    : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  itemCount: items.length,
                  separatorBuilder: (context, index) =>
                  const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final phrase = items[index];
                    return _PhraseCard(
                      phrase: phrase,
                      showCategory: _selectedCategory == null,
                      isSelecting: phrase.id == _selectingPhraseId,
                      onTap: () => _selectPhrase(phrase),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectPhrase(BulletLibraryItem phrase) async {
    setState(() {
      _selectingPhraseId = phrase.id;
      _selectionError = null;
    });
    try {
      await widget.onPhraseSelected(phrase);
      if (mounted) {
        Navigator.of(context).pop(phrase);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _selectionError = 'Could not add phrase: $error';
          _selectingPhraseId = null;
        });
      }
    }
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
        selectedColor: AppColors.aiAccent,
        backgroundColor: AppColors.raisedSurface,
        labelStyle: TextStyle(
          color: selected ? AppColors.background : AppColors.secondaryText,
        ),
        side: BorderSide.none,
      ),
    );
  }
}

class _PhraseCard extends StatelessWidget {
  const _PhraseCard({
    required this.phrase,
    required this.showCategory,
    required this.isSelecting,
    required this.onTap,
  });

  final BulletLibraryItem phrase;
  final bool showCategory;
  final bool isSelecting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 3,
      shadowColor: const Color(0x557A3E1D),
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        onTap: isSelecting ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      showCategory
                          ? '${phrase.roleCategory} · ${phrase.skillTag}'
                          : phrase.skillTag,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.aiAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      phrase.content,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.primaryText,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copy phrase',
                icon: const Icon(Icons.copy_outlined, size: 18),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: phrase.content));
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
              if (isSelecting)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.aiAccent,
                  ),
                )
              else
                const Icon(Icons.add_circle_outline, color: AppColors.aiAccent),
            ],
          ),
        ),
      ),
    );
  }
}