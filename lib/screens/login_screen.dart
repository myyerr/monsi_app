import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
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
  late String _serverUrl;
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _serverUrl = widget.api.serverUrl;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _openServerDialog() async {
    final ctrl = TextEditingController(text: _serverUrl);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MonsiColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: MonsiColors.border, width: 1.5),
        ),
        title: Text(
          'Pengaturan Server',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: MonsiColors.ink),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ubah alamat server hanya jika IP lab atau domain MonSI berubah.',
              style: TextStyle(fontSize: 12, color: MonsiColors.muted),
            ),
            SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'Alamat Server',
                hintText: ApiService.defaultServerUrl,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              ctrl.text = ApiService.defaultServerUrl;
            },
            child: Text('Reset Default', style: TextStyle(color: MonsiColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: MonsiColors.ink)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text('Simpan'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (updated != null && mounted) {
      await widget.api.setServerUrl(updated);
      setState(() => _serverUrl = widget.api.serverUrl);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Server diatur ke $_serverUrl')),
        );
      }
    }
  }

  Future<void> _submit() async {
    HapticFeedback.lightImpact();
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await widget.api.login(
        serverUrl: _serverUrl,
        identifier: _emailController.text,
        password: _passwordController.text,
      );
      if (mounted) {
        widget.onLoginSuccess();
      }
    } catch (e) {
      HapticFeedback.mediumImpact();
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
    final isCustomServer = _serverUrl != ApiService.defaultServerUrl;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FocalBox(
                    padding: EdgeInsets.fromLTRB(20, 14, 14, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Align(
                          alignment: Alignment.topRight,
                          child: IconButton(
                            onPressed: _openServerDialog,
                            tooltip: 'Pengaturan alamat server',
                            icon: Icon(
                              Icons.tune_rounded,
                              size: 20,
                              color: isCustomServer ? MonsiColors.primary : MonsiColors.focalMuted,
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Image.asset(
                            'assets/monsi_logo.png',
                            width: 58,
                            height: 58,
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
                          'Pantauan Kehadiran & Progres Skripsi Lab',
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
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) {
                            if (!_loading) _submit();
                          },
                          decoration: InputDecoration(hintText: 'Masukkan password'),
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
                        if (isCustomServer) ...[
                          SizedBox(height: 10),
                          Text(
                            'Server aktif: $_serverUrl',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: MonsiColors.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
