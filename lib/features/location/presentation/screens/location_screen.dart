import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_theme.dart';
import '../../data/models/location_model.dart';
import '../providers/location_provider.dart';

class LocationScreen extends ConsumerWidget {
  const LocationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locsAsync = ref.watch(locationListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lokasi Produk'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showForm(context, ref),
          ),
        ],
      ),
      body: locsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (locs) => locs.isEmpty
            ? const Center(child: Text('Belum ada lokasi'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: locs.length,
                itemBuilder: (ctx, i) => _LocTile(
                  loc: locs[i],
                  onEdit: () => _showForm(context, ref, existing: locs[i]),
                  ref: ref,
                ),
              ),
      ),
    );
  }

  void _showForm(BuildContext context, WidgetRef ref,
      {LocationModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _LocationForm(existing: existing, ref: ref),
    );
  }
}

class _LocTile extends StatelessWidget {
  final LocationModel loc;
  final VoidCallback onEdit;
  final WidgetRef ref;
  const _LocTile(
      {required this.loc, required this.onEdit, required this.ref});

  @override
  Widget build(BuildContext context) {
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
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.location_on, color: AppColors.primary, size: 20),
        ),
        title: Text(loc.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle:
            loc.description != null ? Text(loc.description!) : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: AppColors.primary, size: 20),
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: AppColors.danger, size: 20),
              onPressed: () =>
                  ref.read(locationListProvider.notifier).remove(loc.id),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationForm extends StatefulWidget {
  final LocationModel? existing;
  final WidgetRef ref;
  const _LocationForm({this.existing, required this.ref});

  @override
  State<_LocationForm> createState() => _LocationFormState();
}

class _LocationFormState extends State<_LocationForm> {
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _descCtrl =
        TextEditingController(text: widget.existing?.description ?? '');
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
            widget.existing != null ? 'Edit Lokasi' : 'Tambah Lokasi',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Nama Lokasi'),
            autofocus: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descCtrl,
            decoration:
                const InputDecoration(labelText: 'Deskripsi (opsional)'),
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
                  await widget.ref.read(locationListProvider.notifier).edit(
                      widget.existing!.copyWith(
                          name: name, description: _descCtrl.text.trim()));
                } else {
                  await widget.ref
                      .read(locationListProvider.notifier)
                      .add(name, _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim());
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
