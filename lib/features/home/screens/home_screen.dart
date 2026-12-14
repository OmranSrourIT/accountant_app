import 'package:accountant_app/core/storge/printer_storage.dart';
import 'package:accountant_app/core/utils/BwaLoadingOverlay.dart';
import 'package:accountant_app/core/utils/app_alert.dart';
import 'package:accountant_app/features/account/provider/account_provider.dart';
import 'package:accountant_app/features/account/screens/account_screen.dart';
import 'package:accountant_app/features/auth/providers/auth_provider.dart';
import 'package:accountant_app/features/printer/printer_channel.dart';
import 'package:accountant_app/features/printer/screen/clearance%20Print%20layout/clearance_print_layout.dart';
import 'package:accountant_app/features/subscribers/model/customer_account_details_model.dart';
import 'package:accountant_app/features/subscribers/model/subscriberDetails_model.dart';
import 'package:accountant_app/features/subscribers/provider/cusomerAccountsDetails_provider.dart';
import 'package:accountant_app/features/subscribers/services/customer_account_api_service.dart';
import 'package:accountant_app/utils/request_app_permissions.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:screenshot/screenshot.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  // لوحة سماوية ناعمة مطابقة لروح تصميم الجابي ومريحة للعين.
  static const _navy = Color(0xFF155A78);
  static const _navyDark = Color(0xFF1F789F);
  static const _blue = Color(0xFF2BA9D6);
  static const _cyan = Color(0xFF63D5E6);
  static const _background = Color(0xFFF2FBFD);
  static const _muted = Color(0xFF78909C);
  static const _success = Color(0xFF37C978);
  static const _warning = Color(0xFFF6B91C);
  static const _danger = Color(0xFFF46A6A);
  static const _border = Color(0xFFDCEEF2);
  static const _card = Colors.white;

  final _accountController = TextEditingController();
  final _accountFocusNode = FocusNode();
  AnimationController? _shimmerController;
  bool _isLoading = true;

  CustomerAccountDetailsModel? _foundAccountDetails;
  bool _hasSearched = false;
  bool _isSearching = false;
  int _searchRequestId = 0;
  String? _noPayablesMessage;
  String? _errorMessage;
  String? _errorTitle;
  IconData? _errorIcon;
  Color? _errorAccent;

  final ScreenshotController _printController = ScreenshotController();

  bool _isPrinting = false;

  @override
  void initState() {
    super.initState();
    _initializeShimmer();
    _initializePrinter();
    // مؤقت تجريبي إلى أن يتم ربط الشاشة مع API حقيقي.
    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  String _mapSearchTitle(Object error) {
    if (error is CustomerAccountStatusException) {
      return 'الحساب غير متاح للتحصيل';
    }

    if (error is CustomerAccountNotFoundException) {
      return 'الحساب غير موجود';
    }

    if (error is AccountNumberEmptyException) {
      return 'رقم الحساب مطلوب';
    }

    if (error is CustomerAccountResponseEmptyException) {
      return 'لم تصل نتيجة البحث';
    }

    if (error is CustomerAccountDetailsParseException) {
      return 'تعذر قراءة بيانات الحساب';
    }

    if (error is DioException) {
      return 'تعذر الاتصال بالخادم';
    }

    return 'تعذر إكمال البحث';
  }

  IconData _mapSearchIcon(Object error) {
    if (error is CustomerAccountStatusException) {
      return Icons.lock_person_rounded;
    }

    if (error is CustomerAccountNotFoundException) {
      return Icons.person_search_rounded;
    }

    if (error is AccountNumberEmptyException) {
      return Icons.numbers_rounded;
    }

    if (error is CustomerAccountResponseEmptyException) {
      return Icons.hourglass_empty_rounded;
    }

    if (error is DioException) {
      return Icons.cloud_off_rounded;
    }

    return Icons.info_outline_rounded;
  }

  Color _mapSearchColor(Object error) {
    if (error is CustomerAccountStatusException) {
      return _warning;
    }

    if (error is CustomerAccountNotFoundException) {
      return _blue;
    }

    if (error is AccountNumberEmptyException) {
      return _warning;
    }

    if (error is DioException) {
      return _danger;
    }

    return _muted;
  }

  Future<void> _initializePrinter() async {
    final granted = await requestBluetoothPermissions();

    if (!granted || !mounted) {
      return;
    }

    try {
      final printers = await PrinterChannel.getPairedPrinters();

      if (printers.isEmpty) {
        return;
      }

      final savedMac = await PrinterStorage.getMac();

      if (savedMac != null &&
          printers.any((printer) => printer['mac'] == savedMac)) {
        return;
      }

      final firstMac = printers.first['mac'];

      if (firstMac != null && firstMac.isNotEmpty) {
        await PrinterStorage.saveMac(firstMac);
      }
    } catch (error) {
      debugPrint('Printer initialization failed: $error');
    }
  }

  void _hideKeyboard() {
    _accountFocusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();

    SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
  }

  void _showAccountDialog() {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black54,
      builder: (_) => const AccountDetailsDialog(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // يضمن التهيئة حتى بعد Hot Reload للحالة القديمة.
    _initializeShimmer();
  }

  void _initializeShimmer() {
    if (_shimmerController != null) return;
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController?.dispose();
    _accountController.dispose();
    _accountFocusNode.dispose();
    super.dispose();
  }

  Future<void> _searchSubscriber() async {
    _hideKeyboard();

    final accountNo = _accountController.text.trim();

    if (accountNo.isEmpty) {
      setState(() {
        _hasSearched = true;
        _isSearching = false;
        _foundAccountDetails = null;
        _noPayablesMessage = 'يرجى إدخال رقم الحساب';
        _errorMessage = null;
        _errorTitle = null;
        _errorIcon = null;
        _errorAccent = null;
      });
      return;
    }

    final requestId = ++_searchRequestId;

    setState(() {
      _hasSearched = true;
      _isSearching = true;
      _foundAccountDetails = null;
      _noPayablesMessage = null;
      _errorMessage = null;
      _errorTitle = null;
      _errorIcon = null;
      _errorAccent = null;
    });

    try {
      final result = await ref.read(
        customerAccountDetailsProvider(accountNo).future,
      );

      if (!mounted || requestId != _searchRequestId) return;

      if (!result.hasPayables) {
        final customer = result.customerDetails;

        final hasCustomerData =
            customer != null &&
            [
              customer.accountNo,
              customer.customerName,
              customer.collectionType,
              customer.mobileNumber,
              customer.address,
            ].any((value) => value.trim().isNotEmpty);

        setState(() {
          _isSearching = false;

          // إذا كانت CustomerDetails فارغة، لا تعرض الكارد
          _foundAccountDetails = hasCustomerData ? result : null;

          _noPayablesMessage =
              result.message?.ar ?? 'لا توجد مبالغ مستحقة الدفع على هذا الحساب';

          _errorMessage = null;
        });

        return;
      }

      setState(() {
        _isSearching = false;
        _foundAccountDetails = result;
        _noPayablesMessage = null;
        _errorMessage = null;
        _errorTitle = null;
        _errorIcon = null;
        _errorAccent = null;
      });
    } catch (error) {
      if (!mounted || requestId != _searchRequestId) return;

      setState(() {
        _isSearching = false;
        _foundAccountDetails = null;
        _noPayablesMessage = null;

        _errorMessage = _mapSearchError(error);
        _errorTitle = _mapSearchTitle(error);
        _errorIcon = _mapSearchIcon(error);
        _errorAccent = _mapSearchColor(error);
      });
    }
  }

  String _mapSearchError(Object error) {
    if (error is CustomerAccountStatusException) {
      return error.arabicMessage;
    }

    if (error is CustomerAccountNotFoundException) {
      return error.arabicMessage;
    }

    if (error is AccountNumberEmptyException) {
      return error.message;
    }

    if (error is CustomerAccountResponseEmptyException) {
      return error.message;
    }

    if (error is CustomerAccountDetailsParseException) {
      return 'تعذر قراءة البيانات القادمة من الخادم.';
    }

    if (error is CustomerAccountDetailsException) {
      return error.message;
    }

    if (error is DioException) {
      return 'تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت وحاول مرة أخرى.';
    }

    if (error is ArgumentError) {
      return 'يرجى إدخال رقم حساب صحيح.';
    }

    if (error is FormatException) {
      return 'وصلت البيانات من الخادم بصيغة غير صالحة.';
    }

    return 'حدث خطأ غير متوقع أثناء معالجة الطلب.';
  }

  void _clearSearch() {
    ++_searchRequestId;
    _accountController.clear();

    setState(() {
      _hasSearched = false;
      _isSearching = false;
      _foundAccountDetails = null;
      _noPayablesMessage = null;
      _errorMessage = null;
    });

    _accountFocusNode.requestFocus();
  }

  Future<void> _openDetails(CustomerAccountDetailsModel accountDetails) async {
    _hideKeyboard();

    final customer = accountDetails.customerDetails;

    await context.push(
      '/subscriber-details',
      extra: SubscriberDetails(
        name: customer?.customerName ?? '-',
        account: customer?.accountNo ?? _accountController.text.trim(),
        status: 'مستحق',
        phone: customer?.mobileNumber ?? '-',
        address: customer?.address ?? '-',
        accountDetails: accountDetails,
      ),
    );

    if (!mounted) return;
    _hideKeyboard();
  }

  Future<void> _refreshData() async {
    // أعد تحميل البيانات هنا
    AppPopupAlert.show(
      context,
      message: 'Refresh Is Done',
      technicalDetails: '',
      isError: false,
    );

    if (!mounted) return;

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Directionality(
          textDirection: TextDirection.rtl,
          child: _isLoading
              ? _buildSkeletonScaffold()
              : Scaffold(
                  backgroundColor: _background,
                  body: SafeArea(
                    child: Column(
                      children: [
                        _buildHeader(),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
                          child: _buildPaymentWorkspace(),
                        ),

                        Expanded(
                          child: RefreshIndicator(
                            color: _blue,
                            backgroundColor: Colors.white,
                            onRefresh: _refreshData,
                            child: SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                16,
                                18,
                                28,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_hasSearched) _buildResultsHeading(),
                                  _buildResultSection(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        // يظهر فوق الصفحة أثناء تجهيز وإرسال الطباعة
        BwaLoadingOverlay(isLoading: _isPrinting),
      ],
    );
  }

  Widget _buildSkeletonScaffold() {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeaderSkeleton(),
              const SizedBox(height: 16),
              _buildPaymentSkeleton(),
              const SizedBox(height: 22),
              _buildSubscriberSkeletonCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSkeleton() {
    return Container(
      height: 108,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: _navyDark,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18102A43),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    _skeletonBlock(
                      width: 52,
                      height: 52,
                      radius: 17,
                      color: _blue,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _skeletonLine(width: 118, height: 12, color: _blue),
                          const SizedBox(height: 8),
                          _skeletonLine(width: 190, height: 9, color: _blue),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _skeletonBlock(width: 112, height: 46, radius: 15, color: _blue),
            ],
          ),
          const Spacer(),
          _skeletonLine(width: double.infinity, height: 1, color: _blue),
        ],
      ),
    );
  }

  Widget _buildPaymentSkeleton() {
    return Container(
      height: 110,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      decoration: BoxDecoration(
        color: _navyDark,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24102A43),
            blurRadius: 22,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(child: _skeletonBlock(height: 50, radius: 14, color: _blue)),
          const SizedBox(width: 9),
          _skeletonBlock(width: 82, height: 50, radius: 14, color: _cyan),
        ],
      ),
    );
  }

  Widget _buildSubscriberSkeletonCard() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x16102A43),
            blurRadius: 24,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Skeleton لرأس كارد المشترك
          Container(
            height: 88,
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
            color: _navyDark,
            child: Row(
              children: [
                _skeletonBlock(width: 44, height: 44, radius: 22, color: _blue),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _skeletonLine(width: 82, height: 9, color: _blue),
                      const SizedBox(height: 8),
                      _skeletonLine(width: 132, height: 14, color: _blue),
                    ],
                  ),
                ),
                _skeletonBlock(width: 17, height: 17, radius: 9, color: _cyan),
              ],
            ),
          ),

          // Skeleton للجزء السفلي المطابق للكارد الجديد
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 14, 13, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _skeletonBlock(
                      width: 6,
                      height: 20,
                      radius: 8,
                      color: _cyan,
                    ),
                    const SizedBox(width: 8),
                    _skeletonLine(width: 105, height: 12),
                    const Spacer(),
                    _skeletonBlock(width: 66, height: 22, radius: 20),
                  ],
                ),
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    children: [
                      _buildSkeletonInfoRow(valueWidth: 76),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: _border),
                      ),
                      _buildSkeletonInfoRow(valueWidth: 180),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1, color: _border),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                _skeletonBlock(
                  width: double.infinity,
                  height: 52,
                  radius: 14,
                  color: _blue,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonInfoRow({required double valueWidth}) {
    return Row(
      children: [
        _skeletonBlock(width: 34, height: 34, radius: 10),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _skeletonLine(width: 62, height: 8),
              const SizedBox(height: 6),
              _skeletonLine(width: valueWidth, height: 11),
            ],
          ),
        ),
      ],
    );
  }

  Widget _skeletonLine({double? width, required double height, Color? color}) {
    return _skeletonBlock(
      width: width,
      height: height,
      radius: height <= 2 ? 1 : height / 2,
      color: color,
    );
  }

  Widget _skeletonBlock({
    double? width,
    required double height,
    required double radius,
    Color? color,
  }) {
    final shimmerController = _shimmerController;
    final baseColor = color ?? _border;

    Widget block = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: baseColor,
        borderRadius: BorderRadius.circular(radius),
      ),
    );

    if (shimmerController == null) return block;

    return AnimatedBuilder(
      animation: shimmerController,
      child: block,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final shift = bounds.width * (shimmerController.value * 2 - 1);
            final light = color == null
                ? _background
                : Colors.white.withOpacity(.30);

            return LinearGradient(
              colors: [
                baseColor.withOpacity(.82),
                light,
                baseColor.withOpacity(.82),
              ],
              stops: const [0.25, 0.5, 0.75],
            ).createShader(
              Rect.fromLTWH(shift, 0, bounds.width * 2, bounds.height),
            );
          },
          child: child,
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_blue, _navyDark],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    _buildAsimatiLogo(),
                    const SizedBox(width: 12),
                    const Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'منصة الدفع',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'Tajawal',
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'نظام فوترة وجباية الماء والمجاري والنفايات',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _background,
                              fontFamily: 'Tajawal',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              _buildAccountMenu(),
            ],
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: Colors.white.withOpacity(.14)),
          const SizedBox(height: 2),
        ],
      ),
    );
  }

  Widget _buildAsimatiLogo() {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: Colors.white.withOpacity(.55)),
      ),
      padding: const EdgeInsets.all(7),
      child: Image.asset(
        'assets/images/VerticalAsimati.png',
        fit: BoxFit.contain,
      ),
    );
  }

  Future<void> _logout() async {
    await ref.read(authProvider.notifier).logout();

    if (!mounted) return;
  }

  Future<bool?> _showLogoutConfirmation() {
    return showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تسجيل الخروج'),
          content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
          actions: [
            Align(
              alignment: AlignmentGeometry.center,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _danger,
                  foregroundColor: Colors.white,
                ),
                child: const Text('تسجيل الخروج'),
              ),
            ),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(false),
              style: ElevatedButton.styleFrom(
                backgroundColor: _muted,
                foregroundColor: Colors.white,
              ),
              child: const Text('إالغاء'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAccountMenu() {
    final accountAsync = ref.watch(accountProvider);

    final firstName = accountAsync.valueOrNull?.firstNameAr;
    final lastName = accountAsync.valueOrNull?.familyNameAr;

    final displayName = firstName == null || firstName.trim().isEmpty
        ? 'المستخدم'
        : firstName.trim() +
              (lastName != null && lastName.trim().isNotEmpty
                  ? ' $lastName'
                  : '');

    return PopupMenuButton<String>(
      tooltip: 'معلومات الحساب',
      offset: const Offset(0, 58),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (value) async {
        if (value == 'account') {
          _showAccountDialog();
        } else if (value == 'logout') {
          final shouldLogout = await _showLogoutConfirmation();

          if (shouldLogout == true) {
            await _logout();
          }
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem<String>(
          value: 'account',
          child: Row(
            children: [
              Icon(Icons.account_circle_rounded, color: _blue, size: 20),
              SizedBox(width: 9),
              Text(
                'معلومات الحساب',
                style: TextStyle(
                  color: _navy,
                  fontFamily: 'Tajawal',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        PopupMenuDivider(),
        PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, color: _danger, size: 20),
              SizedBox(width: 9),
              Text(
                'تسجيل الخروج',
                style: TextStyle(
                  color: _danger,
                  fontFamily: 'Tajawal',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        width: 188,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.13),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white.withOpacity(.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white,
              child: Icon(Icons.person_rounded, color: _blue, size: 21),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Tajawal',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: Colors.white,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentWorkspace() {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_blue, _navyDark],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24102A43),
            blurRadius: 22,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -42,
            top: -48,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -48,
            bottom: -72,
            child: Container(
              width: 156,
              height: 156,
              decoration: BoxDecoration(
                color: _cyan.withOpacity(.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.14),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: Colors.white.withOpacity(.24)),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Text(
                      'أدخل رقم الحساب للوصول إلى بيانات المشترك',
                      style: TextStyle(
                        color: _background,
                        fontFamily: 'Tajawal',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: _cyan,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Container(height: 1, color: Colors.white.withOpacity(.16)),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ValueListenableBuilder<TextEditingValue>(
                        valueListenable: _accountController,
                        builder: (context, value, child) {
                          return TextField(
                            controller: _accountController,
                            focusNode: _accountFocusNode,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.search,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            onSubmitted: (_) => _searchSubscriber(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'Tajawal',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: 'إبحث برقم الحساب',
                              hintStyle: const TextStyle(
                                color: Colors.blueGrey,
                                fontFamily: 'Tajawal',
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: Colors.white,
                                size: 21,
                              ),
                              suffixIcon: value.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'مسح',
                                      onPressed: _clearSearch,
                                      padding: EdgeInsets.zero,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                              filled: true,
                              fillColor: Colors.white.withOpacity(.12),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 0,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: Colors.white.withOpacity(.16),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: _cyan,
                                  width: 1.2,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  SizedBox(width: 9),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: SizedBox(
                      width: 100,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isSearching ? null : _searchSubscriber,
                        icon: const Icon(Icons.search_rounded, size: 22),
                        label: const Text(
                          'بحث',
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: _cyan,
                          foregroundColor: _navy,
                          disabledBackgroundColor: _cyan.withOpacity(.55),
                          disabledForegroundColor: _navy.withOpacity(.65),
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultsHeading() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, right: 3, left: 3),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: _cyan,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'نتيجة البحث',
            style: TextStyle(
              color: _navy,
              fontFamily: 'Tajawal',
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

 Widget _buildResultSection() {
  if (_isSearching) {
    return _buildSubscriberSkeletonCard();
  }

  if (!_hasSearched || _accountController.text.trim().isEmpty) {
    return _buildEmptyState(
      icon: Icons.manage_search_rounded,
      title: 'ابدأ بالبحث عن مشترك',
      subtitle: 'ستظهر معلومات المشترك هنا بعد إدخال رقم الحساب.',
    );
  }

  if (_errorMessage != null) {
    return _buildAccountStatusCard(
      icon: _errorIcon ?? Icons.info_outline_rounded,
      title: _errorTitle ?? 'نتيجة البحث',
      subtitle: _errorMessage!,
      accent: _errorAccent ?? _muted,
    );
  }

  if (_noPayablesMessage != null) {
    final accountDetails = _foundAccountDetails;

    if (accountDetails == null) {
      return _buildEmptyState(
        icon: Icons.account_balance_wallet_outlined,
        title: 'لا توجد مبالغ مستحقة',
        subtitle: _noPayablesMessage!,
        accent: _success,
      );
    }

    return _buildSubscriberCard(
      accountDetails,
      isClearance: true,
    );
  }

  final accountDetails = _foundAccountDetails;

  if (accountDetails == null) {
    return _buildEmptyState(
      icon: Icons.person_search_rounded,
      title: 'لم يتم العثور على المشترك',
      subtitle: 'تأكد من رقم الحساب المدخل وحاول البحث مرة أخرى.',
      accent: _warning,
    );
  }

  return _buildSubscriberCard(accountDetails);
}

Widget _buildAccountStatusCard({
  required IconData icon,
  required String title,
  required String subtitle,
  required Color accent,
}) {
  return Container(
    margin: const EdgeInsets.only(top: 8, bottom: 16),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(
        color: accent.withOpacity(.22),
      ),
      boxShadow: [
        BoxShadow(
          color: accent.withOpacity(.08),
          blurRadius: 24,
          offset: const Offset(0, 9),
        ),
      ],
    ),
    child: Column(
      children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: accent.withOpacity(.11),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: accent,
            size: 42,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _navy,
            fontFamily: 'Tajawal',
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _muted,
            fontFamily: 'Tajawal',
            fontSize: 15,
            height: 1.6,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton.icon(
            onPressed: _searchSubscriber,
            icon: const Icon(
              Icons.refresh_rounded,
              size: 20,
            ),
            label: const Text(
              'إعادة المحاولة',
              style: TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: accent,
              side: BorderSide(
                color: accent.withOpacity(.45),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    Color accent = _blue,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(
        children: [
          Container(
            width: 65,
            height: 65,
            decoration: BoxDecoration(
              color: accent.withOpacity(.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accent, size: 50),
          ),
          const SizedBox(height: 13),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _navy,
              fontFamily: 'Tajawal',
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontFamily: 'Tajawal',
              fontSize: 16,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriberCard(
    CustomerAccountDetailsModel accountDetails, {
    bool isClearance = false,
  }) {
    final customer = accountDetails.customerDetails;
    final name = customer?.customerName ?? '-';
    final account = customer?.accountNo ?? _accountController.text.trim();
    final address = customer?.address ?? '-';
    final status = isClearance ? 'لا توجد مستحقات' : 'مستحق';
    return Column(
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x16102A43),
                blurRadius: 24,
                offset: Offset(0, 9),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // رأس الكارد
              Container(
                height: 88,
                padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF2386A8), _navyDark],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: -28,
                      top: -52,
                      child: Container(
                        width: 125,
                        height: 125,
                        decoration: BoxDecoration(
                          color: _blue.withOpacity(.24),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withOpacity(.4),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.person_rounded,
                            color: Colors.white,
                            size: 23,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'اسم المشترك',
                                style: TextStyle(
                                  color: Color(0xFFB8DCE8),
                                  fontFamily: 'Tajawal',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Tajawal',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.verified_rounded,
                          color: _cyan,
                          size: 17,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // الجزء السفلي الكامل
              Container(
                padding: const EdgeInsets.fromLTRB(13, 14, 13, 13),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.white, Color(0xFFF8FBFC)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 20,
                          decoration: BoxDecoration(
                            color: _cyan,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'بيانات المشترك',
                            style: TextStyle(
                              color: _navy,
                              fontFamily: 'Tajawal',
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),

                        // Container(
                        //   padding: const EdgeInsets.symmetric(
                        //     horizontal: 9,
                        //     vertical: 5,
                        //   ),
                        //   decoration: BoxDecoration(
                        //     color: const Color(0xFFE8F8F1),
                        //     borderRadius: BorderRadius.circular(20),
                        //   ),
                        //   child: Row(
                        //     mainAxisSize: MainAxisSize.min,
                        //     children: [
                        //       Container(
                        //         width: 6,
                        //         height: 6,
                        //         decoration: const BoxDecoration(
                        //           color: _success,
                        //           shape: BoxShape.circle,
                        //         ),
                        //       ),
                        //       const SizedBox(width: 5),
                        //       Text(
                        //         status,
                        //         style: const TextStyle(
                        //           color: _success,
                        //           fontFamily: 'Tajawal',
                        //           fontSize: 10,
                        //           fontWeight: FontWeight.w900,
                        //         ),
                        //       ),
                        //     ],
                        //   ),
                        // ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _border),
                      ),
                      child: Column(
                        children: [
                          _buildPremiumInfoRow(
                            icon: Icons.tag_rounded,
                            label: 'رقم الحساب',
                            value: account,
                          ),

                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: _border),
                          ),
                          _buildPremiumInfoRow(
                            icon: Icons.speed_rounded,
                            label: 'نوع التحصيل',
                            value: customer?.collectionType ?? '-',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1, color: _border),
                          ),
                          _buildPremiumInfoRow(
                            icon: Icons.location_on_outlined,
                            label: 'العنوان',
                            value: address,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 13),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: isClearance
                            ? (_isPrinting
                                  ? null
                                  : () => _printClearance(accountDetails))
                            : () => _openDetails(accountDetails),

                        icon: Icon(
                          isClearance
                              ? Icons.print_rounded
                              : Icons.arrow_back_rounded,
                          size: 20,
                        ),

                        label: Text(
                          isClearance
                              ? 'طباعة براءة ذمة'
                              : 'عرض تفاصيل المشترك',
                        ),

                        style: ElevatedButton.styleFrom(
                          elevation: 6,
                          disabledBackgroundColor: _danger,
                          disabledForegroundColor: Colors.white,
                          backgroundColor: isClearance ? _danger : _navy,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPremiumInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: const Color(0xFFEAF8FA),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: _blue, size: 17),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _muted,
                  fontFamily: 'Tajawal',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _navy,
                  fontFamily: 'Tajawal',
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _printClearance(
    CustomerAccountDetailsModel accountDetails,
  ) async {
    if (_isPrinting) {
      return;
    }

    setState(() {
      _isPrinting = true;
    });

    try {
      final granted = await requestBluetoothPermissions();

      if (!granted) {
        _showMessage('يرجى السماح بصلاحيات Bluetooth من إعدادات الجهاز');
        return;
      }

      String? mac = await PrinterStorage.getMac();

      if (mac == null || mac.isEmpty) {
        final printers = await PrinterChannel.getPairedPrinters();

        if (printers.isEmpty) {
          _showMessage(
            'لا توجد طابعة مقترنة. اربط الطابعة من إعدادات Bluetooth أولاً.',
          );
          return;
        }

        mac = printers.first['mac'];

        if (mac == null || mac.isEmpty) {
          _showMessage('تعذر تحديد عنوان الطابعة');
          return;
        }

        await PrinterStorage.saveMac(mac);
      }

      await Future<void>.delayed(const Duration(milliseconds: 100));

      final image = await _printController.captureFromLongWidget(
        InheritedTheme.captureAll(
          context,
          Material(
            color: Colors.white,
            child: SizedBox(
              width: 576,
              child: ClearancePrintLayout(accountDetails: accountDetails),
            ),
          ),
        ),
        pixelRatio: 1,
        constraints: const BoxConstraints(
          minWidth: 576,
          maxWidth: 576,
          minHeight: 1,
          maxHeight: 3000,
        ),
      );

      final printed = await PrinterChannel.printImage(mac: mac, image: image);

      if (!mounted) {
        return;
      }

      _showMessage(
        printed
            ? 'تم إرسال براءة الذمة إلى الطابعة'
            : 'تعذر إرسال براءة الذمة إلى الطابعة',
      );
    } catch (error, stackTrace) {
      debugPrint('Clearance printing error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        _showMessage('حدث خطأ أثناء تجهيز براءة الذمة');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPrinting = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: _navy,
      ),
    );
  }
}
