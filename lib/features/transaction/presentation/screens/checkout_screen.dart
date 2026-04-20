import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../providers/cart_provider.dart';
import '../providers/transaction_provider.dart';
import '../providers/debt_provider.dart';
import '../../../customer/data/models/customer_model.dart';
import '../../../customer/presentation/providers/customer_provider.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  String _paymentMethod = 'cash';
  final _paidCtrl = TextEditingController();
  CustomerModel? _selectedCustomer;
  final _customerNameCtrl = TextEditingController();
  bool _loading = false;

  double get _total => ref.read(cartTotalProvider);
  double get _paidAmount =>
      double.tryParse(_paidCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
  double get _change => (_paidAmount - _total).clamp(0, double.infinity);
  bool get _canCheckout {
    final needsCustomer = _paymentMethod == 'debt' || (_paidAmount > 0 && _paidAmount < _total);
    if (needsCustomer) {
      return _selectedCustomer != null || _customerNameCtrl.text.isNotEmpty;
    }
    if (_paymentMethod == 'cash') return _paidAmount >= _total;
    return true; // QRIS (full), Prive
  }

  Future<void> _doCheckout() async {
    setState(() => _loading = true);
    try {
      String? custId = _selectedCustomer?.id;

      // Auto-create/identify customer if debt or partial payment
      final isPartial = (_paymentMethod == 'cash' || _paymentMethod == 'qris') && _paidAmount < _total;
      if ((_paymentMethod == 'debt' || isPartial) && _selectedCustomer == null) {
        final name = _customerNameCtrl.text.trim();
        if (name.isEmpty) {
          _showError('Masukkan nama customer untuk mencatat hutang');
          return;
        }
        final cust = await ref
            .read(customerListProvider.notifier)
            .addOrGet(name, null);
        custId = cust.id;
      }

      final tx = await ref.read(transactionListProvider.notifier).checkout(
        paymentMethod: _paymentMethod,
        paidAmount: _paidAmount,
        customerId: custId,
        customerName: _selectedCustomer?.name ?? _customerNameCtrl.text.trim(),
      );

      // Refresh debt history if this was a debt transaction
      ref.read(debtListProvider.notifier).refresh();

      if (mounted && tx != null) {
        _showSuccessDialog(tx.id, tx.total, tx.changeAmount);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.danger));
  }

  void _showSuccessDialog(String txId, double total, double change) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 16),
            const Text('Transaksi Berhasil!',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
            const SizedBox(height: 8),
            Text('Total: ${CurrencyFormatter.format(total)}',
                style: const TextStyle(fontSize: 15)),
            if (_paymentMethod == 'cash' && change > 0)
              Text('Kembalian: ${CurrencyFormatter.format(change)}',
                  style: const TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w600,
                      fontSize: 15)),
            if (_paymentMethod == 'debt' || (_paidAmount < total && _paymentMethod != 'prive'))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Sisa ${CurrencyFormatter.format(total - _paidAmount)} dicatat sebagai hutang',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w600),
                ),
              ),
            if (_paymentMethod == 'prive')
              const Text('Dicatat sebagai Pengeluaran Pribadi',
                  style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.w600)),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.go('/kasir');
              },
              child: const Text('Selesai'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final customersAsync = ref.watch(customerListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order summary card
            _SectionCard(
              title: 'Ringkasan Pesanan',
              child: Column(
                children: [
                  ...cartItems.map((item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${item.product.name} (${item.displayUnit})',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(item.subtotal),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16)),
                      Text(
                        CurrencyFormatter.format(total),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Payment method
            _SectionCard(
              title: 'Metode Pembayaran',
              child: Column(
                children: [
                  _PaymentOption(
                    value: 'cash',
                    groupValue: _paymentMethod,
                    icon: Icons.payments_outlined,
                    label: 'Tunai (Cash)',
                    onChanged: (v) => setState(() => _paymentMethod = v!),
                  ),
                  // _PaymentOption(
                  //   value: 'qris',
                  //   groupValue: _paymentMethod,
                  //   icon: Icons.qr_code,
                  //   label: 'QRIS',
                  //   onChanged: (v) => setState(() => _paymentMethod = v!),
                  // ),
                  _PaymentOption(
                    value: 'debt',
                    groupValue: _paymentMethod,
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Hutang (Piutang)',
                    onChanged: (v) => setState(() => _paymentMethod = v!),
                  ),
                  _PaymentOption(
                    value: 'prive',
                    groupValue: _paymentMethod,
                    icon: Icons.fastfood_outlined,
                    label: 'Konsumsi Pribadi (Prive)',
                    onChanged: (v) => setState(() => _paymentMethod = v!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Cash input
            if (_paymentMethod == 'cash')
              _SectionCard(
                title: 'Jumlah Bayar',
                child: Column(
                  children: [
                    TextField(
                      controller: _paidCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        prefixText: 'Rp ',
                        hintText: '0',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 8),
                    // Quick amount buttons
                    Wrap(
                      spacing: 8,
                      children: [total, total + 1000, total + 5000, total + 10000]
                          .where((v) => v >= total)
                          .toSet()
                          .take(4)
                          .map((v) => ActionChip(
                                label: Text(CurrencyFormatter.format(v)),
                                onPressed: () {
                                  _paidCtrl.text = v.toInt().toString();
                                  setState(() {});
                                },
                              ))
                          .toList(),
                    ),
                    if (_paidAmount > 0) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Kembalian:',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          Text(
                            CurrencyFormatter.format(_change),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: _change >= 0
                                  ? AppColors.accent
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

            // QRIS info
            if (_paymentMethod == 'qris')
              _SectionCard(
                title: 'QRIS',
                child: Column(
                  children: [
                    Container(
                      height: 160,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.qr_code, size: 80, color: AppColors.textHint),
                          SizedBox(height: 8),
                          Text('QRIS Simulasi',
                              style: TextStyle(color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            // Debt customer or Partial payment customer
            if (_paymentMethod == 'debt' || (_paidAmount > 0 && _paidAmount < total))
              _SectionCard(
                title: 'Atas Nama Customer',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    customersAsync.when(
                      loading: () =>
                          const CircularProgressIndicator(),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (customers) => DropdownButtonFormField<CustomerModel?>(
                        value: _selectedCustomer,
                        hint: const Text('Pilih customer (opsional)'),
                        decoration: const InputDecoration(),
                        items: [
                          const DropdownMenuItem<CustomerModel?>(
                            value: null,
                            child: Text('-- Buat baru --'),
                          ),
                          ...customers.map((c) => DropdownMenuItem(
                                value: c,
                                child: Text(c.name),
                              )),
                        ],
                        onChanged: (v) => setState(() {
                          _selectedCustomer = v;
                          if (v != null) _customerNameCtrl.clear();
                        }),
                      ),
                    ),
                    if (_selectedCustomer == null) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _customerNameCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Nama customer baru',
                          prefixIcon: Icon(Icons.person_add_outlined),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            const SizedBox(height: 24),

            // Checkout button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: (!_canCheckout || _loading) ? null : _doCheckout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _canCheckout
                      ? AppColors.accent
                      : AppColors.textHint,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle_outline,
                              color: Colors.white),
                          const SizedBox(width: 10),
                          Text(
                            'Konfirmasi ${CurrencyFormatter.format(total)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final String value;
  final String groupValue;
  final IconData icon;
  final String label;
  final ValueChanged<String?> onChanged;

  const _PaymentOption({
    required this.value,
    required this.groupValue,
    required this.icon,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withOpacity(0.08)
              : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: selected ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.normal,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textPrimary)),
            const Spacer(),
            Radio<String>(
              value: value,
              groupValue: groupValue,
              onChanged: onChanged,
              activeColor: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}
