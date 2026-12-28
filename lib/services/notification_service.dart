import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MonsiFeedback {
  static void tap() {
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.selectionClick();
  }

  static void success() {
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.lightImpact();
  }

  static void error() {
    HapticFeedback.mediumImpact();
  }
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _kLastPendingKey = 'monsi_last_notified_pending';
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: androidInit);
      await _plugin.initialize(settings);

      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

      const channel = AndroidNotificationChannel(
        'monsi_approvals',
        'Antrean & Izin MonSI',
        description: 'Notifikasi pendaftaran mahasiswa baru dan pengajuan izin lab',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidPlugin?.createNotificationChannel(channel);
      _initialized = true;
    } catch (_) {
      // Ignore in unit tests or unsupported environments
    }
  }

  Future<void> requestPermission() async {
    await init();
    if (!_initialized) return;
    try {
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    } catch (_) {
      // Ignore permission errors on older SDKs
    }
  }

  Future<void> checkAndNotifyPending({
    required int pendingStudents,
    required int pendingLeaves,
  }) async {
    await init();
    final total = pendingStudents + pendingLeaves;
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(_kLastPendingKey) ?? 0;

      if (total > last) {
        final parts = <String>[];
        if (pendingStudents > 0) parts.add('$pendingStudents pendaftaran mahasiswa baru');
        if (pendingLeaves > 0) parts.add('$pendingLeaves pengajuan izin');
        await showPendingAlert(
          title: 'Antrean Baru di MonSI',
          body: 'Menunggu persetujuan: ${parts.join(' & ')}.',
        );
      }

      if (total != last) {
        await prefs.setInt(_kLastPendingKey, total);
      }
    } catch (_) {
      // Ignore SharedPreferences errors in tests
    }
  }

  Future<void> showPendingAlert({
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        'monsi_approvals',
        'Antrean & Izin MonSI',
        channelDescription: 'Notifikasi pendaftaran mahasiswa baru dan pengajuan izin lab',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      );
      const details = NotificationDetails(android: androidDetails);
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title,
        body,
        details,
      );
    } catch (_) {
      // Ignore notification delivery errors
    }
  }
}
