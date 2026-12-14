import 'dart:async';

import 'package:flutter/services.dart';

class MineSecService {
  static const MethodChannel _channel =
      MethodChannel('minesec/payment');

  static Function(String status, Map<String, dynamic> data)? _callback;
  static bool _initialized = false;
  static Completer<Map<String, dynamic>?>? _enquiryCompleter;

  static void init(
    Function(String status, Map<String, dynamic> data) onResult,
  ) {
    _callback = onResult;

    if (_initialized) return;
    _initialized = true;

    _channel.setMethodCallHandler((call) async {
      final raw = call.arguments;
      final data = raw is Map
          ? Map<String, dynamic>.from(raw)
          : <String, dynamic>{
              'raw': raw?.toString() ?? '',
            };

      if (call.method == 'paymentResult') {
        final code = data['rspCode']?.toString();

        _callback?.call(
          code == '00' ? 'success' : 'failed',
          data,
        );
        return;
      }

      if (call.method == 'paymentEnquiryResult') {
        final completer = _enquiryCompleter;
        _enquiryCompleter = null;

        if (completer != null && !completer.isCompleted) {
          completer.complete(data);
        }
      }
    });
  }

  static Future<Map<String, dynamic>?> startPayment({
    required double amount,
    required String referenceId,
  }) async {
    final cleanReference = referenceId.trim();

    if (amount <= 0) {
      throw ArgumentError.value(
        amount,
        'amount',
        'يجب أن يكون المبلغ أكبر من صفر',
      );
    }

    if (cleanReference.isEmpty) {
      throw ArgumentError.value(
        referenceId,
        'referenceId',
        'مرجع الدفع غير موجود',
      );
    }

    final result = await _channel.invokeMethod<dynamic>(
      'startPayment',
      {
        'amount': amount,
        'referenceId': cleanReference,
      },
    );

    return result is Map
        ? Map<String, dynamic>.from(result)
        : null;
  }

  static Future<Map<String, dynamic>?> enquirePaymentByReference({
    required String referenceId,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final cleanReference = referenceId.trim();

    if (cleanReference.isEmpty) {
      throw ArgumentError.value(
        referenceId,
        'referenceId',
        'مرجع الدفع غير موجود',
      );
    }

    if (_enquiryCompleter != null) {
      throw StateError(
        'يوجد استعلام دفع آخر قيد التنفيذ، يرجى الانتظار.',
      );
    }

    final completer = Completer<Map<String, dynamic>?>();
    _enquiryCompleter = completer;

    try {
      await _channel.invokeMethod<dynamic>(
        'enquirePaymentByReference',
        {'referenceId': cleanReference},
      );

      return await completer.future.timeout(
        timeout,
        onTimeout: () => null,
      );
    } finally {
      if (identical(_enquiryCompleter, completer)) {
        _enquiryCompleter = null;
      }
    }
  }
}
