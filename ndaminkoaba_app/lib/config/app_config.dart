class AppConfig {
  AppConfig._();

  /// Overridable via `--dart-define=API_BASE_URL=...` at build time — e.g.
  /// a LAN IP for an Android APK installed on a physical device, since
  /// `127.0.0.1` on that device refers to the phone itself, not this
  /// machine running the backend.
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: "http://127.0.0.1:3000/api",
  );

  /// Backend origin without the `/api` prefix, used to resolve relative
  /// asset URLs returned by the API (e.g. certificate PDFs under `/uploads`).
  static String get origin => baseUrl.replaceAll(RegExp(r'/api/?$'), '');

  static String resolveUrl(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return pathOrUrl;
    }
    return '$origin$pathOrUrl';
  }

  /// Public address of the web app. Certificate verification links point here so
  /// that a person who scans a certificate's QR code, or is sent the link, lands
  /// on a readable page instead of raw JSON.
  static const webAppUrl = 'https://app.ndaminkoaba.com';

  /// Readable verification page for a certificate code.
  static String verificationPageUrl(String code) =>
      '$webAppUrl/verify/${Uri.encodeComponent(code)}';

  /// The certificate's PDF. The server rebuilds the file if it is missing, so
  /// this keeps working even for certificates issued before media storage was
  /// persistent. No sign-in is needed, which lets it open in a new browser tab.
  static String certificatePdfUrl(String code) =>
      '$baseUrl/certificates/verify/${Uri.encodeComponent(code)}/pdf';

  static const appName = "NdaMinkoaba";

  /// Web/Android/iOS OAuth Client ID from Google Cloud Console. Only the Web
  /// one is required here — `google_sign_in` reads the Android/iOS ones from
  /// `google-services.json`/`GoogleService-Info.plist` automatically. Empty
  /// until you finish the Google Cloud Console setup (see README).
  static const googleWebClientId =
      "1069029230986-btkpgu7smsf7c74k4mp7pp7prgju3mo7.apps.googleusercontent.com";

  /// Whether Google sign-in has been configured yet. `GoogleSignInButton`
  /// uses this to show a "not configured yet" message instead of calling an
  /// uninitialized SDK.
  static bool get googleSignInConfigured => googleWebClientId.isNotEmpty;
}
