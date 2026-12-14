/// Models for GetCustomerAccountDetails API response.
///
/// The models intentionally use manual parsing so no code-generation
/// dependency is required and parsing remains lightweight.
class CustomerAccountDetailsModel {
  final bool hasPayables;
  final CustomerDetailsModel? customerDetails;
  final AccountMessageModel? message;
  final InvoiceModel? invoice;
  final OpenDebtModel? openDebt;
  final List<InstallmentScheduleModel> installmentSchedule;
  final List<BillableChargeModel> billableCharges;
  final RemainingMeterInstallmentModel? remainingMeterInstallment;
  final List<PaymentHistoryModel> paymentHistory;

  const CustomerAccountDetailsModel({
    required this.hasPayables,
    required this.customerDetails,
    required this.message,
    required this.invoice,
    required this.openDebt,
    required this.installmentSchedule,
    required this.billableCharges,
    required this.remainingMeterInstallment,
    required this.paymentHistory,
  });

  factory CustomerAccountDetailsModel.fromJson(Map<String, dynamic> json) {
    return CustomerAccountDetailsModel(
      hasPayables: _asBool(json['HasPayables']),
      customerDetails: _asMap(json['CustomerDetails']) == null
          ? null
          : CustomerDetailsModel.fromJson(_asMap(json['CustomerDetails'])!),
      message: _asMap(json['Message']) == null
          ? null
          : AccountMessageModel.fromJson(_asMap(json['Message'])!),
      invoice: _asMap(json['Invoice']) == null
          ? null
          : InvoiceModel.fromJson(_asMap(json['Invoice'])!),
      openDebt: _asMap(json['OpenDebt']) == null
          ? null
          : OpenDebtModel.fromJson(_asMap(json['OpenDebt'])!),
      installmentSchedule: _asList(
        json['InstallmentSchedule'],
      ).map(InstallmentScheduleModel.fromJson).toList(growable: false),
      billableCharges: _asList(
        json['BillableCharges'],
      ).map(BillableChargeModel.fromJson).toList(growable: false),
      remainingMeterInstallment:
          _asMap(json['RemainingMeterInstallment']) == null
          ? null
          : RemainingMeterInstallmentModel.fromJson(
              _asMap(json['RemainingMeterInstallment'])!,
            ),
      paymentHistory: _asList(
        json['PaymentHistory'],
      ).map(PaymentHistoryModel.fromJson).toList(growable: false),
    );
  }
}

class PaymentHistoryModel {
   final int? paymentRefNo;
  final DateTime? paymentDate;
  final String paymentSourceType;
  final double amount;

  const PaymentHistoryModel({
    required this.paymentRefNo,
    required this.paymentDate,
    required this.paymentSourceType,
    required this.amount,
  });

  factory PaymentHistoryModel.fromJson(Map<String, dynamic> json) {
    return PaymentHistoryModel(
      paymentRefNo: _asInt(json['PaymentRefNo']),
      paymentDate: _asDateTime(json['PaymentDate']),
      paymentSourceType: _asString(json['PaymentSourceType']),
      amount: _asDouble(json['Amount']),
    );
  }
}
class CustomerDetailsModel {
  final String accountNo;
  final String mobileNumber;
  final String customerName;
  final String address;
  final String collectionType;

  const CustomerDetailsModel({
    required this.accountNo,
    required this.mobileNumber,
    required this.customerName,
    required this.address,
    required this.collectionType,
  });

  factory CustomerDetailsModel.fromJson(Map<String, dynamic> json) {
    return CustomerDetailsModel(
      accountNo: _asString(json['AccountNo']),
      mobileNumber: _asString(json['MobileNumber']),
      customerName: _asString(json['CustomerName']),
      address: _asString(json['Address']),
      collectionType: _asString(json['CollectionType']),
    );
  }
}

class AccountMessageModel {
  final String ar;
  final String en;

  const AccountMessageModel({required this.ar, required this.en});

  factory AccountMessageModel.fromJson(Map<String, dynamic> json) {
    return AccountMessageModel(
      ar: _asString(json['Ar']),
      en: _asString(json['En']),
    );
  }
}

class PaymentModel {
  final int? paymentRefNo;
  final double amount;
  final bool isSentToPos;

  const PaymentModel({
    required this.paymentRefNo,
    required this.amount,
    required this.isSentToPos,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      paymentRefNo: _asInt(json['PaymentRefNo']),
      amount: _asDouble(json['Amount']),
      isSentToPos: _asBool(json['IsSentToPOS']),
    );
  }
}

