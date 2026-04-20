import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_theme.dart';
import '../../data/models/category_model.dart';
import '../providers/category_provider.dart';

class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catsAsync = ref.watch(categoryListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showForm(context, ref),
          ),
        ],
      ),
      body: catsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (cats) => cats.isEmpty
            ? const Center(child: Text('Belum ada kategori'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: cats.length,
                itemBuilder: (ctx, i) =>
                    _CatTile(cat: cats[i], onEdit: () => _showForm(context, ref, existing: cats[i])),
              ),
      ),
    );
  }

  void _showForm(BuildContext context, WidgetRef ref,
      {CategoryModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _CategoryForm(existing: existing, ref: ref),
    );
  }
}

class _CatTile extends ConsumerWidget {
  final CategoryModel cat;
  final VoidCallback onEdit;
  const _CatTile({required this.cat, required this.onEdit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: ListTile(
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: cat.color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.category, color: cat.color, size: 20),
        ),
        title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 20),
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
              onPressed: () => ref.read(categoryListProvider.notifier).remove(cat.id),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryForm extends StatefulWidget {
  final CategoryModel? existing;
  final WidgetRef ref;
  const _CategoryForm({this.existing, required this.ref});

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late TextEditingController _nameCtrl;
  int _colorValue = 0xFF6366F1;

  @override
  void initState() {
    super.initState();
    _nameCtrl =
        TextEditingController(text: widget.existing?.name ?? '');
    _colorValue = widget.existing?.colorValue ?? 0xFF6366F1;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.existing != null ? 'Edit Kategori' : 'Tambah Kategori',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Nama Kategori'),
            autofocus: true,
          ),
          const SizedBox(height: 16),
          const Text('Warna:'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: AppColors.categoryColors.map((c) {
              final val = c.value;
              final selected = _colorValue == val;
              return GestureDetector(
                onTap: () => setState(() => _colorValue = val),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? Colors.white : Colors.transparent,
                      width: 2.5,
                    ),
                    boxShadow: selected
                        ? [BoxShadow(color: c.withOpacity(0.5), blurRadius: 8)]
                        : [],
                  ),
                  child: selected
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () async {
                final name = _nameCtrl.text.trim();
                if (name.isEmpty) return;
                if (widget.existing != null) {
                  await widget.ref.read(categoryListProvider.notifier).edit(
                      widget.existing!.copyWith(
                          name: name, colorValue: _colorValue));
                } else {
                  await widget.ref
                      .read(categoryListProvider.notifier)
                      .add(name, _colorValue);
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: Text(widget.existing != null ? 'Simpan' : 'Tambah'),
            ),
          ),
        ],
      ),
    );
  }
}
