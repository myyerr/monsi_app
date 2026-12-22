class DashboardSummary {
  final int minPresenceMinutes;
  final int minActiveMinutes;
  final int totalStudents;
  final int onlineNow;
  final int hadirPenuh;
  final int kurangJam;
  final int pendingLeaves;
  final int pendingStudents;

  DashboardSummary({
    required this.minPresenceMinutes,
    required this.minActiveMinutes,
    required this.totalStudents,
    required this.onlineNow,
    required this.hadirPenuh,
    required this.kurangJam,
    required this.pendingLeaves,
    required this.pendingStudents,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final rule = (json['rule'] as Map<String, dynamic>?) ?? {};
    final sum = (json['summary'] as Map<String, dynamic>?) ?? {};
    return DashboardSummary(
      minPresenceMinutes: (rule['min_presence_minutes'] as num?)?.toInt() ?? 360,
      minActiveMinutes: (rule['min_active_minutes'] as num?)?.toInt() ?? 180,
      totalStudents: (sum['total_students'] as num?)?.toInt() ?? 0,
      onlineNow: (sum['online_now'] as num?)?.toInt() ?? 0,
      hadirPenuh: (sum['hadir_penuh'] as num?)?.toInt() ?? 0,
      kurangJam: (sum['kurang_jam'] as num?)?.toInt() ?? 0,
      pendingLeaves: (sum['pending_leaves'] as num?)?.toInt() ?? 0,
      pendingStudents: (sum['pending_students'] as num?)?.toInt() ?? 0,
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
  final int badgesCount;
  final int badgePoints;
  final bool isOnline;
  final int todayMinutes;
  final int targetMinutes;
  final int focusScore;
  final String status;
  final String? dailyGoal;
  final bool hasLogbook;

  StudentItem({
    required this.id,
    required this.nim,
    required this.name,
    this.thesisTitle,
    required this.stageLabel,
    required this.badgesCount,
    required this.badgePoints,
    required this.isOnline,
    required this.todayMinutes,
    required this.targetMinutes,
    required this.focusScore,
    required this.status,
    this.dailyGoal,
    required this.hasLogbook,
  });

  factory StudentItem.fromJson(Map<String, dynamic> json) {
    return StudentItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nim: (json['nim'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      thesisTitle: json['thesis_title']?.toString(),
      stageLabel: (json['stage_label'] ?? '').toString(),
      badgesCount: (json['badges_count'] as num?)?.toInt() ?? 0,
      badgePoints: (json['badge_points'] as num?)?.toInt() ?? 0,
      isOnline: json['is_online'] == true,
      todayMinutes: (json['today_minutes'] as num?)?.toInt() ?? 0,
      targetMinutes: (json['target_minutes'] as num?)?.toInt() ?? 360,
      focusScore: (json['focus_score'] as num?)?.toInt() ?? 100,
      status: (json['status'] ?? 'tidak_hadir').toString(),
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

class DnsSummaryItem {
  final String domain;
  final String category;
  final int hitCount;

  DnsSummaryItem({
    required this.domain,
    required this.category,
    required this.hitCount,
  });

  factory DnsSummaryItem.fromJson(Map<String, dynamic> json) {
    return DnsSummaryItem(
      domain: (json['domain'] ?? '').toString(),
      category: (json['category'] ?? 'neutral').toString(),
      hitCount: (json['hit_count'] as num?)?.toInt() ?? 0,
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

  PendingStudentItem({
    required this.id,
    required this.nim,
    required this.name,
    required this.email,
    required this.prodi,
    required this.angkatan,
    this.thesisTitle,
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
  final String status;

  LeaveItem({
    required this.id,
    required this.studentName,
    required this.nim,
    required this.date,
    required this.type,
    required this.reason,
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

  NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: (json['type'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
