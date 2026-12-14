 

import 'package:accountant_app/features/account/model/account_model.dart';
import 'package:accountant_app/features/account/services/account_api_service.dart';
import 'package:accountant_app/features/account/services/account_service.dart';
import 'package:accountant_app/features/auth/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final accountServiceProvider = Provider<AccountService>((ref) {
  final dio = ref.watch(dioProvider);

  return AccountApiService(dio);
});

 
 

final accountProvider = FutureProvider<AccountModel>((ref) async {
  final resGetAccount = ref.watch(accountServiceProvider);

  return resGetAccount.getAccount();
});
