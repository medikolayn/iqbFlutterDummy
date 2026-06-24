import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../services/cache_service.dart';
import 'package:flutkit/helpers/theme/app_theme.dart';

class QRScreen extends StatefulWidget {
  const QRScreen({super.key});

  @override
  State<QRScreen> createState() => _QRScreenState();
}

class _QRScreenState extends State<QRScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late ThemeData theme;
  late ColorScheme colorScheme;
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _isFlashOn = false;
  bool _isFrontCamera = false;
  String? _scannedResult;
  List<String> _scanHistory = [];
  final TextEditingController _qrTextController = TextEditingController();
  String _qrDataToGenerate = 'https://.app';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadScanHistory();
  }

  void _loadScanHistory() {
    final cached = CacheService.get<List>('qr_scan_history');
    if (cached != null) {
      setState(() {
        _scanHistory = cached.cast<String>();
      });
    }
  }

  Future<void> _saveScanHistory() async {
    await CacheService.save(
      'qr_scan_history',
      _scanHistory,
      ttl: const Duration(days: 30),
    );
  }

  void _onQRDetected(BarcodeCapture capture) {
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;
    final value = barcode!.rawValue!;

    if (_scannedResult == value) return;

    setState(() {
      _scannedResult = value;
      if (!_scanHistory.contains(value)) {
        _scanHistory.insert(0, value);
        if (_scanHistory.length > 20) _scanHistory.removeLast();
        _saveScanHistory();
      }
    });

    HapticFeedback.mediumImpact();
    _showResultSheet(value);
  }

  void _showResultSheet(String value) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _buildResultSheet(ctx, value),
    ).then((_) {
      setState(() => _scannedResult = null);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scannerController.dispose();
    _qrTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    theme = AppTheme.employeeCommunication;
    colorScheme = theme.colorScheme;
    return Scaffold(
      backgroundColor:  theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('QR Kod'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Tara'),
            Tab(text: 'Oluştur'),
          ],
          labelColor: colorScheme.primary,
          unselectedLabelColor: colorScheme.onTertiary,
          indicatorColor: colorScheme.primary,
          indicatorSize: TabBarIndicatorSize.tab,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildScannerTab(),
          _buildGeneratorTab(),
        ],
      ),
    );
  }

  Widget _buildScannerTab() {
    return Column(
      children: [
        // Scanner
        Expanded(
          flex: 3,
          child: Stack(
            children: [
              MobileScanner(
                controller: _scannerController,
                onDetect: _onQRDetected,
              ),
              // Overlay
              _buildScannerOverlay(),
              // Controls
              _buildScannerControls(),
            ],
          ),
        ),
        // History
        Expanded(
          flex: 2,
          child: _buildScanHistory(),
        ),
      ],
    );
  }

  Widget _buildScannerOverlay() {
    return CustomPaint(
      painter: _ScannerOverlayPainter(),
      child: const SizedBox.expand(),
    );
  }

  Widget _buildScannerControls() {
    return Positioned(
      bottom: 24,
      left: 0,
      right: 0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Flash Toggle
          _buildControlButton(
            icon: _isFlashOn ? Icons.flash_on : Icons.flash_off,
            onTap: () {
              setState(() => _isFlashOn = !_isFlashOn);
              _scannerController.toggleTorch();
            },
            label: 'Flaş',
          ),
          const SizedBox(width: 32),
          // Flip Camera
          _buildControlButton(
            icon: Icons.flip_camera_ios_outlined,
            onTap: () {
              setState(() => _isFrontCamera = !_isFrontCamera);
              _scannerController.switchCamera();
            },
            label: 'Çevir',
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onTap,
    required String label,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildScanHistory() {
    theme = AppTheme.employeeCommunication;
    colorScheme = theme.colorScheme;
    return Container(
      color: colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Text('Tarama Geçmişi', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: colorScheme.primary)),
                const Spacer(),
                if (_scanHistory.isNotEmpty)
                  TextButton(
                    onPressed: () {
                      setState(() => _scanHistory.clear());
                      _saveScanHistory();
                    },
                    child: Text('Temizle', style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 13)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _scanHistory.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history, size: 40, color: colorScheme.onTertiary),
                        const SizedBox(height: 8),
                        const Text('Henüz tarama yapılmadı', style: TextStyle(color: Color.fromARGB(255, 119, 92, 11), fontSize: 14)),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _scanHistory.length,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemBuilder: (_, index) {
                      final item = _scanHistory[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        leading: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            item.startsWith('http') ? Icons.link : Icons.qr_code,
                            color: colorScheme.onSurfaceVariant,
                            size: 18,
                          ),
                        ),
                        title: Text(
                          item,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18, color: colorScheme.secondary),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.copy, size: 16, color: Color.fromARGB(255, 119, 92, 11)),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: item));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Kopyalandı'), behavior: SnackBarBehavior.floating),
                                );
                              },
                            ),
                          ],
                        ),
                        onTap: () => _showResultSheet(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultSheet(BuildContext ctx, String value) {
    final isUrl = value.startsWith('http');
    theme = AppTheme.employeeCommunication;
    colorScheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Color.fromARGB(255, 193, 105, 67),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            // QR Icon
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: colorScheme.secondary.withOpacity(0.8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.check_circle_outline, color: colorScheme.onSecondary, size: 32),
            ),
            const SizedBox(height: 16),
            const Text('QR Kod Okundu!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              isUrl ? 'Web Bağlantısı' : 'Metin',
              style: TextStyle(color: colorScheme.secondary, fontSize: 14),
            ),
            const SizedBox(height: 20),
            // Content
            Container(
              width: double.infinity,
              padding:  EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                value,
                style: TextStyle(fontSize: 15, color: colorScheme.tertiary),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: value));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Panoya kopyalandı'), behavior: SnackBarBehavior.floating),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Kopyala'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                if (isUrl) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.open_in_browser, size: 16),
                      label: const Text('Aç'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Kapat', style: TextStyle(color: Color.fromARGB(255, 119, 92, 11))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeneratorTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          // QR Preview
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Color.fromARGB(255, 119, 92, 11)),
            ),
            child: QrImageView(
              data: _qrDataToGenerate.isEmpty ? ' ' : _qrDataToGenerate,
              version: QrVersions.auto,
              size: 220,
              backgroundColor: Colors.white,
              errorStateBuilder: (cxt, err) => const Center(
                child: Text('QR oluşturulamadı', textAlign: TextAlign.center),
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Input
          TextField(
            controller: _qrTextController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'QR kod içeriği girin (URL, metin, vb.)',
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 40),
                child: Icon(Icons.text_fields, size: 20, color: Color.fromARGB(255, 119, 92, 11)),
              ),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onChanged: (value) {
              setState(() => _qrDataToGenerate = value.isEmpty ? 'https://iqb.com' : value);
            },
          ),
          const SizedBox(height: 16),
          // Quick templates
          const Align(
            alignment: Alignment.centerLeft,
           
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
             
            ],
          ),
          const SizedBox(height: 24),
          // Share/Download Button
          SizedBox(
            width: double.infinity,
        
          ),
        ],
      ),
    );
  }

  Widget _buildTemplate(String label, String value) {
    return GestureDetector(
      onTap: () {
        _qrTextController.text = value;
        setState(() => _qrDataToGenerate = value);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: colorScheme.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.primary.withOpacity(0.2)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 13, color: Color.fromARGB(255, 93, 78, 33), fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withOpacity(0.5);
    const scanSize = 240.0;
    const cornerSize = 24.0;
    const cornerThickness = 3.0;

    final scanRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: scanSize,
      height: scanSize,
    );

    // Draw dark overlay with hole
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(12)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, paint);

    // Draw corner brackets
    final cornerPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = cornerThickness
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Top-left corner
    canvas.drawPath(
      Path()
        ..moveTo(scanRect.left, scanRect.top + cornerSize)
        ..lineTo(scanRect.left, scanRect.top + 12)
        ..arcToPoint(Offset(scanRect.left + 12, scanRect.top), radius: const Radius.circular(12))
        ..lineTo(scanRect.left + cornerSize, scanRect.top),
      cornerPaint,
    );

    // Top-right corner
    canvas.drawPath(
      Path()
        ..moveTo(scanRect.right - cornerSize, scanRect.top)
        ..lineTo(scanRect.right - 12, scanRect.top)
        ..arcToPoint(Offset(scanRect.right, scanRect.top + 12), radius: const Radius.circular(12))
        ..lineTo(scanRect.right, scanRect.top + cornerSize),
      cornerPaint,
    );

    // Bottom-left corner
    canvas.drawPath(
      Path()
        ..moveTo(scanRect.left, scanRect.bottom - cornerSize)
        ..lineTo(scanRect.left, scanRect.bottom - 12)
        ..arcToPoint(Offset(scanRect.left + 12, scanRect.bottom), radius: const Radius.circular(12), clockwise: false)
        ..lineTo(scanRect.left + cornerSize, scanRect.bottom),
      cornerPaint,
    );

    // Bottom-right corner
    canvas.drawPath(
      Path()
        ..moveTo(scanRect.right - cornerSize, scanRect.bottom)
        ..lineTo(scanRect.right - 12, scanRect.bottom)
        ..arcToPoint(Offset(scanRect.right, scanRect.bottom - 12), radius: const Radius.circular(12), clockwise: false)
        ..lineTo(scanRect.right, scanRect.bottom - cornerSize),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}