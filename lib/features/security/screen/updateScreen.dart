import 'dart:io';
import 'package:accountant_app/core/utils/app_alert.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart' show Permission, PermissionActions;
 

class UpdateScreen extends StatefulWidget {
  final String apkUrl;

  const UpdateScreen({super.key, required this.apkUrl});

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {
  double progress = 0;

  bool isDownloading = false;

  Future<void> downloadAndInstallApk() async {
    await Permission.requestInstallPackages.request();

    await Permission.notification.request();

    setState(() {
      isDownloading = true;

      progress = 0;
    });

    try {
      final directory = await getExternalStorageDirectory();

      final filePath = "${directory!.path}/bwa_update.apk";

      Dio dio = Dio();

      await dio.download(
        widget.apkUrl,

        filePath,

        options: Options(
          headers: {"Accept": "application/vnd.android.package-archive"},

          responseType: ResponseType.bytes,
        ),

        onReceiveProgress: (received, total) {
          if (total != -1) {
            if (mounted) {
              setState(() {
                progress = received / total;
              });
            }
          }
        },
      );

      if (await File(filePath).exists()) {
        await OpenFile.open(filePath);
      }
    } catch (e) {
      if (mounted) {
        final message = "فشل التحميل: تأكد من اتصالك بالإنترنت";

        WidgetsBinding.instance.addPostFrameCallback((_) {
          AppPopupAlert.show(context, message: message, isError: true);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          isDownloading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffEEF4FB),

      body: Stack(
        children: [
          Positioned(
            top: 20, 
            left: 0,
            child: _svgBackgroundIcon(const Color(0xff1976D2)),
          ),

          Positioned(
            bottom: 0, 
            right: 0, 
            child: _svgBackgroundIcon(const Color(0xff0D47A1)),
          ),

          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Container(
                  width: double.infinity,

                  padding: const EdgeInsets.symmetric(
                    horizontal: 26,

                    vertical: 30,
                  ),

                  decoration: BoxDecoration(
                    color: Colors.white,

                    borderRadius: BorderRadius.circular(28),

                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(.06),

                        blurRadius: 35,

                        offset: const Offset(0, 15),
                      ),
                    ],
                  ),

                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Container(
                        width: 90,

                        height: 90,

                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,

                          gradient: LinearGradient(
                            colors: [Color(0xff1976D2), Color(0xff0D47A1)],
                          ),
                        ),

                        child: const Icon(
                          Icons.system_update,

                          size: 45,

                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        "تحديث جديد متوفر",

                        style: TextStyle(
                          fontSize: 20,

                          fontWeight: FontWeight.w800,

                          color: Color(0xff0D47A1),
                        ),
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        "يوجد إصدار جديد من التطبيق يحتوي على تحسينات مهمة\nيرجى التحديث للمتابعة",

                        textAlign: TextAlign.center,

                        style: TextStyle(
                          fontSize: 18, 
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 25),

                      if (isDownloading)
                        _downloadProgress()
                      else
                        _downloadButton(),

                      const SizedBox(height: 15),

                      Text(
                        "نظام فوترة وجباية الماء",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _downloadButton() {
    return SizedBox(
      width: double.infinity,

      height: 50,

      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),

          gradient: const LinearGradient(
            colors: [Color(0xff3B82F6), Color(0xff1E3A8A)],
          ),
        ),

        child: ElevatedButton.icon(
          onPressed: downloadAndInstallApk,

          icon: const Icon(Icons.download, color: Colors.white),

          label: const Text(
            "تحميل التحديث",

            style: TextStyle(
              color: Colors.white,

              fontSize: 16,

              fontWeight: FontWeight.w600,
            ),
          ),

          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,

            shadowColor: Colors.transparent,
          ),
        ),
      ),
    );
  }

  Widget _downloadProgress() {
    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: const Color(0xffEEF4FB),

        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        children: [
          const Icon(
            Icons.downloading_rounded,

            size: 38,

            color: Color(0xff1976D2),
          ),

          const SizedBox(height: 12),

          const Text(
            "جاري تحميل التحديث",

            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),

          const SizedBox(height: 18),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),

            child: LinearProgressIndicator(
              value: progress,

              minHeight: 14,

              backgroundColor: Colors.grey.shade300,

              valueColor: const AlwaysStoppedAnimation(Color(0xff1976D2)),
            ),
          ),

          const SizedBox(height: 12),

          Text(
            "${(progress * 100).toStringAsFixed(0)} %",

            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

      Widget _svgBackgroundIcon(Color color) {
    return SizedBox(
      width: 120,
      height: 120,
      child: SvgPicture.asset(
        "assets/images/waterDropIcon.svg",
        colorFilter: ColorFilter.mode(
          color.withOpacity(0.10),
          BlendMode.srcIn,
        ),
      ),
    );
  }
}
