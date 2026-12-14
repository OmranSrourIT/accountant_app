import 'package:accountant_app/features/auth/providers/auth_provider.dart';
import 'package:accountant_app/features/subscribers/model/customer_account_details_model.dart';
import 'package:accountant_app/features/subscribers/services/customer_account_api_service.dart';
import 'package:accountant_app/features/subscribers/services/customer_account_service.dart';
 
import 'package:flutter_riverpod/flutter_riverpod.dart';

final customerAccountDetailsServiceProvider =
    Provider<CustomerAccountDetailsService>((ref) {
  final dio = ref.watch(dioProvider);
  return CustomerAccountDetailsApiService(dio);
});

final customerAccountDetailsProvider =
    FutureProvider.autoDispose.family<CustomerAccountDetailsModel, String>(
  (ref, accountNo) async {
    final service = ref.watch(customerAccountDetailsServiceProvider);

    return service.getCustomerAccountDetails(accountNo: accountNo);
  },
);
