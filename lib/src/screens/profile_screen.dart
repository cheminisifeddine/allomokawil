import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_scope.dart';
import '../core/l10n/error_copy.dart';
import '../core/l10n/strings.dart';
import '../core/theme/app_theme.dart';
import '../data/repository.dart';
import '../data/taxonomy.dart';
import '../models/enums.dart';
import '../models/plan.dart';
import '../widgets/a11y.dart';
import '../widgets/ui.dart';
import 'auth/auth_screen.dart';
import 'verify/verification_screen.dart';
import 'worker/my_portfolio_screen.dart';
import 'worker/profile_edit_screen.dart';
import 'worker/subscription_screen.dart';
import 'worker/worker_profile_screen.dart';

/// Allo Moqawel v2.0 My Account Screen (`حسابي`).
///
/// Guest state (Radical Minimalism per Stitch v2.0):
///   - Lock/Profile icon + title "حسابك" + primary "إنشاء الحساب" + secondary "تسجيل الدخول"
///   - Removed "حسابك في الو مقاول", "صاحب مشروع — بدون حساب", and all filler sentences
///
/// Logged-in state:
///   - Clean profile summary + "تسجيل الخروج"
///   - Centered red "حذف الحساب" button below logout opening a permanent-deletion
///     confirmation modal that calls the backend delete endpoint, clears local tokens,
///     and returns cleanly to guest/home state.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.clock});

  final DateTime Function()? clock;

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.rMd)),
        title: Text(
          'حذف الحساب نهائياً',
          style: AppTheme.h2.copyWith(color: AppTheme.danger),
        ),
        content: Text(
          'هل أنت متأكد من حذف حسابك؟ سيتم مسح جميع بياناتك وملفك الشخصي بشكل نهائي ولا يمكن التراجع عن هذا الإجراء.',
          style: AppTheme.bodySoft,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء',
                style: AppTheme.label.copyWith(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            key: const Key('confirm-delete-account'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.danger,
              foregroundColor: AppTheme.onNavy,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.rSm)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد الحذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await AppScope.of(context).auth.deleteAccount();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حذف الحساب بنجاح')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorCopy(e)),
          backgroundColor: AppTheme.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final user = scope.auth.user;

    if (user == null) {
      return _GuestAccountScreen(
        role: scope.auth.guestRole ?? UserRole.customer,
      );
    }

    final u = user;
    final commune = u.commune?.trim();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: Text('حسابي', style: AppTheme.bar)),
      body: ListView(
        padding: AppTheme.pagePad,
        children: [
          _ProfileHeader(name: u.fullName, role: u.type),
          const SectionTitle('معلومات الحساب', icon: Icons.badge_outlined),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingsRow(
                  icon: Icons.phone_rounded,
                  title: 'رقم الهاتف',
                  value: u.phone,
                ),
                if (Taxonomy.wilayaNameOrNull(u.wilaya) case final wilaya?) ...[
                  const _RowDivider(),
                  _SettingsRow(
                    icon: Icons.location_on_rounded,
                    title: 'الولاية',
                    value: wilaya,
                  ),
                ],
                if (commune != null && commune.isNotEmpty) ...[
                  const _RowDivider(),
                  _SettingsRow(
                    icon: Icons.location_city_rounded,
                    title: 'الدائرة / البلدية',
                    value: commune,
                  ),
                ],
              ],
            ),
          ),
          if (u.type == UserRole.worker) ...[
            const SizedBox(height: 14),
            const SectionTitle('ملفي المهني', icon: Icons.handyman_outlined),
            AppCard(
              key: const Key('account-portfolio'),
              padding: EdgeInsets.zero,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyPortfolioScreen()),
              ),
              child: const _SettingsRow(
                icon: Icons.photo_library_outlined,
                title: 'معرض أعمالي',
                value: 'أضف صور أعمالك السابقة',
                tint: AppTheme.accentDeep,
                wash: AppTheme.accentWash,
                trailing: _Chevron(),
              ),
            ),
            const SizedBox(height: 10),
            AppCard(
              key: const Key('account-documents'),
              padding: EdgeInsets.zero,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const VerificationScreen()),
              ),
              child: const _SettingsRow(
                icon: Icons.verified_user_outlined,
                title: 'المستندات والشهادات',
                value: 'بطاقة الحرفي، الهوية، وشهاداتك',
                tint: AppTheme.info,
                wash: AppTheme.infoWash,
                trailing: _Chevron(),
              ),
            ),
            const SizedBox(height: 10),
            AppCard(
              key: const Key('account-edit'),
              padding: EdgeInsets.zero,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
              ),
              child: const _SettingsRow(
                icon: Icons.tune_rounded,
                title: 'تعديل الملف المهني',
                value: 'التخصصات، النبذة، ومنطقة الخدمة',
                trailing: _Chevron(),
              ),
            ),
            const SizedBox(height: 10),
            _PlanAccountRow(clock: clock),
          ],

          // ── Logout ─────────────────────────────────────────────────────
          const SizedBox(height: 18),
          AppCard(
            key: const Key('account-logout'),
            padding: EdgeInsets.zero,
            onTap: scope.auth.logout,
            child: const _SettingsRow(
              icon: Icons.logout_rounded,
              title: 'تسجيل الخروج',
              tint: AppTheme.navy,
              wash: AppTheme.surfaceAlt,
              titleColor: AppTheme.navy,
            ),
          ),

          // ── Prominent Centered Red Delete Account Button ───────────────
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              key: const Key('account-delete-button'),
              onPressed: () => _confirmDeleteAccount(context),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.danger,
                minimumSize: const Size(180, 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.rSm),
                ),
              ),
              icon: const Icon(Icons.delete_forever_rounded, size: 20),
              label: Text(
                'حذف الحساب',
                style: AppTheme.label.copyWith(
                  color: AppTheme.danger,
                  fontSize: AppTheme.fsBody,
                  fontWeight: AppTheme.wStrong,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Ultra-minimal Stitch v2.0 Guest State:
/// Lock/Profile icon + title "حسابك" + primary "إنشاء الحساب" + secondary "تسجيل الدخول".
class _GuestAccountScreen extends StatelessWidget {
  final UserRole role;

  const _GuestAccountScreen({required this.role});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(title: Text('حسابي', style: AppTheme.bar)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceAlt,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 32,
                    color: AppTheme.navy,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'حسابك',
                textAlign: TextAlign.center,
                style: AppTheme.display.copyWith(color: AppTheme.navy),
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  key: const Key('guest-create-account'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.navy,
                    foregroundColor: AppTheme.onNavy,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.rSm),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          AuthScreen(mode: AuthMode.signUp, role: role),
                    ),
                  ),
                  child: Text(
                    S.createAccount,
                    style: AppTheme.button.copyWith(color: AppTheme.onNavy),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  key: const Key('guest-sign-in'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.navy,
                    side: const BorderSide(color: AppTheme.line, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.rSm),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          AuthScreen(mode: AuthMode.signIn, role: role),
                    ),
                  ),
                  child: Text(
                    S.loginTitle,
                    style: AppTheme.button.copyWith(color: AppTheme.navy),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanAccountRow extends StatefulWidget {
  const _PlanAccountRow({this.clock});
  final DateTime Function()? clock;

  @override
  State<_PlanAccountRow> createState() => _PlanAccountRowState();
}

class _PlanAccountRowState extends State<_PlanAccountRow> {
  Future<BillingCatalogue>? _future;
  bool _retrying = false;
  Timer? _ageTimer;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _armAgeTick();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= Repository(AppScope.of(context).api).subscription();
  }

  void _armAgeTick() {
    _ageTimer?.cancel();
    _ageTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ageTimer?.cancel();
    super.dispose();
  }

  void _retry() {
    if (_retrying) return;
    final api = AppScope.of(context).api;
    setState(() {
      _retrying = true;
      _future = Repository(api).subscription().whenComplete(() {
        if (mounted) setState(() => _retrying = false);
      });
    });
    _armAgeTick();
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      key: const Key('account-subscription'),
      padding: EdgeInsets.zero,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SubscriptionScreen()),
      ),
      child: FutureBuilder<BillingCatalogue>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return _SettingsRow(
              icon: Icons.workspace_premium_outlined,
              title: 'اشتراكي',
              value: 'تعذّر جلب اشتراكك',
              valueColor: AppTheme.danger,
              tint: AppTheme.danger,
              wash: AppTheme.dangerWash,
              trailing: _PlanRetry(onTap: _retry, busy: _retrying),
            );
          }
          return _SettingsRow(
            icon: Icons.workspace_premium_outlined,
            title: 'اشتراكي',
            value: _planSummary(
                snap.data?.current, snap.connectionState,
                now: _now()),
            tint: AppTheme.accentDeep,
            wash: AppTheme.accentWash,
            trailing: const _Chevron(),
          );
        },
      ),
    );
  }
}

