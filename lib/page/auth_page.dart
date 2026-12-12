import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import 'home_page.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AuthService _authService = AuthService();

  final TextEditingController _loginEmailController = TextEditingController();
  final TextEditingController _loginPasswordController = TextEditingController();

  final TextEditingController _registerNameController = TextEditingController();
  final TextEditingController _registerEmailController = TextEditingController();
  final TextEditingController _registerPasswordController = TextEditingController();
  final TextEditingController _registerConfirmPasswordController = TextEditingController();

  bool _obscureLoginPassword = true;
  bool _obscureRegisterPassword = true;
  bool _obscureConfirmPassword = true;
  bool _rememberMe = true;
  bool _acceptTerms = true;
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  final Map<String, String> _errors = {};

  void _setError(String key, String? message) {
    if (message == null) {
      _errors.remove(key);
    } else {
      _errors[key] = message;
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
    _registerPasswordController.addListener(() {
      if (mounted) setState(() {});
    });
    _registerEmailController.addListener(() {
      if (mounted) setState(() {});
    });
    _loginEmailController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _registerNameController.dispose();
    _registerEmailController.dispose();
    _registerPasswordController.dispose();
    _registerConfirmPasswordController.dispose();
    super.dispose();
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const HomePage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  Future<void> _handleGoogleSignIn() async {
    HapticFeedback.lightImpact();
    setState(() => _isGoogleLoading = true);
    final res = await _authService.signInWithGoogle();
    if (!mounted) return;
    setState(() => _isGoogleLoading = false);

    if (res['success'] == true) {
      HapticFeedback.mediumImpact();
      _navigateToHome();
    } else if (res['cancelled'] != true) {
      _showSnackbar(res['error'] ?? 'Google ile giriş yapılamadı.', isError: true);
    }
  }

  Future<void> _handleLogin() async {
    HapticFeedback.lightImpact();
    final email = _loginEmailController.text.trim();
    final password = _loginPasswordController.text;

    setState(() {
      _setError('lEmail', AuthService.validateStrongEmail(email));
      _setError(
        'lPass',
        AuthService.validateStrongPassword(password, email: email),
      );
    });
    if (_errors.containsKey('lEmail') || _errors.containsKey('lPass')) return;

    setState(() => _isLoading = true);

    final res = await _authService.signInWithEmail(
      email: email,
      password: password,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      HapticFeedback.mediumImpact();
      _navigateToHome();
    } else {
      final errMsg = (res['error'] as String?) ?? 'Giriş yapılamadı.';
      setState(() => _setError('lPass', errMsg));
      _showSnackbar(errMsg, isError: true);
    }
  }

  Future<void> _handleRegister() async {
    HapticFeedback.lightImpact();
    final name = _registerNameController.text.trim();
    final email = _registerEmailController.text.trim();
    final password = _registerPasswordController.text;
    final confirmPassword = _registerConfirmPasswordController.text;

    setState(() {
      _setError(
        'rName',
        name.isEmpty
            ? 'Lütfen ad soyad giriniz'
            : (name.length < 3 ? 'Ad Soyad en az 3 karakter olmalıdır' : null),
      );
      _setError('rEmail', AuthService.validateStrongEmail(email));
      _setError(
        'rPass',
        AuthService.validateStrongPassword(password, email: email),
      );
      _setError(
        'rConfirm',
        confirmPassword.isEmpty
            ? 'Lütfen şifrenizi tekrar giriniz'
            : (password != confirmPassword
                ? 'Şifreler uyuşmuyor (büyük/küçük harf kontrol edin)'
                : null),
      );
    });
    if (['rName', 'rEmail', 'rPass', 'rConfirm'].any(_errors.containsKey)) return;

    if (!_acceptTerms) {
      _showSnackbar('Lütfen kullanım koşullarını onaylayın.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    final res = await _authService.registerWithEmail(
      name: name,
      email: email,
      password: password,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      HapticFeedback.mediumImpact();
      _navigateToHome();
    } else {
      _showSnackbar(res['error'] ?? 'Kayıt oluşturulamadı.', isError: true);
    }
  }

 
  void _showForgotPasswordSheet() {
    final TextEditingController resetEmailController = TextEditingController(
      text: _loginEmailController.text.trim(),
    );
    bool isSending = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final bottomPadding = MediaQuery.of(bottomSheetContext).viewInsets.bottom;
            return Container(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 28 + bottomPadding),
              decoration: BoxDecoration(
                color: AppTheme.secondaryNavy,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.7),
                    blurRadius: 32,
                    offset: const Offset(0, -10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.accentCyan.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_reset_rounded,
                          color: AppTheme.accentCyan,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Şifremi Unuttum',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Şifre sıfırlama bağlantısı gönderilecek',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Hesabınıza ait e-posta adresini giriniz. Size şifrenizi yenilemeniz için güvenli bir bağlantı göndereceğiz.',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: resetEmailController,
                    keyboardType: TextInputType.emailAddress,
                    autofocus: true,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'E-posta Adresi',
                      hintText: 'Lütfen E-posta Adresini Giriniz',
                      prefixIcon: const Icon(Icons.mail, size: 20),
                      filled: true,
                      fillColor: AppTheme.surfaceNavy,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppTheme.accentCyan, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isSending
                          ? null
                          : () async {
                              final email = resetEmailController.text.trim();
                              if (email.isEmpty || !email.contains('@')) {
                                _showSnackbar('Lütfen geçerli bir e-posta adresi girin.', isError: true);
                                return;
                              }

                              setModalState(() => isSending = true);
                              final res = await _authService.sendPasswordResetEmail(email);
                              setModalState(() => isSending = false);

                              if (context.mounted) {
                                Navigator.pop(bottomSheetContext);
                              }

                              if (res['success'] == true) {
                                _showSnackbar(
                                  'Şifre sıfırlama bağlantısı $email adresine gönderildi.',
                                  isError: false,
                                );
                              } else {
                                _showSnackbar(res['error'] ?? 'Sıfırlama e-postası gönderilemedi.', isError: true);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentCyan,
                        foregroundColor: AppTheme.primaryNavy,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      child: isSending
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryNavy),
                            )
                          : const Text(
                              'Sıfırlama Bağlantısı Gönder',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSnackbar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
              color: isError ? Colors.amberAccent : Colors.lightGreenAccent,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 13, color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.secondaryNavy,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isError
                ? Colors.redAccent.withValues(alpha: 0.35)
                : Colors.greenAccent.withValues(alpha: 0.35),
            width: 1,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryNavy,
      body: Stack(
        children: [
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Image.asset(
                'assets/images/Ekran Resmi 2026-09-30 10.35.59.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.25),
            ),
          ),
          Positioned.fill(
            child: Center(
              child: ShaderMask(
                shaderCallback: (rect) {
                  return const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black,
                      Colors.black,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.08, 0.92, 1.0],
                  ).createShader(rect);
                },
                blendMode: BlendMode.dstIn,
                child: Image.asset(
                  'assets/images/Ekran Resmi 2026-09-30 10.35.59.png',
                  width: double.infinity,
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.center,
                ),
              ),
            ),
          ),

          
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.05),
                    const Color(0xFF030711).withValues(alpha: 0.22),
                  ],
                  stops: const [0.0, 0.60, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.accentCyan.withValues(alpha: 0.15),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            left: -80,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.electricBlue.withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),


          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: _tabController.index == 0 ? 74 : 58,
                      height: _tabController.index == 0 ? 74 : 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFD4AF37).withValues(alpha: 0.9),
                          width: 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFD4AF37).withValues(alpha: 0.35),
                            blurRadius: 22,
                            spreadRadius: 1,
                          ),
                          BoxShadow(
                            color: AppTheme.accentCyan.withValues(alpha: 0.2),
                            blurRadius: 28,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Transform.scale(
                          scale: 1.45,
                          child: Image.asset(
                            'assets/images/adalet-terazisi-yuvarlak-cam-tablo-gla-f5c4d2.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const Center(
                              child: Icon(
                                Icons.balance_rounded,
                                color: Color(0xFFD4AF37),
                                size: 30,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: _tabController.index == 0 ? 10 : 6),

                    RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: _tabController.index == 0 ? 28 : 23,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: Colors.white,
                        ),
                        children: const [
                          TextSpan(text: 'Dava '),
                          TextSpan(
                            text: 'Zekası',
                            style: TextStyle(
                              color: AppTheme.accentCyan,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Yapay Zeka Destekli Hukuk Platformu',
                      style: TextStyle(
                        color: AppTheme.textMuted.withValues(alpha: 0.88),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.3,
                      ),
                    ),

                    SizedBox(height: _tabController.index == 0 ? 18 : 12),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppTheme.secondaryNavy.withValues(alpha: 0.48),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.28),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                                child: Container(
                                  height: 46,
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryNavy.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.14),
                                    ),
                                  ),
                                  child: TabBar(
                                    controller: _tabController,
                                    indicator: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          AppTheme.bordeauxDark,
                                          AppTheme.bordeaux,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(11),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.bordeauxDark.withValues(alpha: 0.42),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                    indicatorSize: TabBarIndicatorSize.tab,
                                    dividerColor: Colors.transparent,
                                    labelColor: Colors.white,
                                    unselectedLabelColor: AppTheme.textMuted,
                                    labelStyle: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      letterSpacing: 0.3,
                                    ),
                                    tabs: const [
                                      Tab(text: 'Giriş Yap'),
                                      Tab(text: 'Üye Ol'),
                                    ],
                                  ),
                                ),
                              ),
                              AnimatedBuilder(
                                animation: _tabController,
                                builder: (context, _) {
                                  return Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      10,
                                      18,
                                      18,
                                    ),
                                    child: _tabController.index == 0
                                        ? _buildLoginForm()
                                        : _buildRegisterForm(),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    final loginEmail = _loginEmailController.text.trim();
    final isLoginEmailValid =
        loginEmail.isNotEmpty && AuthService.isValidEmail(loginEmail);

    return Column(
      key: const ValueKey('login_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildInputField(
          controller: _loginEmailController,
          errorKey: 'lEmail',
          label: 'E-posta Adresi',
          hint: 'Lütfen E-postanızı Giriniz',
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          suffixIcon: loginEmail.isEmpty
              ? null
              : Icon(
                  isLoginEmailValid
                      ? Icons.verified_rounded
                      : Icons.info_outline_rounded,
                  size: 19,
                  color: isLoginEmailValid
                      ? const Color(0xFF34D399)
                      : const Color(0xFFFBBF24),
                ),
        ),
        const SizedBox(height: 13),
        _buildInputField(
          controller: _loginPasswordController,
          errorKey: 'lPass',
          label: 'Şifre',
          hint: 'Lütfen Şifrenizi Giriniz',
          icon: Icons.lock_outline_rounded,
          obscureText: _obscureLoginPassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscureLoginPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: AppTheme.textMuted,
            ),
            onPressed: () {
              setState(() => _obscureLoginPassword = !_obscureLoginPassword);
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            GestureDetector(
              onTap: () => setState(() => _rememberMe = !_rememberMe),
              child: Row(
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _rememberMe,
                      activeColor: AppTheme.accentCyan,
                      checkColor: AppTheme.primaryNavy,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                      onChanged: (val) {
                        setState(() => _rememberMe = val ?? true);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Beni Hatırla',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _showForgotPasswordSheet,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                foregroundColor: AppTheme.accentCyan,
              ),
              child: const Text(
                'Şifremi Unuttum',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _buildGradientButton(
          title: 'Giriş Yap',
          icon: Icons.login_rounded,
          isLoading: _isLoading,
          onPressed: _handleLogin,
        ),
        const SizedBox(height: 14),
        _buildOrDivider(),
        const SizedBox(height: 14),
        _buildGoogleButton(isRegister: false),
      ],
    );
  }

  Widget _buildRegisterForm() {
    final regEmail = _registerEmailController.text.trim();
    final isRegEmailValid =
        regEmail.isNotEmpty && AuthService.isValidEmail(regEmail);

    return Column(
      key: const ValueKey('register_form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildInputField(
          controller: _registerNameController,
          errorKey: 'rName',
          label: 'Ad Soyad',
          hint: 'Lütfen Ad Soyad Giriniz',
          icon: Icons.badge_outlined,
        ),
        const SizedBox(height: 10),
        _buildInputField(
          controller: _registerEmailController,
          errorKey: 'rEmail',
          label: 'E-posta Adresi',
          hint: 'Lütfen E-postanızı Giriniz',
          icon: Icons.mail_outline_rounded,
          keyboardType: TextInputType.emailAddress,
          suffixIcon: regEmail.isEmpty
              ? null
              : Icon(
                  isRegEmailValid
                      ? Icons.verified_rounded
                      : Icons.info_outline_rounded,
                  size: 19,
                  color: isRegEmailValid
                      ? const Color(0xFF34D399)
                      : const Color(0xFFFBBF24),
                ),
        ),
        const SizedBox(height: 6),
        _buildEmailRulesChecklist(),
        const SizedBox(height: 10),
        _buildInputField(
          controller: _registerPasswordController,
          errorKey: 'rPass',
          label: 'Şifre',
          hint: 'Lütfen Şifrenizi Giriniz',
          icon: Icons.lock_outline_rounded,
          obscureText: _obscureRegisterPassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscureRegisterPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: AppTheme.textMuted,
            ),
            onPressed: () {
              setState(
                () => _obscureRegisterPassword = !_obscureRegisterPassword,
              );
            },
          ),
        ),
        const SizedBox(height: 7),
        _buildPasswordRulesChecklist(),
        const SizedBox(height: 10),
        _buildInputField(
          controller: _registerConfirmPasswordController,
          errorKey: 'rConfirm',
          label: 'Şifre Tekrar',
          hint: 'Lütfen Şifrenizi Tekrar Giriniz',
          icon: Icons.lock_reset_rounded,
          obscureText: _obscureConfirmPassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscureConfirmPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
              color: AppTheme.textMuted,
            ),
            onPressed: () {
              setState(
                () => _obscureConfirmPassword = !_obscureConfirmPassword,
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => setState(() => _acceptTerms = !_acceptTerms),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: _acceptTerms,
                  activeColor: AppTheme.accentCyan,
                  checkColor: AppTheme.primaryNavy,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                  onChanged: (val) {
                    setState(() => _acceptTerms = val ?? true);
                  },
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Kullanım Koşullarını ve Gizlilik Sözleşmesini onaylıyorum.',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11.5,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildGradientButton(
          title: 'Hesap Oluştur',
          icon: Icons.person_add_alt_1_rounded,
          isLoading: _isLoading,
          onPressed: _handleRegister,
        ),
        const SizedBox(height: 12),
        _buildOrDivider(),
        const SizedBox(height: 12),
        _buildGoogleButton(isRegister: true),
      ],
    );
  }

  Widget _buildEmailRulesChecklist() {
    final email = _registerEmailController.text.trim();
    final parts = email.split('@');
    final hasValidUser = parts.first.length >= 3 &&
        !RegExp(r'^[0-9]+$').hasMatch(parts.first) &&
        !parts.first.startsWith('.');
    final hasAtProvider =
        parts.length == 2 && parts[1].contains('.') && parts[1].length >= 5;
    final isFullValid = AuthService.isValidEmail(email);

    Widget pill(String text, bool ok) {
      const okColor = Color(0xFF34D399);
      final dimColor = AppTheme.textMuted.withValues(alpha: 0.72);
      return Expanded(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          decoration: BoxDecoration(
            color: ok
                ? okColor.withValues(alpha: 0.13)
                : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: ok
                  ? okColor.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.09),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                ok
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 11,
                color: ok ? okColor : dimColor,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: ok ? okColor : dimColor,
                    fontSize: 10,
                    fontWeight: ok ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        pill('Kullanıcı (3+)', hasValidUser),
        const SizedBox(width: 5),
        pill('@ Alan Adı', hasAtProvider),
        const SizedBox(width: 5),
        pill('Resmi Uzantı', isFullValid),
      ],
    );
  }

  Widget _buildPasswordRulesChecklist() {
    final pwd = _registerPasswordController.text;
    final okLen = AuthService.hasMinLength(pwd);
    final okUpper = AuthService.hasUppercase(pwd);
    final okLower = AuthService.hasLowercase(pwd);
    final okDigit = AuthService.hasDigit(pwd);
    final score = AuthService.passwordStrengthScore(pwd);

    Color barColor;
    String strengthText;
    if (score <= 1) {
      barColor = const Color(0xFFEF4444);
      strengthText = pwd.isEmpty ? 'Şifre Güvenliği' : 'Zayıf';
    } else if (score == 2) {
      barColor = const Color(0xFFF59E0B);
      strengthText = 'Orta';
    } else if (score == 3) {
      barColor = AppTheme.courtroomGold;
      strengthText = 'İyi';
    } else {
      barColor = const Color(0xFF34D399);
      strengthText = 'Güçlü';
    }

    Widget ruleChip(String label, bool passed) {
      const activeColor = Color(0xFF34D399);
      final inactiveColor = AppTheme.textMuted.withValues(alpha: 0.72);
      return Expanded(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 3),
          decoration: BoxDecoration(
            color: passed
                ? activeColor.withValues(alpha: 0.13)
                : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: passed
                  ? activeColor.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.09),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                passed
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 11,
                color: passed ? activeColor : inactiveColor,
              ),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: passed ? activeColor : inactiveColor,
                    fontSize: 10,
                    fontWeight: passed ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: List.generate(4, (index) {
                  final active = index < score;
                  return Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 4,
                      margin: EdgeInsets.only(right: index < 3 ? 4 : 0),
                      decoration: BoxDecoration(
                        color: active
                            ? barColor
                            : Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              strengthText,
              style: TextStyle(
                color: pwd.isEmpty ? AppTheme.textMuted : barColor,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            ruleChip('8+ Harf', okLen),
            const SizedBox(width: 5),
            ruleChip('Büyük A-Z', okUpper),
            const SizedBox(width: 5),
            ruleChip('Küçük a-z', okLower),
            const SizedBox(width: 5),
            ruleChip('Rakam 0-9', okDigit),
          ],
        ),
      ],
    );
  }

  Widget _buildOrDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.15))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'veya',
            style: TextStyle(
              color: AppTheme.textMuted.withValues(alpha: 0.85),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.15))),
      ],
    );
  }

  Widget _buildGoogleButton({required bool isRegister}) {
    return Container(
      height: 49,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: (_isGoogleLoading || _isLoading) ? null : _handleGoogleSignIn,
          child: Center(
            child: _isGoogleLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppTheme.bordeauxDark,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 30,
                        height: 30,
                        child: Transform.scale(
                          scale: 1.55,
                          child: Image.asset(
                            'assets/images/google-logo-transparent-free-png.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        isRegister
                            ? 'Google ile Hızlı Kayıt Ol'
                            : 'Google ile Giriş Yap',
                        style: const TextStyle(
                          color: Color(0xFF1E293B),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String errorKey,
    required String label,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final error = _errors[errorKey];
    final hasError = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 5),
          child: Text(
            label,
            style: TextStyle(
              color: hasError ? const Color(0xFFF87171) : AppTheme.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
        Focus(
          child: Builder(builder: (context) {
            final focused = Focus.of(context).hasFocus;
            final accent =
                hasError ? const Color(0xFFEF4444) : AppTheme.accentCyan;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: AppTheme.primaryNavy.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: (focused || hasError)
                      ? accent
                      : Colors.white.withValues(alpha: 0.22),
                  width: (focused || hasError) ? 1.5 : 1,
                ),
                boxShadow: focused
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.25),
                          blurRadius: 14,
                        ),
                      ]
                    : null,
              ),
              child: TextFormField(
                controller: controller,
                obscureText: obscureText,
                keyboardType: keyboardType,
                cursorColor: accent,
                onChanged: (_) {
                  if (_errors.containsKey(errorKey)) {
                    setState(() => _errors.remove(errorKey));
                  }
                },
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(
                    color: AppTheme.textDim.withValues(alpha: 0.72),
                    fontSize: 13,
                  ),
                  prefixIcon: Icon(
                    icon,
                    size: 19,
                    color: hasError
                        ? const Color(0xFFEF4444)
                        : AppTheme.accentCyan
                            .withValues(alpha: focused ? 1 : 0.78),
                  ),
                  suffixIcon: suffixIcon,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12.5,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            );
          }),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(left: 6, top: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 13,
                  color: Color(0xFFEF4444),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    error,
                    style: const TextStyle(
                      color: Color(0xFFF87171),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildGradientButton({
    required String title,
    required IconData icon,
    required bool isLoading,
    required VoidCallback onPressed,
  }) {
    return Container(
      height: 49,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppTheme.bordeauxDark,
            AppTheme.bordeaux,
          ],
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: AppTheme.bordeauxDark.withValues(alpha: 0.42),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon, size: 18),
                ],
              ),
      ),
    );
  }
}
