import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../../core/constants/app_theme.dart';

/// Barcode picker – returns scanned barcode string to caller via Navigator.pop
class BarcodePickerScreen extends StatefulWidget {
  const BarcodePickerScreen({super.key});

  @override
  State<BarcodePickerScreen> createState() => _BarcodePickerScreenState();
}

class _BarcodePickerScreenState extends State<BarcodePickerScreen> {
  final MobileScannerController _ctrl = MobileScannerController();
  bool _torch = false;
  bool _detected = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_detected) return;
    final value = capture.barcodes.firstOrNull?.rawValue;
    if (value == null) return;
    setState(() => _detected = true);
    Navigator.of(context).pop(value); // Return barcode value
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Barcode Produk'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(null),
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
          MobileScanner(controller: _ctrl, onDetect: _onDetect),

          // Overlay
          CustomPaint(
            painter: _OverlayPainter(),
            child: const SizedBox.expand(),
          ),

          // Instructions
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.75),
                    Colors.transparent,
                  ],
                ),
              ),
              child: const Column(
                children: [
                  Icon(Icons.qr_code_scanner, color: Colors.white, size: 32),
                  SizedBox(height: 10),
                  Text(
                    'Arahkan kamera ke barcode\nBarcode akan otomatis terdeteksi',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                    textAlign: TextAlign.center,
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

class _OverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withValues(alpha: 0.5);
    final center = Offset(size.width / 2, size.height / 2 - 40);
    const w = 260.0;
    const h = 160.0;
    final rect = Rect.fromCenter(center: center, width: w, height: h);

    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12))),
      ),
      paint,
    );

    final borderPaint = Paint()
      ..color = AppColors.primaryLight
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    const len = 24.0;

    for (final corner in [
      [rect.topLeft, const Offset(len, 0), const Offset(0, len)],
      [rect.topRight, const Offset(-len, 0), const Offset(0, len)],
      [rect.bottomLeft, const Offset(len, 0), const Offset(0, -len)],
      [rect.bottomRight, const Offset(-len, 0), const Offset(0, -len)],
    ]) {
      final anchor = corner[0] as Offset;
      canvas.drawLine(anchor, anchor + (corner[1] as Offset), borderPaint);
      canvas.drawLine(anchor, anchor + (corner[2] as Offset), borderPaint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
