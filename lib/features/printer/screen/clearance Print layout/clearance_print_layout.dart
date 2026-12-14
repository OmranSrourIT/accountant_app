import 'dart:ui' as ui;

import 'package:accountant_app/features/subscribers/model/customer_account_details_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ClearancePrintLayout extends StatelessWidget {
  final CustomerAccountDetailsModel accountDetails;

  const ClearancePrintLayout({
    super.key,
    required this.accountDetails,
  });

  static const double paperWidth = 576;

  static const Color black = Color(0xff050505);
  static const Color darkGray = Color(0xff050505);
  static const Color mediumGray = Color(0xff777777);
  static const Color borderGray = Color(0xff252525);
  static const Color headerGray = Color(0xffE4E4E4);
  static const Color rowGray = Color(0xffF3F3F3);
  static const Color noticeGray = Color(0xffFAFAFA);

  static const TextStyle mainTitleStyle = TextStyle(
    fontFamily: 'Tajawal',
    fontSize: 38,
    fontWeight: FontWeight.w900,
    height: 1.05,
    color: black,
  );

  static const TextStyle subTitleStyle = TextStyle(
    fontFamily: 'Tajawal',
    fontSize: 27,
    fontWeight: FontWeight.w900,
    height: 1.1,
    color: black,
  );

  static const TextStyle documentTitleStyle = TextStyle(
    fontFamily: 'Tajawal',
    fontSize: 33,
    fontWeight: FontWeight.w900,
    height: 1.05,
    color: black,
  );

  String _value(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '-';
    }

    return value.trim();
  }

  String _dateNow() {
    return DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final customer = accountDetails.customerDetails;

    final accountNo = _value(customer?.accountNo);
    final customerName = _value(customer?.customerName);
    final address = _value(customer?.address);
    final collectionType = _value(customer?.collectionType);
    final mobile = _value(customer?.mobileNumber);

    return SizedBox(
      width: paperWidth,
      child: Material(
        color: Colors.white,
        child: Directionality(
          textDirection: ui.TextDirection.rtl,
          child: Container(
            width: paperWidth,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(
              14,
              12,
              14,
              18,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),

                const SizedBox(height: 10),

                _buildIssueDate(),

                const SizedBox(height: 10),

                _buildNotice(),

                const SizedBox(height: 14),

                _buildSectionTitle('معلومات المشترك'),

                const SizedBox(height: 4),

                _buildTable(),

                const SizedBox(height: 30),

                _buildFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SizedBox(
      height: 124,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildLogo(
            'assets/images/Governerate2_logo.png',
            width: 116,
            height: 116,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'دائرة ماء بغداد',
                  textAlign: TextAlign.center,
                  style: mainTitleStyle,
                ),
                SizedBox(height: 7),
                Text(
                  'نظام فوترة وجباية الماء',
                  textAlign: TextAlign.center,
                  style: subTitleStyle,
                ),
                SizedBox(height: 8),
                Text(
                  'براءة ذمة',
                  textAlign: TextAlign.center,
                  style: documentTitleStyle,
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          _buildLogo(
            'assets/images/VerticalAsimati.png',
            width: 116,
            height: 116,
          ),
        ],
      ),
    );
  }

  Widget _buildLogo(
    String path, {
    required double width,
    required double height,
  }) {
    return SizedBox(
      width: width,
      height: height,
      child: Image.asset(
        path,
        width: width,
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        isAntiAlias: true,
        errorBuilder: (_, __, ___) {
          return const SizedBox.shrink();
        },
      ),
    );
  }

 Widget _buildIssueDate() {
  final now = DateTime.now();

  final date = DateFormat('yyyy-MM-dd').format(now);
  final time = DateFormat('HH:mm').format(now);

  return Container(
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 13),
    alignment: Alignment.centerRight,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(
        color: darkGray,
        width: 1.8,
      ),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Directionality(
      textDirection: ui.TextDirection.rtl,
      child: Row(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'التاريخ: $date',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: black,
            ),
          ),

          const Text(
            '-',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: black,
            ),
          ),

          Text(
            'الوقت: $time',
            textDirection: ui.TextDirection.ltr,
            textAlign: TextAlign.left,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: black,
            ),
          ),
        ],
      ),
    ),
  );
}
  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        15,
        13,
        15,
        13,
      ),
      decoration: BoxDecoration(
        color: noticeGray,
        border: Border.all(
          color: darkGray,
          width: 1.8,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 5,
            height: 106,
            margin: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              color: black,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Expanded(
            child: Text(
              'تفيد بأن المشترك المبينة معلوماته أدناه لا تترتب بذمته أي مبالغ مستحقة عن أجور خدمات الماء والمجاري، وذلك حسب السجلات الإلكترونية المعتمدة لدى دائرة ماء بغداد، وقد منحت له هذه البراءة بناءً على طلبه.',
              textAlign: TextAlign.right,
              softWrap: true,
              maxLines: 5,
              overflow: TextOverflow.visible,
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 21,
                fontWeight: FontWeight.w700,
                height: 1.55,
                color: black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Container(
      width: double.infinity,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: headerGray,
        border: Border.all(
          color: darkGray,
          width: 1.8,
        ),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 24,
          fontWeight: FontWeight.w900,
          color: black,
        ),
      ),
    );
  }

  Widget _buildTable() {
    final customer = accountDetails.customerDetails;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: darkGray,
          width: 1.9,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTableHeader(),
          _buildTableRow(
            label: 'رقم الحساب',
            value: _value(customer?.accountNo),
            alternate: true,
          ),
          _buildTableRow(
            label: 'اسم المشترك',
            value: _value(customer?.customerName),
          ),
          _buildTableRow(
            label: 'عنوان العقار',
            value: _value(customer?.address),
            alternate: true,
          ),
          _buildTableRow(
            label: 'نوع الإشغال',
            value: _value(customer?.collectionType),
          ),
          _buildTableRow(
            label: 'رقم الهاتف',
            value: _value(customer?.mobileNumber),
            alternate: true,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    return SizedBox(
      height: 54,
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: _tableCell(
              text: 'البيان',
              backgroundColor: headerGray,
              textColor: black,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              isHeader: true,
            ),
          ),
          Expanded(
            flex: 3,
            child: _tableCell(
              text: 'التفاصيل',
              backgroundColor: headerGray,
              textColor: black,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              isHeader: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow({
    required String label,
    required String value,
    bool alternate = false,
    bool isLast = false,
  }) {
    final backgroundColor = alternate ? rowGray : Colors.white;

    return SizedBox(
      height: 70,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 2,
            child: _tableCell(
              text: label,
              backgroundColor: backgroundColor,
              textColor: black,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              isLast: isLast,
            ),
          ),
          Expanded(
            flex: 3,
            child: _tableCell(
              text: value,
              backgroundColor: backgroundColor,
              textColor: black,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              isLast: isLast,
              textDirection: _isPhone(value)
                  ? ui.TextDirection.ltr
                  : ui.TextDirection.rtl,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableCell({
    required String text,
    required Color backgroundColor,
    required Color textColor,
    required double fontSize,
    required FontWeight fontWeight,
    bool isHeader = false,
    bool isLast = false,
    ui.TextDirection? textDirection,
  }) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          right: const BorderSide(
            color: darkGray,
            width: 1.4,
          ),
          bottom: BorderSide(
            color: darkGray,
            width: isLast ? 1.8 : 1.2,
          ),
        ),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        textDirection: textDirection,
        maxLines: isHeader ? 1 : 2,
        overflow: TextOverflow.ellipsis,
        softWrap: true,
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: fontSize,
          fontWeight: fontWeight,
          height: 1.2,
          color: textColor,
        ),
      ),
    );
  }

  bool _isPhone(String value) {
    return value.contains('+') ||
        value.contains('-') ||
        RegExp(r'^[0-9 ]+$').hasMatch(value);
  }

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        12,
        14,
        12,
        14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: darkGray,
          width: 1.8,
        ),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'دائرة ماء بغداد',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 22,
              fontWeight: FontWeight.w900,
              height: 1.1,
              color: black,
            ),
          ),

          const SizedBox(height: 8),

          Container(
            height: 1.2,
            width: double.infinity,
            color: darkGray,
          ),

          const SizedBox(height: 8),

          const Text(
            'شارع الخلفاء - بغداد - العراق',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 19,
              fontWeight: FontWeight.w800,
              height: 1.2,
              color: black,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            '+964 773 624 8535',
            textDirection: ui.TextDirection.ltr,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 19,
              fontWeight: FontWeight.w900,
              height: 1.2,
              color: black,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'info@water.mayorality.gov.iq',
            textDirection: ui.TextDirection.ltr,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 19,
              fontWeight: FontWeight.w900,
              height: 1.2,
              color: black,
            ),
          ),
        ],
      ),
    );
  }
}
