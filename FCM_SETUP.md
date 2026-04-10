# FCM Token Kurulum Kılavuzu

## 📋 Özet

FCM (Firebase Cloud Messaging) token kaydı entegrasyonu tamamlandı. Kullanıcılar uygulamaya giriş yaptığında FCM token'ları otomatik olarak backend'e kaydediliyor.

## ✅ Yapılan Değişiklikler

### 1. **Paket Eklendi**
- `firebase_messaging: ^15.1.3` - `pubspec.yaml`'a eklendi

### 2. **FCM Service Oluşturuldu**
- 📁 `lib/services/fcm_service.dart` - FCM token yönetimi için servis

### 3. **API Endpoint Eklendi**
- `POST /api/auth/device-token` - Token kaydetme endpoint'i

### 4. **Otomatik Token Kaydı**
- ✅ Login başarılı olduğunda token kaydediliyor
- ✅ Profil sayfası açıldığında token kontrol ediliyor
- ✅ Token yenilendiğinde otomatik güncelleniyor

## 🔧 Firebase Kurulumu

### Android Kurulumu

1. **Firebase Console'a gidin**
   - https://console.firebase.google.com/
   - Projenizi seçin veya yeni proje oluşturun

2. **Android Uygulaması Ekleyin**
   - Project Settings > Your apps > Add app > Android
   - Package name: `com.example.voca` (kendi package name'iniz)
   - `google-services.json` dosyasını indirin

3. **google-services.json Yerleştirin**
   ```
   android/app/google-services.json
   ```

4. **build.gradle Dosyalarını Güncelleyin**

   **android/build.gradle:**
   ```gradle
   buildscript {
       dependencies {
           classpath 'com.google.gms:google-services:4.4.0'
       }
   }
   ```

   **android/app/build.gradle:**
   ```gradle
   apply plugin: 'com.google.gms.google-services'
   
   dependencies {
       implementation platform('com.google.firebase:firebase-bom:32.7.0')
       implementation 'com.google.firebase:firebase-messaging'
   }
   ```

### iOS Kurulumu

1. **Firebase Console'da iOS Uygulaması Ekleyin**
   - Project Settings > Your apps > Add app > iOS
   - Bundle ID: iOS bundle ID'nizi girin
   - `GoogleService-Info.plist` dosyasını indirin

2. **GoogleService-Info.plist Yerleştirin**
   ```
   ios/Runner/GoogleService-Info.plist
   ```

3. **Podfile Güncellemesi**
   ```ruby
   platform :ios, '12.0'
   ```

4. **Pod Install**
   ```bash
   cd ios
   pod install
   ```

## 📱 Kullanım

### Otomatik Çalışma

FCM token kaydı **otomatik** olarak çalışır:

1. **Login Sonrası:**
   - Kullanıcı başarıyla giriş yaptığında
   - FCM token alınır ve API'ye kaydedilir

2. **Profil Sayfası Açıldığında:**
   - Auth token varsa FCM token kontrol edilir
   - Token yoksa alınır ve kaydedilir
   - Token varsa API'ye gönderilir

3. **Token Yenilendiğinde:**
   - Firebase otomatik olarak yeni token üretir
   - Yeni token otomatik olarak API'ye kaydedilir

### Manuel Kullanım

```dart
import 'services/fcm_service.dart';

// Token al
String? token = await FCMService.getToken();

// Token'ı API'ye kaydet
bool success = await FCMService.saveTokenToServer(token);

// Token al ve kaydet (tek seferde)
bool success = await FCMService.initializeAndSaveToken();
```

## 🔍 API İsteği Formatı

### Request
```http
POST /api/auth/device-token
Authorization: Bearer <auth_token>
Content-Type: application/json

{
  "fcmToken": "dGhpcyBpcyBhIGZha2UgdG9rZW4..."
}
```

### Response (Başarılı)
```json
{
  "result": true,
  "message": "Token başarıyla kaydedildi"
}
```

## 🐛 Sorun Giderme

### Token Alınamıyor

1. **Firebase kurulumunu kontrol edin**
   - `google-services.json` (Android) veya `GoogleService-Info.plist` (iOS) doğru yerde mi?
   - Package name/Bundle ID eşleşiyor mu?

2. **İzinler**
   - Android: `AndroidManifest.xml`'de internet izni var mı?
   - iOS: `Info.plist`'te gerekli izinler var mı?

3. **Build.gradle**
   - Google Services plugin eklendi mi?
   - Firebase BOM eklendi mi?

### Token API'ye Kaydedilmiyor

1. **Auth Token Kontrolü**
   ```dart
   final prefs = await SharedPreferences.getInstance();
   final token = prefs.getString('auth_token');
   print('Auth Token: $token');
   ```

2. **Network Logs**
   - API isteği gidiyor mu?
   - Response status code nedir?
   - Backend loglarını kontrol edin

3. **Console Logs**
   - Flutter console'da FCM loglarını kontrol edin
   - `✅ FCM Token alındı` mesajını görüyor musunuz?

## 📝 Test Etme

1. **Uygulamayı çalıştırın**
   ```bash
   flutter run
   ```

2. **Login yapın**
   - Console'da şu mesajları görmelisiniz:
     - `✅ FCM Token alındı: ...`
     - `✅ FCM Token başarıyla kaydedildi`

3. **Backend'i kontrol edin**
   - `/api/auth/device-token` endpoint'ine istek geldi mi?
   - Token veritabanına kaydedildi mi?

## 🚀 Sonraki Adımlar

- [ ] Firebase Console'da proje oluşturun
- [ ] Android/iOS uygulamasını ekleyin
- [ ] `google-services.json` / `GoogleService-Info.plist` dosyalarını ekleyin
- [ ] Build.gradle dosyalarını güncelleyin
- [ ] `flutter pub get` çalıştırın
- [ ] Uygulamayı test edin

## 📚 Kaynaklar

- [Firebase Messaging Flutter](https://firebase.flutter.dev/docs/messaging/overview)
- [Firebase Console](https://console.firebase.google.com/)
- [FCM Setup Guide](https://firebase.google.com/docs/cloud-messaging/flutter/client)




