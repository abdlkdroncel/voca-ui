# User ID Yönetimi - Kullanım Kılavuzu

## 📋 Özet

Artık login ve signup işlemlerinde kullanıcının `userId` değeri otomatik olarak kaydediliyor ve settings sayfasında API'ye istek atarken kullanılıyor.

## 🔧 Yapılan Değişiklikler

### 1. Login Page (`lib/login_page.dart`)
- ✅ API'den dönen `userId` değeri SharedPreferences'a kaydediliyor
- ✅ Farklı API response formatları destekleniyor:
  - `data['userId']`
  - `data['id']`
  - `data['user']['id']`
  - `data['message']['userId']`

### 2. Signup Page (`lib/signup_page.dart`)
- ✅ Kayıt sonrası API'den dönen `userId` kaydediliyor
- ✅ Benzer format desteği

### 3. Settings Page (`lib/settings_page.dart`)
- ✅ Kaydedilmiş `userId`'yi SharedPreferences'dan alıyor
- ✅ API'ye gönderirken `userId` parametresi ekleniyor
- ✅ UserId bulunamazsa kullanıcıya hata mesajı gösteriliyor

## 🎯 Backend API Response Formatları

### Login/Signup başarılı yanıt örnekleri:

#### Format 1 (Basit):
```json
{
  "userId": "12345",
  "token": "abc123...",
  "message": "Giriş başarılı"
}
```

#### Format 2 (Nested User):
```json
{
  "user": {
    "id": "12345",
    "email": "user@example.com"
  },
  "token": "abc123..."
}
```

#### Format 3 (Direct ID):
```json
{
  "id": "12345",
  "token": "abc123..."
}
```

#### Format 4 (Message içinde):
```json
{
  "message": {
    "userId": "12345",
    "token": "abc123..."
  }
}
```

## ✅ Test Adımları

1. **Uygulamayı başlatın**
   ```bash
   flutter run
   ```

2. **Login yapın veya kayıt olun**
   - Backend'den userId dönmelidir

3. **Settings sayfasına gidin**
   - Ayarları değiştirin
   - "Kaydet" butonuna basın

4. **Kontrol edin:**
   - Eğer userId yoksa: "Kullanıcı bilgisi bulunamadı" hatası
   - Eğer userId varsa: API'ye istek gönderilir

## 🐛 Hata Ayıklama

### "Kullanıcı bilgisi bulunamadı" hatası alıyorsanız:

1. **Backend yanıtını kontrol edin:**
   ```dart
   // Login sonrası console'da görmek için:
   print('Response body: ${response.body}');
   ```

2. **SharedPreferences'ı kontrol edin:**
   ```dart
   final prefs = await SharedPreferences.getInstance();
   final userId = prefs.getString('user_id');
   print('Saved userId: $userId');
   ```

3. **Backend response formatını düzenleyin:**
   - Backend'inizden dönen `userId` alanını tespit edin
   - Gerekirse login_page.dart'taki userId parsing kodunu güncelleyin

### Backend'iniz farklı bir alan adı kullanıyorsa:

Örneğin `user_id` veya `uid` gibi:

```dart
// login_page.dart içinde, satır 90 civarı:
if (data['user_id'] != null) {  // 'userId' yerine 'user_id'
  userId = data['user_id'].toString();
}
```

## 📝 Örnek API İsteği (Settings Save)

```bash
POST http://10.0.2.2:8080/api/user-settings/save
Content-Type: application/json

{
  "userId": "12345",
  "englishLevel": "B1",
  "notificationsEnabled": true,
  "notificationStart": "09:00",
  "notificationEnd": "21:00",
  "notificationInterval": 3
}
```

## 🔐 Güvenlik Notu

UserId, SharedPreferences'da **düz metin** olarak saklanıyor. Daha güvenli bir yaklaşım için:
- Encrypted SharedPreferences kullanabilirsiniz
- Backend'de her istekte token doğrulaması yapılmalıdır
- UserId, token'dan çıkarılabilir (JWT gibi)

## 🚀 Sonraki Adımlar

- [ ] Backend'inizin döndüğü userId formatını kontrol edin
- [ ] Test kullanıcısı ile login/signup yapın
- [ ] Settings'de ayar kaydetmeyi test edin
- [ ] Backend loglarında POST isteğini görün

