# Firebase Kurulum Talimatları

## ✅ Yapılan Değişiklikler

1. ✅ `android/build.gradle.kts` - Google Services plugin eklendi
2. ✅ `android/app/build.gradle.kts` - Google Services plugin uygulandı ve Firebase dependencies eklendi
3. ✅ `AndroidManifest.xml` - Internet ve bildirim izinleri eklendi

## 📋 Yapmanız Gerekenler

### 1. Firebase Console'da Proje Oluşturun

1. **Firebase Console'a gidin:**
   - https://console.firebase.google.com/
   - Google hesabınızla giriş yapın

2. **Yeni Proje Oluşturun:**
   - "Add project" veya "Proje ekle" butonuna tıklayın
   - Proje adını girin (örn: "Voca App")
   - Google Analytics'i isteğe bağlı olarak etkinleştirebilirsiniz
   - "Create project" butonuna tıklayın

### 2. Android Uygulaması Ekleyin

1. **Firebase Console'da:**
   - Projenizi seçin
   - Ana sayfada Android ikonuna tıklayın (veya Project Settings > Your apps > Add app > Android)

2. **Uygulama Bilgilerini Girin:**
   - **Android package name:** `com.example.voca`
     - ⚠️ Bu package name, `android/app/build.gradle.kts` dosyasındaki `applicationId` ile aynı olmalıdır!
   - **App nickname (optional):** Voca Android
   - **Debug signing certificate SHA-1 (optional):** Şimdilik boş bırakabilirsiniz

3. **"Register app" butonuna tıklayın**

### 3. google-services.json Dosyasını İndirin

1. **Firebase Console'da:**
   - "Download google-services.json" butonuna tıklayın
   - Dosya bilgisayarınıza indirilecek

2. **Dosyayı Projeye Ekleyin:**
   ```
   android/app/google-services.json
   ```
   
   ⚠️ **ÖNEMLİ:** Dosyayı `android/app/` klasörüne koyun, `android/` klasörüne değil!

### 4. Projeyi Yeniden Derleyin

```bash
flutter clean
flutter pub get
flutter pub get
```

## 🔍 Kontrol Listesi

- [ ] Firebase Console'da proje oluşturuldu
- [ ] Android uygulaması eklendi (package name: `com.example.voca`)
- [ ] `google-services.json` dosyası `android/app/` klasörüne eklendi
- [ ] `flutter clean` çalıştırıldı
- [ ] `flutter pub get` çalıştırıldı
- [ ] Uygulama başarıyla çalıştırıldı

## 🐛 Sorun Giderme

### "google-services.json bulunamadı" hatası

- Dosyanın `android/app/google-services.json` konumunda olduğundan emin olun
- Dosya adının tam olarak `google-services.json` olduğundan emin olun (büyük/küçük harf duyarlı)

### "Package name uyuşmazlığı" hatası

- Firebase Console'daki package name ile `android/app/build.gradle.kts` dosyasındaki `applicationId` aynı olmalı
- Şu anda: `com.example.voca`

### Build hatası

```bash
flutter clean
cd android
./gradlew clean
cd ..
flutter pub get
flutter run
```

## 📱 Test Etme

Uygulama çalıştıktan sonra:

1. **Login yapın**
2. **Console loglarını kontrol edin:**
   - `✅ FCM Token alındı: ...` mesajını görmelisiniz
   - `✅ FCM Token başarıyla kaydedildi` mesajını görmelisiniz

3. **Backend'i kontrol edin:**
   - `/api/auth/device-token` endpoint'ine istek geldi mi?
   - Token veritabanına kaydedildi mi?

## 🎯 Sonuç

Firebase kurulumu tamamlandıktan sonra:
- ✅ FCM token'ları otomatik olarak alınacak
- ✅ Token'lar backend'e kaydedilecek
- ✅ Push notification'lar gönderilebilecek

## 📚 Kaynaklar

- [Firebase Console](https://console.firebase.google.com/)
- [Firebase Android Setup](https://firebase.google.com/docs/android/setup)
- [FCM Flutter Documentation](https://firebase.flutter.dev/docs/messaging/overview)