class _PlanRetry extends StatelessWidget {
  final VoidCallback onTap;
  final bool busy;

  const _PlanRetry({required this.onTap, required this.busy});
  static void _swallow() {}

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'تعذّر جلب اشتراكك، اضغط لإعادة المحاولة',
      child: A11y.tap(
        label: 'إعادة المحاولة',
        enabled: !busy,
        child: InkWell(
          key: const Key('account-subscription-retry'),
          borderRadius: BorderRadius.circular(AppTheme.rPill),
          onTap: busy ? _swallow : onTap,
          child: Container(
            constraints: const BoxConstraints(
                minWidth: AppTheme.tapMin, minHeight: AppTheme.tapMin),
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.s8),
            alignment: Alignment.center,
            child: Icon(
              busy ? Icons.hourglass_empty_rounded : Icons.refresh_rounded,
              size: 20,
              color: AppTheme.danger,
            ),
          ),
        ),
      ),
    );
  }
}

String _planSummary(SubscriptionStatus? s, ConnectionState state,
    {required DateTime now}) {
  if (s == null) {
    return state == ConnectionState.waiting
        ? 'جارٍ التحقق من اشتراكك…'
        : 'اختر خطتك — شهري أو سنوي';
  }
  if (s.isFree) return 'الباقة المجانية — اطّلع على الخطط';
  final end = subscriptionEndDateLabel(s.expiresAtLocal);
  if (s.isExpiredAt(now)) {
    return end == null ? '${s.nameAr} — منتهية' : '${s.nameAr} — انتهت في $end';
  }
  return end == null ? s.nameAr : '${s.nameAr} — نشط حتى $end';
}

