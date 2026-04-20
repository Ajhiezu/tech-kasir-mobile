import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../providers/cart_provider.dart';
import '../../../product/data/models/product_model.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItems = ref.watch(cartProvider);
    final total = ref.watch(cartTotalProvider);
    final notifier = ref.read(cartProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang'),
        actions: [
          if (cartItems.isNotEmpty)
            TextButton.icon(
              icon: const Icon(Icons.delete_sweep_outlined,
                  color: AppColors.danger),
              label: const Text('Kosongkan',
                  style: TextStyle(color: AppColors.danger)),
              onPressed: () => showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Kosongkan Cart?'),
                  content:
                      const Text('Semua item akan dihapus dari cart.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Batal')),
                    ElevatedButton(
                      onPressed: () {
                        notifier.clear();
                        Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger),
                      child: const Text('Kosongkan'),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: cartItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shopping_cart_outlined,
                      size: 80,
                      color: AppColors.textHint.withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  Text('Cart kosong',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 8),
                  Text('Tambahkan produk dari halaman Kasir',
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.storefront_outlined),
                    label: const Text('Ke Halaman Kasir'),
                    onPressed: () => context.go('/kasir'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Items list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: cartItems.length,
                    itemBuilder: (ctx, i) =>
                        _CartItemTile(index: i, item: cartItems[i], notifier: notifier),
                  ),
                ),

                // Summary footer
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 20,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${cartItems.length} item',
                                style: Theme.of(context).textTheme.bodyMedium),
                            Text(
                              CurrencyFormatter.format(total),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.payment),
                            label: const Text('Checkout'),
                            onPressed: () => context.push('/checkout'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _CartItemTile extends ConsumerStatefulWidget {
  final int index;
  final CartItem item;
  final CartNotifier notifier;

  const _CartItemTile(
      {required this.index, required this.item, required this.notifier});

  @override
  ConsumerState<_CartItemTile> createState() => _CartItemTileState();
}

class _CartItemTileState extends ConsumerState<_CartItemTile> {
  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              item.product.isWeight
                  ? Icons.scale_outlined
                  : Icons.inventory_2_outlined,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.product.name,
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(fontWeight: FontWeight.w600)),
                if (item.product.isWeight)
                  _WeightUnitSelector(
                    currentUnit: item.unitType,
                    units: item.product.units.isNotEmpty 
                        ? item.product.units.map((u) => u.unitName).toList()
                        : ['1 kg'],
                    onChanged: (u) {
                      final error =
                          widget.notifier.updateUnitType(widget.index, u);
                      if (error != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(error),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      }
                    },
                  )
                else
                  Text(
                      '${CurrencyFormatter.format(item.product.price)} / pcs',
                      style: Theme.of(context).textTheme.bodyMedium),
                Text(
                  CurrencyFormatter.format(item.subtotal),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // Qty controls
          Column(
            children: [
              Row(
                children: [
                  _QtyBtn(
                    icon: Icons.remove,
                    onTap: () {
                      final error = widget.notifier
                          .updateQuantity(widget.index, item.quantity - 1);
                      if (error != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(error),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      }
                    },
                  ),
                  SizedBox(
                    width: 38,
                    child: Text(
                      item.quantity.toInt().toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                  ),
                  _QtyBtn(
                    icon: Icons.add,
                    onTap: () {
                      final error = widget.notifier
                          .updateQuantity(widget.index, item.quantity + 1);
                      if (error != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(error),
                            backgroundColor: AppColors.danger,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
              TextButton(
                onPressed: () =>
                    widget.notifier.removeItem(widget.index),
                style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 28)),
                child: const Text('Hapus', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeightUnitSelector extends StatelessWidget {
  final String currentUnit;
  final List<String> units;
  final void Function(String) onChanged;

  const _WeightUnitSelector(
      {required this.currentUnit, required this.units, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      children: units.map((u) {
        final sel = currentUnit == u;
        return GestureDetector(
          onTap: () => onChanged(u),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: sel ? AppColors.primary : AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(u,
                style: TextStyle(
                    fontSize: 11,
                    color: sel ? Colors.white : AppColors.textSecondary,
                    fontWeight: FontWeight.w500)),
          ),
        );
      }).toList(),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _QtyBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, size: 16, color: AppColors.primary),
      ),
    );
  }
}
