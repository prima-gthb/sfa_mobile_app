import 'package:flutter/foundation.dart' show kReleaseMode;

class AppConfig {
  static const appName = 'SFA Mobile';
  static const appVersion = '1.0.0';

  /// Default untuk emulator Android; hanya dipakai pada build debug.
  static const defaultServerUrl = 'http://10.0.2.2:8001';

  static String get initialServerUrl => kReleaseMode ? '' : defaultServerUrl;
  static String get serverUrlHint =>
      kReleaseMode ? 'https://erp.perusahaan.com' : defaultServerUrl;
  static String get serverUrlHelperText =>
      kReleaseMode ? 'Wajib HTTPS' : 'Emulator Android: http://10.0.2.2:8001';

  static const oauthClientId = 'sfa-mobile';
  static const oauthRedirectUri = 'sfa-mobile://oauth/callback';
  static const oauthScopes = ['all'];

  static const pingPath = '/api/method/ping';
  static const oauthAuthorizePath =
      '/api/method/frappe.integrations.oauth2.authorize';
  static const oauthTokenPath =
      '/api/method/frappe.integrations.oauth2.get_token';
  static const oauthRevokePath =
      '/api/method/frappe.integrations.oauth2.revoke_token';
  static const uploadFilePath = '/api/method/upload_file';
  static const apiPrefix = '/api/method/sfa_mobile.api.v1.';

  static const keyServerUrl = 'sfa_server_url';
  static const keyAccessToken = 'sfa_access_token';
  static const keyRefreshToken = 'sfa_refresh_token';
  static const keyExpiresAt = 'sfa_expires_at';
  static const keyDeviceId = 'sfa_device_id';
  static const keyPrinterMac = 'sfa_printer_mac';
  static const keyDbEncryptionKey = 'sfa_db_encryption_key';

  static const minSearchLength = 2;
  static const searchDebounce = Duration(milliseconds: 350);
  static const defaultNearbyRadiusKm = 5.0;
}
