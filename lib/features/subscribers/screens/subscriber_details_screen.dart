import 'package:accountant_app/core/services/MineSecService.dart';
import 'package:accountant_app/core/storge/printer_storage.dart';
import 'package:accountant_app/core/utils/BwaLoadingOverlay.dart';
import 'package:accountant_app/core/utils/app_alert.dart';
import 'package:accountant_app/features/Payment/debuggeingPayment/service/payment_debug_service.dart';
import 'package:accountant_app/features/Payment/model/payment_request_model.dart';
import 'package:accountant_app/features/Payment/printer_channel.dart';
import 'package:accountant_app/features/Payment/providers/paymentProvider.dart';
import 'package:accountant_app/features/Payment/utils/PaymentResultDialog.dart';
import 'package:accountant_app/features/account/provider/account_provider.dart';
import 'package:accountant_app/features/printer/screen/payment_print_layout/payment_receipt_layout.dart';
import 'package:accountant_app/features/subscribers/model/subscriberDetails_model.dart';
import 'package:accountant_app/features/subscribers/provider/cusomerAccountsDetails_provider.dart';
import 'package:accountant_app/utils/request_app_permissions.dart';
import 'package:flutter/material.dart';
import 'package:accountant_app/features/subscribers/model/customer_account_details_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'dart:ui' as ui;

import 'package:screenshot/screenshot.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SubscriberDetailsScreen extends ConsumerStatefulWidget {
  final SubscriberDetails subscriber;

  const SubscriberDetailsScreen({super.key, required this.subscriber});

  @override
  ConsumerState<SubscriberDetailsScreen> createState() =>
      _SubscriberDetailsScreenState();
}

