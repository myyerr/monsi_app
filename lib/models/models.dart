class DashboardSummary {
  final int minPresenceMinutes;
  final int minActiveMinutes;
  final int totalStudents;
  final int onlineNow;
  final int hadirPenuh;
  final int kurangJam;
  final int pendingLeaves;
  final int pendingStudents;
  final LabCalendarData? calendar;

  DashboardSummary({
    required this.minPresenceMinutes,
    required this.minActiveMinutes,
    required this.totalStudents,
    required this.onlineNow,
    required this.hadirPenuh,
    required this.kurangJam,
    required this.pendingLeaves,
    required this.pendingStudents,
    this.calendar,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final rule = (json['rule'] as Map<String, dynamic>?) ?? {};
    final sum = (json['summary'] as Map<String, dynamic>?) ?? {};
    final calRaw = json['calendar'];
    return DashboardSummary(
      minPresenceMinutes: (rule['min_presence_minutes'] as num?)?.toInt() ?? 360,
      minActiveMinutes: (rule['min_active_minutes'] as num?)?.toInt() ?? 180,
      totalStudents: (sum['total_students'] as num?)?.toInt() ?? 0,
      onlineNow: (sum['online_now'] as num?)?.toInt() ?? 0,
      hadirPenuh: (sum['hadir_penuh'] as num?)?.toInt() ?? 0,
      kurangJam: (sum['kurang_jam'] as num?)?.toInt() ?? 0,
      pendingLeaves: (sum['pending_leaves'] as num?)?.toInt() ?? 0,
      pendingStudents: (sum['pending_students'] as num?)?.toInt() ?? 0,
      calendar: calRaw is Map<String, dynamic> ? LabCalendarData.fromJson(calRaw) : null,
    );
  }
}

class LabCalendarAttendee {
  final int studentId;
  final String name;
  final String nim;
  final int minutes;
  final String duration;
  final String? timeIn;
  final String? timeOut;
  final int focus;
  final String status;
  final List<DnsSummaryItem> domains;

  LabCalendarAttendee({
    required this.studentId,
    required this.name,
    required this.nim,
    required this.minutes,
    required this.duration,
    this.timeIn,
    this.timeOut,
    required this.focus,
    required this.status,
    required this.domains,
  });

  factory LabCalendarAttendee.fromJson(Map<String, dynamic> json) {
    final rawDom = (json['domains'] as List<dynamic>?) ?? [];
    return LabCalendarAttendee(
      studentId: (json['student_id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '-').toString(),
      nim: (json['nim'] ?? '-').toString(),
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      duration: (json['duration'] ?? '0m').toString(),
      timeIn: json['in']?.toString(),
      timeOut: json['out']?.toString(),
      focus: (json['focus'] as num?)?.toInt() ?? 100,
      status: (json['status'] ?? 'kurang_jam').toString(),
      domains: rawDom
          .map((e) => DnsSummaryItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LabCalendarCell {
  final String date;
  final String dateLabel;
  final int day;
  final int count;
  final int level;
  final bool isToday;
  final bool isWeekend;
  final List<LabCalendarAttendee> attendees;

  LabCalendarCell({
    required this.date,
    required this.dateLabel,
    required this.day,
    required this.count,
    required this.level,
    required this.isToday,
    required this.isWeekend,
    required this.attendees,
  });

  factory LabCalendarCell.fromJson(Map<String, dynamic> json) {
    final rawAtt = (json['attendees'] as List<dynamic>?) ?? [];
    return LabCalendarCell(
      date: (json['date'] ?? '').toString(),
      dateLabel: (json['date_label'] ?? json['date'] ?? '').toString(),
      day: (json['day'] as num?)?.toInt() ?? 0,
      count: (json['count'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 0,
      isToday: json['is_today'] == true,
      isWeekend: json['is_weekend'] == true,
      attendees: rawAtt
          .map((e) => LabCalendarAttendee.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LabCalendarData {
  final String month;
  final String monthLabel;
  final String prevMonth;
  final String nextMonth;
  final int totalStudentDays;
  final List<LabCalendarCell?> cells;

  LabCalendarData({
    required this.month,
    required this.monthLabel,
    required this.prevMonth,
    required this.nextMonth,
    required this.totalStudentDays,
    required this.cells,
  });

  factory LabCalendarData.fromJson(Map<String, dynamic> json) {
    final rawCells = (json['cells'] as List<dynamic>?) ?? [];
    return LabCalendarData(
      month: (json['month'] ?? '').toString(),
      monthLabel: (json['month_label'] ?? '').toString(),
      prevMonth: (json['prev_month'] ?? '').toString(),
      nextMonth: (json['next_month'] ?? '').toString(),
      totalStudentDays: (json['total_student_days'] as num?)?.toInt() ?? 0,
      cells: rawCells
          .map((e) => e is Map<String, dynamic> ? LabCalendarCell.fromJson(e) : null)
          .toList(),
    );
  }
}

class LineChartPoint {
  final String label;
  final String date;
  final double hours;

  LineChartPoint({
    required this.label,
    required this.date,
    required this.hours,
  });

  factory LineChartPoint.fromJson(Map<String, dynamic> json) {
    return LineChartPoint(
      label: (json['label'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      hours: (json['hours'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class LineChartDataModel {
  final String range;
  final String rangeLabel;
  final double maxHours;
  final double totalHours;
  final List<LineChartPoint> points;

  LineChartDataModel({
    required this.range,
    required this.rangeLabel,
    required this.maxHours,
    required this.totalHours,
    required this.points,
  });

  factory LineChartDataModel.fromJson(Map<String, dynamic> json) {
    final raw = (json['points'] as List<dynamic>?) ?? [];
    return LineChartDataModel(
      range: (json['range'] ?? 'month').toString(),
      rangeLabel: (json['range_label'] ?? 'Bulan ini').toString(),
      maxHours: (json['max_hours'] as num?)?.toDouble() ?? 1.0,
      totalHours: (json['total_hours'] as num?)?.toDouble() ?? 0.0,
      points: raw.map((e) => LineChartPoint.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

class LiveSessionItem {
  final int studentId;
  final String nim;
  final String name;
  final String? framedIp;
  final int todayTotalMinutes;
  final int focusScore;
  final String? dailyGoal;

  LiveSessionItem({
    required this.studentId,
    required this.nim,
    required this.name,
    this.framedIp,
    required this.todayTotalMinutes,
    required this.focusScore,
    this.dailyGoal,
  });

  factory LiveSessionItem.fromJson(Map<String, dynamic> json) {
    return LiveSessionItem(
      studentId: (json['student_id'] as num?)?.toInt() ?? 0,
      nim: (json['nim'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      framedIp: json['framed_ip']?.toString(),
      todayTotalMinutes: (json['today_total_minutes'] as num?)?.toInt() ?? 0,
      focusScore: (json['focus_score'] as num?)?.toInt() ?? 100,
      dailyGoal: json['daily_goal']?.toString(),
    );
  }
}

class StudentItem {
  final int id;
  final String nim;
  final String name;
  final String? thesisTitle;
  final String stageLabel;
  final String academicStatus;
  final String academicStatusLabel;
  final int badgesCount;
  final int badgePoints;
  final bool isOnline;
  final int todayMinutes;
  final int targetMinutes;
  final int focusScore;
  final String status;
  final String? todayLeaveType;
  final String? todayLeaveLabel;
  final String? todayLeaveReason;
  final String? dailyGoal;
  final bool hasLogbook;

  StudentItem({
    required this.id,
    required this.nim,
    required this.name,
    this.thesisTitle,
    required this.stageLabel,
    this.academicStatus = 'aktif',
    this.academicStatusLabel = 'Aktif',
    required this.badgesCount,
    required this.badgePoints,
    required this.isOnline,
    required this.todayMinutes,
    required this.targetMinutes,
    required this.focusScore,
    required this.status,
    this.todayLeaveType,
    this.todayLeaveLabel,
    this.todayLeaveReason,
    this.dailyGoal,
    required this.hasLogbook,
  });

  bool get isCuti => academicStatus == 'cuti';
  bool get hasTodayLeave => todayLeaveLabel != null && todayLeaveLabel!.isNotEmpty;

  factory StudentItem.fromJson(Map<String, dynamic> json) {
    return StudentItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nim: (json['nim'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      thesisTitle: json['thesis_title']?.toString(),
      stageLabel: (json['stage_label'] ?? '').toString(),
      academicStatus: (json['academic_status'] ?? 'aktif').toString(),
      academicStatusLabel: (json['academic_status_label'] ?? 'Aktif').toString(),
      badgesCount: (json['badges_count'] as num?)?.toInt() ?? 0,
      badgePoints: (json['badge_points'] as num?)?.toInt() ?? 0,
      isOnline: json['is_online'] == true,
      todayMinutes: (json['today_minutes'] as num?)?.toInt() ?? 0,
      targetMinutes: (json['target_minutes'] as num?)?.toInt() ?? 360,
      focusScore: (json['focus_score'] as num?)?.toInt() ?? 100,
      status: (json['status'] ?? 'tidak_hadir').toString(),
      todayLeaveType: json['today_leave_type']?.toString(),
      todayLeaveLabel: json['today_leave_label']?.toString(),
      todayLeaveReason: json['today_leave_reason']?.toString(),
      dailyGoal: json['daily_goal']?.toString(),
      hasLogbook: json['has_logbook'] == true,
    );
  }
}

class AttendanceHistoryItem {
  final int id;
  final String date;
  final int totalPresenceMinutes;
  final int focusScore;
  final String status;
  final String? dailyGoal;
  final String? logbookSummary;
  final String? evidenceLink;
  final List<SupervisorNoteItem> notes;

  AttendanceHistoryItem({
    required this.id,
    required this.date,
    required this.totalPresenceMinutes,
    required this.focusScore,
    required this.status,
    this.dailyGoal,
    this.logbookSummary,
    this.evidenceLink,
    required this.notes,
  });

  factory AttendanceHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawNotes = (json['notes'] as List<dynamic>?) ?? [];
    return AttendanceHistoryItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      date: (json['date'] ?? '').toString(),
      totalPresenceMinutes: (json['total_presence_minutes'] as num?)?.toInt() ?? 0,
      focusScore: (json['focus_score'] as num?)?.toInt() ?? 100,
      status: (json['status'] ?? '').toString(),
      dailyGoal: json['daily_goal']?.toString(),
      logbookSummary: json['logbook_summary']?.toString(),
      evidenceLink: json['evidence_link']?.toString(),
      notes: rawNotes
          .map((e) => SupervisorNoteItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SupervisorNoteItem {
  final int id;
  final String supervisor;
  final String note;

  SupervisorNoteItem({
    required this.id,
    required this.supervisor,
    required this.note,
  });

  factory SupervisorNoteItem.fromJson(Map<String, dynamic> json) {
    return SupervisorNoteItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      supervisor: (json['supervisor'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
    );
  }
}

class ThesisStageItem {
  final String key;
  final String label;
  final bool isReached;
  final bool isCurrent;

  ThesisStageItem({
    required this.key,
    required this.label,
    required this.isReached,
    required this.isCurrent,
  });

  factory ThesisStageItem.fromJson(Map<String, dynamic> json) {
    return ThesisStageItem(
      key: (json['key'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      isReached: json['is_reached'] == true,
      isCurrent: json['is_current'] == true,
    );
  }
}

class DnsSummaryItem {
  final String domain;
  final String category;
  final int hitCount;
  final String? lastSeenTime;
  final bool isPrimary;

  DnsSummaryItem({
    required this.domain,
    required this.category,
    required this.hitCount,
    this.lastSeenTime,
    this.isPrimary = true,
  });

  factory DnsSummaryItem.fromJson(Map<String, dynamic> json) {
    return DnsSummaryItem(
      domain: (json['domain'] ?? '').toString(),
      category: (json['category'] ?? 'neutral').toString(),
      hitCount: (json['hit_count'] as num?)?.toInt() ?? 0,
      lastSeenTime: json['last_seen_time']?.toString(),
      isPrimary: json['is_primary'] != false,
    );
  }
}

class PendingStudentItem {
  final int id;
  final String nim;
  final String name;
  final String email;
  final String prodi;
  final int angkatan;
  final String? thesisTitle;
  final String approvalStatus;

  PendingStudentItem({
    required this.id,
    required this.nim,
    required this.name,
    required this.email,
    required this.prodi,
    required this.angkatan,
    this.thesisTitle,
    this.approvalStatus = 'pending',
  });

  factory PendingStudentItem.fromJson(Map<String, dynamic> json) {
    return PendingStudentItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nim: (json['nim'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      prodi: (json['prodi'] ?? '').toString(),
      angkatan: (json['angkatan'] as num?)?.toInt() ?? 2022,
      thesisTitle: json['thesis_title']?.toString(),
      approvalStatus: (json['approval_status'] ?? 'pending').toString(),
    );
  }
}

class LeaveItem {
  final int id;
  final String studentName;
  final String nim;
  final String date;
  final String type;
  final String reason;
  final String? attachmentUrl;
  final String status;

  LeaveItem({
    required this.id,
    required this.studentName,
    required this.nim,
    required this.date,
    required this.type,
    required this.reason,
    this.attachmentUrl,
    required this.status,
  });

  factory LeaveItem.fromJson(Map<String, dynamic> json) {
    return LeaveItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      studentName: (json['student_name'] ?? '').toString(),
      nim: (json['nim'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      attachmentUrl: json['attachment_url']?.toString(),
      status: (json['status'] ?? 'pending').toString(),
    );
  }
}

class MilestoneItem {
  final int id;
  final String studentName;
  final String nim;
  final String title;
  final String message;
  final String? badge;
  final int cheersCount;

  MilestoneItem({
    required this.id,
    required this.studentName,
    required this.nim,
    required this.title,
    required this.message,
    this.badge,
    required this.cheersCount,
  });

  factory MilestoneItem.fromJson(Map<String, dynamic> json) {
    return MilestoneItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      studentName: (json['student_name'] ?? '').toString(),
      nim: (json['nim'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      badge: json['badge']?.toString(),
      cheersCount: (json['cheers_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class NotificationItem {
  final int id;
  final String type;
  final String title;
  final String body;
  final String createdAt;
  final bool isRead;

  NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.isRead = false,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: (json['type'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
      isRead: json['read_at'] != null,
    );
  }
}

class DosenProfile {
  final String name;
  final String email;
  final String role;
  final String? nidn;
  final String? department;
  final String? phone;

  DosenProfile({
    required this.name,
    required this.email,
    required this.role,
    this.nidn,
    this.department,
    this.phone,
  });

  factory DosenProfile.fromJson(Map<String, dynamic> json) {
    return DosenProfile(
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'dosen').toString(),
      nidn: json['nidn']?.toString(),
      department: json['department']?.toString(),
      phone: json['phone']?.toString(),
    );
  }
}

class ReportRowItem {
  final int id;
  final String nim;
  final String name;
  final String academicStatus;
  final String stageLabel;
  final int presentDays;
  final int fullDays;
  final int leaveDays;
  final String leaveDetail;
  final int totalMinutes;
  final double totalHours;
  final int avgFocus;
  final double progressActual;
  final double progressExpected;
  final bool isBehind;

  ReportRowItem({
    required this.id,
    required this.nim,
    required this.name,
    required this.academicStatus,
    required this.stageLabel,
    required this.presentDays,
    required this.fullDays,
    this.leaveDays = 0,
    this.leaveDetail = '',
    required this.totalMinutes,
    required this.totalHours,
    required this.avgFocus,
    required this.progressActual,
    required this.progressExpected,
    required this.isBehind,
  });

  bool get hasActivity => totalMinutes > 0 || totalHours > 0 || presentDays > 0;

  String get durationLabel {
    if (totalHours > 0) return '${totalHours}j';
    if (totalMinutes > 0) return '${totalMinutes}m';
    return '0j';
  }

  factory ReportRowItem.fromJson(Map<String, dynamic> json) {
    final hours = (json['total_hours'] as num?)?.toDouble() ?? 0;
    final mins = (json['total_minutes'] as num?)?.toInt() ?? (hours * 60).round();
    return ReportRowItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nim: (json['nim'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      academicStatus: (json['academic_status'] ?? 'Aktif').toString(),
      stageLabel: (json['stage_label'] ?? '').toString(),
      presentDays: (json['present_days'] as num?)?.toInt() ?? 0,
      fullDays: (json['full_days'] as num?)?.toInt() ?? 0,
      leaveDays: (json['leave_days'] as num?)?.toInt() ?? 0,
      leaveDetail: (json['leave_detail'] ?? '').toString(),
      totalMinutes: mins,
      totalHours: hours,
      avgFocus: (json['avg_focus'] as num?)?.toInt() ?? 0,
      progressActual: (json['progress_actual'] as num?)?.toDouble() ?? 0,
      progressExpected: (json['progress_expected'] as num?)?.toDouble() ?? 0,
      isBehind: json['is_behind'] == true,
    );
  }
}

class ReportResponseModel {
  final String preset;
  final String rangeLabel;
  final String periodText;
  final int totalStudents;
  final int behindCount;
  final double totalHours;
  final List<ReportRowItem> rows;

  ReportResponseModel({
    required this.preset,
    required this.rangeLabel,
    required this.periodText,
    required this.totalStudents,
    required this.behindCount,
    required this.totalHours,
    required this.rows,
  });

  factory ReportResponseModel.fromJson(Map<String, dynamic> json) {
    final sum = (json['summary'] as Map<String, dynamic>?) ?? {};
    final list = (json['rows'] as List<dynamic>?) ?? [];
    return ReportResponseModel(
      preset: (json['preset'] ?? 'month').toString(),
      rangeLabel: (json['range_label'] ?? 'Bulan ini').toString(),
      periodText: (json['period_text'] ?? '').toString(),
      totalStudents: (sum['total_students'] as num?)?.toInt() ?? 0,
      behindCount: (sum['behind_count'] as num?)?.toInt() ?? 0,
      totalHours: (sum['total_hours'] as num?)?.toDouble() ?? 0,
      rows: list.map((e) => ReportRowItem.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}
