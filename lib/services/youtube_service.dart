import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class YouTubeService {
  static String get apiKey => dotenv.env['YOUTUBE_API_KEY'] ?? '';
  static const _baseUrl = 'https://www.googleapis.com/youtube/v3/search';

  static Future<List<Map<String, String>>> searchEducationalVideos(String query, {int maxResults = 8}) async {
    if (apiKey.isEmpty) return [];
    final uri = Uri.parse('$_baseUrl?part=snippet&type=video&maxResults=$maxResults&q=${Uri.encodeQueryComponent(query)}&key=$apiKey&safeSearch=strict');
    final res = await http.get(uri);
    if (res.statusCode != 200) return [];

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final items = (data['items'] as List).cast<Map<String, dynamic>>();
    return items.map((item) {
      final id = (item['id'] as Map)['videoId'] as String? ?? '';
      final snippet = item['snippet'] as Map<String, dynamic>;
      return {
        'videoId': id,
        'title': snippet['title'] as String? ?? '',
        'channel': snippet['channelTitle'] as String? ?? '',
        'thumb': ((snippet['thumbnails'] as Map)['medium'] as Map)['url'] as String? ?? '',
      };
    }).where((e) => e['videoId']!.isNotEmpty).toList();
  }

  static Future<void> openVideo(String videoId) async {
    final url = Uri.parse('https://www.youtube.com/watch?v=$videoId');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }
}

