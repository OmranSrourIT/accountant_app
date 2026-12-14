import 'package:accountant_app/features/subscribers/model/customer_account_details_model.dart';

abstract interface class CustomerAccountDetailsService {
  Future<CustomerAccountDetailsModel> getCustomerAccountDetails({
    required String accountNo,
  });
}
