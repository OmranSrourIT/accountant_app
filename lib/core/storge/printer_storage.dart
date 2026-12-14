import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PrinterStorage {
  PrinterStorage._();

  static const String _macKey = 'printer_mac';

  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  static Future<void> saveMac(String mac) async {
    await _storage.write(
      key: _macKey,
      value: mac,
    );
  }

  static Future<String?> getMac() async {
    return _storage.read(key: _macKey);
  }

  static Future<void> clearMac() async {
    await _storage.delete(key: _macKey);
  }
}
