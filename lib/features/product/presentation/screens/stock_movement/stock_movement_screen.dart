import 'package:flutter/material.dart';
import '../../../../../core/constants/app_theme.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/database/database_helper.dart';
import '../../../data/models/stock_movement_model.dart';

class StockMovementScreen extends StatefulWidget {
  final String productId;
  final String productName;

  const StockMovementScreen({
    super.key,
    required this.productId,
    required this.productName,
  });

  @override
  State<StockMovementScreen> createState() => _StockMovementScreenState();
}

class _StockMovementScreenState extends State<StockMovementScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  List<StockMovementModel> _movements = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMovements();
  }

  Future<void> _loadMovements() async {
    final rows = await _db.query(
      'stock_movements',
      where: 'product_id = ?',
      whereArgs: [widget.productId],
      orderBy: 'created_at DESC',
    );
    setState(() {
      _movements = rows.map(StockMovementModel.fromMap).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Kartu Stok: ${widget.productName}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _movements.isEmpty
              ? const Center(child: Text('Belum ada riwayat pergerakan stok'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _movements.length,
                  itemBuilder: (ctx, i) {
                    final mov = _movements[i];
                    final isPositive = mov.quantity > 0;
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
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
                              Text(
                                DateFormatter.formatDateTime(mov.createdAt),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isPositive
                                      ? AppColors.primary.withValues(alpha: 0.1)
                                      : AppColors.danger.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  mov.type.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isPositive ? AppColors.primary : AppColors.danger,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Stok Awal', style: TextStyle(fontSize: 12, color: AppColors.textHint)),
                                  Text(mov.previousStock.toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    '${isPositive ? '+' : ''}${mov.quantity}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: isPositive ? AppColors.primary : AppColors.danger,
                                    ),
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text('Sisa Akhir', style: TextStyle(fontSize: 12, color: AppColors.textHint)),
                                  Text(mov.newStock.toString(), style: const TextStyle(fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ],
                          ),
                          if (mov.note != null && mov.note!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            const Divider(),
                            Text(
                              mov.note!,
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
