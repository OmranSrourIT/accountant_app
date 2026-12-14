import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

class PaymentReceiptLayout extends StatelessWidget {
  final String paymentType;
  final String rrn;
  final String accountNo;
  final String customerName;
  final String phone;
  final String address;
  final String collectionType;
  final String paymentMethod;
  final double amount;
  final DateTime paymentDate;
  final String? employeeName;
  final String? verificationData;

  const PaymentReceiptLayout({
    super.key,
    required this.paymentType,
    required this.rrn,
    required this.accountNo,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.collectionType,
    required this.paymentMethod,
    required this.amount,
    required this.paymentDate,
    this.employeeName,
    this.verificationData,
  });

  static const double paperWidth = 576;
  static const Color black = Color(0xff111111);
  static const Color softGray = Color(0xff777777);
  static const Color rowGray = Color(0xfff7f7f7);

  static const TextStyle titleStyle = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 30,
    height: 1.05,
    fontWeight: FontWeight.w900,
    color: black,
  );

  static const TextStyle midtitleStyle = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 22,
    height: 1.05,
    fontWeight: FontWeight.w600,
    color: black,
  );

  static const TextStyle subtitleStyle = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 25,
    height: 1.05,
    fontWeight: FontWeight.w700,
    color: black,
  );

  static const TextStyle sectionStyle = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 22,
    height: 1.1,
    fontWeight: FontWeight.w700,
    color: black,
  );

  static const TextStyle labelStyle = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 22,
    height: 1.1,
    fontWeight: FontWeight.w700,
    color: black,
  );

  static const TextStyle valueStyle = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 21,
    height: 1.1,
    fontWeight: FontWeight.w800,
    color: black,
  );

  static const TextStyle amountStyle = TextStyle(
    fontFamily: 'Cairo',
    fontSize: 31,
    height: 1.05,
    fontWeight: FontWeight.w900,
    color: black,
  );

  String _value(String value) {
    final result = value.trim();
    return result.isEmpty ? '-' : result;
  }

  String _money(double value) {
    return '${NumberFormat('#,##0.000').format(value)} د.ع';
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: Directionality(
        textDirection: ui.TextDirection.rtl,
        child: SizedBox(
          width: paperWidth,
          child: Container(
            width: paperWidth,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 18),
            child: RepaintBoundary(child: _content()),
          ),
        ),
      ),
    );
  }

  Widget _content() {
    final date = DateFormat('dd-MM-yyyy').format(paymentDate);
    final time = DateFormat('HH:mm').format(paymentDate);
    final qrData = _value(verificationData ?? rrn);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(),
        const SizedBox(height: 12),
        // _dashedDivider(),
        const SizedBox(height: 8),
        _rrnBox(),
        const SizedBox(height: 10),
        _sectionTitle('بيانات المشترك'),
        const SizedBox(height: 5),
        _detailsTable([
          ('اسم المشترك :', customerName),
          ('رقم الحساب :', accountNo),
          ('العنوان :', address),
        ]),
        const SizedBox(height: 8),
        _sectionTitle('بيانات الدفع'),
        const SizedBox(height: 5),
        _detailsTable([
          ('نوع الدفعة :', paymentType),
          ('تاريخ ووقت الدفع :', '$time - $date'),
          ('جهة الاستلام :', 'محاسب'),
          ('اسم الموظف :', _value(employeeName ?? '-')),
        ]),
        const SizedBox(height: 10),
        _amountBox(),
        // const SizedBox(height: 9),
        // _dashedDivider(),
        // const SizedBox(height: 10),
        // _verificationSection(qrData),
        const SizedBox(height: 7),
        _dashedDivider(),
        const SizedBox(height: 8),
        const Text(
          'صادر إلكترونياً ولا يحتاج إلى ختم',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: black,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'شكراً لتعاونكم',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: black,
          ),
        ),
      ],
    );
  }

  Widget _header() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/Governerate2_logo.png',
          width: 100,
          height: 100,
          fit: BoxFit.contain,
        ),
        const Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('دائرة ماء بغداد', style: titleStyle),
              SizedBox(height: 6),
              Text(
                'نظام فوترة وجباية خدمات المياه',
                style: midtitleStyle,
              ),
              SizedBox(height: 6),
              Text('إيصال دفع', style: subtitleStyle),
            ],
          ),
        ),
        Image.asset(
          'assets/images/VerticalAsimati.png',
          width: 100,
          height: 100,
          fit: BoxFit.contain,
        ),
      ],
    );
  }

  Widget _rrnBox() {
    return CustomPaint(
      painter: _DashedBorderPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '(RRN) رقم حركة الدفع',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: black,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _value(rrn),
              textDirection: ui.TextDirection.ltr,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.0,
                color: black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 4),
      child: Center(
        child: Text(title, textAlign: TextAlign.center, style: sectionStyle),
      ),
    );
  }

  Widget _detailsTable(List<(String, String)> rows) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: black, width: 1.2)),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            _detailRow(
              label: rows[i].$1,
              value: rows[i].$2,
              alternate: i.isOdd,
              isLast: i == rows.length - 1,
            ),
        ],
      ),
    );
  }

  Widget _detailRow({
    required String label,
    required String value,
    required bool alternate,
    required bool isLast,
  }) {
    final isLtr = value.contains('+') || RegExp(r'^[0-9\- ]+$').hasMatch(value);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 45),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: alternate ? rowGray : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: isLast ? black : Colors.black54,
            width: isLast ? 1.4 : 1.0,
          ),
        ),
      ),
      child: Row(
        textDirection: ui.TextDirection.ltr,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              _value(value),
              textDirection: isLtr
                  ? ui.TextDirection.ltr
                  : ui.TextDirection.rtl,
              textAlign: TextAlign.left,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: valueStyle,
            ),
          ),
          const SizedBox(width: 10),
          Text(label, style: labelStyle),
        ],
      ),
    );
  }

  Widget _amountBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 15),
      decoration: BoxDecoration(
        border: Border.all(color: black, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'المبلغ المدفوع',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: black,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _money(amount),
            textDirection: ui.TextDirection.rtl,
            style: amountStyle,
          ),
        ],
      ),
    );
  }

  // Widget _verificationSection(String qrData) {
  //   return Row(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       Expanded(
  //         child: Padding(
  //           padding: const EdgeInsets.only(top: 7),
  //           child: Column(
  //             crossAxisAlignment: CrossAxisAlignment.start,
  //             children: const [
  //               Text(
  //                 'تحقق من صحة الإيصال',
  //                 style: TextStyle(
  //                   fontFamily: 'Cairo',
  //                   fontSize: 23,
  //                   fontWeight: FontWeight.w900,
  //                   color: black,
  //                 ),
  //               ),
  //               SizedBox(height: 5),
  //               Text(
  //                 'امسح الرمز لعرض حالة الإيصال\nلدى دائرة ماء بغداد',
  //                 textAlign: TextAlign.right,
  //                 style: const TextStyle(
  //                   fontFamily: 'Cairo',
  //                   fontSize: 19,
  //                   height: 1.35,
  //                   fontWeight: FontWeight.w700,
  //                   color: PaymentReceiptLayout.black,
  //                 ),
  //               ),
  //               SizedBox(height: 9),
              
  //             ],
  //           ),
  //         ),
  //       ),
  //       const SizedBox(width: 13),
  //       Container(
  //         padding: const EdgeInsets.all(10),
  //         decoration: BoxDecoration(
  //           color: Colors.white,
  //           border: Border.all(color: black, width: 1.5),
  //           borderRadius: BorderRadius.all(Radius.circular(12)),
  //         ),
  //         child: QrImageView(
  //           data: qrData,
  //           size: 175,
  //           backgroundColor: Colors.white,
  //         ),
  //       ),
  //     ],
  //   );
  // }

  Widget _dashedDivider() {
    return SizedBox(
      height: 2,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter()),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    const dash = 8.0;
    const gap = 5.0;

    void horizontal(double y) {
      var x = 0.0;
      while (x < size.width) {
        final end = (x + dash).clamp(0.0, size.width).toDouble();
        canvas.drawLine(Offset(x, y), Offset(end, y), paint);
        x += dash + gap;
      }
    }

    void vertical(double x) {
      var y = 0.0;
      while (y < size.height) {
        final end = (y + dash).clamp(0.0, size.height).toDouble();
        canvas.drawLine(Offset(x, y), Offset(x, end), paint);
        y += dash + gap;
      }
    }

    horizontal(0);
    horizontal(size.height);
    vertical(0);
    vertical(size.width);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 1.5;

    const dash = 8.0;
    const gap = 5.0;
    var x = 0.0;

    while (x < size.width) {
      final end = (x + dash).clamp(0.0, size.width).toDouble();
      canvas.drawLine(Offset(x, 1), Offset(end, 1), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
