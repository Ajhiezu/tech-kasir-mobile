import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_theme.dart';
import '../../data/models/supplier_model.dart';
import '../providers/supplier_provider.dart';

class SupplierListScreen extends ConsumerWidget {
  const SupplierListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final suppliersAsync = ref.watch(supplierListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Supplier'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showForm(context, ref),
          ),
        ],
      ),
      body: suppliersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (suppliers) => suppliers.isEmpty
            ? const Center(child: Text('Belum ada supplier'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: suppliers.length,
                itemBuilder: (ctx, i) =>
                    _SupplierTile(supplier: suppliers[i], ref: ref),
              ),
      ),
    );
  }

  void _showForm(BuildContext context, WidgetRef ref,
      {SupplierModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _SupplierForm(existing: existing, ref: ref),
    );
  }
}

class _SupplierTile extends StatelessWidget {
  final SupplierModel supplier;
  final WidgetRef ref;
  const _SupplierTile({required this.supplier, required this.ref});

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
            color: AppColors.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.local_shipping_outlined,
              color: AppColors.accent, size: 20),
        ),
        title: Text(supplier.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (supplier.contact != null) Text(supplier.contact!),
            if (supplier.address != null) Text(supplier.address!,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: AppColors.primary, size: 20),
              onPressed: () => _showEdit(context),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: AppColors.danger, size: 20),
              onPressed: () => ref
                  .read(supplierListProvider.notifier)
                  .remove(supplier.id),
            ),
          ],
        ),
      ),
    );
  }

  void _showEdit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _SupplierForm(existing: supplier, ref: ref),
    );
  }
}

class _SupplierForm extends StatefulWidget {
  final SupplierModel? existing;
  final WidgetRef ref;
  const _SupplierForm({this.existing, required this.ref});

  @override
  State<_SupplierForm> createState() => _SupplierFormState();
}

class _SupplierFormState extends State<_SupplierForm> {
  late TextEditingController _nameCtrl;
  late TextEditingController _contactCtrl;
  late TextEditingController _addressCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _contactCtrl =
        TextEditingController(text: widget.existing?.contact ?? '');
    _addressCtrl =
        TextEditingController(text: widget.existing?.address ?? '');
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
            widget.existing != null ? 'Edit Supplier' : 'Tambah Supplier',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Nama Supplier'),
            autofocus: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contactCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Kontak (opsional)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressCtrl,
            decoration: const InputDecoration(labelText: 'Alamat (opsional)'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () async {
                final name = _nameCtrl.text.trim();
                if (name.isEmpty) return;
                final s = SupplierModel(
                  id: widget.existing?.id ?? const Uuid().v4(),
                  name: name,
                  contact: _contactCtrl.text.trim().isEmpty
                      ? null
                      : _contactCtrl.text.trim(),
                  address: _addressCtrl.text.trim().isEmpty
                      ? null
                      : _addressCtrl.text.trim(),
                  createdAt: widget.existing?.createdAt ?? DateTime.now(),
                );
                if (widget.existing != null) {
                  await widget.ref
                      .read(supplierListProvider.notifier)
                      .edit(s);
                } else {
                  await widget.ref
                      .read(supplierListProvider.notifier)
                      .add(s);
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
