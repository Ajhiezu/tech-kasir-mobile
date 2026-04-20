import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/customer_model.dart';
import '../providers/customer_provider.dart';
import '../../../transaction/data/repositories/transaction_repository.dart';
import '../../../transaction/data/models/transaction_model.dart';
import '../../../transaction/presentation/providers/debt_provider.dart';
import '../../../transaction/presentation/providers/transaction_provider.dart';

class CustomerListScreen extends ConsumerWidget {
  const CustomerListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final custsAsync = ref.watch(customerListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_outlined),
            onPressed: () => _showForm(context, ref),
          ),
        ],
      ),
      body: custsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (customers) => customers.isEmpty
            ? const Center(child: Text('Belum ada customer'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: customers.length,
                itemBuilder: (ctx, i) => _CustomerTile(customer: customers[i]),
              ),
      ),
    );
  }

  void _showForm(BuildContext context, WidgetRef ref,
      {CustomerModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _CustomerForm(existing: existing, ref: ref),
    );
  }
}

// ─── Customer Tile ─────────────────────────────────────────────────────────

class _CustomerTile extends ConsumerWidget {
  final CustomerModel customer;
  const _CustomerTile({required this.customer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasDebt = customer.hasDebt;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasDebt
              ? AppColors.warning.withValues(alpha: 0.4)
              : Theme.of(context).dividerColor,
        ),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          child: Text(
            customer.name.isNotEmpty ? customer.name[0].toUpperCase() : 'C',
            style: const TextStyle(
                color: AppColors.primary, fontWeight: FontWeight.w700),
          ),
        ),
        title: Text(customer.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (customer.phone != null) Text(customer.phone!),
            if (hasDebt)
              Text(
                'Hutang: ${CurrencyFormatter.format(customer.totalDebt)}',
                style: const TextStyle(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w600,
                    fontSize: 12),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasDebt)
              IconButton(
                icon: const Icon(Icons.payments_outlined,
                    color: AppColors.accent, size: 20),
                tooltip: 'Bayar hutang',
                onPressed: () => _showDebtDetail(context, ref),
              ),
            IconButton(
              icon: const Icon(Icons.more_vert, size: 20),
              onPressed: () => _showOptions(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  void _showOptions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit'),
            onTap: () {
              Navigator.pop(ctx);
              _showEdit(context, ref);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.danger),
            title: const Text('Hapus',
                style: TextStyle(color: AppColors.danger)),
            onTap: () {
              ref.read(customerListProvider.notifier).remove(customer.id);
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  void _showEdit(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _CustomerForm(existing: customer, ref: ref),
    );
  }

  void _showDebtDetail(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) =>
          _DebtSheet(customer: customer, outerRef: ref),
    );
  }
}

// ─── Debt Sheet ─────────────────────────────────────────────────────────────

class _DebtSheet extends StatefulWidget {
  final CustomerModel customer;
  final WidgetRef outerRef;
  const _DebtSheet({required this.customer, required this.outerRef});

  @override
  State<_DebtSheet> createState() => _DebtSheetState();
}

class _DebtSheetState extends State<_DebtSheet> {
  List<DebtModel> _debts = [];
  bool _loading = true;
  // running customer total (may differ from widget.customer.totalDebt after payments)
  late double _currentTotal;

  @override
  void initState() {
    super.initState();
    _currentTotal = widget.customer.totalDebt;
    _loadDebts();
  }

  Future<void> _loadDebts() async {
    final debts = await TransactionRepository()
        .getDebtsByCustomer(widget.customer.id);
    setState(() {
      _debts = debts;
      _currentTotal = debts.fold(0.0, (s, d) => s + d.remaining);
      _loading = false;
    });
  }

  Future<void> _payDebt(String debtId, double amount) async {
    await TransactionRepository().payDebt(debtId, amount);
    final newTotal =
        (_currentTotal - amount).clamp(0.0, double.infinity).toDouble();
    await widget.outerRef
        .read(customerRepositoryProvider)
        .updateDebt(widget.customer.id, newTotal);
    
    // Refresh both customer and global debt list
    widget.outerRef.read(customerListProvider.notifier).refresh();
    widget.outerRef.read(debtListProvider.notifier).refresh();
    
    // Invalidate reports
    widget.outerRef.invalidate(weeklyRevenueProvider);
    widget.outerRef.invalidate(dailyReportProvider(DateTime.now()));
    
    await _loadDebts();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.92,
      builder: (ctx, scrollCtrl) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Text('Hutang — ${widget.customer.name}',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),

            // Total hutang card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Sisa Hutang',
                      style: TextStyle(fontWeight: FontWeight.w500)),
                  Text(
                    CurrencyFormatter.format(_currentTotal),
                    style: const TextStyle(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w800,
                        fontSize: 18),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _debts.isEmpty
                      ? const Center(
                          child: Text('Semua hutang sudah lunas ✓',
                              style:
                                  TextStyle(color: AppColors.textSecondary)))
                      : ListView.builder(
                          controller: scrollCtrl,
                          itemCount: _debts.length,
                          itemBuilder: (_, i) => _DebtItemCard(
                            debt: _debts[i],
                            onPay: () =>
                                _showPaymentForm(context, _debts[i]),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPaymentForm(BuildContext context, DebtModel debt) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (bsCtx) => _PayDebtForm(
        debt: debt,
        customerName: widget.customer.name,
        onPay: (amount) async {
          Navigator.of(bsCtx).pop();
          await _payDebt(debt.id, amount);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content:
                  Text('✓ Bayar ${CurrencyFormatter.format(amount)} berhasil'),
              backgroundColor: AppColors.accent,
            ));
          }
        },
      ),
    );
  }
}

