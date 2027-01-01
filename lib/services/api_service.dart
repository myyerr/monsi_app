import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  static const defaultServerUrl = 'http://10.5.6.104';
  static const _kTokenKey = 'monsi_token';
  static const _kServerUrlKey = 'monsi_server_url';
  static const _kUserNameKey = 'monsi_user_name';
  static const _kUserRoleKey = 'monsi_user_role';

  String _serverUrl = defaultServerUrl;
  String? _token;
  String? _userName;
  String? _userRole;

  String get serverUrl => _serverUrl;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  String get userName => _userName ?? 'Dosen Pembimbing';
  String get userRole => _userRole ?? 'dosen';

  Map<String, String> get imageAuthHeaders {
    if (_token != null && _token!.isNotEmpty) {
      return {'Authorization': 'Bearer $_token'};
    }
    return const {};
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _serverUrl = prefs.getString(_kServerUrlKey) ?? defaultServerUrl;
    _token = prefs.getString(_kTokenKey);
    _userName = prefs.getString(_kUserNameKey);
    _userRole = prefs.getString(_kUserRoleKey);
  }

  Future<void> setServerUrl(String url) async {
    final cleaned = url.trim().replaceAll(RegExp(r'/+$'), '');
    _serverUrl = cleaned.isEmpty ? defaultServerUrl : cleaned;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kServerUrlKey, _serverUrl);
  }

  Map<String, String> _headers() {
    final h = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (_token != null && _token!.isNotEmpty) {
      h['Authorization'] = 'Bearer $_token';
    }
    return h;
  }

  Uri _uri(String path) => Uri.parse('$_serverUrl/api$path');

  Future<Map<String, dynamic>> _decodeResponse(http.Response res) async {
    Map<String, dynamic> body = {};
    try {
      final parsed = jsonDecode(res.body);
      if (parsed is Map<String, dynamic>) {
        body = parsed;
      }
    } catch (_) {
      // Non-JSON body
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return body;
    }

    final msg = body['message']?.toString() ?? 'Permintaan gagal (HTTP ${res.statusCode}).';
    throw ApiException(msg);
  }

  Future<void> login({
    required String serverUrl,
    required String identifier,
    required String password,
  }) async {
    await setServerUrl(serverUrl);
    final res = await http
        .post(
          _uri('/auth/login'),
          headers: _headers(),
          body: jsonEncode({
            'identifier': identifier.trim(),
            'password': password,
            'device_name': 'monsi-android-dosen',
          }),
        )
        .timeout(Duration(seconds: 12));

    final data = await _decodeResponse(res);
    final user = (data['user'] as Map<String, dynamic>?) ?? {};
    final role = (user['role'] ?? '').toString();

    if (role != 'dosen') {
      throw ApiException('Aplikasi ini khusus untuk akun Dosen Pembimbing (peran terdeteksi: $role).');
    }

    _token = data['token']?.toString();
    _userName = user['name']?.toString();
    _userRole = role;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, _token ?? '');
    await prefs.setString(_kUserNameKey, _userName ?? '');
    await prefs.setString(_kUserRoleKey, _userRole ?? '');
  }

  Future<void> registerFcmToken(String fcmToken) async {
    if (!isLoggedIn || fcmToken.trim().isEmpty) return;
    try {
      await http
          .post(
            _uri('/auth/fcm-token'),
            headers: _headers(),
            body: jsonEncode({'fcm_token': fcmToken.trim()}),
          )
          .timeout(Duration(seconds: 8));
    } catch (_) {
      // Ignore transient network errors during FCM token registration
    }
  }

  Future<void> logout() async {
    try {
      if (_token != null) {
        await http.post(_uri('/auth/logout'), headers: _headers()).timeout(Duration(seconds: 5));
      }
    } catch (_) {
      // Ignore network errors on logout
    }
    _token = null;
    _userName = null;
    _userRole = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kUserNameKey);
    await prefs.remove(_kUserRoleKey);
  }

  Future<DashboardSummary> fetchDashboard({String? month}) async {
    final q = (month != null && month.isNotEmpty) ? '?month=$month' : '';
    final res = await http.get(_uri('/dosen/dashboard$q'), headers: _headers()).timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    return DashboardSummary.fromJson(data);
  }

  Future<List<LiveSessionItem>> fetchLiveLab() async {
    final res = await http.get(_uri('/dosen/live-lab'), headers: _headers()).timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    final list = (data['data'] as List<dynamic>?) ?? [];
    return list.map((e) => LiveSessionItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<StudentItem>> fetchStudents() async {
    final res = await http.get(_uri('/dosen/students'), headers: _headers()).timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    final list = (data['data'] as List<dynamic>?) ?? [];
    return list.map((e) => StudentItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<PendingStudentItem>> fetchPendingStudents() async {
    final res = await http.get(_uri('/dosen/pending-students'), headers: _headers()).timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    final list = (data['data'] as List<dynamic>?) ?? [];
    return list.map((e) => PendingStudentItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<String> decideStudent(int studentId, String decision, {String? reason}) async {
    final payload = <String, dynamic>{'decision': decision};
    if (reason != null && reason.trim().isNotEmpty) {
      payload['reason'] = reason.trim();
    }
    final res = await http
        .post(
          _uri('/dosen/students/$studentId/decide'),
          headers: _headers(),
          body: jsonEncode(payload),
        )
        .timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    return data['message']?.toString() ?? 'Status pendaftaran diperbarui.';
  }

  Future<({
    List<AttendanceHistoryItem> attendances,
    List<DnsSummaryItem> dns,
    LineChartDataModel? lineChart,
    String dnsDate,
    String dnsDateLabel,
    String stageLabel,
    String academicStatus,
    String academicStatusLabel,
    String? todayLeaveLabel,
    String? todayLeaveReason,
    double progressActual,
    List<ThesisStageItem> stages,
  })> fetchStudentHistory(int studentId, {String range = 'month', String? dnsDate}) async {
    final dateQuery = (dnsDate != null && dnsDate.isNotEmpty) ? '&dns_date=$dnsDate' : '';
    final res = await http
        .get(_uri('/dosen/students/$studentId/history?range=$range$dateQuery'), headers: _headers())
        .timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    final attRaw = (data['attendances'] as List<dynamic>?) ?? [];
    final dnsRaw = (data['dns_summary'] as List<dynamic>?) ?? [];
    final stagesRaw = (data['stages'] as List<dynamic>?) ?? [];
    final studentMap = (data['student'] as Map<String, dynamic>?) ?? {};
    final chartRaw = data['line_chart'];

    return (
      attendances: attRaw.map((e) => AttendanceHistoryItem.fromJson(e as Map<String, dynamic>)).toList(),
      dns: dnsRaw.map((e) => DnsSummaryItem.fromJson(e as Map<String, dynamic>)).toList(),
      lineChart: chartRaw is Map<String, dynamic> ? LineChartDataModel.fromJson(chartRaw) : null,
      dnsDate: (data['dns_date'] ?? '').toString(),
      dnsDateLabel: (data['dns_date_label'] ?? 'Hari Ini').toString(),
      stageLabel: (studentMap['stage_label'] ?? '').toString(),
      academicStatus: (studentMap['academic_status'] ?? 'aktif').toString(),
      academicStatusLabel: (studentMap['academic_status_label'] ?? 'Aktif').toString(),
      todayLeaveLabel: studentMap['today_leave_label']?.toString(),
      todayLeaveReason: studentMap['today_leave_reason']?.toString(),
      progressActual: (studentMap['progress_actual'] as num?)?.toDouble() ?? 0,
      stages: stagesRaw.map((e) => ThesisStageItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  Future<({String message, String academicStatus, String academicStatusLabel, bool removedFromActive})> updateStudentAcademicStatus(
    int studentId,
    String status,
  ) async {
    final res = await http
        .post(
          _uri('/dosen/students/$studentId/academic-status'),
          headers: _headers(),
          body: jsonEncode({'academic_status': status}),
        )
        .timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    return (
      message: (data['message'] ?? 'Status mahasiswa diperbarui.').toString(),
      academicStatus: (data['academic_status'] ?? status).toString(),
      academicStatusLabel: (data['academic_status_label'] ?? 'Aktif').toString(),
      removedFromActive: data['removed_from_active'] == true,
    );
  }

  Future<({String message, String stageLabel, double progressActual, List<ThesisStageItem> stages})> updateStudentStage(
    int studentId,
    String stageKey,
  ) async {
    final res = await http
        .post(
          _uri('/dosen/students/$studentId/stage'),
          headers: _headers(),
          body: jsonEncode({'current_stage': stageKey}),
        )
        .timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    final stagesRaw = (data['stages'] as List<dynamic>?) ?? [];
    return (
      message: (data['message'] ?? 'Tahap skripsi diperbarui.').toString(),
      stageLabel: (data['stage_label'] ?? '').toString(),
      progressActual: (data['progress_actual'] as num?)?.toDouble() ?? 0,
      stages: stagesRaw.map((e) => ThesisStageItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }

  Future<void> sendNote(int attendanceId, String note) async {
    final res = await http
        .post(
          _uri('/dosen/attendances/$attendanceId/note'),
          headers: _headers(),
          body: jsonEncode({'note': note.trim()}),
        )
        .timeout(Duration(seconds: 12));
    await _decodeResponse(res);
  }

  Future<List<LeaveItem>> fetchLeaves() async {
    final res = await http.get(_uri('/dosen/leaves'), headers: _headers()).timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    final list = (data['data'] as List<dynamic>?) ?? [];
    return list.map((e) => LeaveItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> decideLeave(int leaveId, String decision) async {
    final res = await http
        .post(
          _uri('/dosen/leaves/$leaveId/decide'),
          headers: _headers(),
          body: jsonEncode({'decision': decision}),
        )
        .timeout(Duration(seconds: 12));
    await _decodeResponse(res);
  }

  Future<List<MilestoneItem>> fetchMilestones() async {
    final res = await http.get(_uri('/dosen/milestones'), headers: _headers()).timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    final list = (data['data'] as List<dynamic>?) ?? [];
    return list.map((e) => MilestoneItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<NotificationItem>> fetchNotifications() async {
    final res = await http.get(_uri('/dosen/notifications'), headers: _headers()).timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    final list = (data['data'] as List<dynamic>?) ?? [];
    return list.map((e) => NotificationItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ReportResponseModel> fetchReport({
    String preset = 'month',
    String? from,
    String? to,
    int? studentId,
  }) async {
    final params = <String>['preset=$preset'];
    if (from != null && from.isNotEmpty) params.add('from=$from');
    if (to != null && to.isNotEmpty) params.add('to=$to');
    if (studentId != null) params.add('student_id=$studentId');
    final res = await http
        .get(_uri('/dosen/reports?${params.join('&')}'), headers: _headers())
        .timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    return ReportResponseModel.fromJson(data);
  }

  Future<DosenProfile> fetchProfile() async {
    final res = await http.get(_uri('/auth/me'), headers: _headers()).timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    return DosenProfile.fromJson(data);
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final res = await http
        .post(
          _uri('/auth/password'),
          headers: _headers(),
          body: jsonEncode({
            'current_password': currentPassword,
            'password': newPassword,
            'password_confirmation': confirmPassword,
          }),
        )
        .timeout(Duration(seconds: 12));
    final data = await _decodeResponse(res);
    return data['message']?.toString() ?? 'Password berhasil diperbarui.';
  }
}
