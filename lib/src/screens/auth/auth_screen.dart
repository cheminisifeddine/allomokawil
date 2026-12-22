import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/l10n/error_copy.dart';
import '../../core/l10n/strings.dart';
import '../../core/text/dz_phone.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/motion.dart';
import '../../models/enums.dart';
import '../../widgets/phone_field.dart';
import '../../widgets/ui.dart';
import 'forgot_password_screen.dart';

/// Which half of the auth flow is active.
enum AuthMode { signIn, signUp }

/// Allo Moqawel v2.0 Auth Screen (Signup + Login).
///
/// Signup overhaul:
/// - Removed "نوع الحساب" header & selection cards (defaults automatically to customer)
/// - Removed all 3 redundant filler copy blocks
/// - Clean 3-field form: الاسم الكامل, رقم الهاتف, كلمة المرور + إنشاء الحساب
/// - Clean bottom link "حساب مقاول" routing contractors into contractor signup
///
/// Login overhaul:
/// - Working "تذكرني" persistent vs session-only login
/// - "نسيت كلمة السر؟" link under password field & on invalid credentials error
class AuthScreen extends StatefulWidget {
  final AuthMode mode;
  final UserRole role;

  const AuthScreen({
    super.key,
    this.mode = AuthMode.signUp,
    this.role = UserRole.customer,
  });

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();

  late AuthMode _mode = widget.mode;
  late UserRole _role = widget.role;

  bool _busy = false;
  bool _phoneTried = false;
  bool _showPassword = false;
  bool _remember = true;
  String? _error;

  bool get _isSignUp => _mode == AuthMode.signUp;

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  void _switchMode(AuthMode next, {UserRole? role}) {
    setState(() {
      _mode = next;
      if (role != null) _role = role;
      _error = null;
      _phoneTried = false;
    });
  }

  void _touch() {
    if (_error != null) setState(() => _error = null);
  }

