import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/l10n/error_copy.dart';
import '../../core/text/dz_phone.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/phone_field.dart';
import '../../widgets/ui.dart';
import 'auth_screen.dart';

/// 3-step Phone OTP password recovery flow:
/// 1) Enter Algerian phone (normalized cleanly)
/// 2) Enter 6-digit SMS OTP confirmation code (with 60s resend countdown)
/// 3) Set new password and auto-redirect to Home
class ForgotPasswordScreen extends StatefulWidget {
  final String? initialPhone;

  const ForgotPasswordScreen({super.key, this.initialPhone});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _phone =
      TextEditingController(text: widget.initialPhone ?? '');
  final TextEditingController _otp = TextEditingController();
  final TextEditingController _newPassword = TextEditingController();
  final TextEditingController _confirmPassword = TextEditingController();

  int _step = 1;
  bool _busy = false;
  bool _phoneTried = false;
  bool _showPassword = false;
  String? _error;
  String? _normalizedPhone;
  String? _resetToken;
  String? _devOtp;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phone.dispose();
    _otp.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _timer?.cancel();
    setState(() => _cooldown = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_cooldown <= 1) {
        t.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown--);
      }
    });
  }

  Future<void> _sendOtp() async {
    if (!DzPhone.isValid(_phone.text)) {
      setState(() => _phoneTried = true);
      return;
    }
    final canonical = DzPhone.canonical(_phone.text);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final res =
          await AppScope.of(context).auth.sendPasswordResetOtp(canonical);
      if (!mounted) return;
      _normalizedPhone = (res['phone'] as String?) ?? canonical;
      _devOtp = res['dev_otp'] as String?;
      final wait = (res['cooldown_seconds'] as num?)?.toInt() ?? 60;
      _startCooldown(wait);
      setState(() => _step = 2);
    } catch (e) {
      if (mounted) setState(() => _error = errorCopy(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyOtp() async {
    final code = _otp.text.replaceAll(RegExp(r'[^\d]'), '').trim();
    if (code.length != 6) {
      setState(() => _error = 'أدخل رمز التأكيد المكوّن من 6 أرقام');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final token = await AppScope.of(context).auth.verifyPasswordResetOtp(
            phone: _normalizedPhone ?? DzPhone.canonical(_phone.text),
            code: code,
          );
      if (!mounted) return;
      setState(() {
        _resetToken = token;
        _step = 3;
      });
    } catch (e) {
      if (mounted) setState(() => _error = errorCopy(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _savePassword() async {
    final pwd = _newPassword.text;
    if (pwd.length < 8) {
      setState(() => _error = 'كلمة المرور الجديدة يجب أن تكون 8 أحرف على الأقل');
      return;
    }
    if (pwd != _confirmPassword.text) {
      setState(() => _error = 'كلمتا المرور غير متطابقتين');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppScope.of(context).auth.resetPassword(
            phone: _normalizedPhone ?? DzPhone.canonical(_phone.text),
            resetToken: _resetToken ?? '',
            newPassword: pwd,
          );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = errorCopy(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('استعادة كلمة السر', style: AppTheme.bar)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppTheme.pagePad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _StepIndicator(step: _step),
              const SizedBox(height: AppTheme.s20),
              Text(
                _step == 1
                    ? 'أدخل رقم هاتفك'
                    : _step == 2
                        ? 'أدخل رمز التأكيد'
                        : 'كلمة المرور الجديدة',
                style: AppTheme.h1,
              ),
              const SizedBox(height: AppTheme.s8),
              Text(
                _step == 1
                    ? 'سنرسل رمز تأكيد عبر رسالة نصية إلى رقم هاتفك المسجّل.'
                    : _step == 2
                        ? 'أدخل الرمز المكوّن من 6 أرقام المرسل إلى ${_normalizedPhone ?? _phone.text}'
                        : 'اختر كلمة مرور قوية جديدة لحسابك.',
                style: AppTheme.bodySoft,
              ),
              const SizedBox(height: AppTheme.s20),
              if (_step == 2 && _devOtp != null) ...[
                AppCard(
                  color: AppTheme.accentWash,
                  borderColor: AppTheme.accent,
                  padding: AppTheme.cardPadRail,
                  child: Text(
                    'وضع التجربة (Sandbox): رمز التأكيد هو $_devOtp',
                    style: AppTheme.label.copyWith(color: AppTheme.accentDeep),
                  ),
                ),
                const SizedBox(height: AppTheme.s16),
              ],
              AppCard(
                padding: AppTheme.cardPad,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_step == 1) ...[
                      DzPhoneField(
                        controller: _phone,
                        forceValidate: _phoneTried,
                        onChanged: () {
                          if (_error != null) setState(() => _error = null);
                        },
                      ),
                    ] else if (_step == 2) ...[
                      TextField(
                        key: const Key('otp-code-input'),
                        controller: _otp,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.ltr,
                        style: AppTheme.h1.copyWith(letterSpacing: 6),
                        onChanged: (_) {
                          if (_error != null) setState(() => _error = null);
                        },
                        decoration: authInput(
                          icon: Icons.sms_outlined,
                          hint: '000000',
                        ).copyWith(counterText: ''),
                      ),
                      const SizedBox(height: AppTheme.s12),
                      Center(
                        child: _cooldown > 0
                            ? Text(
                                'إعادة الإرسال بعد $_cooldown ثانية',
                                style: AppTheme.caption,
                              )
                            : TextButton(
                                onPressed: _busy ? null : _sendOtp,
                                child: Text(
                                  'إعادة إرسال الرمز',
                                  style: AppTheme.label
                                      .copyWith(color: AppTheme.accent),
                                ),
                              ),
                      ),
                    ] else ...[
                      TextField(
                        key: const Key('reset-new-password'),
                        controller: _newPassword,
                        obscureText: !_showPassword,
                        onChanged: (_) {
                          if (_error != null) setState(() => _error = null);
                        },
                        decoration: authInput(
                          icon: Icons.lock_outline_rounded,
                          hint: 'كلمة المرور الجديدة (8 أحرف على الأقل)',
                          suffix: IconButton(
                            onPressed: () =>
                                setState(() => _showPassword = !_showPassword),
                            icon: Icon(
                              _showPassword
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTheme.s16),
                      TextField(
                        key: const Key('reset-confirm-password'),
                        controller: _confirmPassword,
                        obscureText: !_showPassword,
                        onChanged: (_) {
                          if (_error != null) setState(() => _error = null);
                        },
                        decoration: authInput(
                          icon: Icons.lock_reset_rounded,
                          hint: 'تأكيد كلمة المرور الجديدة',
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: AppTheme.s16),
                      AuthNotice(message: _error!),
                    ],
                    const SizedBox(height: AppTheme.s20),
                    PrimaryButton(
                      key: const Key('forgot-submit'),
                      label: _step == 1
                          ? 'إرسال رمز التأكيد'
                          : _step == 2
                              ? 'تأكيد الرمز'
                              : 'حفظ كلمة المرور الجديدة',
                      loading: _busy,
                      onPressed: _step == 1
                          ? _sendOtp
                          : _step == 2
                              ? _verifyOtp
                              : _savePassword,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int step;
  const _StepIndicator({required this.step});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 1; i <= 3; i++) ...[
          if (i > 1) const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= step ? AppTheme.navy : AppTheme.line,
                borderRadius: BorderRadius.circular(AppTheme.rPill),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
