// lib/screens/profile_screen.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _classCtrl = TextEditingController();
  final _schoolCtrl = TextEditingController();
  String _photoPath = "";
  String _selectedLang = 'en';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _nameCtrl.text = prefs.getString('profile_name') ?? "";
      _classCtrl.text = prefs.getString('profile_class') ?? "";
      _schoolCtrl.text = prefs.getString('profile_school') ?? "";
      _photoPath = prefs.getString('profile_photo') ?? "";
      _selectedLang = prefs.getString('language_code') ?? 'en';
      _loading = false;
    });
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('profile_name', _nameCtrl.text.trim());
    await prefs.setString('profile_class', _classCtrl.text.trim());
    await prefs.setString('profile_school', _schoolCtrl.text.trim());
    await prefs.setString('profile_photo', _photoPath);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Profile updated successfully!")),
    );
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final res = await picker.pickImage(source: ImageSource.gallery);
    if (res == null) return;

    setState(() => _photoPath = res.path);
  }

  Future<void> _setLanguage(String code) async {
    final scope = AppLanguageScope.of(context);
    scope.setLanguage(code);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', code);

    setState(() => _selectedLang = code);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _classCtrl.dispose();
    _schoolCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (_loading) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: CircularProgressIndicator(
            color: isDark ? AppColors.salmonDark : AppColors.salmon,
          ),
        ),
      );
    }

    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: isDark 
              ? AppColors.cardDark.withOpacity(0.85)
              : Colors.white.withOpacity(0.85),
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_rounded,
              color: isDark ? AppColors.textDarkMode : Colors.black87,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            t(context, 'profile.title'),
            style: AppTextStyles.wordmark.copyWith(
              fontSize: 24, 
              color: isDark ? AppColors.textDarkMode : Colors.black87,
            ),
          ),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? Colors.black : AppColors.salmon).withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    width: 480,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: isDark 
                          ? AppColors.cardDark.withOpacity(0.9)
                          : Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: isDark 
                            ? AppColors.salmonDark.withOpacity(0.3)
                            : Colors.white.withOpacity(0.7),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      children: [
                        _avatar(isDark),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nameCtrl,
                          style: TextStyle(
                            color: isDark ? AppColors.textDarkMode : Colors.black87,
                          ),
                          decoration: InputDecoration(
                            labelText: t(context, 'profile.name'),
                            labelStyle: TextStyle(
                              color: isDark ? AppColors.textLightDark : Colors.black54,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _classCtrl,
                          style: TextStyle(
                            color: isDark ? AppColors.textDarkMode : Colors.black87,
                          ),
                          decoration: InputDecoration(
                            labelText: t(context, 'profile.class'),
                            labelStyle: TextStyle(
                              color: isDark ? AppColors.textLightDark : Colors.black54,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _schoolCtrl,
                          style: TextStyle(
                            color: isDark ? AppColors.textDarkMode : Colors.black87,
                          ),
                          decoration: InputDecoration(
                            labelText: t(context, 'profile.school'),
                            labelStyle: TextStyle(
                              color: isDark ? AppColors.textLightDark : Colors.black54,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            t(context, 'profile.language'),
                            style: AppTextStyles.body.copyWith(
                              fontSize: 13,
                              color: isDark ? AppColors.textLightDark : Colors.black87,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _langChip("en", "English", isDark),
                            const SizedBox(width: 8),
                            _langChip("hi", "हिन्दी", isDark),
                            const SizedBox(width: 8),
                            _langChip("pa", "ਪੰਜਾਬੀ", isDark),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _saveProfile,
                            icon: const Icon(Icons.save_rounded),
                            label: Text(t(context, 'profile.save')),
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _avatar(bool isDark) {
    final File? imgFile =
        _photoPath.isNotEmpty ? File(_photoPath) : null;

    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: (isDark ? AppColors.salmonDark : AppColors.salmon).withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 45,
            backgroundColor: isDark ? AppColors.salmonDark : AppColors.salmon,
            backgroundImage:
                imgFile != null && imgFile.existsSync()
                    ? FileImage(imgFile)
                    : null,
            child: imgFile == null
                ? const Icon(
                    Icons.person_rounded,
                    size: 45,
                    color: Colors.white,
                  )
                : null,
          ),
        ),
        GestureDetector(
          onTap: _pickPhoto,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: isDark ? AppColors.mintDark : AppColors.mint,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (isDark ? AppColors.mintDark : AppColors.mint).withOpacity(0.4),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.edit_rounded,
              color: isDark ? AppColors.textDarkMode : Colors.white, 
              size: 17,
            ),
          ),
        ),
      ],
    );
  }

  Widget _langChip(String code, String label, bool isDark) {
    final selected = _selectedLang == code;

    return GestureDetector(
      onTap: () => _setLanguage(code),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? AppColors.salmonDark : AppColors.salmon)
              : (isDark 
                  ? AppColors.mintDark.withOpacity(0.3) 
                  : AppColors.mint.withOpacity(0.5)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected 
                ? (isDark ? AppColors.salmonDark : AppColors.salmon)
                : (isDark 
                    ? AppColors.mintDark.withOpacity(0.4)
                    : Colors.white.withOpacity(0.6)),
          ),
          boxShadow: selected ? [
            BoxShadow(
              color: (isDark ? AppColors.salmonDark : AppColors.salmon).withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ] : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected 
                ? Colors.white 
                : (isDark ? AppColors.textDarkMode : Colors.black87),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