// ─── Debt Item Card ─────────────────────────────────────────────────────────

class _DebtItemCard extends StatelessWidget {
  final DebtModel debt;
  final VoidCallback onPay;
  const _DebtItemCard({required this.debt, required this.onPay});

  @override
  Widget build(BuildContext context) {
    final isPaid = debt.status == 'paid';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPaid
              ? AppColors.accent.withValues(alpha: 0.2)
              : AppColors.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormatter.formatDate(debt.createdAt),
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: (isPaid ? AppColors.accent : AppColors.warning)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isPaid ? 'Lunas' : 'Belum Lunas',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isPaid ? AppColors.accent : AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoRow('Total hutang',
                        CurrencyFormatter.format(debt.amount)),
                    _infoRow('Sudah dibayar',
                        CurrencyFormatter.format(debt.paidAmount)),
                    _infoRow(
                      'Sisa',
                      CurrencyFormatter.format(debt.remaining),
                      color: AppColors.warning,
                      bold: true,
                    ),
                  ],
                ),
              ),
              if (!isPaid)
                ElevatedButton.icon(
                  icon: const Icon(Icons.payments_outlined, size: 16),
                  label: const Text('Bayar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                  ),
                  onPressed: onPay,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value,
      {Color? color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Text('$label: ',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              color: color ?? AppColors.textPrimary,
              fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Pay Debt Form ──────────────────────────────────────────────────────────

class _PayDebtForm extends StatefulWidget {
  final DebtModel debt;
  final String customerName;
  final Future<void> Function(double amount) onPay;
  const _PayDebtForm(
      {required this.debt,
      required this.customerName,
      required this.onPay});

  @override
  State<_PayDebtForm> createState() => _PayDebtFormState();
}

class _PayDebtFormState extends State<_PayDebtForm> {
  final _ctrl = TextEditingController();
  bool _loading = false;

  double get _amount =>
      double.tryParse(_ctrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  bool get _valid =>
      _amount > 0 && _amount <= widget.debt.remaining;

  @override
  Widget build(BuildContext context) {
    final remaining = widget.debt.remaining;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.payments_outlined,
                    color: AppColors.warning, size: 24),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bayar Hutang',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text(widget.customerName,
                      style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Sisa hutang
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border:
                  Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Sisa hutang:',
                    style: TextStyle(fontWeight: FontWeight.w500)),
                Text(
                  CurrencyFormatter.format(remaining),
                  style: const TextStyle(
                      color: AppColors.warning,
                      fontWeight: FontWeight.w800,
                      fontSize: 17),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Input nominal
          TextField(
            controller: _ctrl,
            keyboardType: TextInputType.number,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Nominal Pembayaran',
              prefixText: 'Rp ',
              hintText: '0',
              errorText: _ctrl.text.isNotEmpty && _amount > remaining
                  ? 'Melebihi sisa hutang (${CurrencyFormatter.format(remaining)})'
                  : null,
            ),
          ),
          const SizedBox(height: 10),

          // Quick chips
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              _chip(context, remaining, 'Lunas Semua'),
              if (remaining > 100000)
                _chip(context, remaining / 2, '½ Bayar'),
              _chip(context, 100000, '100rb'),
              _chip(context, 50000, '50rb'),
              _chip(context, 20000, '20rb'),
            ],
          ),

          const SizedBox(height: 20),

          // Submit
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: (_valid && !_loading)
                  ? () async {
                      setState(() => _loading = true);
                      await widget.onPay(_amount);
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _valid ? AppColors.accent : null,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text(
                      _valid
                          ? 'Konfirmasi Bayar ${CurrencyFormatter.format(_amount)}'
                          : 'Masukkan nominal pembayaran',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, double amount, String label) {
    if (amount <= 0) return const SizedBox.shrink();
    return ActionChip(
      label: Text(label),
      visualDensity: VisualDensity.compact,
      onPressed: () {
        _ctrl.text = amount.toInt().toString();
        setState(() {});
      },
    );
  }
}

// ─── Customer Form ──────────────────────────────────────────────────────────

class _CustomerForm extends StatefulWidget {
  final CustomerModel? existing;
  final WidgetRef ref;
  const _CustomerForm({this.existing, required this.ref});

  @override
  State<_CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<_CustomerForm> {
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _phoneCtrl =
        TextEditingController(text: widget.existing?.phone ?? '');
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
            widget.existing != null ? 'Edit Customer' : 'Tambah Customer',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Nama Customer'),
            autofocus: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'No. HP (opsional)'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () async {
                final name = _nameCtrl.text.trim();
                if (name.isEmpty) return;
                final phone = _phoneCtrl.text.trim();
                if (widget.existing != null) {
                  await widget.ref.read(customerListProvider.notifier).edit(
                      widget.existing!.copyWith(
                          name: name, phone: phone.isEmpty ? null : phone));
                } else {
                  final c = CustomerModel(
                    id: const Uuid().v4(),
                    name: name,
                    phone: phone.isEmpty ? null : phone,
                    createdAt: DateTime.now(),
                  );
                  await widget.ref
                      .read(customerListProvider.notifier)
                      .add(c);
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
