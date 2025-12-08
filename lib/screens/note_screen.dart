// lib/screens/note_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../main.dart'; // <-- Needed for GradientBackground
import '../services/notes_api_service.dart';
import '../services/storage_service.dart';
import 'note_share_qr.dart';

class NoteScreen extends StatefulWidget {
  const NoteScreen({super.key});

  @override
  State<NoteScreen> createState() => _NoteScreenState();
}

class _NoteScreenState extends State<NoteScreen> {
  final _form = GlobalKey<FormState>();

  final subject = TextEditingController();
  final board = TextEditingController();
  final classCtrl = TextEditingController();
  final topic = TextEditingController();
  final details = TextEditingController();

  String? lang = "English";
  double detailedness = 0.5;

  bool loading = false;
  String? outputNote;

  @override
  void dispose() {
    subject.dispose();
    board.dispose();
    classCtrl.dispose();
    topic.dispose();
    details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GradientBackground(
      // 🌈 FIX: Entire screen wrapped
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            "Generate Notes",
            style: TextStyle(
                color: isDark ? AppColors.textDarkMode : Colors.black87),
          ),
          backgroundColor: Colors.transparent,
          foregroundColor: isDark ? AppColors.textDarkMode : Colors.black87,
          iconTheme: IconThemeData(
              color: isDark ? AppColors.textDarkMode : Colors.black87),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _field(subject, "Subject", isDark),
                _field(board, "Board / University", isDark),
                _field(classCtrl, "Class / Semester", isDark),
                _field(topic, "Topic", isDark),
                _field(details, "Additional Detail", isDark, max: 3),
                const SizedBox(height: 12),
                DropdownButtonFormField(
                  initialValue: lang,
                  decoration: InputDecoration(
                    labelText: "Language",
                    labelStyle: TextStyle(
                      color: isDark ? AppColors.textLightDark : Colors.black54,
                    ),
                  ),
                  dropdownColor: isDark ? AppColors.cardDark : Colors.white,
                  style: TextStyle(
                    color: isDark ? AppColors.textDarkMode : Colors.black87,
                  ),
                  items: [
                    "English",
                    "Hindi",
                    "Punjabi",
                    "Tamil",
                    "Telugu",
                    "Gujarati",
                    "Marathi"
                  ]
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => lang = v),
                ),
                const SizedBox(height: 20),
                Text(
                  "Detailedness",
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? AppColors.textDarkMode : Colors.black87,
                  ),
                ),
                Slider(
                  value: detailedness,
                  divisions: 4,
                  activeColor: isDark ? AppColors.salmonDark : AppColors.salmon,
                  inactiveColor: isDark
                      ? AppColors.salmonDark.withAlpha(77) // ~0.3 opacity
                      : AppColors.salmon.withAlpha(77),
                  onChanged: (v) => setState(() => detailedness = v),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: loading ? null : _generate,
                    icon: const Icon(Icons.auto_stories),
                    label: loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ))
                        : const Text("Generate Notes"),
                  ),
                ),
                if (outputNote != null) ...[
                  const SizedBox(height: 20),
                  Text(
                    "Generated Notes",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.textDarkMode : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.cardDark.withAlpha(230) // ~0.9 opacity
                          : Colors.white.withAlpha(230),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: (isDark ? Colors.black : AppColors.salmon)
                              .withAlpha(38), // ~0.15 opacity
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Text(
                      outputNote!,
                      style: TextStyle(
                        color: isDark ? AppColors.textDarkMode : Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: loading ? null : _save,
                          icon: const Icon(Icons.save),
                          label: const Text("Save"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final noteToShare = outputNote!;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => NoteShareQR(
                                  note: noteToShare,
                                  detailedness: detailedness,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.qr_code),
                          label: const Text("Share QR"),
                        ),
                      ),
                    ],
                  )
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, bool isDark,
      {int max = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        maxLines: max,
        style: TextStyle(
          color: isDark ? AppColors.textDarkMode : Colors.black87,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: isDark ? AppColors.textLightDark : Colors.black54,
          ),
        ),
        validator: (v) => v!.isEmpty ? "Required" : null,
      ),
    );
  }

  Future<void> _generate() async {
    if (!_form.currentState!.validate()) return;

    setState(() {
      loading = true;
      outputNote = null;
    });

    try {
      final r = await NotesApiService.generateNote({
        "subject": subject.text,
        "board": board.text,
        "class_": classCtrl.text,
        "topic": topic.text,
        "additionalDetail": details.text,
        "language": lang,
        "detailedness": detailedness,
      });

      if (!mounted) return;
      setState(() => outputNote = r["note"] as String? ?? "");
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> _save() async {
    if (outputNote == null) return;

    try {
      final dir = await getApplicationDocumentsDirectory();
      final file =
          File("${dir.path}/note_${DateTime.now().millisecondsSinceEpoch}.txt");
      await file.writeAsString(outputNote!);

      final notes = await StorageService.loadNotes();
      notes.add({
        "v": 1,
        "type": "text",
        "title": topic.text.trim().isNotEmpty
            ? topic.text.trim()
            : subject.text.trim(),
        "content": outputNote!,
        "timestamp": DateTime.now().toIso8601String(),
        "filePath": file.path,
      });
      await StorageService.saveNotes(notes);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Saved at ${file.path}")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Could not save note: $e")),
      );
    }
  }
}
