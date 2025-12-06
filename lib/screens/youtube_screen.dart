// import 'package:flutter/material.dart';
// import '../services/youtube_service.dart';

// class YouTubeScreen extends StatefulWidget {
//   const YouTubeScreen({super.key});

//   @override
//   State<YouTubeScreen> createState() => _YouTubeScreenState();
// }

// class _YouTubeScreenState extends State<YouTubeScreen> {
//   final _q = TextEditingController();
//   bool _loading = false;
//   List<Map<String, String>> _videos = [];

//   Future<void> _search() async {
//     setState(() => _loading = true);
//     try {
//       final res = await YouTubeService.searchEducationalVideos(_q.text.trim().isEmpty ? 'education learning' : _q.text.trim());
//       setState(() => _videos = res);
//     } finally {
//       if (mounted) setState(() => _loading = false);
//     }
//   }

//   @override
//   void initState() {
//     super.initState();
//     _search();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Padding(
//           padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
//           child: Row(
//             children: [
//               Expanded(child: TextField(controller: _q, decoration: const InputDecoration(hintText: 'Search topic e.g. Fractions, Photosynthesis'))),
//               const SizedBox(width: 8),
//               ElevatedButton.icon(
//                 onPressed: _loading ? null : _search,
//                 icon: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.search),
//                 label: const Text('Search'),
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(height: 8),
//         Expanded(
//           child: _videos.isEmpty
//               ? const Center(child: Text('No videos yet'))
//               : ListView.builder(
//                   padding: const EdgeInsets.all(8),
//                   itemCount: _videos.length,
//                   itemBuilder: (_, i) {
//                     final v = _videos[i];
//                     return Card(
//                       child: ListTile(
//                         leading: ClipRRect(
//                           borderRadius: BorderRadius.circular(8),
//                           child: Image.network(v['thumb']!, width: 80, height: 54, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported)),
//                         ),
//                         title: Text(v['title'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
//                         subtitle: Text(v['channel'] ?? ''),
//                         onTap: () => YouTubeService.openVideo(v['videoId']!),
//                       ),
//                     );
//                   },
//                 ),
//         ),
//       ],
//     );
//   }
// }


