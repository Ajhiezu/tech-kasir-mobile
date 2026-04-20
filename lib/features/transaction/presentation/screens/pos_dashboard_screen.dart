import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../product/data/models/product_model.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../category/presentation/providers/category_provider.dart';
import '../providers/cart_provider.dart';
import '../../../product/data/models/product_unit_model.dart';
import '../../../product/presentation/providers/stock_alert_provider.dart';
import '../../../product/presentation/screens/stock_alert_sheet.dart';

class POSDashboardScreen extends ConsumerStatefulWidget {
  const POSDashboardScreen({super.key});

  @override
  ConsumerState<POSDashboardScreen> createState() => _POSDashboardScreenState();
}

class _POSDashboardScreenState extends ConsumerState<POSDashboardScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _addToCart(ProductModel product) {
    if (product.isWeight) {
      _showWeightPicker(product);
    } else {
      final error =
          ref.read(cartProvider.notifier).addProduct(product, unitType: 'pcs');
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} ditambahkan'),
          duration: const Duration(seconds: 1),
          backgroundColor: AppColors.accent,
        ),
      );
    }
  }

  void _showWeightPicker(ProductModel product) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _WeightPickerSheet(product: product, ref: ref),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(filteredProductListProvider);
    final categoriesAsync = ref.watch(categoryListProvider);
    final selectedCat = ref.watch(productCategoryFilterProvider);
    final cartCount = ref.watch(cartCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('TechKasir',
                style: TextStyle(fontWeight: FontWeight.w800)),
            Text(
              DateFormatter.formatDay(DateTime.now()),
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontSize: 12),
            ),
          ],
        ),
        actions: [
          Consumer(builder: (context, ref, child) {
            final alertCount = ref.watch(stockAlertCountProvider);
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  tooltip: 'Notifikasi Stok',
                  onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    builder: (context) => const StockAlertSheet(),
                  ),
                ),
                if (alertCount > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '$alertCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            );
          }),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan Barcode',
            onPressed: () => context.push('/scan'),
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart_outlined),
                onPressed: () => context.go('/cart'),
              ),
              if (cartCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$cartCount',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) =>
                  ref.read(productSearchQueryProvider.notifier).state = v,
              decoration: InputDecoration(
                hintText: 'Cari produk...',
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.textHint),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          ref
                              .read(productSearchQueryProvider.notifier)
                              .state = '';
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
              ),
            ),
          ),

          // Category filter chips
          categoriesAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (cats) => SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: cats.length + 1,
                itemBuilder: (ctx, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: const Text('Semua'),
                        selected: selectedCat == null,
                        onSelected: (_) {
                          ref
                              .read(productCategoryFilterProvider.notifier)
                              .state = null;
                          ref.read(productListProvider.notifier).refresh();
                        },
                        selectedColor: AppColors.primary,
                        checkmarkColor: Colors.white,
                        labelStyle: TextStyle(
                          color: selectedCat == null
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }
                  final cat = cats[i - 1];
                  final isSelected = selectedCat == cat.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(cat.name),
                      selected: isSelected,
                      onSelected: (_) {
                        ref
                            .read(productCategoryFilterProvider.notifier)
                            .state = isSelected ? null : cat.id;
                        ref.read(productListProvider.notifier).refresh();
                      },
                      selectedColor: cat.color,
                      checkmarkColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Product grid
          Expanded(
            child: productsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (products) {
                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined,
                            size: 64,
                            color: AppColors.textHint.withValues(alpha: 0.5)),
                        const SizedBox(height: 16),
                        Text('Produk tidak ditemukan',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: products.length,
                  itemBuilder: (ctx, i) =>
                      _ProductCard(product: products[i], onTap: _addToCart),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final void Function(ProductModel) onTap;

  const _ProductCard({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isLow = product.isLowStock;
    return GestureDetector(
      onTap: () => onTap(product),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isLow
                ? AppColors.warning.withValues(alpha: 0.5)
                : Theme.of(context).dividerColor,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product icon area
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primary.withValues(alpha: 0.08),
                      AppColors.primaryLight.withValues(alpha: 0.05),
                    ],
                  ),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16)),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        product.isWeight
                            ? Icons.scale_outlined
                            : Icons.inventory_2_outlined,
                        size: 44,
                      color: AppColors.primary.withValues(alpha: 0.6),
                      ),
                    ),
                    if (product.isWeight)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Bulk',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    if (isLow)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.warning,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text('Stok!',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Info
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    CurrencyFormatter.format(product.price) +
                        (product.isWeight ? '/kg' : ''),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Stok: ${product.isWeight ? '${product.stock}kg' : '${product.stock.toInt()} pcs'}',
                    style: TextStyle(
                      fontSize: 11,
                      color: isLow ? AppColors.warning : AppColors.textSecondary,
                      fontWeight:
                          isLow ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeightPickerSheet extends StatefulWidget {
  final ProductModel product;
  final WidgetRef ref;
  const _WeightPickerSheet({required this.product, required this.ref});

  @override
  State<_WeightPickerSheet> createState() => _WeightPickerSheetState();
}

class _WeightPickerSheetState extends State<_WeightPickerSheet> {
  int _qty = 1;
  late final List<ProductUnitModel> _options;
  late ProductUnitModel _selectedUnit;
  final _priceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _options = widget.product.units.isNotEmpty 
      ? widget.product.units 
      : [ProductUnitModel(id: '', productId: widget.product.id, unitName: '1 kg', unitQty: 1.0, price: widget.product.price)];
    _selectedUnit = _options.first;
    _updatePriceDefault();
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    super.dispose();
  }

  void _updatePriceDefault() {
    final defaultPrice = _selectedUnit.price * _qty;
    _priceCtrl.text = defaultPrice.toInt().toString();
  }

  @override
  Widget build(BuildContext context) {

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.scale, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(widget.product.name,
                  style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 20),
          Text('Pilih satuan berat:',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 10),
          Row(
            children: _options.map((u) {
              final sel = _selectedUnit.unitName == u.unitName;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _selectedUnit = u);
                      _updatePriceDefault();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: sel ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(u.unitName,
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: sel
                                      ? Colors.white
                                      : AppColors.textPrimary)),
                          Text(
                              CurrencyFormatter.format(u.price),
                              style: TextStyle(
                                  fontSize: 11,
                                  color: sel
                                      ? Colors.white.withOpacity(0.8)
                                      : AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text('Jumlah:', style: Theme.of(context).textTheme.bodyMedium),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: _qty > 1 ? () {
                  setState(() => _qty--);
                  _updatePriceDefault();
                } : null,
                color: AppColors.primary,
              ),
              Container(
                width: 48,
                alignment: Alignment.center,
                child: Text('$_qty',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () {
                  setState(() => _qty++);
                  _updatePriceDefault();
                },
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Estimasi/\nTarif:', style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _priceCtrl,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 18),
                  decoration: const InputDecoration(
                    prefixText: 'Rp ',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text('Tambah ke Cart'),
              onPressed: () {
                final customTotal = double.tryParse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
                final customPricePerItem = customTotal != null ? (customTotal / _qty) : null;
                
                // Try adding one by one but effectively checking stock
                String? lastError;
                int addedCount = 0;
                
                for (int i = 0; i < _qty; i++) {
                  final error = widget.ref
                      .read(cartProvider.notifier)
                      .addProduct(widget.product, unitType: _selectedUnit.unitName, customPrice: customPricePerItem);
                  if (error != null) {
                    lastError = error;
                    break;
                  }
                  addedCount++;
                }

                if (addedCount > 0) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          '${widget.product.name} ($addedCount unit) ditambahkan. ${lastError ?? ''}'),
                      backgroundColor: lastError != null ? AppColors.warning : AppColors.accent,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                } else if (lastError != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(lastError),
                      backgroundColor: AppColors.danger,
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
