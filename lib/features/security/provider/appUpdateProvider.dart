import 'dart:convert';
import 'dart:ui';
import 'package:accountant_app/core/constants/AppInfoService.dart';
import 'package:accountant_app/core/constants/api_constants.dart';
import 'package:accountant_app/core/storge/AppUpdateStorage.dart';
import 'package:accountant_app/features/security/model/appUpdate.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final appUpdateStorageProvider = Provider<AppUpdateStorage>((ref) {
  return AppUpdateStorage();
});

final appUpdateProvider = FutureProvider.autoDispose<AppUpdate>((ref) async {
  final dio = Dio();

  final storage = ref.read(appUpdateStorageProvider);

  try {
   
    final res = await dio.get(
      "${ApiConstants.baseUrl}${ApiConstants.updateAppVersion(AppInfoService.version)}",
    );

      
    final data = res.data is String ? jsonDecode(res.data) : res.data;

    final model = AppUpdate.fromJson(data);
 
    await storage.saveUpdateData(
      needUpdate: model.needUpdate,
      apkUrl: model.apkURL,
    );

    return model;
  } catch (e) {
   
    final cachedNeedUpdate = await storage.getNeedUpdate();
    final cachedUrl = await storage.getApkUrl() ?? "";

    if (cachedUrl.isEmpty) {
      return AppUpdate(needUpdate: false, apkURL: "");
    }

    return AppUpdate(needUpdate: cachedNeedUpdate, apkURL: cachedUrl);
  }
});

final localeProvider = StateProvider<Locale>((ref) => const Locale('ar'));

final forceUpdateProvider = Provider<bool>((ref) {
  final update = ref.watch(appUpdateProvider);

  return update.when(
    data: (value) => value.needUpdate,
    loading: () => false,
    error: (_, __) => false,
  );
});
