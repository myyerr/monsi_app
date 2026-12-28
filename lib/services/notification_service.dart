import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Ignore duplicate init
  }
}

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
  bool _firebaseReady = false;
  StreamSubscription<RemoteMessage>? _fgSub;
  StreamSubscription<String>? _tokenSub;

  VoidCallback? onPushReceived;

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

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      _firebaseReady = true;

      await _fgSub?.cancel();
      _fgSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        final title = notif?.title ?? 'Notifikasi MonSI';
        final body = notif?.body ?? 'Ada pembaruan antrean di MonSI.';
        showPendingAlert(title: title, body: body);
        onPushReceived?.call();
      });
    } catch (_) {
      _firebaseReady = false;
    }
  }

  Future<void> requestPermissionAndSyncToken(ApiService api) async {
    await init();
    if (_initialized) {
      try {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.requestNotificationsPermission();
      } catch (_) {
        // Ignore on older Android versions
      }
    }

    if (_firebaseReady) {
      try {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) {
          await api.registerFcmToken(token);
        }
        await _tokenSub?.cancel();
        _tokenSub = FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
          api.registerFcmToken(newToken);
        });
      } catch (_) {
        // Ignore if Google Play Services unavailable
      }
    }
  }

  Future<void> clearNotifications() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {
      // Ignore cancel errors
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

      if (total == 0) {
        await clearNotifications();
      } else if (total > last && !_firebaseReady) {
        // Fallback local alert if FCM isn't active on device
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
