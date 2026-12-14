import 'dart:typed_data';
import 'package:flutter/services.dart';

class PrinterChannel {
  PrinterChannel._();

  static const MethodChannel _channel =
      MethodChannel('printer_channel');

  static Future<List<Map<String, String>>> getPairedPrinters() async {
    final result = await _channel.invokeMethod<List<dynamic>>(
      'getPairedPrinters',
    );

    if (result == null) {
      return <Map<String, String>>[];
    }

    return result.map<Map<String, String>>((item) {
      final map = Map<Object?, Object?>.from(item as Map);

      return <String, String>{
        'name': map['name']?.toString() ?? 'Unknown printer',
        'mac': map['mac']?.toString() ?? '',
      };
    }).where((printer) {
      return printer['mac']!.isNotEmpty;
    }).toList();
  }

  static Future<bool> printImage({
    required String mac,
    required Uint8List image,
  }) async {
    final result = await _channel.invokeMethod<bool>(
      'printImage',
      <String, dynamic>{
        'mac': mac,
        'image': image,
      },
    );

    return result ?? false;
  }

  static Future<void> closePrinterConnection() async {
    await _channel.invokeMethod<bool>(
      'closePrinterConnection',
    );
  }
}
