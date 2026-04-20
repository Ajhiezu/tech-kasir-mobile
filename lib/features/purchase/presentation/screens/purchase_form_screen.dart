import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/purchase_model.dart';
import '../providers/purchase_provider.dart';
import '../../../product/presentation/providers/product_provider.dart';
import '../../../supplier/presentation/providers/supplier_provider.dart';
import '../../../transaction/presentation/screens/barcode_picker_screen.dart';

class PurchaseFormScreen extends ConsumerStatefulWidget {
  const PurchaseFormScreen({super.key});

  @override
  ConsumerState<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends ConsumerState<PurchaseFormScreen> {
  final _noteCtrl = TextEditingController();
  String? _supplierId;
  bool _isLoading = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _showAddProductDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _AddPurchaseProductModal(parentRef: ref),
    );
  }

  Future<void> _submit() async {
    final cartItems = ref.read(purchaseCartProvider);
    if (cartItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan item terlebih dahulu')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final items = cartItems.map((c) => PurchaseItemModel(
            id: const Uuid().v4(),
            purchaseId: '', // Set by provider
            productId: c.productId,
            productName: c.productName,
            quantity: c.quantity,
            buyPrice: c.buyPrice,
            subtotal: c.subtotal,
          )).toList();

      await ref.read(purchaseListProvider.notifier).createPurchase(
            supplierId: _supplierId,
            total: ref.read(purchaseCartTotalProvider),
            note: _noteCtrl.text.isEmpty ? null : _noteCtrl.text,
            items: items,
          );

      ref.read(purchaseCartProvider.notifier).clear();
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(purchaseCartProvider);
    final total = ref.watch(purchaseCartTotalProvider);
    final suppliersAsync = ref.watch(supplierListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembelian Stok'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () {
            ref.read(purchaseCartProvider.notifier).clear();
            context.pop();
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Supplier Selector
                suppliersAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => const SizedBox(),
                  data: (suppliers) => DropdownButtonFormField<String?>(
                    value: _supplierId,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Supplier (Opsional)',
                      prefixIcon: Icon(Icons.local_shipping_outlined),
                    ),
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('-- Tanpa Supplier --')),
                      ...suppliers.map((s) => DropdownMenuItem(
                            value: s.id,
                            child: Text(s.name),
                          )),
                    ],
                    onChanged: (v) => setState(() => _supplierId = v),
                  ),
                ),
                const SizedBox(height: 16),

                // Note
                TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Pembelian (Opsional)',
                    prefixIcon: Icon(Icons.note_alt_outlined),
                  ),
                ),
                const SizedBox(height: 24),

                // Title Item List
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Daftar Produk',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                    TextButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah Item'),
                      onPressed: _showAddProductDialog,
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Items list
                if (cartItems.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('Belum ada item',
                        style: TextStyle(color: AppColors.textSecondary)),
                  )
                else
                  ...List.generate(cartItems.length, (i) {
                    final item = cartItems[i];
                    return _PurchaseCartTile(
                      item: item,
                      onRemove: () =>
                          ref.read(purchaseCartProvider.notifier).removeItem(i),
                    );
                  }),
              ],
            ),
          ),
          
          // Bottom Total & Submit
          Container(
            padding: const EdgeInsets.all(16).copyWith(
                bottom: MediaQuery.of(context).padding.bottom + 16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Pembelian:',
                        style: TextStyle(fontSize: 16)),
                    Text(
                      CurrencyFormatter.format(total),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: (cartItems.isEmpty || _isLoading) ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Simpan Pembelian & Update Stok',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class _PurchaseCartTile extends StatelessWidget {
  final PurchaseCartItem item;
  final VoidCallback onRemove;
  const _PurchaseCartTile({required this.item, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  item.productName,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.danger, size: 20),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Harga Beli: ${CurrencyFormatter.format(item.buyPrice)} / ${item.isWeight ? 'kg' : 'pcs'}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Qty: ${item.quantity.toInt()} ${item.isWeight ? 'kg' : 'pcs'}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Text(
                CurrencyFormatter.format(item.subtotal),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddPurchaseProductModal extends StatefulWidget {
  final WidgetRef parentRef;
  const _AddPurchaseProductModal({required this.parentRef});

  @override
  State<_AddPurchaseProductModal> createState() => _AddPurchaseProductModalState();
}

class _AddPurchaseProductModalState extends State<_AddPurchaseProductModal> {
  final _searchCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _priceCtrl = TextEditingController();
  
  Map<String, dynamic>? _selectedProduct;
  List<Map<String, dynamic>> _searchResults = [];
  bool _searching = false;

  void _search(String query) async {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _selectedProduct = null;
      });
      return;
    }
    setState(() => _searching = true);

    // Using existing provider list for search
    final productsResult = widget.parentRef.read(productListProvider);
    productsResult.whenData((products) {
      final queryLower = query.toLowerCase();
      final results = products.where((p) {
        return p.name.toLowerCase().contains(queryLower) ||
            p.barcode == query; // exact match for barcode
      }).map((p) => {
        'id': p.id,
        'name': p.name,
        'isWeight': p.isWeight,
        'currentPrice': p.price,
      }).toList();

      setState(() {
        _searchResults = results;
        _searching = false;
        // If exact match (maybe barcode), auto select
        if (results.length == 1 && results.first['barcode'] == query) {
          _selectProduct(results.first);
        }
      });
    });
  }

  Future<void> _scanBarcode() async {
    final result = await Navigator.of(context).push<String?>(
      MaterialPageRoute(builder: (_) => const BarcodePickerScreen()),
    );
    if (result != null && mounted) {
      _searchCtrl.text = result;
      _search(result);
    }
  }

  void _selectProduct(Map<String, dynamic> product) {
    setState(() {
      _selectedProduct = product;
      _searchCtrl.text = product['name'];
      _priceCtrl.text = ''; // Kosongkan agar diisi harga beli aktual
      _searchResults = [];
    });
  }

  void _add() {
    if (_selectedProduct == null) return;
    
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    final price = double.tryParse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

    if (qty <= 0 || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Qty dan harga beli harus lebih dari 0')),
      );
      return;
    }

    final item = PurchaseCartItem(
      productId: _selectedProduct!['id'],
      productName: _selectedProduct!['name'],
      quantity: qty,
      buyPrice: price,
      isWeight: _selectedProduct!['isWeight'],
    );

    widget.parentRef.read(purchaseCartProvider.notifier).addItem(item);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tambah Item Pembelian',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),
          
          // Search & Scanner
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              labelText: 'Cari Produk / Scan Barcode',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.qr_code_scanner, color: AppColors.primary),
                onPressed: _scanBarcode,
              ),
            ),
            onChanged: _search,
          ),

          // Search results
          if (_searching)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_searchResults.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              constraints: const BoxConstraints(maxHeight: 150),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _searchResults.length,
                itemBuilder: (ctx, i) {
                  final p = _searchResults[i];
                  return ListTile(
                    dense: true,
                    title: Text(p['name']),
                    subtitle: Text('Jual: ${CurrencyFormatter.format(p['currentPrice'])}'),
                    onTap: () => _selectProduct(p),
                  );
                },
              ),
            ),

          if (_selectedProduct != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Qty',
                      suffixText: _selectedProduct!['isWeight'] ? 'kg' : 'pcs',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Harga Beli (Total Per Item)',
                      prefixText: 'Rp ',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _add,
                child: const Text('Tambahkan ke List'),
              ),
            )
          ],
        ],
      ),
    );
  }
}
