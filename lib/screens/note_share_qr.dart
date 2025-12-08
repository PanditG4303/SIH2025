import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';
import '../services/p2p_file_share_service.dart';

class NoteShareQR extends StatefulWidget {
  final String note;
  final double detailedness;

  const NoteShareQR({
    super.key,
    required this.note,
    required this.detailedness,
  });

  @override
  State<NoteShareQR> createState() => _NoteShareQRState();
}

class _NoteShareQRState extends State<NoteShareQR> {
  Map<String, dynamic>? _payload;
  bool _isFileShare = false;
  String? _filePath;
  String? _fileTitle;
  String? _fileType; // pdf / ebook etc.

  String? _qrData; // final string shown in QR
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initPayload();
  }

  @override
  void dispose() {
    // Stop hosting if we were hosting a file
    P2PFileShareService.stopHosting();
    super.dispose();
  }

  void _initPayload() async {
    try {
      // Try parse JSON
      Map<String, dynamic>? json;
      try {
        final decoded = jsonDecode(widget.note);
        if (decoded is Map) {
          json = decoded.cast<String, dynamic>();
        }
      } catch (_) {
        json = null;
      }

      if (json != null && json["type"] == "file" && json["filePath"] != null) {
        // Large file share mode
        _payload = json;
        _isFileShare = true;
        _filePath = json["filePath"] as String;
        _fileTitle = (json["title"] as String?) ?? "Shared File";
        _fileType = (json["fileType"] as String?) ?? "pdf";

        await _prepareFileQr();
      } else {
        // Normal text/AI note mode
        _isFileShare = false;
        await _prepareTextQr();
      }
    } catch (e) {
      setState(() {
        _error = "Error preparing QR: $e";
        _loading = false;
      });
    }
  }

  // ---------------- NORMAL TEXT / AI NOTES (NDQR1) ----------------

  // QR codes work best with less data - aim for version 10-15 for easy scanning
  // Version 10 with L error correction: ~271 alphanumeric chars
  // We'll target around 500 chars max for reliable scanning
  static const int _maxQrDataLength = 600;
  static const int _maxNoteLength = 300; // Keep notes short for scannable QR

  bool _isTruncated = false;

  Future<void> _prepareTextQr() async {
    String noteContent = widget.note;

    // Check content length upfront and truncate if needed
    if (noteContent.length > _maxNoteLength) {
      noteContent = "${noteContent.substring(0, _maxNoteLength)}...[truncated]";
      _isTruncated = true;
    }

    // Use a simpler, more compact format for the QR
    var qr = _buildCompactQr(noteContent);

    // If still too long, truncate more aggressively
    int attempts = 0;
    while (qr.length > _maxQrDataLength &&
        noteContent.length > 100 &&
        attempts < 10) {
      attempts++;
      noteContent =
          "${noteContent.substring(0, (noteContent.length * 0.5).toInt())}...";
      _isTruncated = true;
      qr = _buildCompactQr(noteContent);
    }

    setState(() {
      _qrData = qr;
      _loading = false;
    });
  }

  /// Build a compact QR string without base64 encoding for easier scanning
  String _buildCompactQr(String content) {
    // Use a simple format: NDQR2|title|content
    // This avoids base64 bloat and is more scannable
    final title = "Shared Note";
    final cleanContent = content
        .replaceAll('|', ' ') // Escape delimiter
        .replaceAll('\n', ' ') // Single line for QR
        .replaceAll(RegExp(r'\s+'), ' ') // Collapse whitespace
        .trim();
    return "NDQR2|$title|$cleanContent";
  }

  // ---------------- LARGE FILE SHARE (P2P, NDP2P1) ----------------

  Future<void> _prepareFileQr() async {
    // File sharing is not supported on web
    if (kIsWeb) {
      throw "File sharing via QR is not supported on web. Please use a mobile device.";
    }

    final path = _filePath;
    if (path == null || path.isEmpty) {
      throw "Missing file path for file sharing.";
    }

    // Use the P2P service to start hosting
    final hostInfo = await P2PFileShareService.startHostingPath(path);
    final handshake = hostInfo.toJson();
    handshake["title"] = _fileTitle ?? hostInfo.fileName;
    handshake["fileType"] = _fileType ?? "pdf";

    final jsonText = jsonEncode(handshake);
    final b64 = base64Encode(utf8.encode(jsonText));

    final qr = "NDP2P1|$b64";

    setState(() {
      _qrData = qr;
      _loading = false;
    });
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      color: isDark
          ? AppColors.backgroundDark
          : const Color(0xFFFFDAD0), // pastel salmon
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            _isFileShare ? "Share File via QR" : "Share Note via QR",
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black87, // Always black for visibility
            ),
          ),
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.black87,
          iconTheme: const IconThemeData(color: Colors.black87),
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: _loading
                ? const CircularProgressIndicator()
                : _error != null
                    ? Text(
                        _error!,
                        style: TextStyle(
                          color: isDark ? Colors.redAccent : Colors.red,
                        ),
                        textAlign: TextAlign.center,
                      )
                    : _buildContent(isDark),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(bool isDark) {
    if (_qrData == null) {
      return Text(
        "No data for QR.",
        style: TextStyle(
          color: isDark ? AppColors.textLightDark : Colors.black54,
        ),
      );
    }

    final qrWidget = QrImageView(
      data: _qrData!,
      version: QrVersions.auto,
      gapless: false,
      size: 260,
      foregroundColor: Colors.black,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_isTruncated)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.orange),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Colors.orange, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    "Note truncated for QR (too large)",
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? Colors.orange.shade200
                          : Colors.orange.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Card(
          elevation: 12,
          shadowColor: isDark ? Colors.black45 : Colors.black26,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              color: Colors.white,
            ),
            child: qrWidget,
          ),
        ),
        const SizedBox(height: 20),
        if (!_isFileShare)
          Text(
            _isTruncated
                ? "Note was truncated to fit QR code.\nScan to import the preview."
                : "Scan this QR using the Scan QR tab to import this note.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? AppColors.textLightDark : Colors.black87,
            ),
          )
        else ...[
          Text(
            _fileTitle ?? "File",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isDark ? AppColors.textDarkMode : Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "On the other device:\n"
            "1. Connect to the same Wi-Fi or hotspot.\n"
            "2. Open the Scan QR tab.\n"
            "3. Scan this QR to receive the file.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.textLightDark : Colors.black87,
            ),
          ),
        ],
      ],
    );
  }
}