class _SubscriberDetailsScreenState
    extends ConsumerState<SubscriberDetailsScreen> {
  // نفس لوحة ألوان _HomeScreenState
  static const _navy = Color(0xFF155A78);
  static const _navyDark = Color(0xFF1F789F);
  static const _blue = Color(0xFF2BA9D6);
  static const _cyan = Color(0xFF63D5E6);
  static const _background = Color(0xFFF2FBFD);
  static const _muted = Color(0xFF78909C);
  static const _border = Color(0xFFDCEEF2);
  static const _success = Color(0xFF37C978);
  static const _warning = Color(0xFFF6B91C);
  static const _danger = Color(0xFFF46A6A);
  static const _payGreen = Color.fromARGB(255, 33, 140, 74);

  bool isProcessing = false;
  bool _paymentResultHandled = false;
  String? _processingReferenceId;
  final Map<String, String> _paymentReferences = {};
  int _selectedTab = 0;
  String _paymentHistoryFilter = 'ALL';
  bool _isRefreshing = false;
  CustomerAccountDetailsModel? _latestAccountDetails;

  String get _accountNumber => subscriber.account.trim();

  final ScreenshotController _paymentPrintController = ScreenshotController();

  bool _isPrintingPayment = false;
  String? _pendingDebtPaymentType;
  double? _pendingDebtPaymentAmount;
  String? _pendingPaymentRefNo;
  bool _pendingIsInvoicePayment = false;
  String? _selectedDebtPaymentType;
  double? _selectedDebtPaymentAmount;

  final _tabs = const [
    (Icons.receipt_long_rounded, 'الفواتير'),
    (Icons.layers_rounded, 'الديون'),
    (Icons.pie_chart_rounded, 'أقساط الديون'),
    (Icons.water_drop_rounded, 'المتبقي من قسط المقياس'),
    (Icons.note_alt_outlined, 'مطالبات غير دورية'),
    (Icons.payments_rounded, 'المدفوعات'),
  ];

  Future<void> _refreshAccountData({bool showMessage = true}) async {
    if (_isRefreshing) return;

    if (mounted) {
      setState(() {
        _isRefreshing = true;
      });
    }

    try {
      final latest = await ref.refresh(
        customerAccountDetailsProvider(_accountNumber).future,
      );

      if (!mounted) return;

      setState(() {
        _latestAccountDetails = latest;
      });

      if (showMessage) {
        AppPopupAlert.show(
          context,
          message: 'تم تحديث بيانات الحساب',
          isError: false,
        );
      }
    } catch (e) {
      if (!mounted) return;

      AppPopupAlert.show(
        context,
        message:
            'تم الدفع، لكن تعذر تحديث بيانات الحساب. '
            'تحقق من حالة الفاتورة ثم حدّث البيانات يدويًا.',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
        });
      }
    }
  }

  bool _isCollectedInvoice(InvoiceModel invoice) {
    final status = invoice.invoiceStatusName.toString().trim().toLowerCase();

    return status == 'محصلة';
  }

  SubscriberDetails get subscriber => widget.subscriber;

  CustomerAccountDetailsModel get accountDetails =>
      _latestAccountDetails ?? subscriber.accountDetails;

  static const String _paymentRefPrefix = 'minesec_pos_message_id_';

  bool _isApprovedStatus(String? value) {
    final status = value?.trim().toLowerCase() ?? '';
    return status == 'approved' || status == 'approve' || status == 'success';
  }

  bool _isPendingStatus(String? value) {
    final status = value?.trim().toLowerCase() ?? '';
    return status == 'pending' || status == 'timeout' || status == 'processing';
  }

  String _enquiryUserMessage(Map<String, dynamic>? data) {
    if (data == null) {
      return 'لم يصل رد من تطبيق الدفع. لم نعد إرسال العملية حفاظًا على عدم تكرار الخصم.';
    }

    final status = data['tranStatus']?.toString() ?? '';
    final code = data['rspCode']?.toString() ?? '';
    final message = data['rspMsg']?.toString() ?? '';

    if (_isPendingStatus(status)) {
      return 'العملية ما زالت قيد المعالجة في جهاز الدفع. لم نعد إرسالها. يرجى الانتظار ثم مراجعة حالة الفاتورة.';
    }

    if (status.isNotEmpty) {
      return 'تم التحقق من العملية، ولكن حالتها ليست مكتملة: $status.';
    }

    if (code == '404' || code == '-1') {
      return 'لم يتم العثور على عملية بهذا المرجع. لم نعد إرسال العملية تلقائيًا.';
    }

    return message.isNotEmpty
        ? 'تعذر التحقق من حالة الدفع: $message'
        : 'تعذر التحقق من حالة الدفع من تطبيق Tabadul.';
  }

  Future<Map<String, dynamic>?> _checkUnknownPayment({
    required String referenceId,
  }) async {
    final cleanReference = referenceId.trim();

    if (cleanReference.isEmpty) {
      return null;
    }

    PaymentDebugService.addEvent(
      title: 'Starting App-to-App payment enquiry',
      description: 'posMessageId=$cleanReference',
    );

    final result = await MineSecService.enquirePaymentByReference(
      referenceId: cleanReference,
    );

    PaymentDebugService.addEvent(
      title: 'App-to-App payment enquiry response',
      description: result?.toString() ?? 'No response',
    );

    return result;
  }

  String _paymentRefKey(String accountNumber) {
    return '$_paymentRefPrefix${accountNumber.trim()}';
  }

  Future<void> _savePendingPaymentReference({
    required String accountNumber,
    required String referenceId,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_paymentRefKey(accountNumber), referenceId.trim());
  }

  Future<String?> _readPendingPaymentReference({
    required String accountNumber,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_paymentRefKey(accountNumber));
  }

  Future<void> _clearPendingPaymentReference({
    required String accountNumber,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_paymentRefKey(accountNumber));
  }

  @override
  void initState() {
    super.initState();
    MineSecService.init(_onPaymentResult);
  }

  bool _isPaymentAppLaunchFailure(Object error) {
    final text = error.toString().toLowerCase();

    return text.contains('activitynotfoundexception') ||
        text.contains('unable to find explicit activity') ||
        text.contains('payment_start_failed') ||
        text.contains('unable to launch');
  }

  void _setPaymentProcessing(bool processing, {String? referenceId}) {
    if (!mounted) return;

    setState(() {
      isProcessing = processing;
      _processingReferenceId = processing ? referenceId : null;
    });
  }

  Future<void> _onPaymentResult(String status, dynamic data) async {
    if (_paymentResultHandled) {
      return;
    }

    _paymentResultHandled = true;

    final resultData = data is Map
        ? Map<String, dynamic>.from(data)
        : <String, dynamic>{'raw': data?.toString() ?? ''};

    PaymentDebugService.addEvent(
      title: 'Payment response received',
      description: resultData.toString(),
    );

    final normalizedStatus = status.trim().toLowerCase();

    // final tranStatus =   resultData['tranStatus']?.toString().trim().toLowerCase() ?? '';

    // final referenceId = resultData['posMessageId']?.toString().trim() ?? '';

    // final isCancelled = [
    //   'cancelled',
    //   'canceled',
    //   'usercancelled',
    //   'user_canceled',
    // ].contains(tranStatus);

    // final isDeclined = ['declined', 'failed', 'fail'].contains(tranStatus);

    if (normalizedStatus != 'success') {
      // if (isCancelled || isDeclined) {
      //   await _clearPendingPaymentReference(accountNumber: _accountNumber);
      // }

    

      if (mounted) {
        _setPaymentProcessing(false);
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) {
            return PaymentResultDialog(
              subscriberAccount: subscriber.account,
              Invoicenumber: subscriber.account,
              isInvoicePayment: _pendingIsInvoicePayment,
              success: false,
              data: resultData,
              invoiceStatus: '',
              onClose: () => Navigator.of(dialogContext).pop(),
            );
          },
        );
      }
      _paymentResultHandled = false;
      return;
    }

    try {
      // if (!_isApprovedStatus(resultData['tranStatus']?.toString())) {
      //   throw Exception(
      //     'نتيجة الدفع وصلت، لكن الحالة ليست Approved: '
      //     '${resultData['tranStatus'] ?? 'غير معروفة'}',
      //   );
      // }

      await _saveApprovedPayment(resultData);
      await _clearPendingPaymentReference(accountNumber: _accountNumber);
      await _refreshAccountData(showMessage: false);
      await _finishSuccessfulPayment(resultData);

      if (mounted) {
        setState(() {
          _paymentResultHandled = false;
        });
      }
    } catch (saveError) {
      // أهم جزء: إذا تم الخصم ولكن فشل الحفظ أو انقطع الرد، لا نعيد Sale.
      // Map<String, dynamic>? enquiryData;

      // try {
      //   if (referenceId.isNotEmpty) {
      //     enquiryData = await _checkUnknownPayment(referenceId: referenceId);
      //   }
      // } catch (_) {
      //   enquiryData = null;
      // }

      // if (enquiryData != null &&
      //     _isApprovedStatus(enquiryData['tranStatus']?.toString())) {
      //   try {
      //     await _saveApprovedPayment(enquiryData);
      //     await _clearPendingPaymentReference(accountNumber: _accountNumber);
      //     await _refreshAccountData(showMessage: false);
      //     await _finishSuccessfulPayment(enquiryData);
      //     return;
      //   } catch (_) {
      //     AppPopupAlert.show(
      //       context,
      //       message: 'الدفع مؤكد لكن حفظ عملية الدفع لم تكتمل',
      //       isError: true,
      //     );
      //     // نعرض للمستخدم أن الدفع مؤكد لكن الحفظ لم يكتمل.
      //   }
      // }

      if (!mounted) return;
      await _refreshAccountData(showMessage: false);
      _setPaymentProcessing(false);
      _paymentResultHandled = false;

      AppPopupAlert.show(
        context,
        message:
            'تمت عملية الدفع، لكن تعذر حفظها في النظام. '
            'يرجى عدم إعادة الدفع والتحقق من حالة الفاتورة أو تحديث البيانات.',
        // enquiryData == null
        //     ? 'تمت محاولة التحقق من عملية الدفع، لكن لم يصل رد مؤكد. لم نعد إرسال العملية تلقائيًا حفاظًا على عدم تكرار الخصم.'
        //     : _enquiryUserMessage(enquiryData),
        isError: true,
      );
    }
  }

  Future<void> _finishSuccessfulPayment(Map<String, dynamic> resultData) async {
    if (!mounted) return;

    _setPaymentProcessing(false);

    // نأخذ قيم العملية قبل تصفيرها حتى يستعملها زر الطباعة داخل الـ popup.
    final receiptType =
        _pendingDebtPaymentType ??
        resultData['receiptType']?.toString() ??
        'فاتورة';

    final receiptAmount =
        _pendingDebtPaymentAmount ??
        double.tryParse(resultData['totalAmount']?.toString() ?? '') ??
        0;

    final receiptRrn =
        resultData['rrn']?.toString() ??
        resultData['paymentRefNo']?.toString() ??
        '-';

    final receiptPaymentMethod =
        resultData['paymentMethod']?.toString().trim().isNotEmpty == true
        ? resultData['paymentMethod'].toString()
        : 'جهاز نقطة البيع';
    final isInvoicePayment = _pendingIsInvoicePayment;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PaymentResultDialog(
          subscriberAccount: subscriber.account,
          Invoicenumber:
              subscriber.accountDetails.invoice?.invoiceNumber ??
              subscriber.account,
          isInvoicePayment: isInvoicePayment,
          success: true,
          data: resultData,
          invoiceStatus: 'COL',
          onPrint: () {
            if (receiptAmount <= 0) {
              AppPopupAlert.show(
                context,
                message: 'لا يوجد مبلغ صالح للطباعة',
                isError: true,
              );
            }

            return _printPaymentReceipt(
              paymentType: receiptType,
              rrn: receiptRrn,
              amount: receiptAmount,
              paymentMethod: receiptPaymentMethod,
            );
          },
          // لا نغلق الـ Navigator هنا؛ الـ Dialog يغلق نفسه بعد نجاح الطباعة.
          onClose: () {},
        );
      },
    );

    _pendingDebtPaymentType = null;
    _pendingDebtPaymentAmount = null;
    _pendingPaymentRefNo = null;
    _pendingIsInvoicePayment = false;

    if (mounted) {
      setState(() {
        _paymentResultHandled = false;
        isProcessing = false;
        _processingReferenceId = null;
      });
    }
  }

  Future<void> _saveApprovedPayment(Map<String, dynamic> resultData) async {
    final paymentResponse = await ref.read(
      paymentProvider(
        PaymentRequest(
          invoiceNo:
              subscriber.accountDetails.invoice?.invoiceNumber ??
              subscriber.account,
          paymentRefNo: _pendingPaymentRefNo ?? '',
          apiTarget: _pendingIsInvoicePayment
              ? PaymentApiTarget.invoice
              : PaymentApiTarget.paymentReflect,
          tranId: resultData["tranId"]?.toString() ?? "",
          trace: resultData["trace"]?.toString() ?? "",
          rrn: resultData["rrn"]?.toString() ?? "",
          tranType: resultData["tranType"]?.toString() ?? "",
          tranStatus: resultData["tranStatus"]?.toString() ?? "",
          approvalCode: resultData["approvalCode"]?.toString() ?? "",
          paymentMethod: resultData["paymentMethod"]?.toString() ?? "",
          entryMode: resultData["entryMode"]?.toString() ?? "",
          maskedAccount: resultData["maskedAccount"]?.toString() ?? "",
          cvmPerformed: resultData["cvmPerformed"]?.toString() ?? "",
          acqMid: resultData["acqMid"]?.toString() ?? "",
          acqTid: resultData["acqTid"]?.toString() ?? "",
          posMessageId: resultData["posMessageId"]?.toString() ?? "",
          mchAddress: resultData["mchAddress"]?.toString() ?? "",
          mchName: resultData["mchName"]?.toString() ?? "",
          totalAmount:
              double.tryParse(resultData["totalAmount"]?.toString() ?? "") ??
              (_pendingDebtPaymentAmount ??
                  subscriber.accountDetails.invoice?.totalDueAmount ??
                  0),
          createByName: resultData["createByName"]?.toString() ?? "",
          createdAt:
              resultData["createdAt"]?.toString() ??
              paymentDate.toIso8601String(),
          updatedAt:
              resultData["updatedAt"]?.toString() ??
              paymentDate.toIso8601String(),
          amount:
              _pendingDebtPaymentAmount ??
              double.tryParse(resultData["totalAmount"]?.toString() ?? '') ??
              0,
          description: _pendingDebtPaymentType ?? "Payment from POS",
        ),
      ).future,
    );

    if (!paymentResponse.isSuccess) {
      throw Exception(
        paymentResponse.arMessage.isNotEmpty
            ? paymentResponse.arMessage
            : 'تعذر حفظ عملية الدفع في النظام.',
      );
    }
  }

  DateTime paymentDate = DateTime.now();

  Future<void> _startReservedPayment({
    required double amount,
    required String referenceId,
    String? receiptType,
    String? paymentRefNo,
    bool isInvoicePayment = false,
  }) async {
    if (isProcessing || _paymentResultHandled) {
      return;
    }

    if (amount <= 0) {
      AppPopupAlert.show(context, message: 'المبلغ غير صحيح', isError: true);

      return;
    }

    if (referenceId.trim().isEmpty) {
      AppPopupAlert.show(
        context,
        message: 'مرجع الدفع غير موجود',
        isError: true,
      );
      return;
    }

    _pendingDebtPaymentType = receiptType;
    _pendingDebtPaymentAmount = receiptType == null ? null : amount;
    _pendingPaymentRefNo = paymentRefNo;
    _pendingIsInvoicePayment = isInvoicePayment;

    _setPaymentProcessing(true, referenceId: referenceId);

    setState(() {
      _paymentResultHandled = false;
    });

    try {
      final accountNumber = _accountNumber;

      // final oldReference = await _readPendingPaymentReference(
      //   accountNumber: accountNumber,
      // );

      // if (oldReference != null && oldReference.trim().isNotEmpty) {
      //   Map<String, dynamic>? oldResult;

      //   try {
      //     oldResult = await _checkUnknownPayment(referenceId: oldReference);
      //   } catch (_) {
      //     oldResult = null;
      //   }

      //   // غياب الرد ليس دليلًا على فشل العملية السابقة.
      //   // لذلك لا نبدأ Sale جديدًا حفاظًا على عدم تكرار الخصم.
      //   if (oldResult == null) {
      //     if (mounted) {
      //       _setPaymentProcessing(false);
      //       _paymentResultHandled = false;
      //       AppPopupAlert.show(
      //         context,
      //         message:
      //             'تعذر التحقق من عملية دفع سابقة. لم نبدأ عملية جديدة حفاظًا على عدم تكرار الخصم.',
      //         isError: true,
      //       );
      //     }
      //     return;
      //   }

      //   if (oldResult != null &&
      //       _isApprovedStatus(oldResult['tranStatus']?.toString())) {
      //     try {
      //       await _saveApprovedPayment(oldResult);
      //       await _clearPendingPaymentReference(accountNumber: accountNumber);
      //       await _finishSuccessfulPayment(oldResult);
      //       return;
      //     } catch (_) {
      //       if (mounted) {
      //         _setPaymentProcessing(false);
      //         _paymentResultHandled = false;
      //         AppPopupAlert.show(
      //           context,
      //           message:
      //               'الدفع السابق مؤكد، لكن تعذر حفظه في النظام. لم نبدأ عملية جديدة حتى لا يتكرر الخصم.',
      //           isError: true,
      //         );
      //       }
      //       return;
      //     }
      //   }

      //   if (_isPendingStatus(oldResult['tranStatus']?.toString())) {
      //     if (mounted) {
      //       _setPaymentProcessing(false);
      //       _paymentResultHandled = false;
      //       AppPopupAlert.show(
      //         context,
      //         message: _enquiryUserMessage(oldResult),
      //         isError: true,
      //       );
      //     }
      //     return;
      //   }

      //   // إذا كانت العملية السابقة Declined/Cancelled أو لم توجد، نسمح بعملية جديدة.
      //   await _clearPendingPaymentReference(accountNumber: accountNumber);
      // }

      await _savePendingPaymentReference(
        accountNumber: accountNumber,
        referenceId: referenceId,
      );

      PaymentDebugService.addEvent(
        title: 'Payment reference saved before Sale',
        description: 'accountNumber=$accountNumber posMessageId=$referenceId',
      );

      await MineSecService.startPayment(
        amount: amount * 10,
        referenceId: referenceId,
      );
    } catch (e, stack) {
      final accountNumber = _accountNumber;

      if (_isPaymentAppLaunchFailure(e)) {
        // Tabadul لم يفتح، لذلك لا توجد عملية دفع حقيقية.
        // نحذف المرجع حتى لا يمنع المحاولة التالية.
        await _clearPendingPaymentReference(accountNumber: accountNumber);

        if (!mounted) return;

        _setPaymentProcessing(false);
        _paymentResultHandled = false;

        AppPopupAlert.show(
          context,
          message:
              'تعذر فتح تطبيق الدفع Tabadul. '
              'تأكد من تثبيت أحدث نسخة من التطبيق وأنه مفعّل على الجهاز، '
              'ثم حاول مرة أخرى.',
          isError: true,
        );

        return;
      }

      // في الأخطاء الأخرى لا نحذف المرجع تلقائيًا؛
      // فقد تكون عملية الدفع بدأت فعلًا ولم يصل الرد.
      if (!mounted) return;

      _setPaymentProcessing(false);
      _paymentResultHandled = false;

      AppPopupAlert.show(
        context,
        message:
            'تعذر بدء عملية الدفع. '
            'لم تتم إعادة العملية تلقائيًا حفاظًا على عدم تكرار الخصم.',
        isError: true,
      );
    }
  }

  String _createPaymentReference({
    required String type,
    required String recordId,
  }) {
    final cleanType = type.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');

    final cleanRecordId = recordId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');

    final key = '$cleanType|$cleanRecordId';

    return _paymentReferences.putIfAbsent(
      key,
      () =>
          'ACC-$cleanType-$cleanRecordId-'
          '${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  Widget _buildDetailsScreen() {
    return Stack(
      children: [
        Directionality(
          textDirection: ui.TextDirection.rtl,
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            backgroundColor: _background,
            body: SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1180),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildSubscriberSummary(),
                              const SizedBox(height: 16),
                              _buildTabs(),
                              const SizedBox(height: 14),
                              Expanded(child: _buildTabContent(_selectedTab)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        BwaLoadingOverlay(isLoading: _isPrintingPayment),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final accountAsync = ref.watch(
      customerAccountDetailsProvider(_accountNumber),
    );

    return accountAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) =>
          Scaffold(body: Center(child: Text('تعذر تحميل بيانات الحساب'))),
      data: (latestAccountDetails) {
        // Keeps the local getter synchronized with the provider response.
        _latestAccountDetails = latestAccountDetails;
        return _buildDetailsScreen();
      },
    );
  }

  Widget _buildHeader() {
    return Directionality(
      textDirection: ui.TextDirection.ltr,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 28, 18, 22),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_blue, _navyDark],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          boxShadow: [
            BoxShadow(
              color: Color(0x33102A43),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            _headerIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'رجوع',
              onPressed: () => Navigator.of(context).pop(),
            ),
            const Expanded(
              child: Column(
                children: [
                  Text(
                    'تفاصيل المشترك',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'بيانات الحساب والفواتير والتحصيل',
                    style: TextStyle(
                      color: Color(0xFFE8F8FB),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(.24)),
                  ),
                  child: IconButton(
                    tooltip: 'تحديث البيانات',
                    onPressed: _isRefreshing ? null : _refreshAccountData,
                    icon: _isRefreshing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            color: Colors.white,
                            size: 23,
                          ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(.24)),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(.24)),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white, size: 21),
      ),
    );
  }

  Widget _buildSubscriberSummary() {
    return _surfaceCard(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE8F8FB), Color(0xFFC8EEF4)],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: _cyan.withOpacity(.35), width: 2),
                ),
                child: const Icon(Icons.person_rounded, color: _blue, size: 37),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _display(subscriber.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _navy,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < 600 ? 2 : 3;
              final width =
                  (constraints.maxWidth - ((columns - 1) * 10)) / columns;

              final fields = [
                _summaryItem(
                  Icons.badge_outlined,
                  'رقم الحساب',
                  subscriber.account,
                ),
                _summaryItem(
                  Icons.speed_rounded,
                  'نوع التحصيل',
                  subscriber.accountDetails.customerDetails!.collectionType,
                ),
                _summaryItem(
                  Icons.phone_outlined,
                  'رقم الهاتف',
                  subscriber.phone,
                ),
                _summaryItem(
                  Icons.location_on_outlined,
                  'العنوان',
                  subscriber.address,
                ),
              ];

              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: fields
                    .map((field) => SizedBox(width: width, child: field))
                    .toList(growable: false),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFD),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 30,
            decoration: BoxDecoration(
              color: _cyan.withOpacity(.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: _blue, size: 19),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Directionality(
                  textDirection: ui.TextDirection.ltr,
                  child: Text(
                    _display(value),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: [_shadow()],
      ),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(child: _tabItem(i, _tabs[i].$1, _tabs[i].$2)),
        ],
      ),
    );
  }

  Widget _tabItem(int index, IconData icon, String title) {
    final active = _selectedTab == index;

    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
        decoration: BoxDecoration(
          color: active ? _cyan : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 105;
            final label = Text(
              title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _navy,
                fontSize: compact ? 9 : 11,
                height: 1.1,
                fontWeight: FontWeight.w900,
              ),
            );

            return compact
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: active ? _navy : _blue, size: 17),
                      const SizedBox(height: 3),
                      label,
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: active ? _navy : _blue, size: 18),
                      const SizedBox(width: 4),
                      Flexible(child: label),
                    ],
                  );
          },
        ),
      ),
    );
  }

  Widget _buildTabContent(int index) {
    switch (index) {
      case 1:
        return _buildDebtsTab();
      case 2:
        return _buildInstallmentsTab();
      case 3:
        return _buildRemainingInstallmentTab();
      case 4:
        return _buildPeriodicClaimsTab();
      case 5:
        return _buildPaymentHistoryTab();
      default:
        return _buildInvoicesTab();
    }
  }

  String _paymentSourceLabel(String sourceType) {
    switch (sourceType.trim().toUpperCase()) {
      case 'DBT':
        return 'ديون';
      case 'INV':
        return 'فاتورة';
      case 'IVD':
        return 'فاتورة';
      case 'INS':
        return 'أقساط ديون';
      case 'NRC':
        return 'مطالبات غير دورية';
      case 'MTI':
        return 'تقسيط مقياس';
      default:
        return sourceType.trim().isEmpty ? 'غير محدد' : sourceType;
    }
  }

  IconData _paymentSourceIcon(String sourceType) {
    switch (sourceType.trim().toUpperCase()) {
      case 'DBT':
        return Icons.layers_rounded;
      case 'INS':
        return Icons.pie_chart_rounded;
      case 'NRC':
        return Icons.note_alt_outlined;
      case 'MTI':
        return Icons.water_drop_rounded;
      default:
        return Icons.payments_rounded;
    }
  }

  Widget _buildPaymentHistoryTab() {
    final allPayments =
        List<PaymentHistoryModel>.from(accountDetails.paymentHistory)..sort((
          a,
          b,
        ) {
          final aDate = a.paymentDate ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bDate = b.paymentDate ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bDate.compareTo(aDate);
        });

    final payments = _paymentHistoryFilter == 'ALL'
        ? allPayments
        : allPayments
              .where(
                (payment) =>
                    payment.paymentSourceType.trim().toUpperCase() ==
                    _paymentHistoryFilter,
              )
              .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildPaymentHistoryFilter(),
        const SizedBox(height: 12),
        Expanded(
          child: payments.isEmpty
              ? _emptyTab(
                  _paymentHistoryFilter == 'ALL'
                      ? 'لا توجد عمليات دفع لهذا الحساب'
                      : 'لا توجد مدفوعات من النوع المحدد',
                )
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                  itemCount: payments.length,
                  itemBuilder: (context, index) {
                    return _paymentHistoryCard(payment: payments[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPaymentHistoryFilter() {
    const filters = <String, String>{
      'ALL': 'الكل',
      'DBT': 'الديون',
      'INS': 'أقساط الديون',
      'MTI': 'تقسيط مقياس',
      'NRC': 'مطالبات',
    };

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [_shadow()],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.entries
              .map((entry) {
                final selected = _paymentHistoryFilter == entry.key;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    selected: selected,
                    label: Text(entry.value),
                    avatar: Icon(
                      entry.key == 'ALL'
                          ? Icons.list_alt_rounded
                          : _paymentSourceIcon(entry.key),
                      size: 17,
                      color: selected ? _navy : _blue,
                    ),
                    selectedColor: _cyan,
                    backgroundColor: const Color(0xFFF8FCFD),
                    side: BorderSide(color: selected ? _blue : _border),
                    labelStyle: const TextStyle(
                      color: _navy,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _paymentHistoryFilter = entry.key;
                      });
                    },
                  ),
                );
              })
              .toList(growable: false),
        ),
      ),
    );
  }

  Widget _paymentHistoryCard({required PaymentHistoryModel payment}) {
    final sourceType = payment.paymentSourceType.trim().toUpperCase();
    final sourceLabel = _paymentSourceLabel(sourceType);
    final paymentType = _paymentTypeForReceipt(sourceType);
    final reference = payment.paymentRefNo?.toString() ?? '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
        boxShadow: [_shadow()],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_blue, _navyDark],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.14),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: Colors.white.withOpacity(.24)),
                  ),
                  child: Icon(
                    _paymentSourceIcon(sourceType),
                    color: const Color(0xFFB9F3F2),
                    size: 23,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sourceLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'تاريخ الدفع: ${_formatDateTime(payment.paymentDate)}',
                        style: const TextStyle(
                          color: Color(0xFFE8F8FB),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE4F7EA),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Text(
                    'مدفوع',
                    style: TextStyle(
                      color: Color(0xFF218C4A),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: _paymentHistoryMetric(
                    label: 'المبلغ المدفوع',
                    value: NumberFormat('#,##0.000').format(payment.amount),
                    icon: Icons.payments_rounded,
                    valueColor: _success,
                    backgroundColor: const Color(0xFFEAF8F1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _paymentHistoryMetric(
                    label: 'رقم المرجع',
                    value: reference,
                    icon: Icons.numbers_rounded,
                    valueColor: _navy,
                    backgroundColor: const Color(0xFFE8F8FB),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _border),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: _printButton(
              label: 'طباعة الوصل',
              onPressed: () => _printPaymentReceipt(
                paymentType: paymentType,
                rrn: reference,
                amount: payment.amount,
                paymentMethod: 'طباعة يدوية',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _paymentHistoryMetric({
    required String label,
    required String value,
    required IconData icon,
    required Color valueColor,
    required Color backgroundColor,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: valueColor.withOpacity(.18)),
      ),
      child: Row(
        children: [
          Icon(icon, color: valueColor, size: 23),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: valueColor.withOpacity(.78),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: ui.TextDirection.ltr,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _paymentTypeForReceipt(String sourceType) {
    switch (sourceType.trim().toUpperCase()) {
      case 'DBT':
        return 'مديونية';
      case 'IVD':
        return 'فاتورة';
      case 'INV':
        return 'فاتورة';
      case 'INS':
        return 'قسط مديونية';
      case 'NRC':
        return 'مطالبة غير دورية';
      case 'MTI':
        return 'تقسيط مقياس';
      default:
        return _paymentSourceLabel(sourceType);
    }
  }

  Widget _buildInvoicesTab() {
    final invoice = accountDetails.invoice;
    if (invoice == null) {
      return _emptyTab('لا توجد فواتير مستحقة لهذا الحساب');
    }

    return _invoiceCard(invoice);
  }

  Widget _invoiceCard(InvoiceModel invoice) {
    final isCollected = _isCollectedInvoice(invoice);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(.10),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_blue, _navyDark],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.14),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white.withOpacity(.24)),
                  ),
                  child: const Icon(
                    Icons.receipt_long_rounded,
                    color: Color(0xFFB9F3F2),
                    size: 25,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'الفاتورة الحالية',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'رقم الفاتورة: ${_display(invoice.invoiceNumber)}',
                        style: const TextStyle(
                          color: Color(0xFFE8F8FB),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                _statusChip(
                  _display(invoice.invoiceStatusName),
                  isCollected: isCollected,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _invoiceAmountHighlight(
                  invoice.totalInvoiceAmount,
                  invoice.totalDueAmount,
                  isCollected: isCollected,
                ),

                const SizedBox(height: 16),
                _invoiceSectionTitle('بيانات الفاتورة'),
                const SizedBox(height: 10),
                // _invoiceReceiptRow(
                //   icon: Icons.home_work_outlined,
                //   label: 'نوع الاستخدام',
                //   value: _display(invoice.usageTypeName),
                // ),
                _invoiceReceiptDivider(),
                _invoiceReceiptRow(
                  icon: Icons.category_outlined,
                  label: 'نوع الفاتورة',
                  value: _display(invoice.invoiceTypeName),
                ),

                if (invoice.payment?.paymentRefNo != null) ...[
                  _invoiceReceiptDivider(),
                  _invoiceReceiptRow(
                    icon: Icons.numbers_rounded,
                    label: 'رقم مرجع الدفع',
                    value: invoice.payment!.paymentRefNo.toString(),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: Row(
              children: [
                if (isCollected) ...[
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isPrintingPayment
                            ? null
                            : () {
                                _printPaymentReceipt(
                                  paymentType: 'فاتورة',
                                  rrn:
                                      invoice.payment?.paymentRefNo
                                          ?.toString() ??
                                      '-',
                                  amount: invoice.totalInvoiceAmount,
                                  paymentMethod: 'جهاز نقطة البيع',
                                );
                              },
                        icon: const Icon(Icons.print_rounded, size: 20),
                        label: const Text('طباعة الفاتورة'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _navy,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: _navy.withOpacity(.45),
                          disabledForegroundColor: Colors.white.withOpacity(
                            .75,
                          ),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                // زر الدفع يظهر فقط إذا كانت الفاتورة غير محصلة
                if (!isCollected) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: _payButton(
                      label: 'دفع الفاتورة',
                      amount: invoice.totalDueAmount,
                      paymentType: 'فاتورة',
                      paymentRefNo: invoice.payment?.paymentRefNo?.toString(),
                      isInvoicePayment: true,
                      referenceId: _createPaymentReference(
                        type: 'INV',
                        recordId:
                            invoice.payment?.paymentRefNo?.toString() ?? '-',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _invoiceSectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: _cyan,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          title,
          style: const TextStyle(
            color: _navy,
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 15),
      ],
    );
  }

  Widget _invoiceReceiptRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 34,
            decoration: BoxDecoration(
              color: _cyan.withOpacity(.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _blue, size: 18),
          ),
          const SizedBox(width: 9),
          Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 350,
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _navy,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _invoiceReceiptDivider() {
    return const Divider(height: 1, color: _border);
  }

  Widget _invoiceHeaderCell(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 9,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _invoiceAmountHighlight(
    double invoiceAmount,
    double dueAmount, {
    required bool isCollected,
  }) {
    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          if (!isCollected) ...[
            Expanded(
              child: _amountSummaryTile(
                icon: Icons.receipt_long_rounded,
                label: 'قيمة الفاتورة',
                value: NumberFormat('#,##0.000').format(invoiceAmount),
                backgroundColor: const Color(0xFFE8F8FB),
                borderColor: const Color(0xFFBFE7EE),
                labelColor: _navy,
                valueColor: _blue,
              ),
            ),
          ],

          const SizedBox(width: 8),
          Expanded(
            child: _amountSummaryTile(
              icon: Icons.payments_rounded,
              label: !isCollected ? 'المبلغ المستحق للتسديد' : 'المبلغ المدفوع',
              value: NumberFormat('#,##0.000').format(dueAmount),
              backgroundColor: !isCollected
                  ? const Color(0xFFFFF3F2)
                  : const Color(0xFFEAF8F1),
              borderColor: !isCollected
                  ? const Color(0xFFF4C7C3)
                  : const Color(0xFFBFE7EE),
              labelColor: !isCollected ? const Color(0xFF9B4C4C) : _success,
              valueColor: !isCollected ? Color(0xFFD85B5B) : _success,
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountSummaryTile({
    required IconData icon,
    required String label,
    required String value,
    required Color backgroundColor,
    required Color borderColor,
    required Color labelColor,
    required Color valueColor,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 65),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.78),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: valueColor, size: 25),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 2,
                  softWrap: true,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: labelColor,
                    fontSize: 13,
                    height: 1.15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    textDirection: ui.TextDirection.ltr,
                    style: TextStyle(
                      color: valueColor,
                      fontSize: 18,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDebtPaymentDialog(OpenDebtModel debt) async {
    final controller = TextEditingController();
    var mode = 'full';
    String? error;
    var isFormattingAmount = false;
    var dialogClosed = false;
    final referenceId = _createPaymentReference(
      type: 'DEBT',
      recordId: debt.payment?.paymentRefNo?.toString() ?? subscriber.account,
    );

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final partial = mode == 'partial';
          final entered = double.tryParse(
            controller.text.replaceAll(',', '').trim(),
          );

          Future<void> continuePayment() async {
            if (dialogClosed) return;

            final amount = partial ? entered : debt.amount;

            if (amount == null || amount <= 0) {
              setDialogState(() => error = 'يرجى إدخال مبلغ أكبر من صفر');
              return;
            }

            // الحساب على 3 منازل عشرية لتجنب مشاكل double.
            // مثال:
            // 5650.160 تصبح 5650160
            // 5650.163 تصبح 5650163
            const precision = 1000;

            final enteredAmountInThousandths = (amount * precision).round();

            final debtAmountInThousandths = (debt.amount * precision).round();

            if (enteredAmountInThousandths > debtAmountInThousandths) {
              setDialogState(
                () => error = 'المبلغ لا يمكن أن يتجاوز إجمالي الدين',
              );
              return;
            }

            // توحيد المبلغ إلى 3 منازل عشرية قبل إرساله للدفع.
            final normalizedAmount = enteredAmountInThousandths / precision;

            final type = partial ? 'مديونية جزئية' : 'مديونية كاملة';

            if (!mounted) return;

            setState(() {
              _selectedDebtPaymentType = type;
              _selectedDebtPaymentAmount = normalizedAmount;
            });

            dialogClosed = true;

            FocusManager.instance.primaryFocus?.unfocus();

            Navigator.of(dialogContext).pop();

            await _startReservedPayment(
              amount: normalizedAmount,
              referenceId: referenceId,
              receiptType: type,
              paymentRefNo: debt.payment?.paymentRefNo?.toString(),
              isInvoicePayment: false,
            );
          }

          return Dialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 28,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
            clipBehavior: Clip.antiAlias,
            child: Directionality(
              textDirection: ui.TextDirection.rtl,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_blue, _navyDark],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(.15),
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(
                                  color: Colors.white.withOpacity(.25),
                                ),
                              ),
                              child: const Icon(
                                Icons.account_balance_wallet_rounded,
                                color: Color(0xFFB9F3F2),
                                size: 25,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'تسديد المديونية',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'اختر نوع التسديد ثم تابع الدفع',
                                    style: TextStyle(
                                      color: Color(0xFFE8F8FB),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(),
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _dialogAmountInfo('إجمالي الدين', debt.amount),
                            const SizedBox(height: 16),
                            const Text(
                              'طريقة التسديد',
                              style: TextStyle(
                                color: _navy,
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 9),
                            _debtModeTile(
                              selected: !partial,
                              icon: Icons.done_all_rounded,
                              title: 'دفع كلي',
                              subtitle: 'تسديد كامل قيمة المديونية',
                              onTap: () => setDialogState(() {
                                mode = 'full';
                                error = null;
                                controller.clear();
                              }),
                            ),
                            const SizedBox(height: 9),
                            _debtModeTile(
                              selected: partial,
                              icon: Icons.payments_outlined,
                              title: 'دفع جزئي',
                              subtitle: 'تحديد مبلغ أقل من إجمالي الدين',
                              onTap: () => setDialogState(() {
                                mode = 'partial';
                                error = null;
                              }),
                            ),
                            if (partial) ...[
                              const SizedBox(height: 12),
                              TextField(
                                controller: controller,
                                autofocus: true,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                onChanged: (rawValue) {
                                  if (isFormattingAmount || dialogClosed)
                                    return;

                                  final raw = rawValue.replaceAll(',', '');
                                  final valid = RegExp(
                                    r'^\d*(\.\d*)?$',
                                  ).hasMatch(raw);
                                  if (!valid) return;

                                  final parts = raw.split('.');
                                  final integerPart = parts.first;
                                  final decimalPart = parts.length > 1
                                      ? parts[1]
                                      : null;
                                  final formattedInteger = integerPart.isEmpty
                                      ? ''
                                      : NumberFormat('#,##0').format(
                                          int.tryParse(integerPart) ?? 0,
                                        );
                                  final formatted = decimalPart == null
                                      ? formattedInteger
                                      : '$formattedInteger.$decimalPart';

                                  if (formatted != rawValue) {
                                    isFormattingAmount = true;
                                    controller.value = TextEditingValue(
                                      text: formatted,
                                      selection: TextSelection.collapsed(
                                        offset: formatted.length,
                                      ),
                                    );
                                    isFormattingAmount = false;
                                  }

                                  setDialogState(() => error = null);
                                },
                                decoration: InputDecoration(
                                  labelText: 'مبلغ الدفع الجزئي',
                                  hintText: 'أدخل المبلغ بالدينار العراقي',
                                  prefixIcon: const Icon(
                                    Icons.payments_rounded,
                                    color: _blue,
                                  ),
                                  suffixText: 'د.ع',
                                  filled: true,
                                  fillColor: const Color(0xFFF8FCFD),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: _border,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: _border,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: _blue,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            if (error != null) ...[
                              const SizedBox(height: 9),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F1),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFFFCACA),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.info_outline_rounded,
                                      color: Color(0xFFC62828),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        error!,
                                        style: const TextStyle(
                                          color: Color(0xFFC62828),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () =>
                                        Navigator.of(dialogContext).pop(),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: _navy,
                                      side: const BorderSide(color: _border),
                                      minimumSize: const Size.fromHeight(48),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                    ),
                                    child: const Text('إلغاء'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: continuePayment,
                                    icon: const Icon(
                                      Icons.arrow_back_rounded,
                                      size: 19,
                                    ),
                                    label: const Text('متابعة الدفع'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _payGreen,
                                      minimumSize: const Size.fromHeight(48),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      textStyle: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    dialogClosed = true;
    FocusManager.instance.primaryFocus?.unfocus();
    // ننتظر انتهاء frame وإغلاق keyboard قبل التخلص من controller.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    controller.dispose();
  }

  Widget _debtModeTile({
    required bool selected,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? _cyan.withOpacity(.10) : const Color(0xFFFAFDFE),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? _blue : _border,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Radio<bool>(
              value: true,
              groupValue: selected,
              onChanged: (_) => onTap(),
              activeColor: _blue,
              visualDensity: VisualDensity.compact,
            ),
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: selected ? _blue : _blue.withOpacity(.08),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : _blue,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _navy,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dialogAmountInfo(String label, double amount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FCFD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            NumberFormat('#,##0.000').format(amount),
            textDirection: ui.TextDirection.ltr,
            style: const TextStyle(
              color: _navy,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printSelectedDebtReceipt(OpenDebtModel debt) async {
    // الطباعة مباشرة بدون Popup. إذا لم يوجد اختيار سابق نطبع الدين كاملاً.
    final type = _selectedDebtPaymentType ?? 'مديونية كاملة';
    final amount = _selectedDebtPaymentAmount ?? debt.amount;

    if (amount <= 0) {
      AppPopupAlert.show(
        context,
        message: 'لا يوجد مبلغ صالح للطباعة',
        isError: true,
      );
      return;
    }

    await _printPaymentReceipt(
      paymentType: type,
      rrn: debt.payment?.paymentRefNo?.toString() ?? '-',
      amount: amount,
      paymentMethod: 'طباعة يدوية',
    );
  }

  Widget _buildDebtsTab() {
    final debt = accountDetails.openDebt;
    if (debt == null) {
      return _emptyTab('لا توجد ديون غير مقسطة لهذا الحساب');
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 12),
      child: _openDebtCard(debt),
    );
  }

  Widget _openDebtCard(OpenDebtModel debt) {
    final paymentReference = debt.payment?.paymentRefNo?.toString() ?? '-';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_blue, _navyDark],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.12),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: Colors.white.withOpacity(.18)),
                  ),
                  child: const Icon(
                    Icons.layers_rounded,
                    color: _cyan,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الديون المفتوحة',
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: 'Tajawal',
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'المبلغ المطلوب للتسديد',
                        style: TextStyle(
                          color: Color(0xFFBFEAF0),
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                // Container(
                //   padding: const EdgeInsets.symmetric(
                //     horizontal: 9,
                //     vertical: 6,
                //   ),
                //   decoration: BoxDecoration(
                //     color: const Color(0xFFFFF3F2),
                //     borderRadius: BorderRadius.circular(16),
                //   ),
                //   child: const Text(
                //     'مستحق',
                //     style: TextStyle(
                //       color: Color(0xFFD85B5B),
                //       fontFamily: 'Tajawal',
                //       fontSize: 10,
                //       fontWeight: FontWeight.w900,
                //     ),
                //   ),
                // ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 25, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _debtAmountHighlight(debt.amount),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 3,
                      height: 17,
                      decoration: BoxDecoration(
                        color: _cyan,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 7),
                    const Expanded(
                      child: Text(
                        'بيانات الدفع',
                        style: TextStyle(
                          color: _navy,
                          fontFamily: 'Tajawal',
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.numbers_rounded,
                        color: _navyDark,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'رقم مرجع الدفع',
                          style: TextStyle(
                            color: _muted,
                            fontFamily: 'Tajawal',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          paymentReference,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: ui.TextDirection.ltr,
                          style: const TextStyle(
                            color: _navy,
                            fontFamily: 'Tajawal',
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Divider(),

          Container(
            padding: const EdgeInsets.fromLTRB(13, 25, 13, 11),

            child: Row(
              children: [
                // Expanded(
                //   child: _printButton(
                //     label: 'طباعة الدين',
                //     onPressed: () => _printSelectedDebtReceipt(debt),
                //   ),
                // ),
                // const SizedBox(width: 8),
                Expanded(
                  child: _payButton(
                    label: 'تسديد الدين',
                    amount: debt.amount,
                    referenceId: _createPaymentReference(
                      type: 'DEBT',
                      recordId: subscriber
                          .accountDetails
                          .openDebt!
                          .payment!
                          .paymentRefNo
                          .toString(),
                    ),
                    onPressedOverride: () => _showDebtPaymentDialog(debt),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _debtAmountHighlight(double amount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF2D1CE)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(11),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD85B5B).withOpacity(.10),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Color(0xFFD85B5B),
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'إجمالي الدين',
              style: TextStyle(
                color: Color(0xFF874949),
                fontFamily: 'Tajawal',
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 250),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                NumberFormat('#,##0.000').format(amount),
                textDirection: ui.TextDirection.ltr,
                style: const TextStyle(
                  color: Color(0xFFD85B5B),
                  fontFamily: 'Tajawal',
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstallmentsTab() {
    final installments = accountDetails.installmentSchedule;

    if (installments.isEmpty) {
      return _emptyTab('لا توجد أقساط ديون لهذا الحساب');
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
      child: Column(
        children: installments
            .asMap()
            .entries
            .map((entry) {
              final installment = entry.value;

              final paymentReference = installment.payment?.paymentRefNo
                  ?.toString();

              final recordId =
                  paymentReference ??
                  'SEQ-${installment.sequenceNo ?? entry.key}';

              return _installmentCard(
                key: ValueKey<String>(
                  'installment-${entry.key}-${installment.sequenceNo}',
                ),
                sequenceNo: installment.sequenceNo?.toString() ?? '-',
                dueDate: _formatDate(installment.dueDate),
                rrn: paymentReference ?? '-',
                amount: installment.amount,
                paidAmount: installment.paidAmount,
                referenceId: _createPaymentReference(
                  type: 'INST',
                  recordId: recordId,
                ),
              );
            })
            .toList(growable: false),
      ),
    );
  }

  Widget _installmentCard({
    required Key key,
    required String sequenceNo,
    required String dueDate,
    required String rrn,
    required double amount,
    required double paidAmount,
    required String referenceId,
  }) {
    final isPaid = paidAmount >= amount;
    final double progress = amount <= 0
        ? 0
        : (paidAmount / amount).clamp(0.0, 1.0).toDouble();
    final remaining = (amount - paidAmount).clamp(0.0, amount).toDouble();

    final statusColor = isPaid ? _success : const Color(0xFFD85B5B);
    final statusBackground = isPaid
        ? const Color(0xFFEAF8F1)
        : const Color(0xFFFFF3F2);

    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(.09),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // نفس رأس كارد الفاتورة
          Container(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 5),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_blue, _navyDark],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 35,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(.25)),
                  ),
                  child: const Icon(
                    Icons.pie_chart_rounded,
                    color: Color(0xFFB9F3F2),
                    size: 23,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'قسط رقم $sequenceNo',
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Tajawal',
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'تاريخ الاستحقاق: $dueDate',
                        style: const TextStyle(
                          color: Color(0xFFE8F8FB),
                          fontFamily: 'Tajawal',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusBackground,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isPaid ? 'مسدد' : 'غير مسدد',
                        style: TextStyle(
                          color: statusColor,
                          fontFamily: 'Tajawal',
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _installmentMetric(
                        label: 'قيمة القسط',
                        value: NumberFormat('#,##0.000').format(amount),
                        icon: Icons.receipt_long_rounded,
                        valueColor: _navy,
                        backgroundColor: const Color(0xFFE8F8FB),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _installmentMetric(
                        label: isPaid ? 'المبلغ المدفوع' : 'المبلغ المتبقي',
                        value: NumberFormat(
                          '#,##0.000',
                        ).format(isPaid ? paidAmount : remaining),
                        icon: isPaid
                            ? Icons.check_circle_outline_rounded
                            : Icons.payments_rounded,
                        valueColor: isPaid ? _success : const Color(0xFFD85B5B),
                        backgroundColor: isPaid
                            ? const Color(0xFFEAF8F1)
                            : const Color(0xFFFFF3F2),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (isPaid) ...[
            const Divider(height: 1, color: _border),
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 5, 13, 11),
              child: Center(
                child: SizedBox(
                  width: 180,
                  child: _printButton(
                    label: 'طباعة',
                    onPressed: () => _printPaymentReceipt(
                      paymentType: 'قسط مديونية',
                      rrn: rrn,
                      amount: paidAmount,
                      paymentMethod: 'طباعة يدوية',
                    ),
                  ),
                ),
              ),
            ),
          ] else ...[
            const Divider(height: 1, color: _border),
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 5, 13, 11),
              child: Center(
                child: SizedBox(
                  width: 180,
                  child: _payButton(
                    label: 'دفع القسط',
                    amount: amount,
                    paymentType: 'قسط مديونية',
                    paymentRefNo: rrn,
                    isInvoicePayment: false,
                    referenceId: referenceId,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _installmentMetric({
    required String label,
    required String value,
    required IconData icon,
    required Color valueColor,
    required Color backgroundColor,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: valueColor.withOpacity(.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.76),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: valueColor, size: 22),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: valueColor.withOpacity(.78),
                    fontFamily: 'Tajawal',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    textDirection: ui.TextDirection.ltr,
                    style: TextStyle(
                      color: valueColor,
                      fontFamily: 'Tajawal',
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemainingInstallmentTab() {
    final remaining = accountDetails.remainingMeterInstallment;
    if (remaining == null) {
      return _emptyTab('لا يوجد مبلغ متبقٍ من قسط المقياس');
    }

    return _remainingMeterCard(remaining);
  }

  Widget _remainingMeterCard(RemainingMeterInstallmentModel remaining) {
    final paymentReference = remaining.payment?.paymentRefNo?.toString() ?? '-';
    final remainingAmount = NumberFormat(
      '#,##0.000',
    ).format(remaining.remainingAmount);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(.08),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // هيدر مضغوط وأنيق
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_navy, _navyDark],
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.12),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: Colors.white.withOpacity(.18)),
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    color: _cyan,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'المتبقي من قسط المقياس',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'المبلغ المطلوب للتسديد',
                        style: TextStyle(
                          color: Color(0xFFBFEAF0),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // المبلغ الرئيسي
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7F6),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF2D1CE)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(11),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFD85B5B).withOpacity(.10),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: Color(0xFFD85B5B),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'القيمة المتبقية',
                          style: TextStyle(
                            color: Color(0xFF874949),
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            fontFamily: 'Tajawal',
                          ),
                        ),
                      ),
                      Text(
                        remainingAmount,
                        textDirection: ui.TextDirection.ltr,
                        style: const TextStyle(
                          color: Color(0xFFD85B5B),
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // بيانات الدفع
                Row(
                  children: [
                    Container(
                      width: 3,
                      height: 17,
                      decoration: BoxDecoration(
                        color: _cyan,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 7),
                    const Expanded(
                      child: Text(
                        'بيانات الدفع',
                        style: TextStyle(
                          color: _navy,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.numbers_rounded,
                        color: _navyDark,
                        size: 17,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'رقم مرجع الدفع',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Tajawal',
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          paymentReference,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: ui.TextDirection.ltr,
                          style: const TextStyle(
                            color: _navy,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Tajawal',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20),
          Divider(),

          Container(
            padding: const EdgeInsets.fromLTRB(13, 20, 13, 11),
            child: Row(
              children: [
                // Expanded(
                //   child: _printButton(
                //     label: 'طباعة',
                //     onPressed: () => _printPaymentReceipt(
                //       paymentType: 'متبقي من قيمة المقياس',
                //       rrn: paymentReference,
                //       amount: remaining.remainingAmount,
                //       paymentMethod: 'طباعة يدوية',
                //     ),
                //   ),
                // ),
                // const SizedBox(width: 8),
                Expanded(
                  child: _payButton(
                    label: 'دفع القسط',
                    amount: remaining.remainingAmount,
                    paymentType: 'متبقي من قيمة المقياس',
                    paymentRefNo: paymentReference,
                    isInvoicePayment: false,
                    referenceId: _createPaymentReference(
                      type: 'METER',
                      recordId: paymentReference,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodicClaimsTab() {
    final charges = accountDetails.billableCharges;

    if (charges.isEmpty) {
      return _emptyTab('لا توجد مطالبات غير دورية لهذا الحساب');
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: Column(
        children: charges
            .asMap()
            .entries
            .map((entry) {
              final index = entry.key;
              final charge = entry.value;

              final key = ValueKey<String>(
                'non-periodic-charge-$index-${charge.chargeType}',
              );

              final paymentRefNo = charge.payment?.paymentRefNo;

              return _billableChargeCard(
                key: key,
                chargeType: _display(charge.chargeType),
                amount: charge.amount,
                paymentRefNo: paymentRefNo?.toString() ?? '-',
                paymentReferenceId: paymentRefNo!.toString(),
              );
            })
            .toList(growable: false),
      ),
    );
  }

  Widget _billableChargeCard({
    required Key key,
    required String chargeType,
    required double amount,
    required String paymentRefNo,
    required String paymentReferenceId,
  }) {
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [_shadow()],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _compactRecordHeader(
            'مطالبات غير دورية',
            Icons.note_alt_outlined,
            _blue,
            '',
            [CardField('نوع المطالبة', chargeType, Icons.category_outlined)],
            headerFontSize: 20,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
            child: Row(
              children: [
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(8),

                    child: Row(
                      children: [
                        Expanded(
                          child: _amountOrDetail(
                            CardField(
                              'المبلغ',
                              NumberFormat('#,##0.000').format(amount),
                              Icons.payments_outlined,
                            ),
                            _blue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _amountOrDetail(
                            CardField(
                              'رقم مرجع الدفع',
                              paymentRefNo,
                              Icons.numbers_rounded,
                            ),
                            _blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Row(
              children: [
                // Expanded(
                //   child: _printButton(
                //     label: 'طباعة',
                //     onPressed: () => _printPaymentReceipt(
                //       paymentType: 'خدمات فنية',
                //       rrn: paymentRefNo,
                //       amount: amount,
                //       paymentMethod: 'طباعة يدوية',
                //     ),
                //   ),
                // ),
                // const SizedBox(width: 10),
                Expanded(
                  child: _payButton(
                    label: 'دفـع',
                    amount: amount,
                    paymentType: 'خدمات فنية',
                    paymentRefNo: paymentRefNo,
                    isInvoicePayment: false,
                    referenceId: _createPaymentReference(
                      type: 'CHARGE',
                      recordId: paymentReferenceId,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _scrollTab({required Widget child}) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      child: child,
    );
  }

  Widget _compactRecordHeader(
    String title,
    IconData icon,
    Color accent,
    String status,
    List<CardField> fields, {
    double headerFontSize = 15,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      color: accent,
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 15),
          ),
          const SizedBox(width: 6),
          ...fields.asMap().entries.expand(
            (entry) => [
              if (entry.key > 0) _headerDivider(),
              Expanded(
                child: _headerCell(
                  entry.value.label,
                  entry.value.value,
                  fontSize: headerFontSize,
                ),
              ),
            ],
          ),
          if (status.isNotEmpty) ...[
            _headerDivider(),
            Expanded(flex: 2, child: _invoiceStatus(title, status)),
          ],
        ],
      ),
    );
  }

  Widget _headerDivider() {
    return Container(
      width: 1,
      height: 24,
      color: Colors.white.withOpacity(.35),
      margin: const EdgeInsets.symmetric(horizontal: 5),
    );
  }

  Widget _headerCell(String label, String value, {double fontSize = 10}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(
            flex: 3,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(.82),
                fontSize: 15,
                height: 1.15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(width: 8),

          Container(width: 1, height: 22, color: Colors.white.withOpacity(.30)),

          const SizedBox(width: 8),

          Flexible(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white.withOpacity(.22)),
              ),
              child: Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                textDirection: ui.TextDirection.rtl,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _invoiceStatus(String title, String status) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title.contains('الديون') ? 'حالة السداد' : 'حالة القسط',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        _statusChip(status),
      ],
    );
  }

  Widget _amountOrDetail(CardField field, Color accent) {
    final isAmount = field.label == 'المبلغ' || field.label == 'المدفوع';
    final valueColor = isAmount ? const Color(0xFFC62828) : _navy;
    final background = isAmount ? const Color(0xFFFFE1E1) : Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: valueColor.withOpacity(.18)),
      ),
      child: Row(
        children: [
          Icon(field.icon, color: valueColor, size: 25),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  field.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: valueColor.withOpacity(.80),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  field.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: ui.TextDirection.ltr,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contentCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return _surfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _cyan.withOpacity(.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: _blue, size: 20),
              ),
              const SizedBox(width: 9),
              Text(
                title,
                style: const TextStyle(
                  color: _navy,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          child,
        ],
      ),
    );
  }

  Widget _surfaceCard({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(16),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _border),
        boxShadow: [_shadow()],
      ),
      child: child,
    );
  }

  Widget _printButton({
    required String label,
    required VoidCallback onPressed,
  }) => SizedBox(
    height: 50,
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: _isPrintingPayment ? null : onPressed,
      icon: const Icon(Icons.print_rounded, size: 19),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        disabledBackgroundColor: _navy.withOpacity(.45),
        disabledForegroundColor: Colors.white.withOpacity(.75),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );

  Widget _payButton({
    required String label,
    required double amount,
    required String referenceId,
    String? paymentType,
    String? paymentRefNo,
    bool isInvoicePayment = false,
    VoidCallback? onPressedOverride,
  }) {
    final isThisButtonProcessing =
        isProcessing && _processingReferenceId == referenceId;

    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: isThisButtonProcessing
            ? null
            : onPressedOverride ??
                  () {
                    if (isProcessing) {
                      AppPopupAlert.show(
                        context,
                        message: 'توجد عملية دفع قيد التنفيذ',
                        isError: true,
                      );
                      return;
                    }
                    _startReservedPayment(
                      amount: amount,
                      referenceId: referenceId,
                      receiptType: paymentType,
                      paymentRefNo: paymentRefNo,
                      isInvoicePayment: isInvoicePayment,
                    );
                  },

        icon: isThisButtonProcessing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.payments_rounded, size: 20),

        label: Text(
          label,
        ), // Text(isThisButtonProcessing ? 'جاري الدفع...' : label),

        style: ElevatedButton.styleFrom(
          backgroundColor: _payGreen,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _payGreen.withOpacity(.45),
          disabledForegroundColor: Colors.white.withOpacity(.75),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _statusChip(String status, {bool isCollected = false}) {
    final backgroundColor = isCollected
        ? const Color(0xFFE4F7EA)
        : const Color(0xFFFFF3D6);

    final textColor = isCollected
        ? const Color(0xFF218C4A)
        : const Color(0xFFB7791F);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _display(status),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: textColor,
          fontSize: 16,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _emptyTab(String message) {
    return _contentCard(
      title: 'لا توجد بيانات',
      icon: Icons.inbox_outlined,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: BoxDecoration(
          color: _blue.withOpacity(.06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            const Icon(Icons.inbox_rounded, color: _blue, size: 36),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _display(String? value) {
    if (value == null || value.trim().isEmpty) return '-';
    return value;
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day';
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return '-';

    final local = date.toLocal();
    final datePart = DateFormat('yyyy-MM-dd').format(local);
    final timePart = DateFormat('HH:mm').format(local);
    return '$datePart  $timePart';
  }

  Future<void> _printPaymentReceipt({
    required String paymentType,
    required String rrn,
    required double amount,
    required String paymentMethod,
  }) async {
    if (_isPrintingPayment) {
      return;
    }

    setState(() {
      _isPrintingPayment = true;
    });

    final account = await ref.read(accountProvider.future);

    try {
      final granted = await requestBluetoothPermissions();

      if (!granted) {
        AppPopupAlert.show(
          context,
          message: 'يرجى السماح بصلاحيات Bluetooth من إعدادات الجهاز',
          isError: true,
        );

        return;
      }

      String? mac = await PrinterStorage.getMac();

      if (mac == null || mac.isEmpty) {
        final printers = await PrinterChannel.getPairedPrinters();

        if (printers.isEmpty) {
          AppPopupAlert.show(
            context,
            message:
                'لا توجد طابعة مقترنة. اربط الطابعة من إعدادات Bluetooth أولاً.',
            isError: true,
          );

          return;
        }

        final firstMac = printers.first['mac'];

        if (firstMac == null || firstMac.toString().isEmpty) {
          AppPopupAlert.show(
            context,
            message: 'تعذر تحديد عنوان الطابعة',
            isError: true,
          );

          return;
        }

        mac = firstMac.toString();
        await PrinterStorage.saveMac(mac);
      }

      // await Future<void>.delayed(const Duration(milliseconds: 100));

      final customer = accountDetails.customerDetails;

      final image = await _paymentPrintController.captureFromLongWidget(
        InheritedTheme.captureAll(
          context,
          Material(
            color: Colors.white,
            child: PaymentReceiptLayout(
              paymentType: paymentType,
              rrn: rrn,
              accountNo: customer?.accountNo ?? subscriber.account,
              customerName: customer?.customerName ?? subscriber.name,
              phone: customer?.mobileNumber ?? subscriber.phone,
              address: customer?.address ?? subscriber.address,
              collectionType: customer?.collectionType ?? '-',
              paymentMethod: paymentMethod,
              amount: amount,
              paymentDate: DateTime.now(),
              employeeName:
                  '${account.firstNameAr} ${account.fatherNameAr} ${account.familyNameAr}',
              verificationData: rrn,
            ),
          ),
        ),
        pixelRatio: 1,
        constraints: const BoxConstraints(
          minWidth: 576,
          maxWidth: 576,
          minHeight: 1,
          maxHeight: 3000,
        ),
      );

      // PrinterChannel.printImage ترجع void، لذلك ننتظرها فقط.
      // إذا لم ترمِ Exception نعتبر عملية الطباعة ناجحة.
      await PrinterChannel.printImage(mac: mac, image: image);

      if (mounted) {
        AppPopupAlert.show(
          context,
          message: 'تم إرسال وصل $paymentType إلى الطابعة',
          isError: false,
        );
      }

      return;
    } catch (error, stackTrace) {
      debugPrint('Payment receipt printing error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        AppPopupAlert.show(
          context,
          message: 'حدث خطأ أثناء تجهيز وصل الدفع',
          isError: true,
        );
      }
      return;
    } finally {
      if (mounted) {
        setState(() {
          _isPrintingPayment = false;
        });
      }
    }
  }

  BoxShadow _shadow() {
    return BoxShadow(
      color: _navy.withOpacity(.07),
      blurRadius: 16,
      offset: const Offset(0, 6),
    );
  }
}
