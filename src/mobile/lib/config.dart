/// Build-time configuration.
///   flutter run --dart-define=API_BASE_URL=https://audit.example.com
class AppConfig {
  /// HTTPS base URL of KinAudits.Api (IIS). Plain HTTP is refused in release builds.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:5080');

  /// Must equal Mobile:RequiredAppVersion on the server (legacy MOBILE_APP-VERSION).
  static const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '4');

  static const requestTimeout = Duration(seconds: 60);
}

/// Hard-coded question ids the business rules depend on (docs/business-rules/01 §2.8).
class Q {
  static const hasCoolers = 68;
  static const coolerTotalShelves = 52, coolerViolatingShelves = 55, coolerEmptyShelves = 57;
  static const warmShelfAvailable = 41, warmShelfFaces = 42;
  static const coldShelfAvailable = 44, coldShelfFaces = 46;
}

/// questionTypes (MOB-076)
class QType {
  static const mcq = 1, yesNo = 2, numeric = 3, pricing = 4, text = 5, comments = 6;
}
