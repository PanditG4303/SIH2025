import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/ebook_screen.dart';

import 'screens/login_screen.dart';
import 'screens/home_screen_wrapper.dart';

/// ---------------------------------------------------------------------------
///  🎨 Global UI: Colors & Text (Light & Dark Mode)
/// ---------------------------------------------------------------------------

class AppColors {
  // Light Mode Colors
  static const Color primary = Color(0xFFFFB4A2); // pastel salmon
  static const Color secondary = Color(0xFFB5E8CC); // pastel mint
  static const Color background = Color(0xFFFFDAD0); // light salmon background
  static const Color textDark = Color(0xFF2D2D2D);
  static const Color textLight = Color(0xFF5C5C5C);
  static const Color salmon = Color(0xFFFFB4A2); // pastel salmon
  static const Color mint = Color(0xFFB5E8CC); // pastel mint
  static const Color salmonLight = Color(0xFFFFE5DF); // lighter salmon
  static const Color mintLight = Color(0xFFD8F5E3); // lighter mint
  static const Color mauve = Color(0xFFE0B0D5); // pastel mauve
  static const Color teal = Color(0xFF5F9EA0); // dark teal green pastel
  static const Color cardLight = Color(0xFFFFFFFF); // white card for light mode
  
  // Dark Mode Colors
  static const Color backgroundDark = Color(0xFF1A1A2E); // deep navy dark
  static const Color cardDark = Color(0xFF252542); // dark card
  static const Color salmonDark = Color(0xFFE8998D); // muted salmon for dark
  static const Color mintDark = Color(0xFF7EC8A3); // muted mint for dark
  static const Color mauveDark = Color(0xFFC89EB8); // muted mauve for dark
  static const Color textDarkMode = Color(0xFFF5F5F5); // light text for dark
  static const Color textLightDark = Color(0xFFB0B0B0); // secondary text for dark
}

class AppTextStyles {
  static TextStyle get wordmark => GoogleFonts.ibmPlexSans(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
        color: Colors.white,
      );

  static TextStyle get headline => GoogleFonts.poppins(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.textDark,
      );

  static TextStyle get body => GoogleFonts.nunitoSans(
        fontSize: 17,
        height: 1.5,
        color: AppColors.textDark,
      );

  static TextStyle get hint => GoogleFonts.nunitoSans(
        fontSize: 16,
        color: AppColors.textLight,
      );
}

class AppTheme {
  static ThemeData lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white.withOpacity(0.10),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: AppTextStyles.wordmark,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Colors.white54, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: Colors.white54, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.25),
        hintStyle: AppTextStyles.hint.copyWith(color: Colors.white70),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.salmon,
          foregroundColor: Colors.white,
          elevation: 8,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
          shadowColor: AppColors.salmon.withOpacity(0.4),
        ),
      ),
      textTheme: TextTheme(
        headlineSmall: AppTextStyles.headline,
        bodyMedium: AppTextStyles.body,
      ),
    );
  }

  static ThemeData darkTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.salmonDark,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cardDark.withOpacity(0.85),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: AppTextStyles.wordmark.copyWith(color: AppColors.textDarkMode),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: AppColors.textLightDark.withOpacity(0.3), width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: AppColors.textLightDark.withOpacity(0.3), width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: const BorderSide(color: AppColors.salmonDark, width: 2),
        ),
        filled: true,
        fillColor: AppColors.cardDark.withOpacity(0.6),
        hintStyle: AppTextStyles.hint.copyWith(color: AppColors.textLightDark),
        labelStyle: TextStyle(color: AppColors.textLightDark),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.salmonDark,
          foregroundColor: Colors.white,
          elevation: 8,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
          shadowColor: AppColors.salmonDark.withOpacity(0.4),
        ),
      ),
      textTheme: TextTheme(
        headlineSmall: AppTextStyles.headline.copyWith(color: AppColors.textDarkMode),
        bodyMedium: AppTextStyles.body.copyWith(color: AppColors.textDarkMode),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
///  🌈 Gradient + Rotating Ashoka Chakra Background (Supports Dark/Light)
/// ---------------------------------------------------------------------------

class GradientBackground extends StatelessWidget {
  final Widget child;
  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.backgroundDark : const Color(0xFFFFDAD0);

    return Container(
      color: bgColor,
      child: Stack(
        children: [
          _RotatingAshokaChakra(isDark: isDark), // big, soft watermark
          child,
        ],
      ),
    );
  }
}

