import 'package:accountant_app/features/Payment/utils/payment_error_mapper.dart';
import 'package:flutter/material.dart';

class PaymentResultDialog extends StatefulWidget {
  final bool success;
  final Map<String, dynamic> data;
  final String Invoicenumber;
  final String subscriberAccount;
  final String invoiceStatus;
  final VoidCallback? onClose;
  final Future<void> Function()? onPrint;
  final bool isInvoicePayment;

  const PaymentResultDialog({
    super.key,
    required this.success,
    required this.data,
    required this.Invoicenumber,
    required this.subscriberAccount,
    required this.invoiceStatus,
    this.onClose,
    this.onPrint,
    required this.isInvoicePayment,
  });

  @override
  State<PaymentResultDialog> createState() => _PaymentResultDialogState();
}

class _PaymentResultDialogState extends State<PaymentResultDialog> {
  bool _isPrinting = false;
  bool _printAttemptFinished = false;

  @override
  Widget build(BuildContext context) {
    final displayNumber = widget.isInvoicePayment
        ? widget.Invoicenumber
        : widget.subscriberAccount;

    final displayTitle = widget.isInvoicePayment
        ? 'رقم الفاتورة'
        : 'رقم الحساب';

    final msg = widget.data["rspMsg"] ?? "";

    final match = RegExp(r'^(-?\d+):').firstMatch(msg);

    final resultCode = match?.group(1) ?? "";

    final primaryColor = widget.success
        ? const Color(0xff0F9D58)
        : const Color(0xffD93025);

    final secondaryColor = widget.success
        ? const Color(0xff34A853)
        : const Color(0xffEA4335);

    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 450),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        final safeOpacity = value.clamp(0.0, 1.0);

        return Opacity(opacity: safeOpacity, child: child);
      },
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Material(
              color: Colors.white,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  //================ HEADER =======================
                  Container(
                    height: 165,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: widget.success
                            ? const [Color(0xff2F318B), Color(0xff27A9E1)]
                            : const [Color(0xff93291E), Color(0xffED213A)],
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          top: -40,
                          right: -30,
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(.08),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: -50,
                          left: -20,
                          child: Container(
                            width: 160,
                            height: 160,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(.06),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 105,
                              height: 105,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [primaryColor, secondaryColor],
                                ),
                                border: Border.all(
                                  color: Colors.white,
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: primaryColor.withOpacity(.35),
                                    blurRadius: 20,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Icon(
                                widget.success
                                    ? Icons.verified_rounded
                                    : Icons.cancel_rounded,
                                color: Colors.white,
                                size: 58,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              widget.success
                                  ? "تم الدفع بنجاح"
                                  : "فشل عملية الدفع",
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 24,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: widget.success
                                ? Colors.green.shade50
                                : Colors.red.shade50,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          // child: Text(
                          //   widget.success ? "Payment Completed" : "Payment Failed",
                          //   style: TextStyle(
                          //     color: primaryColor,
                          //     fontWeight: FontWeight.bold,
                          //   ),
                          // ),
                        ),

                        const SizedBox(height: 24),

                        if (widget.success)
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              children: [
                                _infoRow(
                                  Icons.receipt_long,
                                  displayTitle,
                                  displayNumber,
                                ),
                                Divider(height: 1),
                                _infoRow(
                                  Icons.payments_rounded,
                                  "المبلغ",
                                  "${widget.data["totalAmount"]} د.ع",
                                ),
                                Divider(height: 1),
                                _infoRow(
                                  Icons.credit_card,
                                  "طريقة الدفع",
                                  widget.data["paymentMethod"] ?? "-",
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.red.shade100),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Colors.red,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    PaymentErrorMapper.getMessage(
                                      resultCode,
                                      widget.data["rspMsg"],
                                    ),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        const SizedBox(height: 22),

                        Text(
                          widget.success
                              ? "تمت عملية الدفع وإرسال بيانات العملية بنجاح."
                              : "تعذر إتمام عملية الدفع، يرجى مراجعة سبب الخطأ ثم إعادة المحاولة.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 15,
                            height: 1.6,
                          ),
                        ),

                        const SizedBox(height: 28),

                        if (widget.success) ...[
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isPrinting
                                  ? null
                                  : () async {
                                      if (widget.onPrint == null) {
                                        setState(() {
                                          _printAttemptFinished = true;
                                        });
                                        return;
                                      }

                                      setState(() {
                                        _isPrinting = true;
                                      });

                                      try {
                                        // تبقى النافذة مفتوحة سواء نجحت الطباعة أو لم تنجح.
                                        await widget.onPrint!();
                                      } catch (error) {
                                        debugPrint('Print error: $error');
                                      } finally {
                                        if (mounted) {
                                          setState(() {
                                            _isPrinting = false;
                                            _printAttemptFinished = true;
                                          });
                                        }
                                      }
                                    },
                              icon: _isPrinting
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      _printAttemptFinished
                                          ? Icons.print_outlined
                                          : Icons.print,
                                    ),
                              label: Text(
                                _isPrinting
                                    ? 'جاري الطباعة...'
                                    : _printAttemptFinished
                                    ? 'طباعة مرة أخرى'
                                    : 'طباعة الفاتورة',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: primaryColor
                                    .withOpacity(.45),
                                disabledForegroundColor: Colors.white70,
                                elevation: 0,
                                minimumSize: const Size.fromHeight(56),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                          if (_printAttemptFinished) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _isPrinting
                                    ? null
                                    : () {
                                        Navigator.of(context).pop();
                                      },
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text(
                                  'إغلاق',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: primaryColor,
                                  minimumSize: const Size.fromHeight(52),
                                  side: BorderSide(color: primaryColor),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ] else
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.arrow_back_rounded),
                              label: const Text(
                                'إغلاق',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size.fromHeight(56),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xff2F318B).withOpacity(.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xff2F318B)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
