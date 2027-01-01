import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/report_export_service.dart';
import '../theme.dart';
import 'profile_screen.dart';
import 'student_detail_screen.dart';

class HomeShell extends StatefulWidget {
  final ApiService api;
  final Future<void> Function() onLogout;

  const HomeShell({
    super.key,
    required this.api,
    required this.onLogout,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;
  bool _loading = true;
  bool _loadingReport = false;
  String? _error;
  String? _calendarMonth;
  String _reportPreset = 'month';
  String? _reportFrom;
  String? _reportTo;
  int? _reportStudentId;

  DashboardSummary? _summary;
  List<LiveSessionItem> _liveSessions = [];
  List<StudentItem> _students = [];
  List<PendingStudentItem> _pendingStudents = [];
  List<LeaveItem> _leaves = [];
  ReportResponseModel? _report;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.onPushReceived = () {
      if (mounted) _pollPendingUpdates();
    };
    NotificationService.instance.requestPermissionAndSyncToken(widget.api);
    _loadAll();
    _pollTimer = Timer.periodic(Duration(seconds: 15), (_) => _pollPendingUpdates());
  }

  @override
  void dispose() {
    NotificationService.instance.onPushReceived = null;
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _pollPendingUpdates();
    }
  }

  Future<void> _pollPendingUpdates() async {
    try {
      final results = await Future.wait([
        widget.api.fetchDashboard(month: _calendarMonth),
        widget.api.fetchPendingStudents(),
        widget.api.fetchLeaves(),
        widget.api.fetchLiveLab(),
        widget.api.fetchStudents(),
        widget.api.fetchReport(
          preset: _reportPreset,
          from: _reportFrom,
          to: _reportTo,
          studentId: _reportStudentId,
        ),
      ]);
      if (!mounted) return;
      final summary = results[0] as DashboardSummary;
      final pendingSt = results[1] as List<PendingStudentItem>;
      final leaves = results[2] as List<LeaveItem>;
      final live = results[3] as List<LiveSessionItem>;
      final students = results[4] as List<StudentItem>;
      final report = results[5] as ReportResponseModel;
      final awaitingReview = pendingSt.where((s) => s.approvalStatus == 'pending').length;
      final pendingLeaves = leaves.where((l) => l.status == 'pending').length;

      await NotificationService.instance.checkAndNotifyPending(
        pendingStudents: awaitingReview,
        pendingLeaves: pendingLeaves,
      );

      if (!mounted) return;
      setState(() {
        _summary = summary;
        _pendingStudents = pendingSt;
        _leaves = leaves;
        _liveSessions = live;
        _students = students;
        _report = report;
      });
    } catch (_) {
      // Silent ignore during foreground polling
    }
  }

