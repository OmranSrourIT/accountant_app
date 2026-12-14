import 'package:accountant_app/app/app.dart';
import 'package:accountant_app/core/constants/AppInfoService.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
   await FlutterDownloader.initialize(debug: true, ignoreSsl: true);
  await AppInfoService.init(); 
  runApp(ProviderScope(child:AccountantApp()));
}