class _RotatingAshokaChakra extends StatefulWidget {
  final bool isDark;
  const _RotatingAshokaChakra({Key? key, this.isDark = false}) : super(key: key);

  @override
  State<_RotatingAshokaChakra> createState() => _RotatingAshokaChakraState();
}

class _RotatingAshokaChakraState extends State<_RotatingAshokaChakra>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // Slow, smooth rotation ~40s per full turn
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 40),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get screen size to make chakra cover 1/4 of screen (top-left quadrant)
    final screenSize = MediaQuery.of(context).size;
    final chakraSize = screenSize.width * 0.9; // Big enough to cover quarter of screen
    
    // Position so center is at top-left corner, chakra appears ABOVE app bar
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topLeft,
        child: Transform.translate(
          offset: Offset(-chakraSize * 0.35, -chakraSize * 0.35), // Show about 1/4 of chakra
          child: Opacity(
            opacity: widget.isDark ? 0.25 : 0.22,
            child: SizedBox(
              width: chakraSize,
              height: chakraSize,
              child: RotationTransition(
                turns: _controller,
                // Only apply color filter in dark mode to invert, light mode uses original image
                child: widget.isDark 
                    ? ColorFiltered(
                        colorFilter: const ColorFilter.matrix(<double>[
                          -1,  0,  0, 0, 255,
                           0, -1,  0, 0, 255,
                           0,  0, -1, 0, 255,
                           0,  0,  0, 1,   0,
                        ]),
                        child: Image.asset(
                          'assets/ashoka_chakra.png',
                          fit: BoxFit.contain,
                        ),
                      )
                    : Image.asset(
                        'assets/ashoka_chakra.png',
                        fit: BoxFit.contain,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
///  🌐 Simple Offline Localization (EN / HI / PA)
/// ---------------------------------------------------------------------------

class AppLanguageScope extends InheritedWidget {
  final String langCode;
  final void Function(String) setLanguage;

  const AppLanguageScope({
    super.key,
    required this.langCode,
    required this.setLanguage,
    required Widget child,
  }) : super(child: child);

  static AppLanguageScope of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppLanguageScope>();
    assert(scope != null,
        'No AppLanguageScope found above in the widget tree.');
    return scope!;
  }

  @override
  bool updateShouldNotify(covariant AppLanguageScope oldWidget) {
    return oldWidget.langCode != langCode;
  }
}

/// ---------------------------------------------------------------------------
///  🌙 Theme Mode Scope (Dark / Light)
/// ---------------------------------------------------------------------------

class AppThemeScope extends InheritedWidget {
  final bool isDarkMode;
  final void Function(bool) setDarkMode;

  const AppThemeScope({
    super.key,
    required this.isDarkMode,
    required this.setDarkMode,
    required Widget child,
  }) : super(child: child);

  static AppThemeScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppThemeScope>();
    assert(scope != null, 'No AppThemeScope found above in the widget tree.');
    return scope!;
  }

  @override
  bool updateShouldNotify(covariant AppThemeScope oldWidget) {
    return oldWidget.isDarkMode != isDarkMode;
  }
}

class AppLocalizations {
  static const Map<String, Map<String, String>> _values = {
    'en': {
      'app.title': 'Vidyarthi',
      'login.title': 'Welcome back',
      'login.subtitle':
          'Sign in to generate notes, scan PDFs and share via QR.',
      'login.email': 'Email',
      'login.password': 'Password',
      'login.button': 'Login',
      'login.guest': 'Continue as guest',
      'login.language': 'Language',
      'login.error.empty': 'Please enter both email and password.',
      'home.subtitle': 'What do you want to study today?',
      'home.chip.quick': 'Quick tools',
      'home.chip.multi': 'Multi-language',
      'home.card.notes': 'Generate Notes',
      'home.card.saved': 'Saved Notes',
      'home.card.math': 'Photomath',
      'home.card.timetable': 'Timetable',
      'home.card.scanqr': 'Scan QR',
      'home.card.scanpdf': 'Scan to PDF',
      'home.card.ebook': 'Get E-Book',
      'profile.title': 'Profile',
      'profile.name': 'Full Name',
      'profile.class': 'Class / Grade',
      'profile.school': 'School / Institute',
      'profile.language': 'App Language',
      'profile.save': 'Save details',
      'profile.changePhoto': 'Change photo',
    },
    'hi': {
      'app.title': 'विद्यार्थी',
      'login.title': 'वापस स्वागत है',
      'login.subtitle':
          'नोट्स बनाने, PDF स्कैन करने और QR से शेयर करने के लिए लॉगिन करें।',
      'login.email': 'ईमेल',
      'login.password': 'पासवर्ड',
      'login.button': 'लॉगिन',
      'login.guest': 'मेहमान के रूप में जारी रखें',
      'login.language': 'भाषा',
      'login.error.empty': 'कृपया ईमेल और पासवर्ड दोनों भरें।',
      'home.subtitle': 'आज क्या पढ़ना चाहते हैं?',
      'home.chip.quick': 'फास्ट टूल्स',
      'home.chip.multi': 'बहुभाषी',
      'home.card.notes': 'नोट्स बनाएं',
      'home.card.saved': 'सेव्ड नोट्स',
      'home.card.math': 'फोटोमैथ',
      'home.card.timetable': 'टाइमटेबल',
      'home.card.scanqr': 'QR स्कैन',
      'home.card.scanpdf': 'PDF स्कैन',
      'home.card.ebook': 'ई-बुक्स',
      'profile.title': 'प्रोफ़ाइल',
      'profile.name': 'पूरा नाम',
      'profile.class': 'कक्षा',
      'profile.school': 'स्कूल / संस्थान',
      'profile.language': 'ऐप भाषा',
      'profile.save': 'विवरण सेव करें',
      'profile.changePhoto': 'फोटो बदलें',
    },
    'pa': {
      'app.title': 'ਵਿਦਿਆਰਥੀ',
      'login.title': 'ਵਾਪਸ ਸੁਆਗਤ ਹੈ',
      'login.subtitle':
          'ਨੋਟ ਬਣਾਉਣ, PDF ਸਕੈਨ ਕਰਨ ਅਤੇ QR ਨਾਲ ਸਾਂਝਾ ਕਰਨ ਲਈ ਲੌਗਿਨ ਕਰੋ।',
      'login.email': 'ਈਮੇਲ',
      'login.password': 'ਪਾਸਵਰਡ',
      'login.button': 'ਲੌਗਿਨ',
      'login.guest': 'ਗੈਸਟ ਵਜੋਂ ਜਾਰੀ ਰੱਖੋ',
      'login.language': 'ਭਾਸ਼ਾ',
      'login.error.empty': 'ਕਿਰਪਾ ਕਰਕੇ ਈਮੇਲ ਅਤੇ ਪਾਸਵਰਡ ਦੋਵੇਂ ਭਰੋ।',
      'home.subtitle': 'ਅੱਜ ਕੀ ਪੜ੍ਹਣਾ ਚਾਹੁੰਦੇ ਹੋ?',
      'home.chip.quick': 'ਤੁਰੰਤ ਟੂਲ',
      'home.chip.multi': 'ਬਹੁ-ਭਾਸ਼ੀ',
      'home.card.notes': 'ਨੋਟ ਬਣਾਓ',
      'home.card.saved': 'ਸੇਵ ਕੀਤੇ ਨੋਟ',
      'home.card.math': 'ਫੋਟੋਮੈਥ',
      'home.card.timetable': 'ਟਾਈਮ ਟੇਬਲ',
      'home.card.scanqr': 'QR ਸਕੈਨ',
      'home.card.scanpdf': 'PDF ਸਕੈਨ',
      'home.card.ebook': 'ਈ-ਬੁੱਕ',
      'profile.title': 'ਪ੍ਰੋਫਾਈਲ',
      'profile.name': 'ਪੂਰਾ ਨਾਮ',
      'profile.class': 'ਕਲਾਸ / ਜਮਾਤ',
      'profile.school': 'ਸਕੂਲ / ਇੰਸਟੀਚਿਊਟ',
      'profile.language': 'ਐਪ ਭਾਸ਼ਾ',
      'profile.save': 'ਵੇਰਵੇ ਸੇਵ ਕਰੋ',
      'profile.changePhoto': 'ਫੋਟੋ ਬਦਲੋ',
    },
  };

  static String translate(String langCode, String key) {
    final langMap = _values[langCode] ?? _values['en']!;
    return langMap[key] ?? _values['en']![key] ?? key;
  }
}

// helper
String t(BuildContext context, String key) {
  final scope = AppLanguageScope.of(context);
  return AppLocalizations.translate(scope.langCode, key);
}

/// ---------------------------------------------------------------------------
///  🔌 Backend Config (same names as before)
/// ---------------------------------------------------------------------------

String backendUrl = dotenv.env['BACKEND_URL'] ?? "http://127.0.0.1:8000";
String notesApiUrl =
    dotenv.env['NOTES_API_URL'] ?? "$backendUrl/generate-note";

/// ---------------------------------------------------------------------------
///  🏁 main()
/// ---------------------------------------------------------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env").catchError((_) {});

  // optional: try ping
  try {
    final resp = await http
        .get(Uri.parse("$backendUrl/ping"))
        .timeout(const Duration(seconds: 2));
    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body);
      final serverIp = data["server_ip"];
      final serverPort = data["server_port"] ?? 8000;
      backendUrl = "http://$serverIp:$serverPort";
      notesApiUrl = "$backendUrl/generate-note";
    }
  } catch (_) {}

  runApp(const MyApp());
}

