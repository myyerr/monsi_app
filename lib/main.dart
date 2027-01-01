import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'theme.dart';
import 'screens/login_screen.dart';
import 'screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MonsiThemeController.init();
  final api = ApiService();
  await api.init();
  await NotificationService.instance.init();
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
    return ValueListenableBuilder<bool>(
      valueListenable: MonsiThemeController.notifier,
      builder: (context, _, __) {
        return MaterialApp(
          title: 'MonSI Dosen',
          debugShowCheckedModeBanner: false,
          theme: buildMonsiTheme(),
          home: AnimatedSwitcher(
            duration: Duration(milliseconds: 280),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _loggedIn
                ? HomeShell(key: ValueKey('home'), api: widget.api, onLogout: _onLogout)
                : LoginScreen(key: ValueKey('login'), api: widget.api, onLoginSuccess: _onLoginSuccess),
          ),
        );
      },
    );
  }
}
