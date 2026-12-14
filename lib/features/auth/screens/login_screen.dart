import 'package:accountant_app/core/constants/AppInfoService.dart';
import 'package:accountant_app/core/constants/app_colors.dart';
import 'package:accountant_app/core/utils/BwaLoadingOverlay.dart';
import 'package:accountant_app/core/utils/app_alert.dart';
import 'package:accountant_app/core/utils/parseError.dart';
import 'package:accountant_app/features/auth/providers/auth_provider.dart';
import 'package:accountant_app/features/auth/services/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AccountantLoginScreen extends ConsumerStatefulWidget {
  const AccountantLoginScreen({super.key});

  @override
  ConsumerState<AccountantLoginScreen> createState() =>
      _AccountantLoginScreenState();
}

class _AccountantLoginScreenState extends ConsumerState<AccountantLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();

  final _usernameFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  bool rememberMe = false;
  bool _handledExpired = false;
  bool _obscurePassword = true;
  bool _isLoading = false;

  // نفس هوية الألوان المعتمدة في تطبيق الجابي.
  static const _navy = AppColors.primaryDark;
  static const _blue = AppColors.primary;
  static const _cyan = AppColors.secondary;
  static const _sky = AppColors.background;
  static const _pageBackground = AppColors.background;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final storage = ref.read(tokenStorageProvider);

      rememberMe = await storage.getRememberMe();
      if (rememberMe) {
        _usernameController.text = await storage.getUsername() ?? "";

        _passwordController.text = await storage.getPassword() ?? "";
      }

      if (mounted) {
        setState(() {});
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = ref.read(authProvider);
      if (auth.tokenExpired &&
          auth.user == null &&
          auth.initialized &&
          !_handledExpired) {
        _showSessionExpiredAlert();
      }
    });

    ref.listenManual<AuthState>(authProvider, (prev, next) {
      if (next.tokenExpired && next.user == null && !_handledExpired) {
        _showSessionExpiredAlert();
      }

      if (next.error != null && next.error != prev?.error) {
        Future.microtask(() {
          if (!mounted) return;

          final errorInfo = parseErrorInfo(next.error);

          final isInvalidCredentials = errorInfo.technicalDetails.contains(
            "Provided username-password combination is invalid.",
          );

          AppPopupAlert.show(
            context,
            message: isInvalidCredentials
                ? "اسم المستخدم أو كلمة المرور غير صحيحة"
                : errorInfo.userMessage,
            technicalDetails: errorInfo.technicalDetails,
            isError: true,
          );
        });
      }
    });
  }

  void _showSessionExpiredAlert() {
    _handledExpired = true;
    AppPopupAlert.show(
      context,
      message: "انتهت الجلسة، الرجاء تسجيل الدخول مرة أخرى",
      isError: true,
    );
  }

  Future<void> _login() async {
    if (ref.read(authProvider).isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    try {
      await ref
          .read(authProvider.notifier)
          .login(
            username: _usernameController.text,
            password: _passwordController.text,
            rememberMe: rememberMe,
          );
    } catch (e) {
      final errorInfo = parseErrorInfo(e);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        AppPopupAlert.show(
          context,
          message: errorInfo.userMessage,
          technicalDetails: errorInfo.technicalDetails,
          isError: true,
        );
      });
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();

    _usernameFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _pageBackground,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                const Positioned.fill(child: _SoftBackground()),
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 20,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: _loginCard(),
                      ),
                    ),
                  ),
                ),

                if (ref.watch(authProvider).isLoading)
                  const BwaLoadingOverlay(isLoading: true),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _loginCard() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.97),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: _navy.withOpacity(.10),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            const _AccountantLogo(),
            const SizedBox(height: 20),

            const Text(
              'نظام فوترة وجباية الماء والمجاري والنفايات',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textDark,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.secondary, width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1425C5D7),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: const Text(
                'منصــة الدفــع',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 25),
            _field(
              controller: _usernameController,
              focusNode: _usernameFocusNode,
              label: 'اسم المستخدم',
              hint: 'أدخل اسم المستخدم',
              icon: Icons.person_outline_rounded,

              validator: (value) => value == null || value.trim().isEmpty
                  ? 'يرجى إدخال اسم المستخدم'
                  : null,
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) {
                _passwordFocusNode.requestFocus();
              },
            ),
            const SizedBox(height: 17),
            _field(
              controller: _passwordController,
              focusNode: _passwordFocusNode,
              label: 'كلمة المرور',
              hint: 'أدخل كلمة المرور',
              icon: Icons.lock_outline_rounded,
              obscureText: _obscurePassword,
              suffix: Focus(
                canRequestFocus: false,
                skipTraversal: true,
                child: IconButton(
                  tooltip: _obscurePassword
                      ? 'إظهار كلمة المرور'
                      : 'إخفاء كلمة المرور',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.textGrey,
                  ),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'يرجى إدخال كلمة المرور'
                  : null,

              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _login(),
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                Checkbox(
                  value: rememberMe,
                  activeColor: _cyan,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  onChanged: (value) =>
                      setState(() => rememberMe = value ?? false),
                ),
                const Text(
                  'تذكّرني',
                  style: TextStyle(
                    color: _navy,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                // const Spacer(),
                // TextButton(
                //   onPressed: () {},
                //   style: TextButton.styleFrom(
                //     padding: EdgeInsets.zero,
                //     minimumSize: Size.zero,
                //     tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                //   ),
                //   child: const Text(
                //     'نسيت كلمة المرور؟',
                //     style: TextStyle(
                //       color: _blue,
                //       fontSize: 14,
                //       fontWeight: FontWeight.w800,
                //     ),
                //   ),
                // ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(17),
                  gradient: const LinearGradient(
                    colors: [_cyan, AppColors.primary],
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _cyan.withOpacity(.28),
                      blurRadius: 14,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Consumer(
                  builder: (context, ref, _) {
                    final authState = ref.watch(authProvider);
                    return ElevatedButton(
                      onPressed:
                          (authState.isLoading) //|| _captchaToken == null
                          ? null
                          : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        disabledBackgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'تسجيل الدخول',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Icon(
                                  Icons.login_rounded,
                                  color: Colors.white,
                                  size: 26,
                                ),
                              ],
                            ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "${"نسخة"}  ${AppInfoService.version}",
              style: const TextStyle(
                color: AppColors.textGrey,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    required TextInputAction textInputAction,
    required void Function(String) onFieldSubmitted,
    Widget? suffix,
    bool obscureText = false,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      textDirection: TextDirection.rtl,
      validator: validator,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: AppColors.textGrey),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.card,
        labelStyle: const TextStyle(color: _navy, fontWeight: FontWeight.w700),
        hintStyle: const TextStyle(color: AppColors.textGrey, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: _cyan, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
    );
  }
}

class _AccountantLogo extends StatelessWidget {
  const _AccountantLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 140,
      height: 140,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.secondary.withOpacity(0.32),
            blurRadius: 16,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Image.asset(
        'assets/images/VerticalAsimati.png',
        fit: BoxFit.contain,
        alignment: Alignment.center,
      ),
    );
  }
}

class _SoftBackground extends StatelessWidget {
  const _SoftBackground();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;

        return Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _BackgroundPainter())),
            Positioned(
              left: width * .06,
              top: height * .08,
              child: _svgBackgroundIcon(AppColors.primary, 58),
            ),
            Positioned(
              left: width * .28,
              top: height * .16,
              child: _svgBackgroundIcon(AppColors.secondary, 42),
            ),
            Positioned(
              left: width * .48,
              top: height * .04,
              child: _svgBackgroundIcon(AppColors.primary, 70),
            ),
            Positioned(
              right: width * .16,
              top: height * .13,
              child: _svgBackgroundIcon(AppColors.secondary, 48),
            ),
            Positioned(
              right: width * .03,
              top: height * .06,
              child: _svgBackgroundIcon(AppColors.primary, 62),
            ),
            Positioned(
              left: width * .72,
              top: height * .29,
              child: _svgBackgroundIcon(AppColors.secondary, 34),
            ),
          ],
        );
      },
    );
  }

  Widget _svgBackgroundIcon(Color color, double size) {
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.asset(
        'assets/images/waterDropIcon.svg',
        colorFilter: ColorFilter.mode(color.withOpacity(0.20), BlendMode.srcIn),
      ),
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final topHeight = size.height * .46;

    // الخلفية المتدرجة
    final topGradient = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.primary, AppColors.secondary, AppColors.background],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, topHeight));

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, topHeight), topGradient);

    // الموجة البيضاء
    final whiteWave = Paint()..color = AppColors.background;

    final wave = Path()
      ..moveTo(0, size.height * .28)
      ..cubicTo(
        size.width * .22,
        size.height * .20,
        size.width * .38,
        size.height * .36,
        size.width * .60,
        size.height * .29,
      )
      ..cubicTo(
        size.width * .78,
        size.height * .23,
        size.width * .90,
        size.height * .18,
        size.width,
        size.height * .27,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(wave, whiteWave);

    // الموجة السفلية
    final lowerWave = Paint()..color = AppColors.background;

    final wave2 = Path()
      ..moveTo(0, size.height * .78)
      ..cubicTo(
        size.width * .25,
        size.height * .72,
        size.width * .40,
        size.height * .84,
        size.width * .63,
        size.height * .77,
      )
      ..cubicTo(
        size.width * .80,
        size.height * .72,
        size.width * .91,
        size.height * .68,
        size.width,
        size.height * .76,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(wave2, lowerWave);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
