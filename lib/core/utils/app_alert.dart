import 'dart:ui';

import 'package:flutter/material.dart';

class AppPopupAlert {
  static void show(
    BuildContext context, {
    required String message,
    bool isError = true,
    VoidCallback? onOk,
    String? technicalDetails,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return _PopupAlert(
          message: message,
          isError: isError,
          onOk: onOk,
          technicalDetails: technicalDetails,
        );
      },
    );
  }
}

class _PopupAlert extends StatefulWidget {
  final String message;
  final bool isError;
  final VoidCallback? onOk;
  final String? technicalDetails;

  const _PopupAlert({
    required this.message,
    required this.isError,
    this.onOk,
    this.technicalDetails,
  });

  @override
  State<_PopupAlert> createState() => _PopupAlertState();
}

class _PopupAlertState extends State<_PopupAlert>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;
  late Animation<double> scale;
  late Animation<double> fade;

  bool get hasTechnicalDetails =>
      widget.technicalDetails != null &&
      widget.technicalDetails!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    scale = Tween<double>(
      begin: 0.8,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutBack,
      ),
    );

    fade = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(controller);

    controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 6,
          sigmaY: 6,
        ),
        child: FadeTransition(
          opacity: fade,
          child: Center(
            child: ScaleTransition(
              scale: scale,
              child: Container(
                width: 320,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 25,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.isError
                          ? Icons.cancel_rounded
                          : Icons.check_circle_rounded,
                      size: 55,
                      color: widget.isError ? Colors.red : Colors.green,
                    ),

                    const SizedBox(height: 12),

                    Text(
                      widget.isError ? "تحذير" : "نجاح",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: widget.isError ? Colors.red : Colors.green,
                        decoration: TextDecoration.none,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                        decoration: TextDecoration.none,
                      ),
                    ),

                    if (hasTechnicalDetails) ...[
                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            _showTechnicalDetails(context);
                          },
                          icon: const Icon(
                            Icons.info_outline,
                            size: 20,
                          ),
                          label: const Text(
                            "عرض تفاصيل الخطأ",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xff0D47A1),
                            side: const BorderSide(
                              color: Color(0xff0D47A1),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.isError
                              ? Colors.red
                              : Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(context);

                          if (widget.onOk != null) {
                            widget.onOk!();
                          }
                        },
                        child: const Text(
                          "إغلاق",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showTechnicalDetails(BuildContext context) {
    showDialog(
      context: context,
      builder: (detailsContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.bug_report_outlined,
                color: Color(0xff0D47A1),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "تفاصيل الخطأ",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: SelectableText(
              widget.technicalDetails ?? "",
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black87,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(detailsContext);
              },
              child: const Text("إغلاق"),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}
