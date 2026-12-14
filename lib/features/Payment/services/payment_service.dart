import 'dart:convert';

import 'package:accountant_app/features/Payment/model/PaymentResponse.dart';
import 'package:accountant_app/features/Payment/model/payment_request_model.dart';
import 'package:dio/dio.dart';

import '../../../core/constants/api_constants.dart';

class PaymentService {
  final Dio dio;

  PaymentService({required this.dio});

  Future<PaymentResponse> sendPayment(PaymentRequest request) async {
    final isInvoice = request.apiTarget == PaymentApiTarget.invoice;

    if (!isInvoice && request.paymentRefNo.trim().isEmpty) {
      return PaymentResponse.error({
        'AR_message': 'رقم مرجع الدفع غير موجود.',
        'EN_message': 'Payment reference number is missing.',
      });
    }

    final payload = <String, dynamic>{
      if (isInvoice) 'InvoiceNo': request.invoiceNo,
      if (!isInvoice) 'PaymentRefNo': request.paymentRefNo,
      'tranId': request.tranId,
      'trace': request.trace,
      'rrn': request.rrn,
      'tranType': request.tranType,
      'tranStatus': request.tranStatus,
      'approvalCode': request.approvalCode,
      'paymentMethod': request.paymentMethod,
      'entryMode': request.entryMode,
      'maskedAccount': request.maskedAccount,
      'cvmPerformed': request.cvmPerformed,
      'acqMid': request.acqMid,
      'acqTid': request.acqTid,
      'posMessageId': request.posMessageId,
      'mchAddress': request.mchAddress,
      'mchName': request.mchName,
      'totalAmount': request.totalAmount,
      'createByName': request.createByName,
      'createdAt': request.createdAt,
      'updatedAt': request.updatedAt,
      if (isInvoice) 'amount': request.amount,
      'description': request.description,
    };

    try {
      final response = await dio.post(
        isInvoice
            ? ApiConstants.invoicePayment
            : ApiConstants.paymentReflect,
        data: payload,
        options: Options(
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        ),
      );

      return _parseResponse(response.data);
    } on DioException catch (error) {
      final data = error.response?.data;

      if (data is Map) {
        return _parseResponse(data);
      }

      return PaymentResponse.error({
        'AR_message': 'تعذر الاتصال بخدمة حفظ الدفع.',
        'EN_message': error.message ?? 'Payment service connection failed.',
      });
    } catch (error) {
      return PaymentResponse.error({
        'AR_message': 'حدث خطأ غير متوقع أثناء حفظ الدفع.',
        'EN_message': error.toString(),
      });
    }
  }

  PaymentResponse _parseResponse(dynamic rawData) {
    dynamic data = rawData;

    if (data is String) {
      data = jsonDecode(data);
    }

    if (data is! Map) {
      return PaymentResponse.error({
        'AR_message': 'استجابة غير صحيحة من خدمة الدفع.',
        'EN_message': 'Unexpected payment response.',
      });
    }

    final json = Map<String, dynamic>.from(data);
    final error = json['error'];

    if (json['Result'] != null && error == null) {
      return PaymentResponse.success(json);
    }

    if (error is Map) {
      final errorMap = Map<String, dynamic>.from(error);
      final message = errorMap['message']?.toString() ?? 'Payment API error';

      return PaymentResponse.error({
        'AR_message': message,
        'EN_message': message,
      });
    }

    return PaymentResponse.error({
      'AR_message': json['AR_message']?.toString() ?? 'فشل حفظ عملية الدفع.',
      'EN_message': json['EN_message']?.toString() ?? 'Payment failed.',
    });
  }
}
