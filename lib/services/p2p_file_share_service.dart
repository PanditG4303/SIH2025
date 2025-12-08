import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:network_info_plus/network_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Info about the hosting side (sender) for P2P file sharing.
class P2PHostInfo {
  final String sessionId;
  final String ip;
  final int port;
  final String fileName;
  final int fileSize;

  P2PHostInfo({
    required this.sessionId,
    required this.ip,
    required this.port,
    required this.fileName,
    required this.fileSize,
  });

  Map<String, dynamic> toJson() => {
        "v": 1,
        "kind": "p2p_file",
        "sessionId": sessionId,
        "ip": ip,
        "port": port,
        "fileName": fileName,
        "fileSize": fileSize,
      };
}

/// Simple HTTP-based P2P file transfer over local Wi-Fi / hotspot.
/// - Sender starts a small HttpServer hosting the file.
/// - QR contains ip/port/sessionId.
/// - Receiver downloads via HTTP using that info.
/// No internet required, only local network.
class P2PFileShareService {
  static HttpServer? _server;
  static String? _currentSessionId;
  static File? _currentFile;

  /// Start hosting [file] on a random free port.
  /// Returns [P2PHostInfo] used to build handshake QR.
  static Future<P2PHostInfo> startHosting(File file) async {
    // Stop any previous server.
    await stopHosting();

    _currentFile = file;
    _currentSessionId = const Uuid().v4();

    final server = await HttpServer.bind(
      InternetAddress.anyIPv4,
      0, // random free port
    );
    _server = server;

    // Start listening (simple single-file HTTP endpoint).
    _server!.listen((HttpRequest request) async {
      try {
        if (request.uri.path == '/file/$_currentSessionId') {
          if (_currentFile == null || !await _currentFile!.exists()) {
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
            return;
          }

          final fileLength = await _currentFile!.length();
          request.response.statusCode = HttpStatus.ok;
          request.response.headers.set(
            HttpHeaders.contentTypeHeader,
            "application/octet-stream",
          );
          request.response.headers.set(
            HttpHeaders.contentLengthHeader,
            fileLength.toString(),
          );
          request.response.headers.set(
            "Content-Disposition",
            'attachment; filename="${p.basename(_currentFile!.path)}"',
          );

          final stream = _currentFile!.openRead();
          await request.response.addStream(stream);
          await request.response.close();
        } else {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
        }
      } catch (_) {
        try {
          await request.response.close();
        } catch (_) {}
      }
    });

    // Determine IP to advertise.
    String? ip;
    try {
      final info = NetworkInfo();
      ip = await info.getWifiIP();
    } catch (_) {
      ip = null;
    }
    // Fallback to bound address.
    ip ??= server.address.address;

    final size = await file.length();

    return P2PHostInfo(
      sessionId: _currentSessionId!,
      ip: ip,
      port: server.port,
      fileName: p.basename(file.path),
      fileSize: size,
    );
  }

  /// Start hosting a file from its path.
  /// Convenience method that creates a File from path.
  static Future<P2PHostInfo> startHostingPath(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw "File not found: $filePath";
    }
    return startHosting(file);
  }

  /// Stop hosting file, if any.
  static Future<void> stopHosting() async {
    try {
      await _server?.close(force: true);
    } catch (_) {}
    _server = null;
    _currentSessionId = null;
    _currentFile = null;
  }

  /// Download a file from [ip]:[port]/file/[sessionId] and save locally.
  /// Returns the saved File.
  static Future<File> downloadFile({
    required String ip,
    required int port,
    required String sessionId,
    required String suggestedName,
  }) async {
    final url = Uri.parse("http://$ip:$port/file/$sessionId");
    final resp = await http.get(url).timeout(const Duration(seconds: 20));

    if (resp.statusCode != 200) {
      throw "Sender not reachable or file not available (HTTP ${resp.statusCode}). "
          "Ensure both devices are on the same Wi-Fi / hotspot.";
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final cleanName =
        suggestedName.isNotEmpty ? suggestedName : "imported_file";
    final filePath = p.join(
      docsDir.path,
      "p2p_${DateTime.now().millisecondsSinceEpoch}_$cleanName",
    );

    final file = File(filePath);
    await file.writeAsBytes(resp.bodyBytes, flush: true);
    return file;
  }
}
