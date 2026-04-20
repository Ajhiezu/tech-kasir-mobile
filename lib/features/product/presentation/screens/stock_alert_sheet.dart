import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_theme.dart';
import '../providers/stock_alert_provider.dart';
import '../../../../core/utils/formatters.dart';

class StockAlertSheet extends ConsumerWidget {
  const StockAlertSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(stockAlertListProvider);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                const Icon(Icons.notifications_active_outlined, color: AppColors.danger),
                const SizedBox(width: 12),
                Text(
                  'Notifikasi Stok',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(),
          if (alerts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.check_circle_outline, size: 64, color: AppColors.accent),
                    SizedBox(height: 16),
                    Text('Semua stok aman!', style: TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: alerts.length,
                itemBuilder: (context, index) {
                  final product = alerts[index];
                  final isOut = product.stock <= 0;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isOut ? AppColors.danger.withOpacity(0.3) : AppColors.warning.withOpacity(0.3),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (isOut ? AppColors.danger : AppColors.warning).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isOut ? Icons.error_outline : Icons.warning_amber_outlined,
                          color: isOut ? AppColors.danger : AppColors.warning,
                        ),
                      ),
                      title: Text(
                        product.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        isOut ? 'Stok Habis!' : 'Stok Menipis: ${product.stock} ${product.isWeight ? 'kg' : 'pcs'}',
                        style: TextStyle(
                          color: isOut ? AppColors.danger : AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
