import 'package:accountant_app/features/account/provider/account_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/account_model.dart';

class AccountDetailsDialog extends ConsumerWidget {
  const AccountDetailsDialog({super.key});

  static const _navy = Color(0xFF155A78);
  static const _navyDark = Color(0xFF1F789F);
  static const _blue = Color(0xFF2BA9D6);
  static const _cyan = Color(0xFF63D5E6);
  static const _background = Color(0xFFF2FBFD);
  static const _muted = Color(0xFF78909C);
  static const _border = Color(0xFFDCEEF2);
  static const _card = Colors.white;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountAsync = ref.watch(accountProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 24,
        ),
        child: accountAsync.when(
          loading: _buildLoading,
          error: (error, stack) => _buildError(context, ref),
          data: (account) => _buildDialog(context, account),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x24102A43),
            blurRadius: 22,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: const Center(
        child: CircularProgressIndicator(
          color: _blue,
          strokeWidth: 3,
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 430),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x24102A43),
              blurRadius: 26,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.cloud_off_rounded,
                color: Color(0xFFD85B5B),
                size: 30,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'تعذر تحميل بيانات الحساب',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _navy,
                fontFamily: 'Tajawal',
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'تحقق من الاتصال ثم حاول مرة أخرى.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _muted,
                fontFamily: 'Tajawal',
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('إغلاق'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => ref.invalidate(accountProvider),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('إعادة المحاولة'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialog(BuildContext context, AccountModel account) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 780, maxHeight: 700),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _background,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x24102A43),
              blurRadius: 26,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(context),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSectionTitle(
                      icon: Icons.badge_outlined,
                      title: 'البيانات الشخصية',
                    ),
                    _buildFieldsGrid([
                      _buildField(
                        icon: Icons.person_outline_rounded,
                        label: 'الاسم الأول عربي',
                        value: account.firstNameAr,
                      ),
                      _buildField(
                        icon: Icons.person_2_outlined,
                        label: 'اسم الأب عربي',
                        value: account.fatherNameAr,
                      ),
                      _buildField(
                        icon: Icons.account_tree_outlined,
                        label: 'اسم الجد عربي',
                        value: account.grandfatherNameAr,
                      ),
                      _buildField(
                        icon: Icons.workspace_premium_outlined,
                        label: 'اللقب عربي',
                        value: account.familyNameAr,
                      ),
                        _buildField(
                        icon: Icons.alternate_email_rounded,
                        label: 'اسم المستخدم',
                        value: account.username,
                      ),
                    ]),
                    const SizedBox(height: 12),
                    _buildSectionTitle(
                      icon: Icons.contact_phone_outlined,
                      title: 'معلومات الاتصال',
                    ),
                    _buildFieldsGrid([
                    
                      _buildField(
                        icon: Icons.phone_outlined,
                        label: 'رقم الهاتف',
                        value: '${account.phone}',
                      ),
                      _buildField(
                        icon: Icons.email_outlined,
                        label: 'البريد الإلكتروني',
                        value: account.email,
                      ),
                    ]),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 52,
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        label: const Text('إغلاق'),
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: _blue,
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_blue, _navyDark],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.14),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(.28)),
            ),
            child: const Icon(
              Icons.account_circle_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الحساب الشخصي',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: 'Tajawal',
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'معلومات المستخدم وبيانات الاتصال',
                  style: TextStyle(
                    color: _background,
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'إغلاق',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required IconData icon,
    required String title,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: _cyan.withOpacity(.18),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: _navy, size: 17),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: _navy,
              fontFamily: 'Tajawal',
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 1,
              color: _border,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldsGrid(List<Widget> fields) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620
            ? 4
            : constraints.maxWidth >= 360
                ? 2
                : 1;
        final spacing = columns == 1 ? 0.0 : 8.0;
        final itemWidth = columns == 1
            ? constraints.maxWidth
            : (constraints.maxWidth - ((columns - 1) * spacing)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: 8,
          children: [
            for (final field in fields)
              SizedBox(
                width: itemWidth,
                child: field,
              ),
          ],
        );
      },
    );
  }

  Widget _buildField({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final displayValue = value.isEmpty
        ? '-'
        : value.endsWith('+')
            ? '+${value.substring(0, value.length - 1)}'
            : value;

    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF8FA),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: _blue, size: 17),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontFamily: 'Tajawal',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  displayValue,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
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
      ),
    );
  }
}
