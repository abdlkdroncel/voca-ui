class ApiConfig {
  // ============================================
  // API BASE URL AYARLARI
  // ============================================
  // IP adresini buradan değiştirebilirsiniz
  //
  // Android Emülatör için: '10.0.2.2'
  // Gerçek telefon (kendi cihazınız) için: PC'nizin ağdaki IP'si (aynı WiFi'de olmalı)
  //   Mac/Linux: Terminal'de 'ifconfig | grep "inet "' veya 'ip addr'
  //   "No route to host" alıyorsanız: IP yanlış, firewall kapalı değil veya backend 0.0.0.0'da dinlemiyor olabilir
  // Production için: 'https://api.yourapp.com'
  // ============================================
  static const String serverIp = '*****************'; // Kendi PC IP'nizi yazın (telefon ile aynı WiFi)
  static const String serverPort = '8080'; // Port numarasını buradan değiştirin
  static const String baseUrl = 'http://$serverIp:$serverPort';
  
  // Endpoints
  static const String login = '/api/auth/login';
  static const String logout = '/api/auth/logout';
  static const String register = '/api/auth/register';
  static const String saveUserSettings = '/api/user-settings/save';
  static const String getUserSettings = '/api/user-settings'; // GET için base path
  static const String saveVocabulary = '/api/vocabulary/save';
  static const String getVocabularyAll = '/api/vocabulary/get-all';
  static const String saveDeviceToken = '/api/auth/device-token';
  
  // Helper method to get full URL
  static String getFullUrl(String endpoint) {
    return '$baseUrl$endpoint';
  }
  
  // Helper method to get user settings URL with userId
  static String getUserSettingsUrl(String userId) {
    return '$baseUrl$getUserSettings/$userId';
  }
  
  // Debug: Mevcut API URL'ini göster
  static void printCurrentConfig() {
    print('📡 API Config:');
    print('   Server IP: $serverIp');
    print('   Server Port: $serverPort');
    print('   Base URL: $baseUrl');
  }
}

