import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../services/storage_service.dart';
import '../services/p2p_file_share_service.dart';

class NoteScanQR extends StatefulWidget {
  const NoteScanQR({super.key});

  @override
  State<NoteScanQR> createState() => _NoteScanQRState();
}

class _NoteScanQRState extends State<NoteScanQR> {
  bool _isDecoding = false;
  String? _error;

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isDecoding) return;
    final barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;
    final barcode = barcodes.first;

    final raw = barcode.rawValue;
    if (raw == null || raw.isEmpty) return;

    setState(() {
      _isDecoding = true;
      _error = null;
    });

    try {
      if (raw.startsWith("NDP2P1|")) {
        await _handleP2PFileQr(raw);
      } else if (raw.startsWith("NDQR1|")) {
        await _handleNoteQr(raw);
      } else {
        throw "Unknown QR format.";
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error reading QR: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDecoding = false;
        });
      }
    }
  }

  // ---------------- HANDLE NORMAL NOTES (NDQR1) ----------------

  Future<void> _handleNoteQr(String raw) async {
    final parts = raw.split("|");
    if (parts.length < 2) {
      throw "Corrupted QR data";
    }
    final chunk = parts.last;

    final compressedBytes = base64Decode(chunk);

    // Try raw → 1-pass zlib → 3-pass zlib
    String payloadText;
    try {
      payloadText = utf8.decode(compressedBytes);
    } catch (_) {
      try {
        final d1 = zlib.decode(compressedBytes);
        payloadText = utf8.decode(d1);
      } catch (_) {
        List<int> data = compressedBytes;
        for (int i = 0; i < 3; i++) {
          data = zlib.decode(data);
        }
        payloadText = utf8.decode(data);
      }
    }

    Map<String, dynamic>? payload;
    try {
      final decoded = jsonDecode(payloadText);
      if (decoded is Map) {
        payload = decoded.cast<String, dynamic>();
      }
    } catch (_) {
      payload = null;
    }

    String displayTitle = "Scanned Note";
    String? displayText;

    final notes = await StorageService.loadNotes();
    final timestamp = DateTime.now().toIso8601String();

    if (payload != null && payload.containsKey("type")) {
      final type = payload["type"] as String? ?? "text";
      final title = payload["title"] as String? ?? "Scanned Note";

      if (type == "text") {
        final content = payload["content"] as String? ?? payloadText;
        notes.add({
          "title": title,
          "timestamp": timestamp,
          "type": "text",
          "content": content,
        });
        await StorageService.saveNotes(notes);

        displayTitle = title;
        displayText = content;
      } else if (type == "pdf") {
        final pdfB64 = payload["pdfBase64"] as String?;
        if (pdfB64 == null) {
          throw "PDF data missing in QR payload";
        }
        final bytes = base64Decode(pdfB64);
        final dir = await getApplicationDocumentsDirectory();
        final filePath = p.join(
            dir.path, "qr_pdf_${DateTime.now().millisecondsSinceEpoch}.pdf");
        final pdfFile = File(filePath);
        await pdfFile.writeAsBytes(bytes);

        notes.add({
          "title": title,
          "timestamp": timestamp,
          "type": "pdf",
          "filePath": filePath,
        });
        await StorageService.saveNotes(notes);

        displayTitle = title;
        displayText = "PDF note imported.\nOpen it from Saved Notes screen.";
      } else if (type == "image") {
        final imgB64 = payload["imageBase64"] as String?;
        if (imgB64 == null) {
          throw "Image data missing in QR payload";
        }
        final bytes = base64Decode(imgB64);
        final dir = await getApplicationDocumentsDirectory();
        final filePath = p.join(
            dir.path, "qr_img_${DateTime.now().millisecondsSinceEpoch}.jpg");
        final imgFile = File(filePath);
        await imgFile.writeAsBytes(bytes);

        notes.add({
          "title": title,
          "timestamp": timestamp,
          "type": "image",
          "filePath": filePath,
        });
        await StorageService.saveNotes(notes);

        displayTitle = title;
        displayText = "Image note saved. View it in Saved Notes.";
      } else {
        // Fallback: treat as text
        final content = payload["content"] as String? ?? payloadText;
        notes.add({
          "title": title,
          "timestamp": timestamp,
          "type": "text",
          "content": content,
        });
        await StorageService.saveNotes(notes);

        displayTitle = title;
        displayText = content;
      }
    } else {
      notes.add({
        "title": displayTitle,
        "timestamp": timestamp,
        "type": "text",
        "content": payloadText,
      });
      await StorageService.saveNotes(notes);
      displayText = payloadText;
    }

    if (!mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(displayTitle)),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              child: Text(
                displayText ?? "",
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------- HANDLE LARGE FILE HANDSHAKE (NDP2P1) ----------------

  Future<void> _handleP2PFileQr(String raw) async {
    // NDP2P1|<base64(json)>
    final parts = raw.split("|");
    if (parts.length < 2) throw "Corrupted P2P QR data";

    final b64 = parts[1];
    final jsonText = utf8.decode(base64Decode(b64));
    final map = jsonDecode(jsonText);
    if (map is! Map) throw "Invalid P2P payload";

    final payload = map.cast<String, dynamic>();

    if (payload["kind"] != "p2p_file") {
      throw "Unsupported P2P QR kind";
    }

    final ip = payload["ip"] as String?;
    final port = payload["port"];
    final sessionId = payload["sessionId"] as String?;
    final fileName = payload["fileName"] as String? ?? "file.pdf";
    final fileType = payload["fileType"] as String? ?? "pdf";
    final title = payload["title"] as String? ?? "Received File";

    if (ip == null || sessionId == null || port == null) {
      throw "Incomplete P2P data (missing IP/port/sessionId)";
    }

    final intPort = port is int ? port : int.tryParse(port.toString());
    if (intPort == null) {
      throw "Invalid port in P2P data";
    }

    // Download file from sender's local HTTP server
    final file = await P2PFileShareService.downloadFile(
      ip: ip,
      port: intPort,
      sessionId: sessionId,
      suggestedName: fileName,
    );

    // Save into notes
    final notes = await StorageService.loadNotes();
    final timestamp = DateTime.now().toIso8601String();

    final type = (fileType == "ebook" || fileType == "pdf") ? "pdf" : "file";

    notes.add({
      "title": title,
      "timestamp": timestamp,
      "type": type,
      "filePath": file.path,
    });
    await StorageService.saveNotes(notes);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("File received and saved to Saved Notes."),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenSize = MediaQuery.of(context).size;
    final scanAreaSize = screenSize.width * 0.7; // 70% of screen width

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            "Scan QR Code",
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.black87, // Always black for visibility
            ),
          ),
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.black87,
          iconTheme: const IconThemeData(color: Colors.black87),
          elevation: 0,
        ),
        body: Column(
          children: [
            // Camera preview area (takes most of the screen but not full)
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(51), // ~0.2 opacity
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      // Camera scanner
                      MobileScanner(
                        onDetect: _onDetect,
                      ),

                      // Crosshair overlay
                      Center(
                        child: Container(
                          width: scanAreaSize,
                          height: scanAreaSize,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: isDark
                                  ? AppColors.salmonDark
                                  : AppColors.salmon,
                              width: 3,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Stack(
                            children: [
                              // Corner brackets
                              // Top-left
                              Positioned(
                                top: 0,
                                left: 0,
                                child: _buildCorner(isDark, topLeft: true),
                              ),
                              // Top-right
                              Positioned(
                                top: 0,
                                right: 0,
                                child: _buildCorner(isDark, topRight: true),
                              ),
                              // Bottom-left
                              Positioned(
                                bottom: 0,
                                left: 0,
                                child: _buildCorner(isDark, bottomLeft: true),
                              ),
                              // Bottom-right
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: _buildCorner(isDark, bottomRight: true),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Scanning hint
                      Positioned(
                        bottom: 20,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color:
                                  Colors.black.withAlpha(153), // ~0.6 opacity
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              "Align QR code within the frame",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Error display
                      if (_error != null)
                        Positioned(
                          bottom: 60,
                          left: 16,
                          right: 16,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.red.withAlpha(230), // ~0.9 opacity
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _error!,
                              style: const TextStyle(color: Colors.white),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // Bottom info area
            Container(
              padding: const EdgeInsets.all(20),
              child: Text(
                "Scan a note QR to import shared notes",
                style: TextStyle(
                  color: isDark ? AppColors.textLightDark : Colors.black54,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCorner(
    bool isDark, {
    bool topLeft = false,
    bool topRight = false,
    bool bottomLeft = false,
    bool bottomRight = false,
  }) {
    final color = isDark ? AppColors.salmonDark : AppColors.salmon;
    const size = 30.0;
    const thickness = 4.0;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CornerPainter(
          color: color,
          thickness: thickness,
          topLeft: topLeft,
          topRight: topRight,
          bottomLeft: bottomLeft,
          bottomRight: bottomRight,
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final Color color;
  final double thickness;
  final bool topLeft;
  final bool topRight;
  final bool bottomLeft;
  final bool bottomRight;

  _CornerPainter({
    required this.color,
    required this.thickness,
    this.topLeft = false,
    this.topRight = false,
    this.bottomLeft = false,
    this.bottomRight = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();

    if (topLeft) {
      path.moveTo(0, size.height * 0.6);
      path.lineTo(0, 0);
      path.lineTo(size.width * 0.6, 0);
    } else if (topRight) {
      path.moveTo(size.width * 0.4, 0);
      path.lineTo(size.width, 0);
      path.lineTo(size.width, size.height * 0.6);
    } else if (bottomLeft) {
      path.moveTo(0, size.height * 0.4);
      path.lineTo(0, size.height);
      path.lineTo(size.width * 0.6, size.height);
    } else if (bottomRight) {
      path.moveTo(size.width * 0.4, size.height);
      path.lineTo(size.width, size.height);
      path.lineTo(size.width, size.height * 0.4);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
