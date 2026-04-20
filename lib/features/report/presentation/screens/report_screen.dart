import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../transaction/presentation/providers/transaction_provider.dart';
import '../../../expense/presentation/providers/expense_provider.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined),
            tooltip: 'Riwayat Transaksi',
            onPressed: () => context.push('/transaksi'),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'Harian'),
            Tab(text: 'Keuangan'),
          ],
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _DailyReportTab(selectedDate: _selectedDate),
          _FinancialTab(selectedDate: _selectedDate),
        ],
      ),
    );
  }
}

class _DailyReportTab extends ConsumerWidget {
  final DateTime selectedDate;
  const _DailyReportTab({required this.selectedDate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dailyReportProvider(selectedDate));
    final topProductsAsync = ref.watch(topProductsProvider(selectedDate));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Date
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_today, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Text(
                DateFormatter.formatDay(selectedDate),
                style: const TextStyle(
                    color: AppColors.primary, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Summary
        summaryAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error: $e'),
          data: (data) {
            final items = [
              {'title': 'Total Pendapatan', 'value': data['total_revenue'], 'color': AppColors.accent, 'icon': Icons.attach_money},
              {'title': 'Penjualan Hari Ini', 'value': data['sales_revenue'], 'color': AppColors.primary, 'icon': Icons.shopping_bag_outlined},
              {'title': 'Pelunasan Hutang', 'value': data['debt_revenue'], 'color': AppColors.warning, 'icon': Icons.account_balance_wallet_outlined},
              {'title': 'Total Transaksi', 'value': data['total_transactions'], 'color': AppColors.textSecondary, 'icon': Icons.receipt_outlined},
            ];

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.1,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final value = item['value'];
                return _StatCard(
                  icon: item['icon'] as IconData,
                  title: item['title'] as String,
                  value: value is double ? CurrencyFormatter.format(value) : '$value',
                  color: item['color'] as Color,
                );
              },
            );
          },
        ),
        const SizedBox(height: 20),

        // Top products
        Text('Produk Terlaris',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        topProductsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error: $e'),
          data: (products) {
            if (products.isEmpty) {
              return const Center(
                  child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Belum ada transaksi hari ini'),
              ));
            }
            return Column(
              children: products.asMap().entries.map((e) {
                final i = e.key;
                final p = e.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: [
                                AppColors.warning,
                                AppColors.textSecondary,
                                AppColors.accentDark
                              ][i.clamp(0, 2)]
                              .withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text('${i + 1}',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          p['product_name'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(
                            (p['total_revenue'] as num).toDouble()),
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _FinancialTab extends ConsumerWidget {
  final DateTime selectedDate;
  const _FinancialTab({required this.selectedDate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weeklyAsync = ref.watch(weeklyRevenueProvider);
    final expenseTotalAsync =
        ref.watch(dailyExpenseTotalProvider(selectedDate));
    final dailySummaryAsync = ref.watch(dailyReportProvider(selectedDate));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary row
        dailySummaryAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (summary) => expenseTotalAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (expTotal) {
              final revenue = (summary['total_revenue'] as num).toDouble();
              final profit = revenue - expTotal;
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                          child: _StatCard(
                              icon: Icons.trending_up,
                              title: 'Penjualan',
                              value: CurrencyFormatter.format((summary['sales_revenue'] as num).toDouble()),
                              color: AppColors.primary)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _StatCard(
                              icon: Icons.history,
                              title: 'Bayar Hutang',
                              value: CurrencyFormatter.format((summary['debt_revenue'] as num).toDouble()),
                              color: AppColors.warning)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                          child: _StatCard(
                              icon: Icons.attach_money,
                              title: 'Total Masuk',
                              value: CurrencyFormatter.format(revenue),
                              color: AppColors.accent)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: _StatCard(
                              icon: Icons.trending_down,
                              title: 'Pengeluaran',
                              value: CurrencyFormatter.format(expTotal),
                              color: AppColors.danger)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _StatCard(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Profit Bersih',
                    value: CurrencyFormatter.format(profit),
                    color: profit >= 0 ? AppColors.accent : AppColors.danger,
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 20),

        // Weekly chart
        Text('Pendapatan 7 Hari Terakhir',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        weeklyAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error: $e'),
          data: (data) {
            if (data.isEmpty) {
              return const SizedBox(
                  height: 160,
                  child: Center(child: Text('Belum ada data')));
            }
            return Container(
              height: 200,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: BarChart(
                BarChartData(
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 50000),
                  titlesData: FlTitlesData(
                    leftTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, meta) {
                          final i = v.toInt();
                          if (i < 0 || i >= data.length) {
                            return const SizedBox.shrink();
                          }
                          final day = data[i]['day'] as String;
                          final parts = day.split('-');
                          return Text(
                            parts.length >= 3 ? '${parts[2]}/${parts[1]}' : day,
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: data.asMap().entries.map((e) {
                    final val = (e.value['revenue'] as num).toDouble();
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: val,
                          color: AppColors.primary.withOpacity(0.8),
                          width: 18,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),

        // Expense shortcut
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: const Text('Catat Pengeluaran'),
          onPressed: () => context.push('/pengeluaran'),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _StatCard(
      {required this.icon,
      required this.title,
      required this.value,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: color)),
          ),
        ],
      ),
    );
  }
}