class _ProfileHeader extends StatelessWidget {
  final String name;
  final UserRole role;

  const _ProfileHeader({required this.name, required this.role});

  @override
  Widget build(BuildContext context) {
    if (role == UserRole.worker) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.navy,
          borderRadius: BorderRadius.circular(AppTheme.rLg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    color: AppTheme.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: InitialAvatar(name: name, size: 58),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.h1.copyWith(color: AppTheme.onNavy),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(AppTheme.rPill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.handyman_rounded,
                                size: 14, color: AppTheme.accentLight),
                            const SizedBox(width: 5),
                            Text(
                              'حساب مقاول محترف',
                              style: AppTheme.caption.copyWith(
                                color: AppTheme.accentLight,
                                fontWeight: AppTheme.wStrong,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.onNavy,
                  side: BorderSide(
                      color: AppTheme.onNavy.withValues(alpha: 0.28)),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  final u = AppScope.of(context).auth.user;
                  if (u == null) return;
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => WorkerProfileScreen(workerId: u.id),
                  ));
                },
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: const Text('معاينة ملفي العام كمقاول'),
              ),
            ),
          ],
        ),
      );
    }
    return AppCard(
      padding: AppTheme.cardPad,
      child: Row(
        children: [
          InitialAvatar(name: name, size: 60),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.h1.copyWith(color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 6),
                StatusPill(
                  label: _roleLabel(role),
                  color: AppTheme.accentDeep,
                  wash: AppTheme.accentWash,
                  icon: _roleIcon(role),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;
  final Color? valueColor;
  final Color tint;
  final Color wash;
  final Color titleColor;
  final Widget? trailing;

  const _SettingsRow({
    required this.icon,
    required this.title,
    this.value,
    this.valueColor,
    this.tint = AppTheme.navy,
    this.wash = AppTheme.surfaceAlt,
    this.titleColor = AppTheme.textPrimary,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: _rowPad, vertical: AppTheme.s12),
      child: Row(
        children: [
          IconBubble(icon: icon, tint: tint, wash: wash, size: _bubble),
          const SizedBox(width: _gap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.label
                      .copyWith(fontSize: AppTheme.fsSmall, color: titleColor),
                ),
                if (value != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.caption.copyWith(
                      fontSize: AppTheme.fsCaption,
                      color: valueColor ?? AppTheme.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

const double _rowPad = AppTheme.s16;
const double _bubble = 44;
const double _gap = 12;
const double _rowDividerIndent = _rowPad + _bubble + _gap;

class _Chevron extends StatelessWidget {
  const _Chevron();

  @override
  Widget build(BuildContext context) {
    return const Icon(Icons.chevron_left_rounded,
        size: 20, color: AppTheme.textMuted);
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
        height: 1, indent: _rowDividerIndent, color: AppTheme.lineSoft);
  }
}

String _roleLabel(UserRole role) {
  switch (role) {
    case UserRole.worker:
      return 'مقاول حرفي';
    case UserRole.admin:
      return 'مسؤول';
    case UserRole.customer:
      return 'صاحب مشروع';
  }
}

IconData _roleIcon(UserRole role) {
  switch (role) {
    case UserRole.worker:
      return Icons.handyman_rounded;
    case UserRole.admin:
      return Icons.admin_panel_settings_rounded;
    case UserRole.customer:
      return Icons.person_rounded;
  }
}