class InvoiceModel {
  final String invoiceNumber;
  final String customerName;
  final String propertyAddress;
  final String usageTypeName;
  final String invoiceTypeName;
  final String invoiceStatusName;
  final double totalInvoiceAmount;
  final double totalDueAmount;
  final String collectorName;
  final PaymentModel? payment;

  const InvoiceModel({
    required this.invoiceNumber,
    required this.customerName,
    required this.propertyAddress,
    required this.usageTypeName,
    required this.invoiceTypeName,
    required this.invoiceStatusName,
    required this.totalInvoiceAmount,
    required this.totalDueAmount,
    required this.collectorName,
    required this.payment,
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    final paymentJson = _asMap(json['Payment']);

    return InvoiceModel(
      invoiceNumber: _asString(json['InvoiceNumber']),
      customerName: _asString(json['CustomerName']),
      propertyAddress: _asString(json['PropertyAddress']),
      usageTypeName: _asString(json['UsageTypeName']),
      invoiceTypeName: _asString(json['InvoiceTypeName']),
      invoiceStatusName: _asString(json['InvoiceStatusName']),
      totalInvoiceAmount: _asDouble(json['TotalInvoiceAmount']),
      totalDueAmount: _asDouble(json['TotalDueAmount']??0).toDouble(),
      collectorName: _asString(json['CollectorName']),
      payment: paymentJson == null ? null : PaymentModel.fromJson(paymentJson),
    );
  }
}

class OpenDebtModel {
  final double amount;
  final PaymentModel? payment;

  const OpenDebtModel({required this.amount, required this.payment});

  factory OpenDebtModel.fromJson(Map<String, dynamic> json) {
    final paymentJson = _asMap(json['Payment']);

    return OpenDebtModel(
      amount: _asDouble(json['Amount']),
      payment: paymentJson == null ? null : PaymentModel.fromJson(paymentJson),
    );
  }
}

class InstallmentScheduleModel {
  final int? sequenceNo;
  final DateTime? dueDate;
  final double amount;
  final double paidAmount;
  final DateTime? paymentDate;
  final PaymentModel? payment;

  const InstallmentScheduleModel({
    required this.sequenceNo,
    required this.dueDate,
    required this.amount,
    required this.paidAmount,
    required this.paymentDate,
    required this.payment,
  });

  factory InstallmentScheduleModel.fromJson(Map<String, dynamic> json) {
    final paymentJson = _asMap(json['Payment']);

    return InstallmentScheduleModel(
      sequenceNo: _asInt(json['SequenceNo']),
      dueDate: _asDateTime(json['DueDate']),
      amount: _asDouble(json['Amount']),
      paidAmount: _asDouble(json['PaidAmount']),
      paymentDate: _asDateTime(json['PaymentDate']),
      payment: paymentJson == null ? null : PaymentModel.fromJson(paymentJson),
    );
  }
}

class BillableChargeModel {
  final String chargeType;
  final double amount;
  final PaymentModel? payment;

  const BillableChargeModel({
    required this.chargeType,
    required this.amount,
    required this.payment,
  });

  factory BillableChargeModel.fromJson(Map<String, dynamic> json) {
    final paymentJson = _asMap(json['Payment']);

    return BillableChargeModel(
      chargeType: _asString(json['ChargeType']),
      amount: _asDouble(json['Amount']),
      payment: paymentJson == null ? null : PaymentModel.fromJson(paymentJson),
    );
  }
}

class RemainingMeterInstallmentModel {
  final double remainingAmount;
  final PaymentModel? payment;

  const RemainingMeterInstallmentModel({
    required this.remainingAmount,
    required this.payment,
  });

  factory RemainingMeterInstallmentModel.fromJson(Map<String, dynamic> json) {
    final paymentJson = _asMap(json['Payment']);

    return RemainingMeterInstallmentModel(
      remainingAmount: _asDouble(json['RemainingAmount']),
      payment: paymentJson == null ? null : PaymentModel.fromJson(paymentJson),
    );
  }
}

Map<String, dynamic>? _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

List<Map<String, dynamic>> _asList(Object? value) {
  if (value is! List) return const <Map<String, dynamic>>[];

  return value
      .map(_asMap)
      .whereType<Map<String, dynamic>>()
      .toList(growable: false);
}

String _asString(Object? value) => value?.toString() ?? '';

bool _asBool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  return value?.toString().toLowerCase() == 'true';
}

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

double _asDouble(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0.0;
}

DateTime? _asDateTime(Object? value) {
  if (value is DateTime) return value;
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}
