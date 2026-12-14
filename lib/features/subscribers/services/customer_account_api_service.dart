import 'dart:convert';

import 'package:accountant_app/core/constants/api_constants.dart';
import 'package:accountant_app/features/subscribers/model/customer_account_details_model.dart';
import 'package:accountant_app/features/subscribers/services/customer_account_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class CustomerAccountDetailsApiService
    implements CustomerAccountDetailsService {
  final Dio dio;

  const CustomerAccountDetailsApiService(this.dio);

  @override
  Future<CustomerAccountDetailsModel> getCustomerAccountDetails({
    required String accountNo,
  }) async {
    final normalizedAccountNo = accountNo.trim();

    if (normalizedAccountNo.isEmpty) {
      throw const AccountNumberEmptyException();
    }
try {
  final response = await dio.post<dynamic>(
    ApiConstants.customerAccountDetails,
    data: <String, String>{
      'AccountNo': normalizedAccountNo,
    },
  );

  debugPrint('CUSTOMER STATUS CODE: ${response.statusCode}');
  debugPrint('CUSTOMER RESPONSE TYPE: ${response.data.runtimeType}');
  debugPrint('CUSTOMER RESPONSE DATA: ${response.data}');

  final responseData = _convertToMap(response.data);

  debugPrint('CUSTOMER CONVERTED DATA: $responseData');

  if (responseData == null) {
    throw const CustomerAccountResponseEmptyException();
  }

  /*
   * نفحص Message أولًا قبل فحص بيانات الحساب.
   * الحساب المغلق أو المرفوض يرجع HTTP 200 ولكنه لا يحتوي بيانات حساب كاملة.
   */
  final messageValue = _findValueIgnoreCase(
    responseData,
    'Message',
  );

  final message = _readLocalizedMessage(messageValue);

  if (message != null) {
    throw CustomerAccountStatusException(
      accountNo: normalizedAccountNo,
      arabicMessage: message.arabic,
      englishMessage: message.english,
      statusCode: response.statusCode,
    );
  }

  if (responseData.isEmpty) {
    throw const CustomerAccountResponseEmptyException();
  }

  return CustomerAccountDetailsModel.fromJson(responseData);
} on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      final responseData = _convertToMap(error.response?.data);

      // الحساب غير موجود:
      //
      // {
      //   "error": {
      //     "ar": "لا يوجد حساب مرتبط برقم الحساب المدخل.",
      //     "en": "No account found under this account number."
      //   }
      // }
      if (statusCode == 404) {
        final message = _readLocalizedMessage(responseData?['error']);

        throw CustomerAccountNotFoundException(
          accountNo: normalizedAccountNo,
          arabicMessage:
              message?.arabic ?? 'لا يوجد حساب مرتبط برقم الحساب المدخل.',
          englishMessage:
              message?.english ?? 'No account found under this account number.',
          statusCode: statusCode,
        );
      }

      // إذا كان السيرفر رجع رسالة حالة داخل DioException
      // نتعامل معها أيضًا كحالة حساب.
      final accountMessage = _readLocalizedMessage(responseData?['Message']);

      if (accountMessage != null) {
        throw CustomerAccountStatusException(
          accountNo: normalizedAccountNo,
          arabicMessage: accountMessage.arabic,
          englishMessage: accountMessage.english,
          statusCode: statusCode,
        );
      }

      // باقي أخطاء الشبكة أو السيرفر تبقى كما هي
      // حتى يعالجها parseErrorInfo أو طبقة الأخطاء عندك.
      rethrow;
    } on CustomerAccountDetailsException {
      rethrow;
    } on FormatException {
      rethrow;
    } catch (error) {
      throw CustomerAccountDetailsParseException(message: error.toString());
    }
  }

 Map<String, dynamic>? _convertToMap(dynamic data) {
  if (data == null) {
    return null;
  }

  if (data is Map<String, dynamic>) {
    return data;
  }

  if (data is Map) {
    return Map<String, dynamic>.from(data);
  }

  if (data is String) {
    final text = data.trim();

    if (text.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(text);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      /*
       * أحيانًا يرجع السيرفر JSON داخل JSON كنصين متداخلين.
       */
      if (decoded is String) {
        return _convertToMap(decoded);
      }
    } catch (error) {
      debugPrint('CUSTOMER JSON DECODE ERROR: $error');
      return null;
    }
  }

  return null;
}

dynamic _findValueIgnoreCase(
  Map<String, dynamic> data,
  String key,
) {
  for (final entry in data.entries) {
    if (entry.key.toLowerCase() == key.toLowerCase()) {
      return entry.value;
    }
  }

  return null;
}
_LocalizedMessage? _readLocalizedMessage(dynamic value) {
  if (value == null) {
    return null;
  }

  if (value is String) {
    final text = value.trim();

    if (text.isEmpty) {
      return null;
    }

    return _LocalizedMessage(
      arabic: text,
      english: text,
    );
  }

  if (value is! Map) {
    return null;
  }

  final map = Map<String, dynamic>.from(value);

  final arabic = map['ar']?.toString().trim() ?? '';
  final english = map['en']?.toString().trim() ?? '';

  if (arabic.isEmpty && english.isEmpty) {
    return null;
  }

  return _LocalizedMessage(
    arabic: arabic.isNotEmpty ? arabic : english,
    english: english.isNotEmpty ? english : arabic,
  );
}


}

class _LocalizedMessage {
  final String arabic;
  final String english;

  const _LocalizedMessage({required this.arabic, required this.english});
}

abstract class CustomerAccountDetailsException implements Exception {
  final String message;
  final int? statusCode;

  const CustomerAccountDetailsException({
    required this.message,
    this.statusCode,
  });

  @override
  String toString() => message;
}

class AccountNumberEmptyException extends CustomerAccountDetailsException {
  const AccountNumberEmptyException() : super(message: 'رقم الحساب فارغ.');
}

class CustomerAccountResponseEmptyException
    extends CustomerAccountDetailsException {
  const CustomerAccountResponseEmptyException()
    : super(message: 'لم تصل بيانات الحساب من الخادم.');
}

class CustomerAccountNotFoundException extends CustomerAccountDetailsException {
  final String accountNo;
  final String arabicMessage;
  final String englishMessage;

  const CustomerAccountNotFoundException({
    required this.accountNo,
    required this.arabicMessage,
    required this.englishMessage,
    int? statusCode,
  }) : super(message: arabicMessage, statusCode: statusCode);
}

class CustomerAccountStatusException extends CustomerAccountDetailsException {
  final String accountNo;
  final String arabicMessage;
  final String englishMessage;

  const CustomerAccountStatusException({
    required this.accountNo,
    required this.arabicMessage,
    required this.englishMessage,
    int? statusCode,
  }) : super(message: arabicMessage, statusCode: statusCode);
}

class CustomerAccountDetailsParseException
    extends CustomerAccountDetailsException {
  const CustomerAccountDetailsParseException({required String message})
    : super(message: message);
}
