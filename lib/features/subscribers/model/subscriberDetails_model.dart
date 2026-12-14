import 'package:accountant_app/features/subscribers/model/customer_account_details_model.dart';
import 'package:flutter/material.dart';

class SubscriberDetails {
  final String name;
  final String account;
  final String status;
  final String phone;
  final String address;
  final CustomerAccountDetailsModel accountDetails;

  const SubscriberDetails({
    required this.name,
    required this.account,
    required this.status,
    required this.phone,
    required this.address,
    required this.accountDetails,
  });
}

class CardField {
  final String label;
  final String value;
  final IconData icon;

 CardField(this.label, this.value, this.icon);
}
