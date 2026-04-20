import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/constants/app_theme.dart';
import '../providers/cart_provider.dart';
import '../../../product/data/repositories/product_repository.dart';

class BarcodeScannerScreen extends ConsumerStatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  ConsumerState<BarcodeScannerScreen> createState() =>
      _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen> {
  final MobileScannerController _ctrl = MobileScannerController();
  bool _torch = false;
  bool _scanning = true;
  String? _lastBarcode;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (!_scanning) return;
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode == null || barcode == _lastBarcode) return;

    setState(() {
      _scanning = false;
      _lastBarcode = barcode;
    });

    final repo = ProductRepository();
    final product = await repo.getByBarcode(barcode);

    if (!mounted) return;

    if (product != null) {
      ref.read(cartProvider.notifier).addProduct(product, unitType: 'pcs');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✓ ${product.name} ditambahkan ke cart'),
          backgroundColor: AppColors.accent,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Produk tidak ditemukan: $barcode'),
          backgroundColor: AppColors.danger,
          duration: const Duration(seconds: 2),
        ),
      );
    }

    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _scanning = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Barcode'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: Icon(_torch ? Icons.flash_off : Icons.flash_on),
            onPressed: () {
              setState(() => _torch = !_torch);
              _ctrl.toggleTorch();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _ctrl,
            onDetect: _onDetect,
          ),
          // Overlay
          CustomPaint(
            painter: _ScannerOverlayPainter(),
            child: const SizedBox.expand(),
          ),
          // Bottom info bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.8),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                children: [
                  const Icon(Icons.qr_code_scanner,
                      color: Colors.white, size: 32),
                  const SizedBox(height: 8),
                  const Text(
                    'Arahkan kamera ke barcode produk',
                    style: TextStyle(color: Colors.white, fontSize: 15),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Consumer(builder: (ctx, ref, _) {
                    final count = ref.watch(cartCountProvider);
                    return count > 0
                        ? TextButton.icon(
                            style: TextButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 12),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            icon: const Icon(Icons.shopping_cart),
                            label: Text('Lihat Cart ($count item)'),
                            onPressed: () => context.go('/cart'),
                          )
                        : const SizedBox.shrink();
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.5);
    final center = Offset(size.width / 2, size.height / 2);
    const rectSize = 240.0;
    final scanRect = Rect.fromCenter(
        center: center, width: rectSize, height: rectSize * 0.65);

    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(12))),
      ),
      paint,
    );

    // Corner borders
    final borderPaint = Paint()
      ..color = AppColors.primaryLight
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    const len = 24.0;

    // Top-left
    canvas.drawLine(scanRect.topLeft, scanRect.topLeft + const Offset(len, 0),
        borderPaint);
    canvas.drawLine(scanRect.topLeft, scanRect.topLeft + const Offset(0, len),
        borderPaint);
    // Top-right
    canvas.drawLine(scanRect.topRight,
        scanRect.topRight + const Offset(-len, 0), borderPaint);
    canvas.drawLine(scanRect.topRight,
        scanRect.topRight + const Offset(0, len), borderPaint);
    // Bottom-left
    canvas.drawLine(scanRect.bottomLeft,
        scanRect.bottomLeft + const Offset(len, 0), borderPaint);
    canvas.drawLine(scanRect.bottomLeft,
        scanRect.bottomLeft + const Offset(0, -len), borderPaint);
    // Bottom-right
    canvas.drawLine(scanRect.bottomRight,
        scanRect.bottomRight + const Offset(-len, 0), borderPaint);
    canvas.drawLine(scanRect.bottomRight,
        scanRect.bottomRight + const Offset(0, -len), borderPaint);
  }

  @override
  bool shouldRepaint(_) => false;
}
