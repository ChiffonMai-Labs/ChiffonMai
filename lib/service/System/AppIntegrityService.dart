import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// 应用包名与签名完整性校验结果。
class AppIntegrityReport {
  final bool passed;
  final bool packageValid;
  final bool signatureValid;
  final bool debuggable;
  final bool skipped;
  final String actualPackageName;
  final String expectedPackageName;
  final String platform;

  const AppIntegrityReport({
    required this.passed,
    required this.packageValid,
    required this.signatureValid,
    required this.debuggable,
    required this.skipped,
    required this.actualPackageName,
    required this.expectedPackageName,
    required this.platform,
  });

  const AppIntegrityReport.skipped({
    required this.platform,
    this.actualPackageName = AppIntegrityService.expectedPackageName,
  })  : passed = true,
        packageValid = true,
        signatureValid = true,
        debuggable = true,
        skipped = true,
        expectedPackageName = AppIntegrityService.expectedPackageName;
}

/// 应用完整性校验服务：Android 校验包名与正式签名 SHA-256，iOS 校验 Bundle ID。
class AppIntegrityService {
  AppIntegrityService._();

  static final AppIntegrityService instance = AppIntegrityService._();

  static const String expectedPackageName = 'cloud.chiffonmai.app';
  static const MethodChannel _channel =
      MethodChannel('com.example.app/app_integrity');

  Future<AppIntegrityReport> verify() async {
    if (kIsWeb || kDebugMode || kProfileMode) {
      return AppIntegrityReport.skipped(platform: kIsWeb ? 'web' : 'non-release');
    }
    if (!Platform.isAndroid && !Platform.isIOS) {
      return AppIntegrityReport.skipped(platform: Platform.operatingSystem);
    }

    final platformName = Platform.isAndroid ? 'android' : 'ios';
    try {
      final raw =
          await _channel.invokeMapMethod<String, dynamic>('verifyIntegrity');
      if (raw == null) {
        return _failClosed(platformName);
      }
      final debuggable = raw['debuggable'] == true;
      final actualPackage = (raw['packageName'] as String?) ?? '';
      final packageValid =
          actualPackage == expectedPackageName && raw['packageValid'] == true;
      final signatureValid = raw['signatureValid'] == true;
      final passed = raw['debuggable'] == false &&
          raw['passed'] == true &&
          packageValid &&
          signatureValid;
      return AppIntegrityReport(
        passed: passed,
        packageValid: packageValid,
        signatureValid: signatureValid,
        debuggable: debuggable,
        skipped: false,
        actualPackageName: actualPackage,
        expectedPackageName: expectedPackageName,
        platform: (raw['platform'] as String?) ?? platformName,
      );
    } catch (_) {
      // 防止原生通道被移除或篡改导致静默放行，Release 模式下按校验失败处理。
      return _failClosed(platformName);
    }
  }

  Future<AppIntegrityReport> _failClosed(String platformName) async {
    var actualPackage = '';
    try {
      actualPackage = (await PackageInfo.fromPlatform()).packageName;
    } catch (_) {}
    final packageValid =
        actualPackage.isNotEmpty && actualPackage == expectedPackageName;
    return AppIntegrityReport(
      passed: false,
      packageValid: packageValid,
      signatureValid: false,
      debuggable: false,
      skipped: false,
      actualPackageName: actualPackage,
      expectedPackageName: expectedPackageName,
      platform: platformName,
    );
  }
}
