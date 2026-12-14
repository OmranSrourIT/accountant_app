import 'package:accountant_app/core/utils/BwaLoadingOverlay.dart';
import 'package:accountant_app/core/utils/app_alert.dart';
import 'package:accountant_app/core/utils/parseError.dart';
import 'package:accountant_app/features/auth/screens/login_screen.dart';
import 'package:accountant_app/features/security/provider/appUpdateProvider.dart';
import 'package:accountant_app/features/security/screen/updateScreen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppGate extends ConsumerStatefulWidget {
 
  const AppGate({super.key});

  @override
  ConsumerState<AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<AppGate> {
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.invalidate(appUpdateProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
   
    final updateAsync = ref.watch(appUpdateProvider);

    return updateAsync.when(
      loading: () => const Scaffold(body: BwaLoadingOverlay(isLoading: true)),

      error: (error, stack) {
        final message = parseError(error);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          AppPopupAlert.show(context, message: message, isError: true);
        });

        return const SizedBox();
      },

      data: (update) {
        if (update.needUpdate) {
          return UpdateScreen(apkUrl: update.apkURL);
        }

        return AccountantLoginScreen();
      },
    );
  }
}
