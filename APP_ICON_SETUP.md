# Uygulama İkonu Kurulum Talimatları

## 📋 Adımlar

### 1. İkon Görselini Hazırlayın

Gönderdiğiniz kitap ikonu görselini şu özelliklere sahip olacak şekilde hazırlayın:
- **Format:** PNG
- **Boyut:** En az 1024x1024 piksel (daha büyük olabilir)
- **Arka plan:** Şeffaf (transparent) veya düz renk
- **İsim:** `app_icon.png`

### 2. Görseli Assets Klasörüne Ekleyin

Görseli şu konuma koyun:
```
assets/images/app_icon.png
```

**Önemli:** 
- Dosya adı tam olarak `app_icon.png` olmalı
- Dosya `assets/images/` klasöründe olmalı

### 3. Paketleri Yükleyin

Terminal'de şu komutu çalıştırın:
```bash
flutter pub get
```

### 4. İkonları Oluşturun

Terminal'de şu komutu çalıştırın:
```bash
flutter pub run flutter_launcher_icons
```

Bu komut:
- Android için tüm boyutlarda ikonlar oluşturur
- iOS için ikon seti oluşturur
- Web, Windows ve macOS için de ikonlar oluşturur

### 5. Uygulamayı Yeniden Derleyin

```bash
flutter clean
flutter pub get
flutter run
```

## ✅ Kontrol

İkonlar başarıyla oluşturulduysa:
- Android: `android/app/src/main/res/mipmap-*/ic_launcher.png` dosyaları güncellenmiş olmalı
- iOS: `ios/Runner/Assets.xcassets/AppIcon.appiconset/` klasöründe yeni ikonlar olmalı

## 🎨 İkon Özellikleri

- **Android:** Tüm mipmap klasörlerinde (mdpi, hdpi, xhdpi, xxhdpi, xxxhdpi) otomatik oluşturulur
- **iOS:** Tüm gerekli boyutlarda otomatik oluşturulur
- **Web:** Favicon ve PWA ikonları oluşturulur
- **Windows & macOS:** Platform ikonları oluşturulur

## 🐛 Sorun Giderme

### "image_path not found" hatası
- Dosyanın `assets/images/app_icon.png` konumunda olduğundan emin olun
- Dosya adının tam olarak `app_icon.png` olduğundan emin olun

### İkonlar görünmüyor
- `flutter clean` çalıştırın
- Uygulamayı tamamen kapatıp yeniden açın
- Cihazı yeniden başlatın (bazen gerekli)

### İkonlar bozuk görünüyor
- Görselin en az 1024x1024 piksel olduğundan emin olun
- Görselin PNG formatında olduğundan emin olun
- Görselin şeffaf arka planlı olduğundan emin olun

## 📝 Notlar

- İkon değişikliği için her seferinde `flutter pub run flutter_launcher_icons` komutunu çalıştırmanız gerekir
- İkonları değiştirdikten sonra `flutter clean` yapmanız önerilir
- Android'de ikonlar bazen cache'lenir, cihazı yeniden başlatmak gerekebilir

