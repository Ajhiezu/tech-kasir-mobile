import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../providers/debt_provider.dart';
import '../../../customer/presentation/screens/customer_list_screen.dart'; // We'll reuse parts like _DebtSheet logic if possible, or just build a simpler version here

class DebtHistoryScreen extends ConsumerWidget {
  const DebtHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final debtAsync = ref.watch(debtListProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Riwayat Hutang'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Belum Lunas'),
              Tab(text: 'Lunas'),
            ],
            indicatorColor: AppColors.primary,
            labelStyle: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: debtAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (debts) {
            final unpaid = debts.where((d) => d['status'] != 'paid').toList();
            final paid = debts.where((d) => d['status'] == 'paid').toList();

            return TabBarView(
              children: [
                _DebtList(debts: unpaid, isHistory: false),
                _DebtList(debts: paid, isHistory: true),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DebtList extends ConsumerWidget {
  final List<Map<String, dynamic>> debts;
  final bool isHistory;

  const _DebtList({required this.debts, required this.isHistory});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (debts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.textHint.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(isHistory ? 'Belum ada hutang yang lunas' : 'Tidak ada hutang aktif',
                style: const TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: debts.length,
      itemBuilder: (context, index) {
        final debt = debts[index];
        final amount = (debt['amount'] as num).toDouble();
        final paidAmount = (debt['paid_amount'] as num).toDouble();
        final remaining = amount - paidAmount;
        final customerName = debt['customer_name'] ?? 'Pelanggan';
        final date = DateTime.parse(debt['created_at']);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(customerName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                Text(
                  CurrencyFormatter.format(remaining),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isHistory ? AppColors.accent : AppColors.warning,
                  ),
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(DateFormatter.formatDateTime(date),
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                if (!isHistory) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: paidAmount / amount,
                    backgroundColor: AppColors.warning.withValues(alpha: 0.1),
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.warning),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dibayar: ${CurrencyFormatter.format(paidAmount)} dari ${CurrencyFormatter.format(amount)}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ],
            ),
            onTap: isHistory ? null : () => _showPaymentForm(context, ref, debt, customerName, remaining),
          ),
        );
      },
    );
  }

  void _showPaymentForm(BuildContext context, WidgetRef ref, Map<String, dynamic> debt, String name, double remaining) {
    // We'll show a simple simplified payment dialog here
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Bayar Hutang $name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sisa: ${CurrencyFormatter.format(remaining)}', 
                 style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.warning)),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nominal Bayar',
                prefixText: 'Rp ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              final val = double.tryParse(ctrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
              if (val <= 0 || val > remaining) return;
              
              await ref.read(debtListProvider.notifier).pay(debt['id'], val, customerId: debt['customer_id']);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Bayar'),
          ),
        ],
      ),
    );
  }
}
