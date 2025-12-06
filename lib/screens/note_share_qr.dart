import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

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

  Future<void> _prepareTextQr() async {
    final payload = _buildTextPayload();
    final compressed = _compressOnce(payload);
    final encoded = base64Encode(compressed);
    final qr = "NDQR1|$encoded";

    setState(() {
      _qrData = qr;
      _loading = false;
    });
  }

  String _buildTextPayload() {
    if (_payload != null && _payload!["v"] != null) {
      // Already structured payload
      return jsonEncode(_payload);
    }

    final map = {
      "v": 1,
      "type": "text",
      "title": "QR Shared Note",
      "timestamp": DateTime.now().toIso8601String(),
      "content": widget.note,
      "meta": {"detailedness": widget.detailedness},
    };
    return jsonEncode(map);
  }

  Uint8List _compressOnce(String text) {
    final raw = utf8.encode(text);
    final compressed = zlib.encode(raw);
    return Uint8List.fromList(compressed);
  }

  // ---------------- LARGE FILE SHARE (P2P, NDP2P1) ----------------

  Future<void> _prepareFileQr() async {
    final path = _filePath;
    if (path == null || path.isEmpty) {
      throw "Missing file path for file sharing.";
    }

    final file = File(path);
    if (!await file.exists()) {
      throw "File not found on device.";
    }

    final hostInfo = await P2PFileShareService.startHosting(file);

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
      color: isDark ? AppColors.backgroundDark : const Color(0xFFFFDAD0), // pastel salmon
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
            "Scan this QR using the Scan QR tab to import this note.",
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
