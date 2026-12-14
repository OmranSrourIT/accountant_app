import 'dart:convert';

import 'package:accountant_app/core/constants/api_constants.dart';
import 'package:accountant_app/core/storge/token_storage.dart';
import 'package:accountant_app/core/utils/handelError.dart';
import 'package:accountant_app/features/auth/models/auth_model.dart';
import 'package:accountant_app/features/auth/services/authService.dart';
import 'package:dio/dio.dart';
 

class AuthApiService implements AuthService {
  final Dio dio;
  final TokenStorage tokenStorage;

  AuthApiService(this.dio, this.tokenStorage);

  @override
Future<AuthUser> login({
  required String username,
  required String password,
}) async {
  try {
    final response = await dio.get(
      ApiConstants.authToken,
      options: Options(
        responseType: ResponseType.plain,
        extra: {"skipAuth": true},
        headers: {
          "accept": "application/json",
          "Authorization":
              "Basic ${_basicAuth(username.toLowerCase(), password)}",
        },
      ),
    );

    final data = _parseResponse(response.data);

    final token = data["Token"];

    if (token == null || token.toString().isEmpty) {
      throw Exception("Token not found in response");
    }

    await tokenStorage.saveToken(token);

    return AuthUser(token: token);
  } on DioException catch (e) {
  final statusCode = e.response?.statusCode;

  const validationStatusCodes = [400, 401, 403, 422];

  if (statusCode != null &&
      validationStatusCodes.contains(statusCode)) {
    // تبقى رسالة الـ API الحالية كما هي
    throw Exception(handleDioError(e));
  }
 
  rethrow;
} catch (e) {
  rethrow;
} 
}

  @override
  Future<void> logout() async {
    await tokenStorage.clearToken();
  }

  String _basicAuth(String username, String password) {
    final credentials = "$username:$password";
    return base64Encode(utf8.encode(credentials));
  }

  Map<String, dynamic> _parseResponse(dynamic data) {
    if (data == null) return {};
    if (data is Map<String, dynamic>) return data;
    if (data is String) {
      try {
        return jsonDecode(data);
      } catch (_) {
        return {"message": data};
      }
    }
    return {};
  }
}
