import 'dart:convert';

class ParsedError {
  final String userMessage;
  final String technicalDetails;
  final bool isSystemError;

  const ParsedError({
    required this.userMessage,
    required this.technicalDetails,
    required this.isSystemError,
  });
}

const String systemErrorMessage =
    "حدث خطأ، يرجى المحاولة مرة أخرى. "
    "وفي حال استمرار المشكلة، يرجى مراجعة مدير النظام.";

String parseError(dynamic error) {
  return parseErrorInfo(error).userMessage;
}

ParsedError parseErrorInfo(dynamic error) {
  final technicalDetails = error.toString();

  try {
    final errorText = error.toString();
    final isDioError = errorText.contains("DioException");

    if (isDioError) {
  final response = (error as dynamic).response;
  final statusCode = response?.statusCode;
  final responseData = response?.data;

  // لا يوجد رد من السيرفر:
  // انقطاع إنترنت، SSL، Timeout، DNS، وغيرها
  if (response == null) {
    return ParsedError(
      userMessage: systemErrorMessage,
      technicalDetails: technicalDetails,
      isSystemError: true,
    );
  }

  // أخطاء التحقق أو بيانات الدخول فقط
  // تبقى برسالة الـ API الأصلية
  const validationStatusCodes = [400, 401, 403, 422];

  if (statusCode is int &&
      validationStatusCodes.contains(statusCode)) {
    final backendMessage = _extractBackendMessage(responseData);

    if (backendMessage != null && backendMessage.trim().isNotEmpty) {
      return ParsedError(
        userMessage: backendMessage,
        technicalDetails: technicalDetails,
        isSystemError: false,
      );
    }

    return ParsedError(
      userMessage: systemErrorMessage,
      technicalDetails: technicalDetails,
      isSystemError: true,
    );
  }

  // 404 بسبب URL خاطئ، و500 و502 و503 و504 و522
  // كلها أخطاء نظام وليست Validation
  return ParsedError(
    userMessage: systemErrorMessage,
    technicalDetails: technicalDetails,
    isSystemError: true,
  );
}


    // الأخطاء المعروفة الخاصة بالاتصال
    if (_isConnectionError(errorText)) {
      return ParsedError(
        userMessage: systemErrorMessage,
        technicalDetails: technicalDetails,
        isSystemError: true,
      );
    }

    // تحليل أخطاء JSON العادية القادمة من الـ backend
    final jsonMessage = _extractMessageFromText(errorText);

    if (jsonMessage != null && jsonMessage.isNotEmpty) {
      return ParsedError(
        userMessage: jsonMessage,
        technicalDetails: technicalDetails,
        isSystemError: false,
      );
    }

    final cleanText = errorText
        .replaceFirst("Exception: ", "")
        .replaceFirst("Error: ", "")
        .trim();

    return ParsedError(
      userMessage: cleanText.isEmpty ? systemErrorMessage : cleanText,
      technicalDetails: technicalDetails,
      isSystemError: false,
    );
  } catch (_) {
    return ParsedError(
      userMessage: systemErrorMessage,
      technicalDetails: technicalDetails,
      isSystemError: true,
    );
  }
}

String? _extractBackendMessage(dynamic data) {
  dynamic decodedData = data;

  if (data is String) {
    try {
      decodedData = jsonDecode(data);
    } catch (_) {
      return null;
    }
  }

  if (decodedData is! Map) {
    return null;
  }

  final error = decodedData["error"];

  if (error is Map && error["message"] != null) {
    return error["message"].toString();
  }

  if (decodedData["message"] != null) {
    return decodedData["message"].toString();
  }

  return null;
}

String? _extractMessageFromText(String text) {
  final jsonStart = text.indexOf("{");
  final jsonEnd = text.lastIndexOf("}");

  if (jsonStart == -1 || jsonEnd == -1 || jsonEnd <= jsonStart) {
    return null;
  }

  try {
    final jsonString = text.substring(jsonStart, jsonEnd + 1);
    final decoded = jsonDecode(jsonString);

    return _extractBackendMessage(decoded);
  } catch (_) {
    return null;
  }
}

bool _isConnectionError(String text) {
  final value = text.toLowerCase();

  const connectionErrors = [
    "dioexception",
    "httpexception",
    "socketexception",
    "connection timeout",
    "receive timeout",
    "send timeout",
    "connect timeout",
    "connection refused",
    "connection reset",
    "failed host lookup",
    "network is unreachable",
    "ssl",
    "certificate",
    "bad_record_mac",
    "cloudflare",
    "error 522",
    "status code: 500",
    "status code: 502",
    "status code: 503",
    "status code: 504",
  ];

  return connectionErrors.any(value.contains);
}
