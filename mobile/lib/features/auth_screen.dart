import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/api_client.dart';
import '../core/auth_state.dart';
import '../core/khotwa_theme.dart';
import '../widgets/khotwa_ui.dart';
import '../widgets/khotwa_backdrop.dart';
import '../widgets/common.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.auth});
  final AuthState auth;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  static const _webId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const _iosId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
  static Future<void>? _initialization;
  bool get _googleEnabled =>
      !kIsWeb &&
      _webId.isNotEmpty &&
      (defaultTargetPlatform == TargetPlatform.android ||
          (defaultTargetPlatform == TargetPlatform.iOS && _iosId.isNotEmpty));

  Future<void> _google() async {
    setState(() => _busy = true);
    try {
      final provider = GoogleSignIn.instance;
      await (_initialization ??= provider.initialize(
        serverClientId: _webId,
        clientId: _iosId.isEmpty ? null : _iosId,
      ));
      final account = await provider.authenticate();
      final token = account.authentication.idToken;
      if (!mounted) return;
      if (token == null) {
        throw const ApiException('google', 'تعذر التحقق من Google.');
      }
      Future<void> submit(String password) => widget.auth.authenticate(
        email: account.email,
        password: password,
        register: false,
        googleToken: token,
      );
      try {
        await submit('');
      } on ApiException catch (e) {
        if (!mounted || !{'GOOGLE_LINK', 'GOOGLE_CREATE'}.contains(e.code)) {
          rethrow;
        }
        final link = e.code == 'GOOGLE_LINK';
        String password = '';
        final value = await showDialog<String>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, refresh) => AlertDialog(
              scrollable: true,
              title: Text(link ? 'ربط حساب خطوة' : 'إنشاء حساب خطوة'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(account.email, textDirection: TextDirection.ltr),
                  Text(
                    link
                        ? 'أدخلي كلمة مرور خطوة مرة واحدة لتأكيد الربط.'
                        : 'اختاري كلمة مرور لخطوة للدخول بالبريد وتأكيد حذف الحساب.',
                  ),
                  TextField(
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    maxLength: 128,
                    decoration: const InputDecoration(
                      labelText: 'كلمة مرور خطوة',
                      helperText: '12 حرفًا على الأقل',
                    ),
                    onChanged: (v) => refresh(() => password = v),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: password.length < 12
                      ? null
                      : () => Navigator.pop(ctx, password),
                  child: Text(link ? 'تأكيد الربط' : 'إنشاء الحساب'),
                ),
              ],
            ),
          ),
        );
        if (value != null && mounted) await submit(value);
      }
    } on GoogleSignInException catch (e) {
      if (mounted && e.code != GoogleSignInExceptionCode.canceled) {
        showError(
          context,
          const ApiException(
            'google',
            'تعذر فتح Google. جرّبي الدخول بالبريد.',
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        showError(
          context,
          e is ApiException
              ? e
              : const ApiException('google', 'تعذر تسجيل الدخول عبر Google.'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _verificationCode = TextEditingController();
  bool _register = false, _busy = false, _showPassword = false;
  bool _confirmingEmail = false;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _verificationCode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      await widget.auth.authenticate(
        email: _email.text,
        password: _password.text,
        register: _register && !_confirmingEmail,
        emailVerificationCode: _confirmingEmail
            ? _verificationCode.text
            : null,
      );
    } catch (e) {
      if (mounted) {
        if (e is ApiException && e.code == 'EMAIL_VERIFICATION_REQUIRED') {
          setState(() {
            _register = false;
            _confirmingEmail = true;
            _verificationCode.clear();
          });
          return;
        }
        if (e is ApiException && e.code == 'ACCOUNT_UNAVAILABLE') {
          setState(() => _register = false);
        }
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _resendVerification() async {
    setState(() => _busy = true);
    try {
      await widget.auth.resendEmailVerification(_email.text, _password.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'طُلب رمز جديد. راجعي البريد والوارد غير المرغوب فيه بعد دقيقة.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(22),
            children: [
              const SizedBox(height: 12),
              KhotwaPhotoPanel(
                minHeight: 152,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const KhotwaBrandMark(size: 58),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'خطوة',
                                style: Theme.of(context).textTheme.headlineLarge
                                    ?.copyWith(color: Colors.white),
                              ),
                              const Text(
                                'معًا.. نحو تعلّم أفضل',
                                style: TextStyle(
                                  color: Color(0xFFF9E3B9),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'لكل طالب طريقته في التعلم، ولكل خطوة أثر في التقدم',
                      style: TextStyle(
                        color: Color(0xFFEDF2F8),
                        fontSize: 12,
                        height: 1.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const PrototypeNote(),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _confirmingEmail
                              ? 'تأكيد البريد الإلكتروني'
                              : _register
                              ? 'إنشاء حساب المختصة'
                              : 'تسجيل الدخول',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _confirmingEmail
                              ? 'افتحي رسالة خطوة والصقي رمز التأكيد هنا. يمكنكِ طلب رمز جديد بعد دقيقة.'
                              : _register
                              ? 'ابدئي مساحة عمل خاصة بملفات طلابكِ.'
                              : 'أهلاً بعودتكِ. لنكمل من حيث توقفتِ.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (_googleEnabled && !_confirmingEmail) ...[
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: _busy ? null : _google,
                            child: const Text('المتابعة باستخدام Google'),
                          ),
                          const SizedBox(height: 12),
                          const Row(
                            children: [
                              Expanded(child: Divider()),
                              Text('  أو بالبريد  '),
                              Expanded(child: Divider()),
                            ],
                          ),
                        ],
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                    if (_confirmingEmail) {
                                      _confirmingEmail = false;
                                      _verificationCode.clear();
                                    } else {
                                      _register = !_register;
                                    }
                                  }),
                            child: Text(
                              _confirmingEmail
                                  ? 'العودة إلى تسجيل الدخول'
                                  : _register
                                  ? 'لدي حساب بالفعل'
                                  : 'إنشاء حساب جديد',
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _email,
                          enabled: !_busy && !_confirmingEmail,
                          autocorrect: false,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          textDirection: TextDirection.ltr,
                          autofillHints: const [AutofillHints.username],
                          decoration: const InputDecoration(
                            labelText: 'البريد الإلكتروني للمختصة',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _password,
                          enabled: !_busy,
                          autocorrect: false,
                          enableSuggestions: false,
                          obscureText: !_showPassword,
                          textDirection: TextDirection.ltr,
                          textInputAction: _confirmingEmail
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onSubmitted: _busy || _confirmingEmail
                              ? null
                              : (_) => _submit(),
                          autofillHints: [
                            _register
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          maxLength: 128,
                          decoration: InputDecoration(
                            labelText: 'كلمة المرور — 12 حرفًا على الأقل',
                            counterText: '',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _showPassword
                                  ? 'إخفاء كلمة المرور'
                                  : 'إظهار كلمة المرور',
                              onPressed: () => setState(
                                () => _showPassword = !_showPassword,
                              ),
                              icon: Icon(
                                _showPassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                        ),
                        if (_confirmingEmail) ...[
                          const SizedBox(height: 18),
                          TextField(
                            controller: _verificationCode,
                            enabled: !_busy,
                            autocorrect: false,
                            enableSuggestions: false,
                            keyboardType: TextInputType.visiblePassword,
                            textDirection: TextDirection.ltr,
                            textInputAction: TextInputAction.done,
                            onSubmitted: _busy ? null : (_) => _submit(),
                            decoration: const InputDecoration(
                              labelText: 'رمز تأكيد البريد',
                              prefixIcon: Icon(Icons.mark_email_read_outlined),
                            ),
                          ),
                          TextButton(
                            onPressed: _busy ? null : _resendVerification,
                            child: const Text('إعادة إرسال رمز التأكيد'),
                          ),
                        ],
                        if (!_register && !_confirmingEmail)
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                        builder: (_) => PasswordResetScreen(
                                          auth: widget.auth,
                                          email: _email.text,
                                        ),
                                      ),
                                    ),
                              child: const Text('استعادة كلمة المرور'),
                            ),
                          ),
                        if (widget.auth.error != null &&
                            widget.auth.error != widget.auth.cleanupWarning)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              widget.auth.error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: _busy ? null : _submit,
                          style: _busy
                              ? FilledButton.styleFrom(
                                  disabledBackgroundColor: KhotwaPalette.navy,
                                  disabledForegroundColor: Colors.white,
                                )
                              : null,
                          child: _busy
                              ? Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const SizedBox(
                                      width: 17,
                                      height: 17,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: Text(
                                        widget.auth.busyMessage ??
                                            'جارٍ التحقق…',
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  _confirmingEmail
                                      ? 'تأكيد البريد'
                                      : _register
                                      ? 'إنشاء الحساب'
                                      : 'ابدأ الآن',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 17,
                    color: KhotwaPalette.muted,
                  ),
                  SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'ملفات الطلبة برموز مجهّلة',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: KhotwaPalette.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'يلزم الاتصال لأول دخول. بعدها يمكنكِ حفظ العمل على هذا الجهاز ومزامنته عند عودة الاتصال.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.8,
                  color: KhotwaPalette.muted,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    ),
  );
}

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key, required this.auth, this.email = ''});
  final String email;
  final AuthState auth;
  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  late final _email = TextEditingController(text: widget.email),
      _token = TextEditingController(),
      _password = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _email.dispose();
    _token.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _perform(bool confirm) async {
    if (confirm &&
        (_token.text.trim().length != 43 ||
            _password.text.length < 12 ||
            _password.text.length > 128)) {
      showError(
        context,
        const ApiException(
          'validation',
          'انسخي الرمز كاملًا واختاري كلمة مرور من 12 إلى 128 حرفًا.',
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      if (confirm) {
        await widget.auth.confirmReset(_token.text, _password.text);
        if (mounted) Navigator.pop(context);
      } else {
        await widget.auth.requestReset(_email.text);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              confirm
                  ? 'تم تحديث كلمة المرور؛ سجّل الدخول مجددًا.'
                  : 'إذا كان البريد مسجلًا فستصلك تعليمات الاستعادة عند تفعيل خدمة البريد.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('استعادة كلمة المرور')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SectionHeading('١. استلام الرمز بالبريد'),
        const Text(
          'استخدمي بريد حسابكِ في خطوة. الرمز صالح لمرة واحدة لمدة 30 دقيقة.',
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'بريد الحساب'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : () => _perform(false),
          child: const Text('إرسال رمز الاستعادة'),
        ),
        const SectionHeading('٢. تعيين كلمة مرور جديدة'),
        TextField(
          controller: _token,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          enableSuggestions: false,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'رمز الاستعادة من البريد',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'كلمة المرور الجديدة (12 حرفًا على الأقل)',
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : () => _perform(true),
          child: const Text('تحديث كلمة المرور'),
        ),
      ],
    ),
  );
}
