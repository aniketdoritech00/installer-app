import 'package:package_info_plus/package_info_plus.dart';

class AppConfig {
  static late String appName;
  static late String packageName;
  static late String version;
  static late String buildNumber;

  // Call this once in main.dart
  static Future<void> init() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();

    appName = packageInfo.appName;
    packageName = packageInfo.packageName;
    version = packageInfo.version;
    buildNumber = packageInfo.buildNumber;
  }
}