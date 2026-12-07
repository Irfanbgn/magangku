import 'package:flutter/material.dart';
import '../../core/api_client.dart';
import 'register_screen.dart';
import '../../models/user_model.dart';
import '../../service/auth_service.dart';

class LoginScreen extends StatefulWidget {
  final AuthService authService;
  final void Function(UserModel user) onLoginSuccess;
  final VoidCallback? onNavigateToRegister;

  const LoginScreen({
    super.key,
    required this.authService,
    required this.onLoginSuccess,
    this.onNavigateToRegister,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _burgundyDark = Color(0xFF430C22);
  static const Color _burgundyPrimary = Color(0xFF5E122E);
  static const Color _purpleDeep = Color(0xFF2A0E3B);
  static const Color _purpleAccent = Color(0xFF6E2056);

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Good Morning';
    if (hour < 15) return 'Good Afternoon';
    if (hour < 18) return 'Good Evening';
    return 'Good Night';
  }

  String _formatApiError(ApiException e) {
    if (e.errors != null && e.errors!.isNotEmpty) {
      final messages = <String>[];
      for (final value in e.errors!.values) {
        if (value is List && value.isNotEmpty) {
          messages.add(value.first.toString());
        }
      }
      if (messages.isNotEmpty) return messages.join('\n');
    }
    return e.message;
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    setState(() => _errorMessage = null);

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      // Sesuaikan parameter method login dengan AuthService milikmu jika diperlukan
      final user = await widget.authService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
);

      if (!mounted) return;
      widget.onLoginSuccess(user);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = _formatApiError(e));
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Gagal masuk. Periksa koneksi dan akunmu.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showForgotPasswordDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Lupa Password?',
          style: TextStyle(
            color: _burgundyPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Silakan hubungi admin MagangKu atau pengelola sistem untuk '
          'reset password akunmu.',
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _burgundyPrimary),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  void _showRegisterInfo() async {
    if (widget.onNavigateToRegister != null) {
      widget.onNavigateToRegister!();
      return;
    }

    final registeredUser = await Navigator.of(context).push<UserModel>(
    MaterialPageRoute(
      builder: (_) => RegisterScreen(
        authService: widget.authService,
        onAuthSuccess: (user) {
          Navigator.of(context).pop(user);
        },
      ),
    ),
  );
  if (registeredUser != null && mounted) {
    widget.onLoginSuccess(registeredUser);
  }
}

  Widget _buildBrandBanner({bool compact = false}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 22,
        vertical: compact ? 22 : 28,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _burgundyDark,
            _burgundyPrimary,
            _purpleDeep,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _burgundyDark.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.work_outline_rounded, color: Colors.white, size: 16),
                SizedBox(width: 6),
                Text(
                  'MagangKu',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 14 : 18),
          Text(
            'MagangKu',
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 24 : 28,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sambut kesempatan magang terbaikmu di sini',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEBDCE3)),
        boxShadow: [
          BoxShadow(
            color: _purpleDeep.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Hello!\n${_greetingText()}',
              style: const TextStyle(
                color: _purpleDeep,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Login ke akun Anda',
              style: TextStyle(
                color: _burgundyPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDE8EE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE598AE)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: _burgundyPrimary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: _burgundyDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Email',
                hintText: 'nama@email.com',
                suffixIcon: const Icon(
                  Icons.email_outlined,
                  color: _burgundyPrimary,
                ),
                filled: true,
                fillColor: const Color(0xFFFAF5F8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFDCC6D0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFDCC6D0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: _burgundyPrimary,
                    width: 1.8,
                  ),
                ),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Email wajib diisi';
                if (!text.contains('@')) return 'Format email belum valid';
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _isSubmitting ? null : _handleLogin(),
              decoration: InputDecoration(
                labelText: 'Password',
                hintText: 'Masukkan password',
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: _purpleAccent,
                        size: 20,
                      ),
                      tooltip: _obscurePassword
                          ? 'Tampilkan password'
                          : 'Sembunyikan password',
                    ),
                    const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Icon(
                        Icons.lock_outline_rounded,
                        color: _burgundyPrimary,
                      ),
                    ),
                  ],
                ),
                filled: true,
                fillColor: const Color(0xFFFAF5F8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFDCC6D0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFDCC6D0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: _burgundyPrimary,
                    width: 1.8,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Password wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _isSubmitting ? null : _showForgotPasswordDialog,
                style: TextButton.styleFrom(
                  foregroundColor: _burgundyPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                ),
                child: const Text(
                  'Lupa password?',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _isSubmitting ? null : _handleLogin,
              style: FilledButton.styleFrom(
                backgroundColor: _burgundyPrimary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _burgundyPrimary.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Masuk',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Belum punya akun? ',
                  style: TextStyle(color: Color(0xFF5A4A52), fontSize: 13),
                ),
                GestureDetector(
                  onTap: _isSubmitting ? null : _showRegisterInfo,
                  child: const Text(
                    'Daftar',
                    style: TextStyle(
                      color: _burgundyPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      decoration: TextDecoration.underline,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF6EEF2),
              Color(0xFFECE3F3),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildBrandBanner(),
                    const SizedBox(height: 18),
                    _buildLoginCard(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}