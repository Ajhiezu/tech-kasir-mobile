import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tech_kasir/features/product/data/models/product_model.dart';
import 'package:tech_kasir/features/product/data/models/product_unit_model.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../providers/product_provider.dart';
import '../../../category/presentation/providers/category_provider.dart';
import '../../../location/presentation/providers/location_provider.dart';
import '../../../transaction/presentation/screens/barcode_picker_screen.dart';
import './stock_movement/stock_movement_screen.dart';

class ProductListScreen extends ConsumerWidget {
  const ProductListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(filteredProductListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produk'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/produk/tambah'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              onChanged: (v) =>
                  ref.read(productSearchQueryProvider.notifier).state = v,
              decoration: const InputDecoration(
                hintText: 'Cari produk...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: productsAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (products) {
                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.inventory_2_outlined,
                            size: 64, color: AppColors.textHint),
                        const SizedBox(height: 12),
                        const Text('Belum ada produk'),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.add),
                          label: const Text('Tambah Produk'),
                          onPressed: () => context.push('/produk/tambah'),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: products.length,
                  itemBuilder: (ctx, i) =>
                      _ProductListTile(product: products[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductListTile extends ConsumerWidget {
  final ProductModel product;
  const _ProductListTile({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLow = product.isLowStock;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLow
              ? AppColors.warning.withOpacity(0.4)
              : Theme.of(context).dividerColor,
        ),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            product.isWeight
                ? Icons.scale_outlined
                : Icons.inventory_2_outlined,
            color: AppColors.primary,
          ),
        ),
        title: Text(product.name,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              CurrencyFormatter.format(product.price) +
                  (product.isWeight ? ' /utama' : '/pcs'),
              style: const TextStyle(
                  color: AppColors.primary, fontWeight: FontWeight.w600),
            ),
            Row(
              children: [
                Text(
                  'Stok: ${product.isWeight ? '${product.stock}' : '${product.stock.toInt()} pcs'}',
                  style: TextStyle(
                    fontSize: 12,
                    color: isLow ? AppColors.warning : AppColors.textSecondary,
                    fontWeight:
                        isLow ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                if (product.categoryName != null) ...[
                  const Text(' · ',
                      style: TextStyle(color: AppColors.textHint)),
                  Text(product.categoryName!,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                ],
              ],
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.more_vert, size: 20),
          onPressed: () => _showOptions(context, ref),
        ),
      ),
    );
  }

  void _showOptions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.history_edu_outlined, color: AppColors.primary),
            title: const Text('Kartu Stok'),
            onTap: () {
              Navigator.pop(ctx);
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => StockMovementScreen(
                        productId: product.id,
                        productName: product.name,
                      )));
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit Produk'),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/produk/edit/${product.id}');
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.danger),
            title: const Text('Hapus Produk',
                style: TextStyle(color: AppColors.danger)),
            onTap: () {
              Navigator.pop(ctx);
              _confirmDelete(context, ref);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk?'),
        content: Text('${product.name} akan dihapus.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              ref.read(productListProvider.notifier).remove(product.id);
              Navigator.pop(ctx);
            },
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}

// ─── Product Form Screen ───────────────────────────────────────────────────

class ProductFormScreen extends ConsumerStatefulWidget {
  final String? productId;
  const ProductFormScreen({super.key, this.productId});

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _UnitEntry {
  final TextEditingController namePattern = TextEditingController();
  final TextEditingController qtyNum = TextEditingController();
  final TextEditingController priceAmount = TextEditingController();

  _UnitEntry({String? n, String? q, String? p}) {
    if (n != null) namePattern.text = n;
    if (q != null) qtyNum.text = q;
    if (p != null) priceAmount.text = p;
  }

  void dispose() {
    namePattern.dispose();
    qtyNum.dispose();
    priceAmount.dispose();
  }
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final List<_UnitEntry> _units = [];
  
  ProductType _type = ProductType.unit;
  String? _categoryId;
  String? _locationId;
  bool _loading = false;
  bool _isEdit = false;

  @override
  void dispose() {
    for (final u in _units) { u.dispose(); }
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _barcodeCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.productId != null) {
      _isEdit = true;
      _loadProduct();
    }
  }

