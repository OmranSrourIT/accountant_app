import 'package:accountant_app/features/auth/providers/auth_provider.dart';
import 'package:accountant_app/features/subscribers/model/subscriberDetails_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/account/screens/account_screen.dart' as account;
import '../features/auth/screens/login_screen.dart';
import '../features/home/screens/home_screen.dart' as home;
import '../features/security/screen/security_gate.dart';
import '../features/subscribers/screens/subscriber_details_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  late final GoRouter router;

  router = GoRouter(
    initialLocation: RouteNames.gate,

    redirect: (context, state) {
      final auth = ref.read(authProvider);

      final loggedIn = auth.user != null;
      final initialized = auth.initialized;
      final tokenExpired = auth.tokenExpired;

      final currentLocation = state.matchedLocation;

      final isLogin = currentLocation == RouteNames.login;
      final isGate = currentLocation == RouteNames.gate;

      // إذا لم يتم تهيئة حالة تسجيل الدخول بعد
      if (!initialized) {
        return null;
      }

      // إذا انتهت صلاحية التوكن
      if (tokenExpired && !isLogin) {
        return RouteNames.login;
      }

      // المستخدم مسجل دخول
      if (loggedIn) {
        // لا تسمح له بالعودة إلى تسجيل الدخول أو شاشة الحماية
        if (isLogin || isGate) {
          return RouteNames.home;
        }

        return null;
      }

      // المستخدم غير مسجل دخول
      if (!loggedIn) {
        // يسمح فقط بصفحة تسجيل الدخول وبوابة الحماية
        if (!isLogin && !isGate) {
          return RouteNames.login;
        }
      }

      return null;
    },

    routes: [
      GoRoute(
        path: RouteNames.login,
        name: 'login',
        builder: (context, state) {
          return const AccountantLoginScreen();
        },
      ),

      GoRoute(
        path: RouteNames.home,
        name: 'home',
        builder: (context, state) {
          return const home.HomeScreen();
        },
      ),

      GoRoute(
        path: RouteNames.account,
        name: 'account',
        builder: (context, state) {
          return const account.AccountDetailsDialog();
        },
      ),

      GoRoute(
        path: RouteNames.subscriberDetails,
        name: 'subscriber-details',
        builder: (context, state) {
          final subscriber = state.extra;

          if (subscriber is! SubscriberDetails) {
            return const Scaffold(
              body: Center(
                child: Text('بيانات المشترك غير متوفرة'),
              ),
            );
          }

          return SubscriberDetailsScreen(
            subscriber: subscriber,
          );
        },
      ),

      GoRoute(
        path: RouteNames.gate,
        name: 'gate',
        builder: (context, state) {
          return const SecurityGate();
        },
      ),
    ],
  );

  // تحديث الراوتر عند تغير حالة تسجيل الدخول
  ref.listen(
    authProvider,
    (_, __) {
      router.refresh();
    },
  );

  ref.onDispose(router.dispose);

  return router;
});

class RouteNames {
  RouteNames._();

  static const String login = '/login';
  static const String home = '/home';
  static const String account = '/account';
  static const String subscriberDetails = '/subscriber-details';
  static const String gate = '/gate';
}
