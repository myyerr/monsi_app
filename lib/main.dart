import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiService();
  await api.init();
  runApp(MonsiDosenApp(api: api));
}

class MonsiDosenApp extends StatefulWidget {
  final ApiService api;

  const MonsiDosenApp({super.key, required this.api});

  @override
  State<MonsiDosenApp> createState() => _MonsiDosenAppState();
}

class _MonsiDosenAppState extends State<MonsiDosenApp> {
  late bool _loggedIn;

  @override
  void initState() {
    super.initState();
    _loggedIn = widget.api.isLoggedIn;
  }

  void _onLoginSuccess() {
    setState(() => _loggedIn = true);
  }

  Future<void> _onLogout() async {
    await widget.api.logout();
    if (mounted) {
      setState(() => _loggedIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MonSI Dosen',
      debugShowCheckedModeBanner: false,
      theme: buildMonsiTheme(),
      home: _loggedIn
          ? HomeShell(api: widget.api, onLogout: _onLogout)
          : LoginScreen(api: widget.api, onLoginSuccess: _onLoginSuccess),
    );
  }
}