/// ---------------------------------------------------------------------------
///  🌱 Root with language and theme handling
/// ---------------------------------------------------------------------------

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String _langCode = 'en';
  bool _loadedLang = false;
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('language_code') ?? 'en';
    final darkMode = prefs.getBool('dark_mode') ?? false;
    setState(() {
      _langCode = code;
      _isDarkMode = darkMode;
      _loadedLang = true;
    });
  }

  Future<void> _setLanguage(String code) async {
    setState(() {
      _langCode = code;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', code);
  }

  Future<void> _setDarkMode(bool value) async {
    setState(() {
      _isDarkMode = value;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loadedLang) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return AppThemeScope(
      isDarkMode: _isDarkMode,
      setDarkMode: _setDarkMode,
      child: AppLanguageScope(
        langCode: _langCode,
        setLanguage: _setLanguage,
        child: MaterialApp(
          title: 'Vidyarthi',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: const SplashOrHome(),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
///  🚦 SplashOrHome
/// ---------------------------------------------------------------------------

class SplashOrHome extends StatefulWidget {
  const SplashOrHome({super.key});

  @override
  State<SplashOrHome> createState() => _SplashOrHomeState();
}

class _SplashOrHomeState extends State<SplashOrHome> {
  bool _loading = true;
  bool _guest = false;
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkPrefs();
  }

  Future<void> _checkPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final guest = prefs.getBool('guest') ?? false;

    setState(() {
      _loggedIn = token != null;
      _guest = guest;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_loggedIn || _guest) {
      return const GradientBackground(child: HomeScreenWrapper());
    } else {
      return const GradientBackground(child: LoginScreen());
    }
  }
}
