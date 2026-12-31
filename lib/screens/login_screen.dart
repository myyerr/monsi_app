import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  final ApiService api;
  final VoidCallback onLoginSuccess;

  const LoginScreen({
    super.key,
    required this.api,
    required this.onLoginSuccess,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.isEmpty) {
      MonsiFeedback.error();
      setState(() => _error = 'Email dosen dan password wajib diisi.');
      return;
    }

    MonsiFeedback.tap();
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await widget.api.login(
        serverUrl: ApiService.defaultServerUrl,
        identifier: _emailController.text,
        password: _passwordController.text,
      );
      MonsiFeedback.success();
      if (mounted) {
        widget.onLoginSuccess();
      }
    } catch (e) {
      MonsiFeedback.error();
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 420),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 14 * (1 - value)),
                    child: child,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FocalBox(
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Image.asset(
                              'assets/prodi_if_logo.png',
                              width: 112,
                              height: 98,
                              fit: BoxFit.contain,
                            ),
                          ),
                          SizedBox(height: 14),
                          Text(
                            'MonSI Dosen',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.3,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Teknik Informatika • Universitas Trunojoyo Madura',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: MonsiColors.focalMuted),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16),
                    SheetBox(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Masuk akun pembimbing',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: MonsiColors.ink,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Pastikan HP terhubung ke jaringan kampus yang sama dengan server.',
                            style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                          ),
                          if (_error != null) ...[
                            SizedBox(height: 14),
                            Container(
                              padding: EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: MonsiColors.crimsonSoft,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: MonsiColors.crimson.withValues(alpha: 0.4)),
                              ),
                              child: Text(
                                _error!,
                                style: TextStyle(fontSize: 12, color: MonsiColors.crimson),
                              ),
                            ),
                          ],
                          SizedBox(height: 16),
                          Text('Email Dosen', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          SizedBox(height: 6),
                          TextField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(hintText: 'dosen@lab.local'),
                          ),
                          SizedBox(height: 14),
                          Text('Password', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          SizedBox(height: 6),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) {
                              if (!_loading) _submit();
                            },
                            decoration: InputDecoration(
                              hintText: 'Masukkan password',
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                                tooltip: _obscurePassword ? 'Tampilkan password' : 'Sembunyikan password',
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                          ),
                          SizedBox(height: 20),
                          FilledButton(
                            onPressed: _loading ? null : _submit,
                            child: _loading
                                ? SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: MonsiColors.ink),
                                  )
                                : Text('Masuk'),
                          ),
                        ],
                      ),
                    ),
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
