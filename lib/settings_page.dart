import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'config/api_config.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _notificationsEnabled = true;
  int _dailyReminders = 3;
  TimeOfDay _firstReminderTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _lastReminderTime = const TimeOfDay(hour: 21, minute: 0);
  String _selectedEnglishLevel = 'A1';
  bool _isLoading = true;
  bool _isSaving = false;

  final List<String> _englishLevels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.8, curve: Curves.easeOut),
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
    ));

    _animationController.forward();
    _loadSettings();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      final token = prefs.getString('auth_token');

      if (userId == null || userId.isEmpty) {
        // UserId yoksa local'den yükle
        _loadSettingsFromLocal(prefs);
        return;
      }

      // API'den ayarları çek
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(
        Uri.parse(ApiConfig.getUserSettingsUrl(userId)),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        // Backend response formatı: {result, message, responseObject, messageType}
        if (data['result'] == true && data['responseObject'] != null) {
          final settings = data['responseObject'];
          
          setState(() {
            _selectedEnglishLevel = settings['englishLevel']?.toString() ?? 'A1';
            _notificationsEnabled = settings['notificationsEnabled'] as bool? ?? true;
            _dailyReminders = settings['notificationInterval'] as int? ?? 3;
            
            // Saat bilgilerini parse et (HH:MM formatında geliyor)
            if (settings['notificationStart'] != null) {
              final startParts = settings['notificationStart'].toString().split(':');
              if (startParts.length == 2) {
                _firstReminderTime = TimeOfDay(
                  hour: int.tryParse(startParts[0]) ?? 9,
                  minute: int.tryParse(startParts[1]) ?? 0,
                );
              }
            }
            
            if (settings['notificationEnd'] != null) {
              final endParts = settings['notificationEnd'].toString().split(':');
              if (endParts.length == 2) {
                _lastReminderTime = TimeOfDay(
                  hour: int.tryParse(endParts[0]) ?? 21,
                  minute: int.tryParse(endParts[1]) ?? 0,
                );
              }
            }
            
            _isLoading = false;
          });

          // Local'e de kaydet
          await prefs.setString('english_level', _selectedEnglishLevel);
          await prefs.setBool('notifications_enabled', _notificationsEnabled);
          await prefs.setInt('daily_reminders', _dailyReminders);
          await prefs.setInt('first_reminder_hour', _firstReminderTime.hour);
          await prefs.setInt('first_reminder_minute', _firstReminderTime.minute);
          await prefs.setInt('last_reminder_hour', _lastReminderTime.hour);
          await prefs.setInt('last_reminder_minute', _lastReminderTime.minute);
          
          print('✅ Ayarlar API\'den yüklendi: Level=$_selectedEnglishLevel, Notifications=$_notificationsEnabled');
        } else {
          // API'de ayar yoksa local'den yükle
          _loadSettingsFromLocal(prefs);
        }
      } else {
        // API hatası, local'den yükle
        print('⚠️ API hatası (${response.statusCode}), local ayarlar kullanılıyor');
        _loadSettingsFromLocal(prefs);
      }
    } catch (e) {
      print('❌ Ayarlar yüklenirken hata: $e');
      // Hata durumunda local'den yükle
      try {
        final prefs = await SharedPreferences.getInstance();
        _loadSettingsFromLocal(prefs);
      } catch (_) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _loadSettingsFromLocal(SharedPreferences prefs) {
    setState(() {
      _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
      _dailyReminders = prefs.getInt('daily_reminders') ?? 3;
      
      final firstHour = prefs.getInt('first_reminder_hour') ?? 9;
      final firstMinute = prefs.getInt('first_reminder_minute') ?? 0;
      _firstReminderTime = TimeOfDay(hour: firstHour, minute: firstMinute);
      
      final lastHour = prefs.getInt('last_reminder_hour') ?? 21;
      final lastMinute = prefs.getInt('last_reminder_minute') ?? 0;
      _lastReminderTime = TimeOfDay(hour: lastHour, minute: lastMinute);
      
      _selectedEnglishLevel = prefs.getString('english_level') ?? 'A1';
      _isLoading = false;
    });
  }

  Future<void> _saveSettings() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      
      // userId ve token'ı SharedPreferences'dan al
      final userId = prefs.getString('user_id');
      final token = prefs.getString('auth_token');
      
      if (userId == null || userId.isEmpty) {
        if (mounted) {
          _showSnackBar('Kullanıcı bilgisi bulunamadı. Lütfen tekrar giriş yapın.', isError: true);
        }
        return;
      }

      // Saat bilgilerini HH:MM formatında hazırla
      final notificationStart = _formatTime(_firstReminderTime);
      final notificationEnd = _formatTime(_lastReminderTime);

      // API'ye gönderilecek veri
      final requestBody = {
        'userId': int.tryParse(userId) ?? userId, // Long için int'e çevir
        'englishLevel': _selectedEnglishLevel,
        'notificationsEnabled': _notificationsEnabled,
        'notificationStart': notificationStart,
        'notificationEnd': notificationEnd,
        'notificationInterval': _dailyReminders,
      };

      // Headers - Token varsa ekle
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      // API isteği
      final response = await http.post(
        Uri.parse(ApiConfig.getFullUrl(ApiConfig.saveUserSettings)),
        headers: headers,
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Başarılı - Local'e de kaydet
        await prefs.setBool('notifications_enabled', _notificationsEnabled);
        await prefs.setInt('daily_reminders', _dailyReminders);
        await prefs.setInt('first_reminder_hour', _firstReminderTime.hour);
        await prefs.setInt('first_reminder_minute', _firstReminderTime.minute);
        await prefs.setInt('last_reminder_hour', _lastReminderTime.hour);
        await prefs.setInt('last_reminder_minute', _lastReminderTime.minute);
        await prefs.setString('english_level', _selectedEnglishLevel);

        if (mounted) {
          _showSnackBar('Ayarlar başarıyla kaydedildi', isError: false);
        }
      } else if (response.statusCode == 403) {
        // Yetkilendirme hatası
        if (mounted) {
          _showSnackBar('Yetkilendirme hatası. Lütfen tekrar giriş yapın.', isError: true);
        }
      } else if (response.statusCode == 401) {
        // Token geçersiz
        if (mounted) {
          _showSnackBar('Oturum süresi dolmuş. Lütfen tekrar giriş yapın.', isError: true);
        }
      } else {
        // Diğer API hataları
        if (mounted) {
          _showSnackBar('Sunucu hatası (${response.statusCode}): ${response.body}', isError: true);
        }
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Ayarlar kaydedilirken hata oluştu: $e', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isError
                      ? [Colors.red.shade700, Colors.red.shade600]
                      : [const Color(0xFFE94560), const Color(0xFFF38BA8)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isError ? Icons.error_outline : Icons.check_circle,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade900 : const Color(0xFF2F3D40),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _selectFirstTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _firstReminderTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: Color(0xFFE94560),
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: Color(0xFF2F3D40),
              ),
            ),
            child: child!,
          ),
        );
      },
    );
    if (picked != null && picked != _firstReminderTime) {
      setState(() {
        _firstReminderTime = picked;
      });
    }
  }

  Future<void> _selectLastTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _lastReminderTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: Theme(
            data: Theme.of(context).copyWith(
              colorScheme: const ColorScheme.light(
                primary: Color(0xFFE94560),
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: Color(0xFF2F3D40),
              ),
            ),
            child: child!,
          ),
        );
      },
    );
    if (picked != null && picked != _lastReminderTime) {
      setState(() {
        _lastReminderTime = picked;
      });
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Çıkış yap: onay iste → API'ye logout isteği at (opsiyonel) → yerel oturumu temizle → login sayfasına yönlendir.
  /// Kullanıcı sadece "Çıkış Yap" dediğinde çıkış yapar; aksi halde oturum açık kalır.
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Çıkış yap'),
        content: const Text(
          'Hesabınızdan çıkış yapmak istediğinize emin misiniz?',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Çıkış yap', style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token != null && token.isNotEmpty) {
        await http.post(
          Uri.parse(ApiConfig.getFullUrl(ApiConfig.logout)),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        );
      }
    } catch (_) {
      // Ağ hatası olsa bile yerel çıkış yapıyoruz
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('auth_token');
    // fcm_token kalabilir; bir sonraki girişte tekrar kullanılır

    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ayarlar',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 22,
            letterSpacing: 0.5,
          ),
        ),
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFFE94560),
        foregroundColor: Colors.white,
        elevation: 0,
        flexibleSpace: Container(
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
        ),
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE94560).withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      strokeWidth: 3,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Ayarlar yükleniyor...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE94560),
                    ),
                  ),
                ],
              ),
            )
          : Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFFFF5F7),
                    Color(0xFFF0F9FF),
                    Color(0xFFE0F2F1),
                  ],
                  stops: [0.0, 0.5, 1.0],
                ),
              ),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      // İngilizce Seviyesi Bölümü
                      _buildSectionHeader(
                        icon: Icons.school_outlined,
                        title: 'İngilizce Seviyesi',
                      ),
                      const SizedBox(height: 12),
                      _buildSettingsCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Seviyenizi Seçin',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFE94560),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade300, width: 1.5),
                              ),
                              child: DropdownButtonFormField<String>(
                                value: _selectedEnglishLevel,
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                                  prefixIcon: Container(
                                    margin: const EdgeInsets.all(12),
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.language, color: Colors.white, size: 20),
                                  ),
                                ),
                                icon: Container(
                                  margin: const EdgeInsets.only(right: 12),
                                  child: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: Color(0xFFE94560),
                                    size: 28,
                                  ),
                                ),
                                dropdownColor: Colors.white,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2F3D40),
                                ),
                                items: _englishLevels.map((level) {
                                  return DropdownMenuItem<String>(
                                    value: level,
                                    child: Text(
                                      level,
                                      style: const TextStyle(
                                        color: Color(0xFF2F3D40),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() {
                                      _selectedEnglishLevel = value;
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE94560).withOpacity(0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFE94560).withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.info_outline,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _getLevelDescription(_selectedEnglishLevel),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Bildirim Ayarları Bölümü
                      _buildSectionHeader(
                        icon: Icons.notifications_outlined,
                        title: 'Bildirim Ayarları',
                      ),
                      const SizedBox(height: 12),
                      _buildSettingsCard(
                        child: Column(
                          children: [
                            // Bildirimleri Aç/Kapat
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: _notificationsEnabled
                                          ? [const Color(0xFFE94560), const Color(0xFFF38BA8)]
                                          : [Colors.grey.shade300, Colors.grey.shade400],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.notifications_active_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Bildirimleri Etkinleştir',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF2F3D40),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Kelime hatırlatmaları al',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey.shade600,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: _notificationsEnabled,
                                  onChanged: (value) {
                                    setState(() {
                                      _notificationsEnabled = value;
                                    });
                                  },
                                  activeColor: const Color(0xFFE94560),
                                ),
                              ],
                            ),
                            if (_notificationsEnabled) ...[
                              const SizedBox(height: 20),
                              const Divider(),
                              const SizedBox(height: 20),
                              // Günlük Hatırlatma Sayısı
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
                                          ),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.repeat_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      const Expanded(
                                        child: Text(
                                          'Günlük Hatırlatma Sayısı',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF2F3D40),
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
                                          ),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          '$_dailyReminders',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  SliderTheme(
                                    data: SliderThemeData(
                                      activeTrackColor: const Color(0xFFE94560),
                                      inactiveTrackColor: Colors.grey.shade300,
                                      thumbColor: const Color(0xFFE94560),
                                      overlayColor: const Color(0xFFE94560).withOpacity(0.2),
                                      valueIndicatorColor: const Color(0xFFE94560),
                                      trackHeight: 6,
                                    ),
                                    child: Slider(
                                      value: _dailyReminders.toDouble(),
                                      min: 1,
                                      max: 10,
                                      divisions: 9,
                                      label: '$_dailyReminders kez',
                                      onChanged: (value) {
                                        setState(() {
                                          _dailyReminders = value.toInt();
                                        });
                                      },
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '1 kez',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                        Text(
                                          '10 kez',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              const Divider(),
                              const SizedBox(height: 20),
                              // İlk Hatırlatma Saati
                              InkWell(
                                onTap: _selectFirstTime,
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
                                          ),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.wb_sunny_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'İlk Hatırlatma Saati',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF2F3D40),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Günün ilk hatırlatması',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
                                          ),
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFFE94560).withOpacity(0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          children: [
                                            Text(
                                              _formatTime(_firstReminderTime),
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Icon(
                                              Icons.edit_rounded,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Son Hatırlatma Saati
                              InkWell(
                                onTap: _selectLastTime,
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
                                          ),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.nightlight_round,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Son Hatırlatma Saati',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF2F3D40),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Günün son hatırlatması',
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
                                          ),
                                          borderRadius: BorderRadius.circular(12),
                                          boxShadow: [
                                            BoxShadow(
                                              color: const Color(0xFFE94560).withOpacity(0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          children: [
                                            Text(
                                              _formatTime(_lastReminderTime),
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Icon(
                                              Icons.edit_rounded,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Kaydet Butonu
                      Container(
                        width: double.infinity,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFE94560),
                              Color(0xFFF38BA8),
                              Color(0xFFA8DADC),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFE94560).withOpacity(0.4),
                              blurRadius: 25,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          onPressed: _isSaving ? null : _saveSettings,
                          child: _isSaving
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(
                                      Icons.check_circle_outline,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                    SizedBox(width: 12),
                                    Text(
                                      'Ayarları Kaydet',
                                      style: TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Çıkış Yap Butonu (onay ile; sadece kullanıcı seçerse çıkış yapılır)
                      Container(
                        width: double.infinity,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.red.shade300, width: 1.5),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.red.shade700,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          onPressed: _logout,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.logout_rounded, color: Colors.red.shade700, size: 24),
                              const SizedBox(width: 12),
                              Text(
                                'Çıkış Yap',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.red.shade700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Geri Dön Butonu
                      Container(
                        width: double.infinity,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFE94560),
                              Color(0xFFF38BA8),
                              Color(0xFFA8DADC),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFE94560).withOpacity(0.4),
                              blurRadius: 25,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.arrow_back_rounded,
                                color: Colors.white,
                                size: 24,
                              ),
                              SizedBox(width: 12),
                              Text(
                                'Geri Dön',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildSectionHeader({required IconData icon, required String title}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE94560), Color(0xFFF38BA8)],
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF2F3D40),
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            Colors.white.withOpacity(0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: const Color(0xFFE94560).withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: Colors.grey.shade100,
          width: 1.5,
        ),
      ),
      child: child,
    );
  }

  String _getLevelDescription(String level) {
    switch (level) {
      case 'A1':
        return 'Başlangıç - Temel kelimeler ve ifadeler';
      case 'A2':
        return 'Temel - Günlük konuşmalar';
      case 'B1':
        return 'Orta - Seyahat ve sosyal konular';
      case 'B2':
        return 'Orta-İleri - İş ve akademik konular';
      case 'C1':
        return 'İleri - Karmaşık metinler';
      case 'C2':
        return 'Uzman - Anadil seviyesi';
      default:
        return 'Seviye seçin';
    }
  }
}

