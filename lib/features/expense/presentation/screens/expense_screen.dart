import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/expense_model.dart';
import '../providers/expense_provider.dart';
import '../../../supplier/presentation/providers/supplier_provider.dart';

class ExpenseScreen extends ConsumerWidget {
  const ExpenseScreen({super.key});

  static const _categories = [
    'Belanja Stok',
    'Operasional',
    'Listrik/Air',
    'Gaji',
    'Transport',
    'Lainnya',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(expenseListProvider);
    final totalAsync =
        ref.watch(dailyExpenseTotalProvider(DateTime.now()));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengeluaran'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddForm(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          // Total today
          totalAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (total) => Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.danger, Color(0xFFC0392B)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.trending_down,
                      color: Colors.white, size: 32),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Pengeluaran Hari Ini',
                          style: TextStyle(
                              color: Colors.white, fontSize: 13)),
                      Text(CurrencyFormatter.format(total),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: expensesAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (expenses) {
                if (expenses.isEmpty) {
                  return const Center(
                      child: Text('Belum ada pengeluaran hari ini'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: expenses.length,
                  itemBuilder: (ctx, i) =>
                      _ExpenseTile(expense: expenses[i], ref: ref),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddForm(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _ExpenseForm(ref: ref, categories: _categories),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  final ExpenseModel expense;
  final WidgetRef ref;
  const _ExpenseTile({required this.expense, required this.ref});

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
            color: AppColors.danger.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.receipt, color: AppColors.danger, size: 20),
        ),
        title: Text(expense.category,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (expense.note != null) Text(expense.note!),
            if (expense.supplierName != null)
              Text('Supplier: ${expense.supplierName}',
                  style: const TextStyle(fontSize: 12)),
            Text(DateFormatter.formatTime(expense.createdAt),
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              CurrencyFormatter.format(expense.amount),
              style: const TextStyle(
                  color: AppColors.danger, fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              color: AppColors.danger,
              onPressed: () => ref
                  .read(expenseListProvider.notifier)
                  .remove(expense.id),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpenseForm extends StatefulWidget {
  final WidgetRef ref;
  final List<String> categories;
  const _ExpenseForm({required this.ref, required this.categories});

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  String _category = 'Belanja Stok';
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String? _supplierId;

  @override
  Widget build(BuildContext context) {
    final suppliersAsync = widget.ref.watch(supplierListProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tambah Pengeluaran',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: widget.categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _category = v!),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Jumlah *',
              prefixText: 'Rp ',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
          ),
          const SizedBox(height: 12),
          suppliersAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (suppliers) => DropdownButtonFormField<String?>(
              value: _supplierId,
              hint: const Text('Pilih supplier (opsional)'),
              decoration: const InputDecoration(labelText: 'Supplier'),
              items: [
                const DropdownMenuItem<String?>(
                    value: null, child: Text('-- Tanpa supplier --')),
                ...suppliers.map((s) =>
                    DropdownMenuItem(value: s.id, child: Text(s.name))),
              ],
              onChanged: (v) => setState(() => _supplierId = v),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(
                    _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
                if (amount == null || amount <= 0) return;
                await widget.ref.read(expenseListProvider.notifier).add(
                      category: _category,
                      amount: amount,
                      supplierId: _supplierId,
                      note: _noteCtrl.text.trim().isEmpty
                          ? null
                          : _noteCtrl.text.trim(),
                    );
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Simpan'),
            ),
          ),
        ],
      ),
    );
  }
}
