import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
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

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  String? _calendarMonth;

  DashboardSummary? _summary;
  List<LiveSessionItem> _liveSessions = [];
  List<StudentItem> _students = [];
  List<PendingStudentItem> _pendingStudents = [];
  List<LeaveItem> _leaves = [];
  List<MilestoneItem> _milestones = [];
  List<NotificationItem> _notifications = [];
  Timer? _pollTimer;
  int _lastPendingTotal = -1;

  @override
  void initState() {
    super.initState();
    _loadAll();
    _pollTimer = Timer.periodic(Duration(seconds: 60), (_) => _pollPendingUpdates());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollPendingUpdates() async {
    try {
      final results = await Future.wait([
        widget.api.fetchPendingStudents(),
        widget.api.fetchLeaves(),
      ]);
      if (!mounted) return;
      final pendingSt = results[0] as List<PendingStudentItem>;
      final leaves = results[1] as List<LeaveItem>;
      final awaitingReview = pendingSt.where((s) => s.approvalStatus == 'pending').length;
      final pendingLeaves = leaves.where((l) => l.status == 'pending').length;
      final total = awaitingReview + pendingLeaves;

      if (_lastPendingTotal >= 0 && total > _lastPendingTotal) {
        await NotificationService.instance.showPendingAlert(
          title: 'Antrean Baru di MonSI',
          body: '$awaitingReview pendaftaran mahasiswa & $pendingLeaves pengajuan izin menunggu.',
        );
      }
      _lastPendingTotal = total;
      setState(() {
        _pendingStudents = pendingSt;
        _leaves = leaves;
      });
    } catch (_) {
      // Silent ignore during background foreground polling
    }
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        widget.api.fetchDashboard(month: _calendarMonth),
        widget.api.fetchLiveLab(),
        widget.api.fetchStudents(),
        widget.api.fetchPendingStudents(),
        widget.api.fetchLeaves(),
        widget.api.fetchMilestones(),
        widget.api.fetchNotifications(),
      ]);

      if (!mounted) return;
      setState(() {
        _summary = results[0] as DashboardSummary;
        _liveSessions = results[1] as List<LiveSessionItem>;
        _students = results[2] as List<StudentItem>;
        _pendingStudents = results[3] as List<PendingStudentItem>;
        _leaves = results[4] as List<LeaveItem>;
        _milestones = results[5] as List<MilestoneItem>;
        _notifications = results[6] as List<NotificationItem>;
        final awaitingReview = _pendingStudents.where((s) => s.approvalStatus == 'pending').length;
        final pendingLeaves = _leaves.where((l) => l.status == 'pending').length;
        _lastPendingTotal = awaitingReview + pendingLeaves;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _decideStudent(PendingStudentItem st, String decision, {String? reason}) async {
    MonsiFeedback.tap();
    try {
      final msg = await widget.api.decideStudent(st.id, decision, reason: reason);
      if (!mounted) return;
      MonsiFeedback.success();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      MonsiFeedback.error();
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
    try {
      await widget.api.decideLeave(leave.id, decision);
      if (!mounted) return;
      MonsiFeedback.success();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(decision == 'approved' ? 'Izin disetujui.' : 'Izin ditolak.'),
        ),
      );
      await _loadAll();
    } catch (e) {
      if (!mounted) return;
      MonsiFeedback.error();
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

  void _openStudent(StudentItem student) {
    MonsiFeedback.tap();
    Navigator.of(context).push(
      _slideRoute(StudentDetailScreen(api: widget.api, student: student)),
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
    final titles = ['Pantauan Lab', 'Mahasiswa Bimbingan', 'Izin & Pencapaian', 'Notifikasi'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tab]),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(height: 1, color: MonsiColors.border),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: _loadAll,
          ),
          Padding(
            padding: EdgeInsets.only(right: 10),
            child: InkWell(
              onTap: _openProfile,
              borderRadius: BorderRadius.circular(999),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: MonsiColors.teal,
                child: Text(
                  _initials(widget.api.userName),
                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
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
                        _buildNotificationsTab(),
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
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events, color: MonsiColors.teal),
            label: 'Izin & Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_none),
            selectedIcon: Icon(Icons.notifications, color: MonsiColors.teal),
            label: 'Notif',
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
        title: Text(cell.dateLabel, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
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
                    final clock = (a.timeIn != null && a.timeOut != null) ? '${a.timeIn}–${a.timeOut}' : (a.timeIn ?? '');
                    return Container(
                      padding: EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: MonsiColors.canvas,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: MonsiColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: MonsiColors.ink)),
                                Text(
                                  '${a.nim}${clock.isNotEmpty ? ' • $clock' : ''}',
                                  style: TextStyle(fontSize: 11, color: MonsiColors.muted),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(a.duration, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MonsiColors.ink)),
                              Text('Fokus ${a.focus}%', style: TextStyle(fontSize: 10, color: MonsiColors.teal)),
                            ],
                          ),
                        ],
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
                      'Total ${cal.totalStudentDays} kunjungan bulan ini',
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
                bg = MonsiColors.teal;
                fg = Colors.white;
              } else if (cell.level == 2) {
                bg = Color(0xFF8AA323);
                fg = Colors.white;
              } else if (cell.level == 1) {
                bg = MonsiColors.primary;
                fg = MonsiColors.ink;
              } else {
                bg = cell.isWeekend ? MonsiColors.canvas : Colors.white;
                fg = MonsiColors.muted;
              }
              return InkWell(
                onTap: () => _showDaySummary(cell),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: cell.isToday ? MonsiColors.amber : MonsiColors.border,
                      width: cell.isToday ? 1.8 : 1,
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
                    child: _focalMetric('Online sekarang', '${s?.onlineNow ?? 0}', MonsiColors.mint),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _focalMetric('Total bimbingan', '${s?.totalStudents ?? 0}', Colors.white),
                  ),
                ],
              ),
              SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _focalMetric('Tuntas hari ini', '${s?.hadirPenuh ?? 0}', Colors.white),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _focalMetric(
                      'Menunggu setuju',
                      '$pendingTotal',
                      pendingTotal > 0 ? Color(0xFFFCD34D) : Colors.white,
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
                    if (st.isOnline) StatusPill.teal('Online') else StatusPill.slate(st.status.replaceAll('_', ' ')),
                  ],
                ),
                SizedBox(height: 3),
                Text(
                  '${st.nim}  |  ${st.stageLabel}  |  ${st.badgesCount} badge',
                  style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                ),
                SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6,
                    backgroundColor: MonsiColors.slateSoft,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      ratio >= 1.0 ? MonsiColors.teal : (ratio > 0 ? MonsiColors.amber : MonsiColors.crimson),
                    ),
                  ),
                ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Hari ini: ${formatMinutes(st.todayMinutes)} (Fokus ${st.focusScore}%)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MonsiColors.ink),
                    ),
                    Text(
                      st.hasLogbook ? 'Logbook ada' : 'Belum isi log',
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
        SizedBox(height: 20),
        Text(
          'Feed Pencapaian Lab Terbaru',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: MonsiColors.ink),
        ),
        SizedBox(height: 10),
        if (_milestones.isEmpty)
          SheetBox(
            child: Text('Belum ada pencapaian tercatat.', style: TextStyle(fontSize: 13, color: MonsiColors.muted)),
          )
        else
          ..._milestones.map((m) => Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: SheetBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(m.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ),
                          if (m.badge != null) StatusPill.teal(m.badge!),
                        ],
                      ),
                      SizedBox(height: 6),
                      Text(m.message, style: TextStyle(fontSize: 12, color: MonsiColors.muted)),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Widget _buildNotificationsTab() {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        if (_notifications.isEmpty)
          SheetBox(
            child: Text('Belum ada notifikasi.', style: TextStyle(fontSize: 13, color: MonsiColors.muted)),
          )
        else
          ..._notifications.map((n) => Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: SheetBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: MonsiColors.ink)),
                      SizedBox(height: 4),
                      Text(n.body, style: TextStyle(fontSize: 12, color: MonsiColors.muted)),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Widget _focalMetric(String label, String value, Color valueColor) {
    return Container(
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
  }
}
