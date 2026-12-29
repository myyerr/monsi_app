import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme.dart';

class ProfileScreen extends StatefulWidget {
  final ApiService api;
  final Future<void> Function() onLogout;

  const ProfileScreen({
    super.key,
    required this.api,
    required this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  DosenProfile? _profile;
  bool _loading = true;
  bool _savingPass = false;
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final p = await widget.api.fetchProfile();
      if (mounted) setState(() => _profile = p);
    } catch (_) {
      // Fallback to cached name in ApiService
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitPassword() async {
    if (_currentCtrl.text.isEmpty || _newCtrl.text.isEmpty) {
      MonsiFeedback.error();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password lama dan baru wajib diisi.')),
      );
      return;
    }
    if (_newCtrl.text.length < 6) {
      MonsiFeedback.error();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password baru minimal 6 karakter.')),
      );
      return;
    }
    if (_newCtrl.text != _confirmCtrl.text) {
      MonsiFeedback.error();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Konfirmasi password tidak cocok.')),
      );
      return;
    }

    setState(() => _savingPass = true);
    try {
      final msg = await widget.api.changePassword(
        currentPassword: _currentCtrl.text,
        newPassword: _newCtrl.text,
        confirmPassword: _confirmCtrl.text,
      );
      _currentCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();
      MonsiFeedback.success();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      MonsiFeedback.error();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _savingPass = false);
    }
  }

  Future<void> _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Keluar dari Akun?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Text('Anda harus login kembali untuk memantau mahasiswa bimbingan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MonsiColors.crimson,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      Navigator.of(context).pop();
      await widget.onLogout();
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).toList();
    if (parts.isEmpty) return 'D';
    return parts.map((e) => e[0].toUpperCase()).join();
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: MonsiColors.muted)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MonsiColors.ink),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?.name.isNotEmpty == true ? _profile!.name : widget.api.userName;

    return Scaffold(
      appBar: AppBar(
        title: Text('Profil Dosen'),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(height: 1, color: MonsiColors.border),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: MonsiColors.teal))
          : ListView(
              padding: EdgeInsets.all(16),
              children: [
                FocalBox(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        child: Text(
                          _initials(name),
                          style: TextStyle(color: MonsiColors.mint, fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      if (_profile?.email.isNotEmpty == true) ...[
                        SizedBox(height: 2),
                        Text(_profile!.email, style: TextStyle(fontSize: 12, color: MonsiColors.focalMuted)),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 14),
                SheetBox(
                  child: Column(
                    children: [
                      _infoRow('NIDN', (_profile?.nidn?.isNotEmpty == true) ? _profile!.nidn! : '-'),
                      Divider(color: MonsiColors.borderSoft, height: 14),
                      _infoRow('Program Studi', (_profile?.department?.isNotEmpty == true) ? _profile!.department! : '-'),
                    ],
                  ),
                ),
                SizedBox(height: 16),
                SheetBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Ganti Password', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: MonsiColors.ink)),
                      SizedBox(height: 12),
                      TextField(
                        controller: _currentCtrl,
                        obscureText: _obscureCurrent,
                        decoration: InputDecoration(
                          hintText: 'Password lama',
                          suffixIcon: IconButton(
                            icon: Icon(_obscureCurrent ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                            tooltip: _obscureCurrent ? 'Tampilkan password' : 'Sembunyikan password',
                            onPressed: () => setState(() => _obscureCurrent = !_obscureCurrent),
                          ),
                        ),
                      ),
                      SizedBox(height: 10),
                      TextField(
                        controller: _newCtrl,
                        obscureText: _obscureNew,
                        decoration: InputDecoration(
                          hintText: 'Password baru (min 6 karakter)',
                          suffixIcon: IconButton(
                            icon: Icon(_obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                            tooltip: _obscureNew ? 'Tampilkan password' : 'Sembunyikan password',
                            onPressed: () => setState(() => _obscureNew = !_obscureNew),
                          ),
                        ),
                      ),
                      SizedBox(height: 10),
                      TextField(
                        controller: _confirmCtrl,
                        obscureText: _obscureConfirm,
                        decoration: InputDecoration(
                          hintText: 'Ulangi password baru',
                          suffixIcon: IconButton(
                            icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                            tooltip: _obscureConfirm ? 'Tampilkan password' : 'Sembunyikan password',
                            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                          ),
                        ),
                      ),
                      SizedBox(height: 14),
                      FilledButton(
                        onPressed: _savingPass ? null : _submitPassword,
                        child: _savingPass
                            ? SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: MonsiColors.ink))
                            : Text('Simpan Password Baru'),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 18),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MonsiColors.crimson,
                    side: BorderSide(color: MonsiColors.crimson),
                    padding: EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: _handleLogout,
                  icon: Icon(Icons.logout, size: 18),
                  label: Text('Keluar dari Akun', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
    );
  }
}