  Future<void> _loadProduct() async {
    final repo = ref.read(productRepositoryProvider);
    final product = await repo.getById(widget.productId!);
    if (product != null && mounted) {
      setState(() {
        _nameCtrl.text = product.name;
        _priceCtrl.text = product.price.toInt().toString();
        _stockCtrl.text = product.stock.toString();
        _barcodeCtrl.text = product.barcode ?? '';
        _type = product.type;
        _categoryId = product.categoryId;
        _locationId = product.locationId;
        
        for (final u in product.units) {
          _units.add(_UnitEntry(
            n: u.unitName,
            q: u.unitQty.toString(),
            p: u.price.toInt().toString(),
          ));
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final pId = widget.productId ?? const Uuid().v4();
      
      final unitsToSave = _units.map((u) {
          final n = u.namePattern.text.trim();
          final q = double.tryParse(u.qtyNum.text) ?? 1.0;
          final p = double.tryParse(u.priceAmount.text.replaceAll('.', '')) ?? 0.0;
          return ProductUnitModel(
            id: const Uuid().v4(),
            productId: pId,
            unitName: n,
            unitQty: q,
            price: p,
          );
      }).toList();

      final product = ProductModel(
        id: pId,
        name: _nameCtrl.text.trim(),
        categoryId: _categoryId,
        locationId: _locationId,
        type: _type,
        price: double.parse(_priceCtrl.text.replaceAll('.', '')),
        stock: double.parse(_stockCtrl.text),
        barcode: _barcodeCtrl.text.isEmpty ? null : _barcodeCtrl.text,
        createdAt: DateTime.now(),
        units: unitsToSave,
      );

      if (_isEdit) {
        await ref.read(productListProvider.notifier).edit(product);
      } else {
        await ref.read(productListProvider.notifier).add(product);
      }

      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _scanBarcode() async {
    final result = await Navigator.of(context).push<String?>(
      MaterialPageRoute(builder: (_) => const BarcodePickerScreen()),
    );
    if (result != null && mounted) {
      setState(() => _barcodeCtrl.text = result);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Barcode: $result'),
          backgroundColor: AppColors.accent,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoryListProvider);
    final locationsAsync = ref.watch(locationListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Type toggle
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _TypeBtn(
                    label: 'Satuan (pcs)',
                    icon: Icons.inventory_2_outlined,
                    selected: _type == ProductType.unit,
                    onTap: () => setState(() => _type = ProductType.unit),
                  ),
                  _TypeBtn(
                    label: 'Curah (Kg/Liter)',
                    icon: Icons.scale_outlined,
                    selected: _type == ProductType.weight,
                    onTap: () => setState(() => _type = ProductType.weight),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Produk *',
                prefixIcon: Icon(Icons.label_outline),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: _type == ProductType.weight
                    ? 'Harga Unit Utama (Kg/Liter/dll) *'
                    : 'Harga per pcs *',
                prefixIcon: const Icon(Icons.attach_money),
                prefixText: 'Rp ',
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _stockCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: _type == ProductType.weight
                    ? 'Stok Unit Utama (Kg/Liter/dll) *'
                    : 'Stok (pcs) *',
                prefixIcon: const Icon(Icons.inventory),
                suffixText: _type == ProductType.weight ? null : 'pcs',
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 14),

            // Barcode field — klik ikon kamera untuk scan
            TextFormField(
              controller: _barcodeCtrl,
              readOnly: true,
              decoration: InputDecoration(
                labelText: 'Barcode (opsional)',
                hintText: _barcodeCtrl.text.isEmpty
                    ? 'Tap kamera untuk scan'
                    : null,
                prefixIcon: const Icon(Icons.qr_code),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_barcodeCtrl.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppColors.danger, size: 20),
                        tooltip: 'Hapus barcode',
                        onPressed: () =>
                            setState(() => _barcodeCtrl.clear()),
                      ),
                    IconButton(
                      icon: const Icon(Icons.camera_alt_outlined,
                          color: AppColors.primary),
                      tooltip: 'Scan barcode',
                      onPressed: _scanBarcode,
                    ),
                  ],
                ),
              ),
              onTap: _scanBarcode,
            ),
            const SizedBox(height: 14),

            // Fractional Units Section for Weight
            if (_type == ProductType.weight) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Harga Multi-Satuan Pecahan',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _units.add(_UnitEntry());
                            });
                          },
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Tambah Satuan', style: TextStyle(fontSize: 12)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_units.isEmpty)
                      const Text('Belum ada harga multi-satuan/pecahan (misal: 1 Ons, 600 ml, 1/2 Kg). Tambahkan untuk opsi penjualan lebih fleksibel.', 
                        style: TextStyle(fontSize: 12, color: AppColors.textHint, height: 1.4)),
                    
                    ...List.generate(_units.length, (index) {
                      final u = _units[index];
                      return Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.textHint.withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Variasi Satuan #${index + 1}', 
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.primary)),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20),
                                  constraints: const BoxConstraints(),
                                  padding: EdgeInsets.zero,
                                  onPressed: () {
                                    setState(() {
                                      u.dispose();
                                      _units.removeAt(index);
                                    });
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: u.namePattern,
                              decoration: const InputDecoration(
                                labelText: 'Nama Varian (Misal: 1 Ons, 600 ml, 1 Dus)',
                                hintText: 'Contoh: 1 Ons',
                                isDense: true,
                                prefixIcon: Icon(Icons.label_outline, size: 20),
                              ),
                              style: const TextStyle(fontSize: 14),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: u.qtyNum,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    decoration: const InputDecoration(
                                      labelText: 'Pemotong Stok (Qty)',
                                      hintText: 'Misal: 0.1 (jika 1 Ons dari 1 Kg)',
                                      isDense: true,
                                      helperText: 'Proporsi dr unit utama',
                                      helperMaxLines: 2,
                                      helperStyle: TextStyle(fontSize: 11),
                                    ),
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: u.priceAmount,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Harga Jual',
                                      prefixText: 'Rp ',
                                      isDense: true,
                                      helperText: 'Harga untuk varian ini',
                                      helperMaxLines: 2,
                                      helperStyle: TextStyle(fontSize: 11),
                                    ),
                                    style: const TextStyle(fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],

            // Category
            categoriesAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (_, __) => const SizedBox.shrink(),
              data: (cats) => DropdownButtonFormField<String?>(
                value: _categoryId,
                hint: const Text('Pilih kategori'),
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('-- Tanpa kategori --')),
                  ...cats.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            ),
            const SizedBox(height: 14),

            // Location
            locationsAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (_, __) => const SizedBox.shrink(),
              data: (locs) => DropdownButtonFormField<String?>(
                value: _locationId,
                hint: const Text('Pilih lokasi'),
                decoration: const InputDecoration(
                  labelText: 'Lokasi Penyimpanan',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('-- Tanpa lokasi --')),
                  ...locs.map((l) => DropdownMenuItem(value: l.id, child: Text(l.name))),
                ],
                onChanged: (v) => setState(() => _locationId = v),
              ),
            ),
            const SizedBox(height: 28),

            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _loading ? null : _save,
                child: _loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(_isEdit ? 'Simpan Perubahan' : 'Tambah Produk'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeBtn(
      {required this.label,
      required this.icon,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 18,
                  color:
                      selected ? Colors.white : AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      color: selected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}
