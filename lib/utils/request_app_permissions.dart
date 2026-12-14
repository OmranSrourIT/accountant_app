import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

Future<bool> requestBluetoothPermissions() async {
  if (!Platform.isAndroid) {
    return true;
  }

  final permissions = <Permission>[
    Permission.bluetoothScan,
    Permission.bluetoothConnect,
  ];

  final statuses = await permissions.request();

  final scanGranted =
      statuses[Permission.bluetoothScan]?.isGranted ?? false;

  final connectGranted =
      statuses[Permission.bluetoothConnect]?.isGranted ?? false;

  return scanGranted && connectGranted;
}
