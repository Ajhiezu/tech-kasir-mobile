import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/transaction/presentation/screens/pos_dashboard_screen.dart';
import '../../features/transaction/presentation/screens/cart_screen.dart';
import '../../features/transaction/presentation/screens/checkout_screen.dart';
import '../../features/transaction/presentation/screens/transaction_history_screen.dart';
import '../../features/transaction/presentation/screens/barcode_scanner_screen.dart';
import '../../features/product/presentation/screens/product_list_screen.dart';
import '../../features/category/presentation/screens/category_screen.dart';
import '../../features/location/presentation/screens/location_screen.dart';
import '../../features/customer/presentation/screens/customer_list_screen.dart';
import '../../features/supplier/presentation/screens/supplier_list_screen.dart';
import '../../features/report/presentation/screens/report_screen.dart';
import '../../features/expense/presentation/screens/expense_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/settings/presentation/screens/more_screen.dart';
import '../../features/purchase/presentation/screens/purchase_history_screen.dart';
import '../../features/purchase/presentation/screens/purchase_form_screen.dart';
import '../../features/transaction/presentation/screens/debt_history_screen.dart';
import '../shell/main_shell.dart';

final _rootKey = GlobalKey<NavigatorState>();
final _shellKey = GlobalKey<NavigatorState>();

GoRouter buildRouter(WidgetRef ref) {
  final authSession = ref.watch(authSessionProvider);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/kasir',
    redirect: (context, state) {
      final isLoggedIn = authSession != null;
      final isLoginPage = state.matchedLocation == '/login';
      if (!isLoggedIn && !isLoginPage) return '/login';
      if (isLoggedIn && isLoginPage) return '/kasir';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (ctx, st) => const LoginScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellKey,
        builder: (ctx, st, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/kasir',
            builder: (ctx, st) => const POSDashboardScreen(),
          ),
          GoRoute(
            path: '/cart',
            builder: (ctx, st) => const CartScreen(),
          ),
          GoRoute(
            path: '/laporan',
            builder: (ctx, st) => const ReportScreen(),
          ),
          GoRoute(
            path: '/produk',
            builder: (ctx, st) => const ProductListScreen(),
          ),
          GoRoute(
            path: '/lainnya',
            builder: (ctx, st) => const MoreScreen(),
          ),
        ],
      ),
      // Full-screen routes (no shell nav)
      GoRoute(
        path: '/checkout',
        builder: (ctx, st) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/produk/tambah',
        builder: (ctx, st) => const ProductFormScreen(),
      ),
      GoRoute(
        path: '/produk/edit/:id',
        builder: (ctx, st) =>
            ProductFormScreen(productId: st.pathParameters['id']),
      ),
      GoRoute(
        path: '/kategori',
        builder: (ctx, st) => const CategoryScreen(),
      ),
      GoRoute(
        path: '/lokasi',
        builder: (ctx, st) => const LocationScreen(),
      ),
      GoRoute(
        path: '/customer',
        builder: (ctx, st) => const CustomerListScreen(),
      ),
      GoRoute(
        path: '/supplier',
        builder: (ctx, st) => const SupplierListScreen(),
      ),
      GoRoute(
        path: '/transaksi',
        builder: (ctx, st) => const TransactionHistoryScreen(),
      ),
      GoRoute(
        path: '/pengeluaran',
        builder: (ctx, st) => const ExpenseScreen(),
      ),
      GoRoute(
        path: '/scan',
        builder: (ctx, st) => const BarcodeScannerScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (ctx, st) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/pembelian',
        builder: (ctx, st) => const PurchaseHistoryScreen(),
      ),
      GoRoute(
        path: '/pembelian/tambah',
        builder: (ctx, st) => const PurchaseFormScreen(),
      ),
      GoRoute(
        path: '/hutang',
        builder: (ctx, st) => const DebtHistoryScreen(),
      ),
    ],
  );
}
