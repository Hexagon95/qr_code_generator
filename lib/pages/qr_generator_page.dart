import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QRGeneratorPage extends StatefulWidget {
  const QRGeneratorPage({super.key});

  @override
  State<QRGeneratorPage> createState() => _QRGeneratorPageState();
}

class _QRGeneratorPageState extends State<QRGeneratorPage> {
  final TextEditingController _controller = TextEditingController();
  final GlobalKey _qrKey = GlobalKey();

  String _qrData = '';
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();

    _controller.addListener(() {
      setState(() {
        _qrData = _controller.text.trim();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
  }

  String _sanitizeFileName(String input) {
    final sanitized = input
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '')
        .replaceAll(RegExp(r'\s+'), '_');

    if (sanitized.isEmpty) {
      return 'qr_kod';
    }

    return sanitized.length > 80 ? sanitized.substring(0, 80) : sanitized;
  }

  Future<void> _exportQrAsPng() async {
    if (_qrData.isEmpty || _isExporting) return;

    setState(() {
      _isExporting = true;
    });

    try {
      final boundary =
          _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;

      if (boundary == null) return;

      final ui.Image image = await boundary.toImage(pixelRatio: 4);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      if (byteData == null) return;

      final Uint8List pngBytes = byteData.buffer.asUint8List();

      final blob = html.Blob([pngBytes], 'image/png');
      final url = html.Url.createObjectUrlFromBlob(blob);

      final fileName = '${_sanitizeFileName(_qrData)}.png';

      html.AnchorElement(href: url)
        ..download = fileName
        ..click();

      html.Url.revokeObjectUrl(url);
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasData = _qrData.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('QR-kód generátor'),
        centerTitle: true,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 5,
                      decoration: InputDecoration(
                        labelText: 'Szöveg vagy URL',
                        hintText: 'Írd be, miből készüljön a QR-kód',
                        border: const OutlineInputBorder(),
                        suffixIcon: _controller.text.isNotEmpty
                            ? IconButton(
                                onPressed: _clear,
                                icon: const Icon(Icons.clear),
                                tooltip: 'Törlés',
                              )
                            : null,
                      ),
                    ),

                    const SizedBox(height: 32),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: hasData
                          ? RepaintBoundary(
                              key: _qrKey,
                              child: Container(
                                key: const ValueKey('qr'),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.black12,
                                  ),
                                ),
                                child: QrImageView(
                                  data: _qrData,
                                  version: QrVersions.auto,
                                  size: 260,
                                  backgroundColor: Colors.white,
                                  errorCorrectionLevel: QrErrorCorrectLevel.M,
                                ),
                              ),
                            )
                          : const Text(
                              key: ValueKey('placeholder'),
                              'A QR-kód itt fog megjelenni',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                            ),
                    ),

                    const SizedBox(height: 24),

                    if (hasData)
                      FilledButton.icon(
                        onPressed: _isExporting ? null : _exportQrAsPng,
                        icon: const Icon(Icons.download),
                        label: Text(
                          _isExporting
                              ? 'Exportálás...'
                              : 'QR-kód letöltése PNG-ként',
                        ),
                      ),

                    const SizedBox(height: 24),

                    if (hasData)
                      SelectableText(
                        _qrData,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}