  Future<void> _loadAll({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final results = await Future.wait([
        widget.api.fetchDashboard(month: _calendarMonth),
        widget.api.fetchLiveLab(),
        widget.api.fetchStudents(),
        widget.api.fetchPendingStudents(),
        widget.api.fetchLeaves(),
        widget.api.fetchReport(
          preset: _reportPreset,
          from: _reportFrom,
          to: _reportTo,
          studentId: _reportStudentId,
        ),
      ]);

      if (!mounted) return;
      final pendingSt = results[3] as List<PendingStudentItem>;
      final leaves = results[4] as List<LeaveItem>;
      setState(() {
        _summary = results[0] as DashboardSummary;
        _liveSessions = results[1] as List<LiveSessionItem>;
        _students = results[2] as List<StudentItem>;
        _pendingStudents = pendingSt;
        _leaves = leaves;
        _report = results[5] as ReportResponseModel;
        _error = null;
      });

      final awaitingReview = pendingSt.where((s) => s.approvalStatus == 'pending').length;
      final pendingLeaves = leaves.where((l) => l.status == 'pending').length;
      await NotificationService.instance.checkAndNotifyPending(
        pendingStudents: awaitingReview,
        pendingLeaves: pendingLeaves,
      );
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted && !silent) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _reloadReport() async {
    setState(() => _loadingReport = true);
    try {
      final rep = await widget.api.fetchReport(
        preset: _reportPreset,
        from: _reportFrom,
        to: _reportTo,
        studentId: _reportStudentId,
      );
      if (mounted) setState(() => _report = rep);
    } catch (e) {
      if (mounted) {
        MonsiFeedback.error();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _loadingReport = false);
    }
  }

  Future<void> _changeReportPreset(String preset) async {
    if (_reportPreset == preset && preset != 'custom') return;
    MonsiFeedback.tap();
    setState(() {
      _reportPreset = preset;
      if (preset != 'custom') {
        _reportFrom = null;
        _reportTo = null;
      }
    });
    await _reloadReport();
  }

  Future<void> _pickReportDateRange() async {
    final now = DateTime.now();
    final initStart = _reportFrom != null ? (DateTime.tryParse(_reportFrom!) ?? now.subtract(Duration(days: 7))) : now.subtract(Duration(days: 7));
    final initEnd = _reportTo != null ? (DateTime.tryParse(_reportTo!) ?? now) : now;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(Duration(days: 365)),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: initStart.isAfter(now) ? now : initStart,
        end: initEnd.isAfter(now) ? now : initEnd,
      ),
    );
    if (picked == null || !mounted) return;
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    setState(() {
      _reportPreset = 'custom';
      _reportFrom = fmt(picked.start);
      _reportTo = fmt(picked.end);
    });
    await _reloadReport();
  }

  Future<void> _decideStudent(PendingStudentItem st, String decision, {String? reason}) async {
    MonsiFeedback.tap();
    final previous = List<PendingStudentItem>.from(_pendingStudents);

    // Instant optimistic UI update before SMTP email request completes
    NotificationService.instance.clearNotifications();
    setState(() {
      if (decision == 'rejected') {
        _pendingStudents = _pendingStudents.where((x) => x.id != st.id).toList();
      } else {
        _pendingStudents = _pendingStudents
            .map((x) => x.id == st.id
                ? PendingStudentItem(
                    id: x.id,
                    nim: x.nim,
                    name: x.name,
                    email: x.email,
                    prodi: x.prodi,
                    angkatan: x.angkatan,
                    thesisTitle: x.thesisTitle,
                    approvalStatus: 'awaiting_verification',
                  )
                : x)
            .toList();
      }
    });

    try {
      final msg = await widget.api.decideStudent(st.id, decision, reason: reason);
      if (!mounted) return;
      MonsiFeedback.success();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      await _loadAll(silent: true);
    } catch (e) {
      if (!mounted) return;
      MonsiFeedback.error();
      setState(() => _pendingStudents = previous);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _openRejectStudentDialog(PendingStudentItem st) async {
    final ctrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MonsiColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: MonsiColors.border, width: 1.5),
        ),
        title: Text('Tolak Pendaftaran', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Alasan penolakan akan dikirim ke email kampus ${st.email}.',
              style: TextStyle(fontSize: 12, color: MonsiColors.muted),
            ),
            SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Tuliskan alasan penolakan...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MonsiColors.crimson,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (ctrl.text.trim().isEmpty) {
                MonsiFeedback.error();
                return;
              }
              Navigator.pop(ctx, ctrl.text.trim());
            },
            child: Text('Tolak & Kirim Email'),
          ),
        ],
      ),
    );
    ctrl.dispose();

    if (reason != null && reason.isNotEmpty && mounted) {
      await _decideStudent(st, 'rejected', reason: reason);
    }
  }

  Future<void> _decideLeave(LeaveItem leave, String decision) async {
    MonsiFeedback.tap();
    final previous = List<LeaveItem>.from(_leaves);

    // Instant optimistic UI update
    NotificationService.instance.clearNotifications();
    setState(() {
      _leaves = _leaves.where((l) => l.id != leave.id).toList();
    });

    try {
      await widget.api.decideLeave(leave.id, decision);
      if (!mounted) return;
      MonsiFeedback.success();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(decision == 'approved' ? 'Izin disetujui.' : 'Izin ditolak.'),
        ),
      );
      await _loadAll(silent: true);
    } catch (e) {
      if (!mounted) return;
      MonsiFeedback.error();
      setState(() => _leaves = previous);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Route<void> _slideRoute(Widget page) {
    return PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => page,
      transitionDuration: Duration(milliseconds: 240),
      reverseTransitionDuration: Duration(milliseconds: 200),
      transitionsBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: Offset(0.06, 0), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _openStudent(StudentItem student, {String? initialDnsDate}) async {
    MonsiFeedback.tap();
    await Navigator.of(context).push(
      _slideRoute(StudentDetailScreen(
        api: widget.api,
        student: student,
        initialDnsDate: initialDnsDate,
      )),
    );
    if (mounted) {
      _loadAll(silent: true);
    }
  }

  void _openStudentById(
    int id, {
    required String nim,
    required String name,
    String stageLabel = '',
    String? initialDnsDate,
  }) {
    StudentItem? matched;
    for (final s in _students) {
      if (s.id == id || s.nim == nim) {
        matched = s;
        break;
      }
    }
    _openStudent(
      matched ??
          StudentItem(
            id: id,
            nim: nim,
            name: name,
            stageLabel: stageLabel,
            badgesCount: 0,
            badgePoints: 0,
            isOnline: false,
            todayMinutes: 0,
            targetMinutes: _summary?.minPresenceMinutes ?? 360,
            focusScore: 0,
            status: 'kurang_jam',
            hasLogbook: false,
          ),
      initialDnsDate: initialDnsDate,
    );
  }

  void _openProfile() {
    MonsiFeedback.tap();
    Navigator.of(context).push(
      _slideRoute(ProfileScreen(api: widget.api, onLogout: widget.onLogout)),
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).take(2).toList();
    if (parts.isEmpty) return 'D';
    return parts.map((e) => e[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Pantauan Lab', 'Mahasiswa Bimbingan', 'Persetujuan & Izin', 'Laporan Bimbingan'];
    final pendingBadgeCount = _pendingStudents.where((s) => s.approvalStatus == 'pending').length +
        _leaves.where((l) => l.status == 'pending').length;

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tab]),
        actions: [
          IconButton(
            icon: Icon(MonsiThemeController.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            tooltip: MonsiThemeController.isDark ? 'Mode terang' : 'Mode gelap',
            onPressed: () {
              MonsiFeedback.tap();
              MonsiThemeController.toggle();
            },
          ),
          IconButton(
            icon: Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: _loadAll,
          ),
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: _openProfile,
              borderRadius: BorderRadius.circular(999),
              child: CircleAvatar(
                radius: 17,
                backgroundColor: MonsiColors.primary,
                child: Text(
                  _initials(widget.api.userName),
                  style: TextStyle(color: Color(0xFF1E2A3B), fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _loading && _summary == null
          ? Center(child: CircularProgressIndicator(color: MonsiColors.teal))
          : _error != null && _summary == null
              ? _buildErrorView()
              : RefreshIndicator(
                  color: MonsiColors.teal,
                  onRefresh: _loadAll,
                  child: AnimatedSwitcher(
                    duration: Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(begin: Offset(0, 0.025), end: Offset.zero).animate(anim),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_tab),
                      child: [
                        _buildLabTab(),
                        _buildStudentsTab(),
                        _buildLeavesAndFeedTab(),
                        _buildReportTab(),
                      ][_tab],
                    ),
                  ),
                ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        backgroundColor: MonsiColors.surface,
        indicatorColor: MonsiColors.tealSoft,
        onDestinationSelected: (i) {
          if (i != _tab) MonsiFeedback.tap();
          if (i == 2) NotificationService.instance.clearNotifications();
          setState(() => _tab = i);
        },
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.wifi_tethering_outlined),
            selectedIcon: Icon(Icons.wifi_tethering, color: MonsiColors.teal),
            label: 'Lab',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people, color: MonsiColors.teal),
            label: 'Bimbingan',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingBadgeCount > 0,
              backgroundColor: MonsiColors.crimson,
              label: Text('$pendingBadgeCount'),
              child: Icon(Icons.fact_check_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingBadgeCount > 0,
              backgroundColor: MonsiColors.crimson,
              label: Text('$pendingBadgeCount'),
              child: Icon(Icons.fact_check, color: MonsiColors.teal),
            ),
            label: 'Antrean',
          ),
          NavigationDestination(
            icon: Icon(Icons.assessment_outlined),
            selectedIcon: Icon(Icons.assessment, color: MonsiColors.teal),
            label: 'Laporan',
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Gagal terhubung ke server',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: MonsiColors.ink),
            ),
            SizedBox(height: 6),
            Text(
              _error ?? 'Periksa koneksi jaringan kampus.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: MonsiColors.muted),
            ),
            SizedBox(height: 16),
            FilledButton(onPressed: _loadAll, child: Text('Coba lagi')),
          ],
        ),
      ),
    );
  }

  Future<void> _changeCalendarMonth(String month) async {
    setState(() => _calendarMonth = month);
    try {
      final sum = await widget.api.fetchDashboard(month: month);
      if (mounted) setState(() => _summary = sum);
    } catch (_) {}
  }

  void _showDaySummary(LabCalendarCell cell) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MonsiColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: MonsiColors.border, width: 1.5),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(cell.dateLabel, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: MonsiColors.ink)),
            SizedBox(height: 2),
            Text(
              cell.attendees.isEmpty
                  ? 'Belum ada mahasiswa hadir'
                  : 'Ketuk nama mahasiswa untuk melihat domain yang diakses',
              style: TextStyle(fontSize: 11, color: MonsiColors.muted, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: cell.attendees.isEmpty
              ? Text('Belum ada mahasiswa hadir tercatat pada tanggal ini.', style: TextStyle(fontSize: 13, color: MonsiColors.muted))
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: cell.attendees.length,
                  separatorBuilder: (_, __) => SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final a = cell.attendees[i];
                    final clock = (a.timeIn != null && a.timeOut != null) ? '${a.timeIn} - ${a.timeOut}' : (a.timeIn ?? '');
                    StudentItem? foundStudent;
                    for (final s in _students) {
                      if (s.id == a.studentId || s.nim == a.nim) {
                        foundStudent = s;
                        break;
                      }
                    }
                    final matchedStudent = foundStudent;
                    return Container(
                      decoration: BoxDecoration(
                        color: MonsiColors.canvas,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: MonsiColors.borderSoft),
                      ),
                      child: Theme(
                        data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          childrenPadding: EdgeInsets.fromLTRB(10, 0, 10, 10),
                          title: Text(a.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: MonsiColors.ink)),
                          subtitle: Text(
                            '${a.nim}${clock.isNotEmpty ? ' • $clock' : ''} • ${a.domains.length} domain',
                            style: TextStyle(fontSize: 11, color: MonsiColors.muted),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(a.duration, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MonsiColors.ink)),
                              Text(
                                a.minutes > 0 ? 'Fokus ${a.focus}%' : a.status,
                                style: TextStyle(fontSize: 10, color: MonsiColors.teal, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          children: [
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: MonsiColors.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: MonsiColors.borderSoft),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Aktivitas Domain Harian',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: MonsiColors.muted),
                                  ),
                                  SizedBox(height: 6),
                                  if (a.domains.isEmpty)
                                    Text(
                                      'Belum ada domain tercatat pada tanggal ini.',
                                      style: TextStyle(fontSize: 11, color: MonsiColors.muted),
                                    )
                                  else
                                    ConstrainedBox(
                                      constraints: BoxConstraints(maxHeight: 200),
                                      child: ListView.separated(
                                        shrinkWrap: true,
                                        primary: false,
                                        itemCount: a.domains.length,
                                        separatorBuilder: (_, __) => Divider(height: 1, color: MonsiColors.borderSoft),
                                        itemBuilder: (_, di) {
                                          final d = a.domains[di];
                                          final pill = d.category == 'productive'
                                              ? StatusPill.teal('produktif')
                                              : (d.category == 'distraction'
                                                  ? StatusPill.crimson('distraksi')
                                                  : StatusPill.slate('netral'));
                                          return Padding(
                                            padding: EdgeInsets.symmetric(vertical: 4),
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: 36,
                                                  child: Text(
                                                    d.lastSeenTime ?? '-',
                                                    style: TextStyle(fontSize: 10, color: MonsiColors.muted, fontWeight: FontWeight.w600),
                                                  ),
                                                ),
                                                Expanded(
                                                  child: Text(
                                                    '${d.domain} (${d.hitCount}x)',
                                                    overflow: TextOverflow.ellipsis,
                                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: MonsiColors.ink),
                                                  ),
                                                ),
                                                SizedBox(width: 4),
                                                pill,
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  if (matchedStudent != null) ...[
                                    SizedBox(height: 6),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          minimumSize: Size(0, 28),
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          _openStudent(matchedStudent, initialDnsDate: cell.date);
                                        },
                                        child: Text('Buka detail mahasiswa', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Tutup')),
        ],
      ),
    );
  }

  Widget _buildLabCalendarCard(LabCalendarData cal) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return SheetBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kalender Kehadiran: ${cal.monthLabel}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: MonsiColors.ink),
                    ),
                    Text(
                      'Total ${cal.totalStudentDays} kunjungan • Ketuk tanggal & nama',
                      style: TextStyle(fontSize: 11, color: MonsiColors.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(Icons.chevron_left, size: 20),
                visualDensity: VisualDensity.compact,
                onPressed: () => _changeCalendarMonth(cal.prevMonth),
              ),
              IconButton(
                icon: Icon(Icons.chevron_right, size: 20),
                visualDensity: VisualDensity.compact,
                onPressed: () => _changeCalendarMonth(cal.nextMonth),
              ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            children: days
                .map((d) => Expanded(
                      child: Center(
                        child: Text(d, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: MonsiColors.muted)),
                      ),
                    ))
                .toList(),
          ),
          SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1.05,
            ),
            itemCount: cal.cells.length,
            itemBuilder: (_, idx) {
              final cell = cal.cells[idx];
              if (cell == null) return SizedBox.shrink();
              Color bg;
              Color fg;
              if (cell.level >= 3) {
                bg = Color(0xFF1E2A3B);
                fg = Color(0xFFF3EDE2);
              } else if (cell.level == 2) {
                bg = MonsiColors.primary;
                fg = Color(0xFF1E2A3B);
              } else if (cell.level == 1) {
                bg = MonsiColors.amberSoft;
                fg = MonsiColors.amber;
              } else {
                bg = cell.isWeekend ? MonsiColors.recessed : MonsiColors.surface;
                fg = MonsiColors.muted;
              }
              return InkWell(
                onTap: () => _showDaySummary(cell),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: cell.isToday ? MonsiColors.primary : MonsiColors.border,
                      width: cell.isToday ? 2 : 1,
                    ),
                  ),
                  padding: EdgeInsets.all(3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${cell.day}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg)),
                      if (cell.count > 0)
                        Text('${cell.count}', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600, color: fg)),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLabTab() {
    final s = _summary;
    final pendingTotal = (s?.pendingLeaves ?? 0) + (s?.pendingStudents ?? 0);
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        FocalBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.api.userName,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
              ),
              SizedBox(height: 2),
              Text(
                'Target harian lab: ${formatMinutes(s?.minPresenceMinutes ?? 360)}',
                style: TextStyle(fontSize: 12, color: MonsiColors.focalMuted),
              ),
              SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _focalMetric(
                      'Online sekarang',
                      '${s?.onlineNow ?? 0}',
                      MonsiColors.mint,
                      onTap: () {
                        MonsiFeedback.tap();
                        if (_liveSessions.length == 1) {
                          final sess = _liveSessions.first;
                          _openStudentById(sess.studentId, nim: sess.nim, name: sess.name);
                        } else {
                          setState(() => _tab = 1);
                        }
                      },
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _focalMetric(
                      'Total bimbingan',
                      '${s?.totalStudents ?? 0}',
                      Colors.white,
                      onTap: () {
                        MonsiFeedback.tap();
                        setState(() => _tab = 1);
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _focalMetric(
                      'Tuntas hari ini',
                      '${s?.hadirPenuh ?? 0}',
                      Colors.white,
                      onTap: () {
                        MonsiFeedback.tap();
                        setState(() => _tab = 1);
                      },
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _focalMetric(
                      'Menunggu setuju',
                      '$pendingTotal',
                      pendingTotal > 0 ? Color(0xFFFCD34D) : Colors.white,
                      onTap: () {
                        MonsiFeedback.tap();
                        NotificationService.instance.clearNotifications();
                        setState(() => _tab = 2);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: 16),
        if (s?.calendar != null) ...[
          _buildLabCalendarCard(s!.calendar!),
          SizedBox(height: 18),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Sedang Aktif di Wi-Fi Lab',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: MonsiColors.ink),
            ),
            StatusPill.teal('${_liveSessions.length} aktif'),
          ],
        ),
        SizedBox(height: 10),
        if (_liveSessions.isEmpty)
          SheetBox(
            child: Text(
              'Belum ada mahasiswa bimbingan yang terhubung ke Wi-Fi lab saat ini.',
              style: TextStyle(fontSize: 13, color: MonsiColors.muted),
            ),
          )
        else
          ..._liveSessions.map((sess) => Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => _openStudentById(sess.studentId, nim: sess.nim, name: sess.name),
                  borderRadius: BorderRadius.circular(14),
                  child: SheetBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                sess.name,
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                            ),
                            StatusPill.teal('Fokus ${sess.focusScore}%'),
                          ],
                        ),
                        SizedBox(height: 4),
                        Text(
                          '${sess.nim}  |  IP ${sess.framedIp ?? '-'}  |  ${formatMinutes(sess.todayTotalMinutes)}',
                          style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                        ),
                        if (sess.dailyGoal != null && sess.dailyGoal!.isNotEmpty) ...[
                          SizedBox(height: 8),
                          Text(
                            'Target: ${sess.dailyGoal}',
                            style: TextStyle(fontSize: 12, color: MonsiColors.ink),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildStudentsTab() {
    if (_students.isEmpty) {
      return ListView(
        padding: EdgeInsets.all(16),
        children: [
          SheetBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum ada mahasiswa bimbingan aktif',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: MonsiColors.ink),
                ),
                SizedBox(height: 4),
                Text(
                  'Mahasiswa yang mendaftar dan sudah disetujui akan muncul di daftar ini.',
                  style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(16),
      itemCount: _students.length,
      separatorBuilder: (_, __) => SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final st = _students[idx];
        final ratio = (st.todayMinutes / (st.targetMinutes > 0 ? st.targetMinutes : 360)).clamp(0.0, 1.0);
        return InkWell(
          onTap: () => _openStudent(st),
          borderRadius: BorderRadius.circular(12),
          child: SheetBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        st.name,
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: MonsiColors.ink),
                      ),
                    ),
                    if (st.isCuti)
                      StatusPill.amber('Cuti')
                    else if (st.hasTodayLeave)
                      StatusPill.amber(st.todayLeaveLabel!)
                    else if (st.isOnline)
                      StatusPill.teal('Online')
                    else
                      StatusPill.slate(st.status.replaceAll('_', ' ')),
                  ],
                ),
                SizedBox(height: 3),
                Text(
                  '${st.nim}  |  ${st.stageLabel}',
                  style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                ),
                SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: (st.isCuti || st.hasTodayLeave) ? 0.0 : ratio,
                    minHeight: 7,
                    backgroundColor: MonsiColors.slateSoft,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      (st.isCuti || st.hasTodayLeave)
                          ? MonsiColors.primary
                          : (ratio >= 1.0 ? MonsiColors.teal : (ratio > 0 ? MonsiColors.primary : MonsiColors.crimson)),
                    ),
                  ),
                ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      st.isCuti
                          ? 'Sedang cuti akademik'
                          : (st.hasTodayLeave
                              ? '${st.todayLeaveLabel!} (bebas wajib lab)'
                              : (st.todayMinutes > 0
                                  ? 'Hari ini: ${formatMinutes(st.todayMinutes)} (Fokus ${st.focusScore}%)'
                                  : 'Belum hadir hari ini')),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MonsiColors.ink),
                    ),
                    Text(
                      st.isCuti
                          ? 'Wi-Fi nonaktif'
                          : (st.hasTodayLeave ? 'Disetujui' : (st.hasLogbook ? 'Logbook ada' : 'Belum isi log')),
                      style: TextStyle(fontSize: 11, color: MonsiColors.muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLeavesAndFeedTab() {
    final pendingLeaves = _leaves.where((l) => l.status == 'pending').toList();

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Text(
          'Pendaftaran Bimbingan Baru (${_pendingStudents.length})',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: MonsiColors.ink),
        ),
        SizedBox(height: 10),
        if (_pendingStudents.isEmpty)
          SheetBox(
            child: Text(
              'Tidak ada pendaftaran mahasiswa baru yang menunggu.',
              style: TextStyle(fontSize: 13, color: MonsiColors.muted),
            ),
          )
        else
          ..._pendingStudents.map((st) => Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: SheetBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(st.name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          ),
                          st.approvalStatus == 'awaiting_verification'
                              ? StatusPill.teal('Menunggu OTP')
                              : StatusPill.amber('Baru'),
                        ],
                      ),
                      SizedBox(height: 3),
                      Text('${st.nim}  |  ${st.prodi} (${st.angkatan})', style: TextStyle(fontSize: 12, color: MonsiColors.muted)),
                      Text(st.email, style: TextStyle(fontSize: 11, color: MonsiColors.muted)),
                      if (st.thesisTitle != null && st.thesisTitle!.isNotEmpty) ...[
                        SizedBox(height: 6),
                        Text(st.thesisTitle!, style: TextStyle(fontSize: 12, color: MonsiColors.ink)),
                      ],
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _decideStudent(
                                st,
                                st.approvalStatus == 'awaiting_verification' ? 'resend' : 'approved',
                              ),
                              child: Text(
                                st.approvalStatus == 'awaiting_verification' ? 'Kirim Ulang OTP' : 'Setujui & Kirim OTP',
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _openRejectStudentDialog(st),
                              child: Text('Tolak'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
        SizedBox(height: 20),
        Text(
          'Pengajuan Izin Menunggu (${pendingLeaves.length})',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: MonsiColors.ink),
        ),
        SizedBox(height: 10),
        if (pendingLeaves.isEmpty)
          SheetBox(
            child: Text(
              'Tidak ada pengajuan izin yang menunggu persetujuan.',
              style: TextStyle(fontSize: 13, color: MonsiColors.muted),
            ),
          )
        else
          ...pendingLeaves.map((lv) => Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: SheetBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(lv.studentName, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          StatusPill.amber(lv.type.replaceAll('_', ' ')),
                        ],
                      ),
                      SizedBox(height: 3),
                      Text('${lv.nim}  |  Tanggal ${lv.date}', style: TextStyle(fontSize: 12, color: MonsiColors.muted)),
                      SizedBox(height: 8),
                      Text(lv.reason, style: TextStyle(fontSize: 13, color: MonsiColors.ink)),
                      if (lv.attachmentUrl != null && lv.attachmentUrl!.isNotEmpty) ...[
                        SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            lv.attachmentUrl!,
                            headers: widget.api.imageAuthHeaders,
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              padding: EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: MonsiColors.canvas,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: MonsiColors.borderSoft),
                              ),
                              child: Text(
                                'Lampiran bukti tersimpan di portal web.',
                                style: TextStyle(fontSize: 11, color: MonsiColors.muted),
                              ),
                            ),
                          ),
                        ),
                      ],
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _decideLeave(lv, 'approved'),
                              child: Text('Setujui'),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _decideLeave(lv, 'rejected'),
                              child: Text('Tolak'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildReportTab() {
    final rep = _report;
    const presets = [
      ('today', 'Hari ini'),
      ('week', 'Minggu ini'),
      ('month', 'Bulan ini'),
      ('6months', '6 Bulan'),
    ];

    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        SheetBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rekap Kehadiran & Progres',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: MonsiColors.ink),
                        ),
                        if (rep != null)
                          Text(
                            rep.periodText,
                            style: TextStyle(fontSize: 11, color: MonsiColors.muted),
                          ),
                      ],
                    ),
                  ),
                  if (_reportStudentId != null || _reportPreset == 'custom')
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        minimumSize: Size(0, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        setState(() {
                          _reportPreset = 'month';
                          _reportFrom = null;
                          _reportTo = null;
                          _reportStudentId = null;
                        });
                        _reloadReport();
                      },
                      child: Text('Reset', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
              SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ...presets.map((p) {
                    final active = _reportPreset == p.$1;
                    return ChoiceChip(
                      label: Text(
                        p.$2,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: active ? MonsiColors.ink : MonsiColors.muted,
                        ),
                      ),
                      selected: active,
                      selectedColor: MonsiColors.primary,
                      backgroundColor: MonsiColors.canvas,
                      side: BorderSide(color: active ? MonsiColors.border : MonsiColors.borderSoft),
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => _changeReportPreset(p.$1),
                    );
                  }),
                  ChoiceChip(
                    label: Text(
                      _reportPreset == 'custom' ? 'Rentang tanggal' : 'Pilih tanggal',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _reportPreset == 'custom' ? MonsiColors.ink : MonsiColors.muted,
                      ),
                    ),
                    avatar: Icon(Icons.date_range, size: 14, color: MonsiColors.ink),
                    selected: _reportPreset == 'custom',
                    selectedColor: MonsiColors.primary,
                    backgroundColor: MonsiColors.canvas,
                    side: BorderSide(color: _reportPreset == 'custom' ? MonsiColors.border : MonsiColors.borderSoft),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => _pickReportDateRange(),
                  ),
                ],
              ),
              if (_students.isNotEmpty) ...[
                SizedBox(height: 10),
                DropdownButtonFormField<int?>(
                  value: _students.any((s) => s.id == _reportStudentId) ? _reportStudentId : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Filter mahasiswa',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Semua mahasiswa (${_students.length})', style: TextStyle(fontSize: 12)),
                    ),
                    ..._students.map((st) => DropdownMenuItem<int?>(
                          value: st.id,
                          child: Text(
                            '${st.nim} - ${st.name}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12),
                          ),
                        )),
                  ],
                  onChanged: (val) {
                    MonsiFeedback.tap();
                    setState(() => _reportStudentId = val);
                    _reloadReport();
                  },
                ),
              ],
              if (rep != null && rep.rows.isNotEmpty) ...[
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: Size(0, 40),
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        onPressed: () async {
                          MonsiFeedback.tap();
                          try {
                            await ReportExportService.printOrSavePdf(
                              rep,
                              supervisorName: widget.api.userName,
                            );
                          } catch (e) {
                            if (mounted) {
                              MonsiFeedback.error();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Gagal membuat PDF: $e')),
                              );
                            }
                          }
                        },
                        icon: Icon(Icons.picture_as_pdf_outlined, size: 16),
                        label: Text('Cetak / PDF', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size(0, 40),
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        ),
                        onPressed: () async {
                          MonsiFeedback.tap();
                          try {
                            await ReportExportService.exportCsv(rep);
                            MonsiFeedback.success();
                          } catch (e) {
                            if (mounted) {
                              MonsiFeedback.error();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Gagal ekspor CSV: $e')),
                              );
                            }
                          }
                        },
                        icon: Icon(Icons.table_chart_outlined, size: 16),
                        label: Text('Ekspor CSV', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 12),
        if (_loadingReport)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator(color: MonsiColors.teal)),
          )
        else if (rep == null || rep.rows.isEmpty)
          SheetBox(
            child: Text('Belum ada data laporan pada periode ini.', style: TextStyle(fontSize: 13, color: MonsiColors.muted)),
          )
        else ...[
          FocalBox(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(child: _focalMetric('Total Jam', '${rep.totalHours}j', MonsiColors.mint)),
                SizedBox(width: 8),
                Expanded(child: _focalMetric('Mahasiswa', '${rep.totalStudents}', Colors.white)),
                SizedBox(width: 8),
                Expanded(
                  child: _focalMetric(
                    'Terlambat',
                    '${rep.behindCount}',
                    rep.behindCount > 0 ? Color(0xFFFDA4AF) : MonsiColors.mint,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          ...rep.rows.map((r) => Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => _openStudentById(
                    r.id,
                    nim: r.nim,
                    name: r.name,
                    stageLabel: r.stageLabel,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: SheetBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(r.name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: MonsiColors.ink)),
                            ),
                            r.isBehind ? StatusPill.crimson('Terlambat') : StatusPill.teal('Sesuai jadwal'),
                          ],
                        ),
                        SizedBox(height: 2),
                        Text('${r.nim}  |  ${r.stageLabel}', style: TextStyle(fontSize: 11, color: MonsiColors.muted)),
                        SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Hadir: ${r.presentDays}h (${r.durationLabel})', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MonsiColors.ink)),
                            if (r.leaveDays > 0)
                              Text('Izin: ${r.leaveDays}h', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MonsiColors.amber)),
                            Text('Fokus: ${r.hasActivity ? '${r.avgFocus}%' : '-'}', style: TextStyle(fontSize: 12, color: MonsiColors.muted)),
                            Text('Skripsi: ${r.progressActual.toStringAsFixed(0)}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MonsiColors.teal)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ],
    );
  }

  Widget _focalMetric(String label, String value, Color valueColor, {VoidCallback? onTap}) {
    final box = Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: MonsiColors.focalMuted)),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: valueColor),
          ),
        ],
      ),
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: box,
      ),
    );
  }
}
