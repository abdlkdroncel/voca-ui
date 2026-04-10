import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config/api_config.dart';

class FCMService {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static String? _currentToken;
  static bool _isInitialized = false;

  /// Firebase Messaging'i başlat
  static Future<void> _initialize() async {
    if (_isInitialized) return;
    
    try {
      // Firebase Messaging zaten başlatılmış
      _isInitialized = true;
      print('✅ Firebase Messaging başlatıldı');
    } catch (e) {
      print('❌ Firebase Messaging başlatılamadı: $e');
      rethrow;
    }
  }

  /// FCM token'ı al ve kaydet
  static Future<String?> getToken() async {
    try {
      await _initialize();

      // Notification izni iste
      NotificationSettings settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        // Token'ı al
        String? token = await _firebaseMessaging.getToken();
        _currentToken = token;
        
        if (token != null) {
          // Token'ı local'e kaydet
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('fcm_token', token);
          print('✅ FCM Token alındı: ${token.substring(0, 20)}...');
        } else {
          print('⚠️ FCM Token null döndü');
        }
        
        return token;
      } else {
        print('⚠️ FCM bildirim izni verilmedi. Durum: ${settings.authorizationStatus}');
        return null;
      }
    } catch (e) {
      print('❌ FCM Token alınırken hata: $e');
      return null;
    }
  }

  /// Token'ı API'ye kaydet
  static Future<bool> saveTokenToServer(String? token) async {
    if (token == null || token.isEmpty) {
      print('⚠️ FCM Token boş, kayıt edilemedi');
      return false;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final authToken = prefs.getString('auth_token');

      if (authToken == null || authToken.isEmpty) {
        print('⚠️ Auth token bulunamadı, FCM token kaydedilemedi');
        return false;
      }

      final url = ApiConfig.getFullUrl(ApiConfig.saveDeviceToken);
      final requestBody = {
        'fcmToken': token,
      };

      print('🔄 FCM Token API\'ye gönderiliyor...');
      print('   URL: $url');
      print('   Token (ilk 20 karakter): ${token.substring(0, token.length > 20 ? 20 : token.length)}...');

      final headers = <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $authToken',
      };

      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: json.encode(requestBody),
      );

      print('📡 API Response:');
      print('   Status Code: ${response.statusCode}');
      print('   Body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        print('✅ FCM Token başarıyla kaydedildi');
        return true;
      } else if (response.statusCode == 401) {
        print('❌ Yetkilendirme hatası (401). Auth token geçersiz olabilir.');
        return false;
      } else if (response.statusCode == 403) {
        print('❌ Erişim reddedildi (403). Token yetkisi yetersiz olabilir.');
        return false;
      } else {
        print('❌ FCM Token kaydedilemedi: ${response.statusCode}');
        print('   Response: ${response.body}');
        return false;
      }
    } catch (e, stackTrace) {
      print('❌ FCM Token kaydedilirken hata: $e');
      print('   Stack trace: $stackTrace');
      return false;
    }
  }

  /// Token'ı al ve API'ye kaydet (tek seferde)
  static Future<bool> initializeAndSaveToken() async {
    print('🚀 FCM Token başlatılıyor ve kaydediliyor...');
    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      print('✅ Token alındı, API\'ye kaydediliyor...');
      return await saveTokenToServer(token);
    } else {
      print('❌ Token alınamadı, kayıt edilemedi');
      return false;
    }
  }

  /// Token yenilendiğinde çağrılacak callback
  static void setupTokenRefreshListener() {
    _initialize().then((_) {
      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        print('🔄 FCM Token yenilendi: ${newToken.substring(0, 20)}...');
        _currentToken = newToken;
        // Yeni token'ı kaydet
        SharedPreferences.getInstance().then((prefs) async {
          await prefs.setString('fcm_token', newToken);
          await saveTokenToServer(newToken);
        });
      });
      print('✅ FCM Token refresh listener kuruldu');
    }).catchError((e) {
      print('❌ Token refresh listener kurulamadı: $e');
    });
  }

  /// Background message handler (isteğe bağlı)
  /// Bu fonksiyon main.dart'ta tanımlanmalı
  static Future<void> backgroundMessageHandler(RemoteMessage message) async {
    print('📨 Background mesaj alındı: ${message.messageId}');
    print('   Başlık: ${message.notification?.title}');
    print('   İçerik: ${message.notification?.body}');
  }

  /// Foreground message handler kurulumu
  static void setupForegroundMessageHandler() {
    _initialize().then((_) {
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print('📨 Foreground mesaj alındı: ${message.messageId}');
        print('   Başlık: ${message.notification?.title}');
        print('   İçerik: ${message.notification?.body}');
        // Burada bildirim gösterilebilir
      });
      print('✅ Foreground message handler kuruldu');
    });
  }

  /// Mevcut token'ı döndür
  static String? getCurrentToken() {
    return _currentToken;
  }

  /// Debug: Tüm FCM durumunu kontrol et
  static Future<void> debugFCMStatus() async {
    print('\n🔍 === FCM DEBUG BİLGİLERİ ===');
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final authToken = prefs.getString('auth_token');
      final savedFcmToken = prefs.getString('fcm_token');
      
      print('📱 Auth Token: ${authToken != null ? "✅ Var (${authToken.substring(0, 20)}...)" : "❌ Yok"}');
      print('📱 Saved FCM Token: ${savedFcmToken != null ? "✅ Var (${savedFcmToken.substring(0, 20)}...)" : "❌ Yok"}');
      print('📱 Current FCM Token: ${_currentToken != null ? "✅ Var (${_currentToken!.substring(0, 20)}...)" : "❌ Yok"}');
      print('📱 Firebase Initialized: ${_isInitialized ? "✅ Evet" : "❌ Hayır"}');
      
      // Yeni token almayı dene
      print('\n🔄 Yeni token alınıyor...');
      final newToken = await getToken();
      print('📱 Yeni Token: ${newToken != null ? "✅ Alındı (${newToken.substring(0, 20)}...)" : "❌ Alınamadı"}');
      
      // API'ye kaydetmeyi dene
      if (newToken != null && authToken != null) {
        print('\n🔄 API\'ye kaydediliyor...');
        final saved = await saveTokenToServer(newToken);
        print('📱 Kayıt Sonucu: ${saved ? "✅ Başarılı" : "❌ Başarısız"}');
      } else {
        print('\n⚠️ Token veya Auth token eksik, API\'ye kaydedilemedi');
      }
      
      print('🔍 === DEBUG BİTİŞİ ===\n');
    } catch (e, stackTrace) {
      print('❌ Debug sırasında hata: $e');
      print('   Stack: $stackTrace');
    }
  }
}

