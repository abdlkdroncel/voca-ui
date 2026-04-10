# API Yapılandırma Talimatları

## 1. API URL'ini Ayarlama

`lib/config/api_config.dart` dosyasını açın ve `baseUrl`'i kendi backend URL'iniz ile değiştirin:

```dart
class ApiConfig {
  static const String baseUrl = 'https://your-backend-url.com'; // Kendi URL'inizi yazın
  // ...
}
```

## 2. API Endpoint Detayları

### POST /api/user-settings/save

**Gönderilen Veri (Request Body):**
```json
{
  "userId": "string",
  "englishLevel": "A1" | "A2" | "B1" | "B2" | "C1" | "C2",
  "notificationsEnabled": true | false,
  "notificationStart": "09:00",  // HH:MM formatında
  "notificationEnd": "21:00",     // HH:MM formatında
  "notificationInterval": 3       // 1-10 arası günlük hatırlatma sayısı
}
```

**Başarılı Yanıt:**
- Status Code: 200 veya 201
- Body: (İsteğe bağlı) Başarı mesajı

**Hata Yanıtı:**
- Status Code: 400, 401, 500, vb.
- Body: (İsteğe bağlı) Hata mesajı

## 3. User ID Yönetimi

Uygulama, `userId`'yi **SharedPreferences**'dan `user_id` anahtarıyla alır.

Login işleminden sonra userId'yi şu şekilde kaydedin:

```dart
final prefs = await SharedPreferences.getInstance();
await prefs.setString('user_id', 'kullanıcının_id_değeri');
```

## 4. Örnek Backend API Yanıtı

### Başarılı Yanıt (200 OK):
```json
{
  "success": true,
  "message": "Ayarlar başarıyla kaydedildi"
}
```

### Hata Yanıtı (400 Bad Request):
```json
{
  "success": false,
  "message": "Geçersiz veri formatı",
  "errors": {
    "englishLevel": "Geçersiz seviye"
  }
}
```

## 5. Test Etme

1. API URL'inizi `lib/config/api_config.dart` dosyasında ayarlayın
2. Login yaparak `user_id`'nin kaydedildiğinden emin olun
3. Ayarlar sayfasından ayarları değiştirin ve kaydedin
4. Backend loglarınızı kontrol edin

## 6. Offline Destek

Uygulama, API isteği başarısız olsa bile ayarları local'de (SharedPreferences) saklar.
Bu sayede kullanıcı deneyimi kesintisiz devam eder.

## 7. Hata Yönetimi

Aşağıdaki durumlar kullanıcıya bildirim (SnackBar) ile gösterilir:

- ✅ Başarılı kaydetme (yeşil)
- ❌ User ID bulunamama hatası (kırmızı)
- ❌ API sunucu hatası (kırmızı)
- ❌ Network hatası (kırmızı)







