import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'signup_page.dart';
import 'profil_page.dart';
import 'welcome_page.dart';
import 'login_page.dart';
import 'settings_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'services/fcm_service.dart';
import 'config/api_config.dart';

// Background message handler - top level function olmalı
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await FCMService.backgroundMessageHandler(message);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // API Config'i göster
  ApiConfig.printCurrentConfig();
  
  // Firebase'i başlat
  try {
    await Firebase.initializeApp();
    print('✅ Firebase başarıyla başlatıldı');
  } catch (e) {
    print('❌ Firebase başlatılamadı: $e');
    print('⚠️ google-services.json dosyasını kontrol edin');
  }
  
  // Background message handler'ı kaydet
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  
  // FCM token yenileme listener'ını başlat
  FCMService.setupTokenRefreshListener();
  
  // Foreground message handler'ı kur
  FCMService.setupForegroundMessageHandler();
  
  runApp(MyApp());
}

/// Uygulama açılışında oturum kontrolü yapar: token varsa anasayfa, yoksa karşılama sayfası.
class _AuthCheckPage extends StatefulWidget {
  @override
  State<_AuthCheckPage> createState() => _AuthCheckPageState();
}

class _AuthCheckPageState extends State<_AuthCheckPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveRoute());
  }

  Future<void> _resolveRoute() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final isLoggedIn = token != null && token.isNotEmpty;
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      isLoggedIn ? '/home' : '/welcome',
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE94560),
              Color(0xFFF38BA8),
              Color(0xFFA8DADC),
            ],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              SizedBox(height: 20),
              Text(
                'Yükleniyor...',
                style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF2F3D40);
    final ThemeData base = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: primaryColor, primary: primaryColor),
      useMaterial3: false,
    );
    return MaterialApp(
      title: 'Voca - Kelime Ezberleme',
      theme: base.copyWith(
        textTheme: GoogleFonts.poppinsTextTheme(base.textTheme),
        primaryTextTheme: GoogleFonts.poppinsTextTheme(base.primaryTextTheme),
        scaffoldBackgroundColor: const Color(0xFFE9F0FB),
        appBarTheme: AppBarTheme(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
            elevation: 0,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade50,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade300, width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.red, width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.red, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => _AuthCheckPage(),
        '/welcome': (context) => WelcomePage(),
        '/signup': (context) => SignupPage(),
        '/login': (context) => LoginPage(),
        '/home': (context) => ProfilPage(),
        '/settings': (context) => SettingsPage(),
      },
    );
  }
}