  void _openForgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(initialPhone: _phone.text.trim()),
      ),
    );
  }

  Future<void> _submit() async {
    final auth = AppScope.of(context).auth;
    if (_isSignUp) {
      await _register(auth);
    } else {
      await _signIn(auth);
    }
  }

  Future<void> _signIn(dynamic auth) async {
    if (_phone.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() {
        _phoneTried = true;
        _error = 'أدخل رقم الهاتف وكلمة المرور';
      });
      return;
    }
    if (!DzPhone.isValid(_phone.text)) {
      setState(() => _phoneTried = true);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await auth.login(
        phone: DzPhone.canonical(_phone.text),
        password: _password.text,
        rememberMe: _remember,
      );
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = errorCopy(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _register(dynamic auth) async {
    final pwd = _password.text;
    if (_name.text.trim().isEmpty ||
        _phone.text.trim().isEmpty ||
        pwd.isEmpty) {
      setState(() {
        _phoneTried = true;
        _error = 'أكمل الحقول المطلوبة';
      });
      return;
    }
    if (!DzPhone.isValid(_phone.text)) {
      setState(() => _phoneTried = true);
      return;
    }
    if (pwd.length < 8) {
      setState(() => _error = 'كلمة المرور يجب أن تكون 8 أحرف على الأقل');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await auth.register(
        phone: DzPhone.canonical(_phone.text),
        email: '',
        fullName: _name.text.trim(),
        password: pwd,
        role: _role,
      );
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = errorCopy(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWorkerSignUp = _isSignUp && _role == UserRole.worker;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(onBack: () => Navigator.of(context).maybePop()),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                    AppTheme.gutter, AppTheme.s8, AppTheme.gutter, AppTheme.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ModeSwitch(
                      mode: _mode,
                      onChanged: (next) => _switchMode(next,
                          role: next == AuthMode.signUp
                              ? UserRole.customer
                              : _role),
                    ),
                    const SizedBox(height: 20),
                    if (isWorkerSignUp) ...[
                      Text(
                        'حساب مقاول جديد',
                        style: AppTheme.h1.copyWith(color: AppTheme.navy),
                      ),
                      const SizedBox(height: 14),
                    ],
                    AppCard(
                      padding: AppTheme.cardPad,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_isSignUp) ...[
                            const _FieldLabel(
                              text: S.fullName,
                              icon: Icons.person_outline_rounded,
                            ),
                            TextField(
                              key: const Key('auth-fullname'),
                              controller: _name,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              onChanged: (_) => _touch(),
                              decoration: authInput(
                                icon: Icons.person_outline_rounded,
                                hint: 'الاسم واللقب',
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],
                          DzPhoneField(
                            controller: _phone,
                            forceValidate: _phoneTried,
                            onChanged: _touch,
                          ),
                          const SizedBox(height: 18),
                          const _FieldLabel(
                            text: S.password,
                            icon: Icons.lock_outline_rounded,
                          ),
                          TextField(
                            key: const Key('auth-password'),
                            controller: _password,
                            obscureText: !_showPassword,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => _touch(),
                            onSubmitted: (_) => _submit(),
                            decoration: authInput(
                              icon: Icons.lock_outline_rounded,
                              hint: _isSignUp ? '8 أحرف على الأقل' : null,
                              suffix: _RevealButton(
                                shown: _showPassword,
                                onPressed: () => setState(
                                    () => _showPassword = !_showPassword),
                              ),
                            ),
                          ),
                          if (!_isSignUp) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: _RememberRow(
                                    value: _remember,
                                    onChanged: (v) =>
                                        setState(() => _remember = v),
                                  ),
                                ),
                                TextButton(
                                  key: const Key('auth-forgot-password'),
                                  onPressed: _openForgotPassword,
                                  child: Text(
                                    'نسيت كلمة السر؟',
                                    style: AppTheme.label.copyWith(
                                      color: AppTheme.accent,
                                      fontSize: AppTheme.fsSmall,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            AuthNotice(
                              message: _error!,
                              actionLabel:
                                  !_isSignUp ? 'نسيت كلمة السر؟' : null,
                              onAction:
                                  !_isSignUp ? _openForgotPassword : null,
                            ),
                          ],
                          const SizedBox(height: 18),
                          PrimaryButton(
                            key: const Key('auth-submit'),
                            label: _isSignUp ? S.createAccount : S.login,
                            icon: _isSignUp
                                ? Icons.person_add_alt_1_rounded
                                : Icons.login_rounded,
                            loading: _busy,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    _SwitchPrompt(
                      isSignUp: _isSignUp,
                      onTap: () => _switchMode(
                        _isSignUp ? AuthMode.signIn : AuthMode.signUp,
                        role: UserRole.customer,
                      ),
                    ),
                    if (_isSignUp) ...[
                      const SizedBox(height: 4),
                      Center(
                        child: TextButton(
                          key: const Key('auth-contractor-link'),
                          onPressed: () => _switchMode(
                            AuthMode.signUp,
                            role: isWorkerSignUp
                                ? UserRole.customer
                                : UserRole.worker,
                          ),
                          child: Text(
                            isWorkerSignUp ? 'إنشاء حساب عادي' : 'حساب مقاول',
                            style: AppTheme.label.copyWith(
                              fontSize: AppTheme.fsBody,
                              color: AppTheme.accent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;

  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppTheme.gutter, AppTheme.s8, AppTheme.gutter, AppTheme.s4),
      child: Row(
        children: [
          IconButton(
            key: const Key('auth-back'),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_forward_rounded,
                color: AppTheme.textPrimary),
            tooltip: S.back,
          ),
          const Spacer(),
          Text(
            S.appName,
            style: AppTheme.label
                .copyWith(fontSize: AppTheme.fsH2, color: AppTheme.navy),
          ),
          const SizedBox(width: 8),
          Image.asset(
            'assets/brand/mark.png',
            excludeFromSemantics: true,
            width: 36,
            height: 36,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  final AuthMode mode;
  final ValueChanged<AuthMode> onChanged;

  const _ModeSwitch({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final signUp = mode == AuthMode.signUp;
    return Container(
      padding: const EdgeInsets.all(AppTheme.s4),
      decoration: BoxDecoration(
        color: AppTheme.surfaceAlt,
        borderRadius: BorderRadius.circular(AppTheme.rMd),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Segment(
              key: const Key('auth-tab-signup'),
              label: 'حساب جديد',
              icon: Icons.person_add_alt_1_rounded,
              selected: signUp,
              onTap: () => onChanged(AuthMode.signUp),
            ),
          ),
          const SizedBox(width: AppTheme.s4),
          Expanded(
            child: _Segment(
              key: const Key('auth-tab-signin'),
              label: S.loginTitle,
              icon: Icons.login_rounded,
              selected: !signUp,
              onTap: () => onChanged(AuthMode.signIn),
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _Segment({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.rSm),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppTheme.navy : Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.rSm),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 18,
                    color: selected ? AppTheme.onNavy : AppTheme.textMuted),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.label.copyWith(
                      fontSize: AppTheme.fsSmall,
                      color:
                          selected ? AppTheme.onNavy : AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchPrompt extends StatelessWidget {
  final bool isSignUp;
  final VoidCallback onTap;

  const _SwitchPrompt({required this.isSignUp, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(isSignUp ? S.haveAccount : S.noAccount, style: AppTheme.bodySoft),
        TextButton(
          onPressed: onTap,
          child: Text(
            isSignUp ? S.loginTitle : S.createAccount,
            style: AppTheme.label
                .copyWith(fontSize: AppTheme.fsBody, color: AppTheme.navy),
          ),
        ),
      ],
    );
  }
}

InputDecoration authInput(
    {required IconData icon, String? hint, Widget? suffix}) {
  return InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: AppTheme.surfaceAlt,
    prefixIcon: Icon(icon, size: 21, color: AppTheme.textSecondary),
    suffixIcon: suffix,
    contentPadding: AppTheme.fieldPad,
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.rMd),
      borderSide: const BorderSide(color: AppTheme.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.rMd),
      borderSide: const BorderSide(color: AppTheme.navy, width: 2),
    ),
    errorStyle: AppTheme.caption.copyWith(color: AppTheme.danger),
  );
}

class _FieldLabel extends StatelessWidget {
  final String text;
  final IconData icon;

  const _FieldLabel({required this.text, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.navy),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTheme.label.copyWith(
                  fontSize: AppTheme.fsBody, color: AppTheme.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _RememberRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _RememberRow({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.rSm),
          onTap: () => onChanged(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  value: value,
                  semanticLabel: S.rememberMe,
                  onChanged: (v) => onChanged(v ?? false),
                  activeColor: AppTheme.navy,
                  checkColor: AppTheme.onNavy,
                  side: const BorderSide(
                      color: AppTheme.line, width: AppTheme.hairline),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.rXs)),
                ),
                const SizedBox(width: 2),
                Flexible(
                  child: ExcludeSemantics(
                    child: Text(
                      S.rememberMe,
                      style: AppTheme.label.copyWith(
                        fontSize: AppTheme.fsSmall,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RevealButton extends StatelessWidget {
  final bool shown;
  final VoidCallback onPressed;

  const _RevealButton({required this.shown, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(
        shown ? Icons.visibility_off_rounded : Icons.visibility_rounded,
        size: 21,
        color: AppTheme.textSecondary,
      ),
      tooltip: shown ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور',
    );
  }
}

class AuthNotice extends StatelessWidget {
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AuthNotice({
    super.key,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: AppTheme.cardPadRail,
      decoration: BoxDecoration(
        color: AppTheme.dangerWash,
        borderRadius: BorderRadius.circular(AppTheme.rMd),
        border: Border.all(color: AppTheme.danger),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 20, color: AppTheme.danger),
              const SizedBox(width: AppTheme.s8),
              Expanded(
                child: Text(
                  message,
                  style: AppTheme.label.copyWith(
                    color: AppTheme.danger,
                    fontSize: AppTheme.fsSmall,
                    height: AppTheme.lhProse,
                  ),
                ),
              ),
            ],
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(44, 36),
                ),
                child: Text(
                  actionLabel!,
                  style: AppTheme.label.copyWith(
                    color: AppTheme.accent,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
