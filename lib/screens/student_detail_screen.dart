import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../theme.dart';

class StudentDetailScreen extends StatefulWidget {
  final ApiService api;
  final StudentItem student;
  final String? initialDnsDate;

  const StudentDetailScreen({
    super.key,
    required this.api,
    required this.student,
    this.initialDnsDate,
  });

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  bool _loading = true;
  String? _error;
  String _range = 'month';
  String? _dnsDate;
  String _dnsDateLabel = 'Hari Ini';
  bool _dnsPrimaryOnly = true;
  bool _updatingStage = false;
  bool _updatingStatus = false;
  bool _openStage = false;
  bool _openChart = false;
  bool _openHistory = false;
  bool _openDns = false;
  String _currentStageLabel = '';
  String _academicStatus = 'aktif';
  String _academicStatusLabel = 'Aktif';
  String? _todayLeaveLabel;
  String? _todayLeaveReason;
  double _progressActual = 0;
  List<ThesisStageItem> _stages = [];
  final ScrollController _dnsScrollCtrl = ScrollController();
  List<AttendanceHistoryItem> _attendances = [];
  List<DnsSummaryItem> _dns = [];
  LineChartDataModel? _lineChart;

  @override
  void initState() {
    super.initState();
    _dnsDate = widget.initialDnsDate;
    _openDns = widget.initialDnsDate != null && widget.initialDnsDate!.isNotEmpty;
    _currentStageLabel = widget.student.stageLabel;
    _academicStatus = widget.student.academicStatus;
    _academicStatusLabel = widget.student.academicStatusLabel;
    _todayLeaveLabel = widget.student.todayLeaveLabel;
    _todayLeaveReason = widget.student.todayLeaveReason;
    _load();
  }

  @override
  void dispose() {
    _dnsScrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await widget.api.fetchStudentHistory(
        widget.student.id,
        range: _range,
        dnsDate: _dnsDate,
      );
      if (!mounted) return;
      setState(() {
        _attendances = res.attendances;
        _dns = res.dns;
        _lineChart = res.lineChart;
        _dnsDateLabel = res.dnsDateLabel;
        if (res.stageLabel.isNotEmpty) _currentStageLabel = res.stageLabel;
        _academicStatus = res.academicStatus;
        _academicStatusLabel = res.academicStatusLabel;
        _todayLeaveLabel = res.todayLeaveLabel;
        _todayLeaveReason = res.todayLeaveReason;
        _progressActual = res.progressActual;
        _stages = res.stages;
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

  Future<void> _pickDnsDate() async {
    final now = DateTime.now();
    final initial = (_dnsDate != null && _dnsDate!.isNotEmpty)
        ? (DateTime.tryParse(_dnsDate!) ?? now)
        : now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: now.subtract(Duration(days: 180)),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    final formatted =
        '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    setState(() => _dnsDate = formatted);
    await _load();
  }

  Future<void> _openStatusPickerSheet() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: MonsiColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Ubah Status Mahasiswa',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: MonsiColors.ink),
              ),
              SizedBox(height: 4),
              Text(
                'Pilih status untuk ${widget.student.name}.',
                style: TextStyle(fontSize: 12, color: MonsiColors.muted),
              ),
              SizedBox(height: 14),
              for (final opt in const [
                ('aktif', 'Aktif', 'Sedang bimbingan skripsi & Wi-Fi lab aktif'),
                ('cuti', 'Cuti', 'Tetap di daftar bimbingan (label Cuti), Wi-Fi nonaktif sementara'),
                ('lulus', 'Lulus', 'Hapus dari bimbingan aktif & matikan Wi-Fi (data tetap aman di Admin)'),
              ])
                Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => Navigator.pop(ctx, opt.$1),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _academicStatus == opt.$1 ? MonsiColors.tealSoft : MonsiColors.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _academicStatus == opt.$1 ? MonsiColors.border : MonsiColors.borderSoft,
                          width: _academicStatus == opt.$1 ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(opt.$2, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: MonsiColors.ink)),
                                SizedBox(height: 2),
                                Text(opt.$3, style: TextStyle(fontSize: 11, color: MonsiColors.muted)),
                              ],
                            ),
                          ),
                          if (_academicStatus == opt.$1)
                            Icon(Icons.check_circle, size: 18, color: MonsiColors.teal),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) {
      await _selectAcademicStatus(chosen);
    }
  }

  Future<void> _selectAcademicStatus(String targetStatus) async {
    if (_updatingStatus || _academicStatus == targetStatus) return;

    if (targetStatus == 'lulus') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: MonsiColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: MonsiColors.border, width: 1.5),
          ),
          title: Text('Konfirmasi Status Lulus', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          content: Text(
            'Jika status ${widget.student.name} diubah ke Lulus, mahasiswa ini akan otomatis dihapus dari daftar bimbingan dan laporan Anda serta akses Wi-Fi lab dinonaktifkan.\n\nSeluruh data dan riwayat tetap tersimpan dan masih dapat dilihat di web Admin.',
            style: TextStyle(fontSize: 13, color: MonsiColors.muted, height: 1.4),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Batal')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Ya, Tandai Lulus'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }

    MonsiFeedback.tap();
    final prevStatus = _academicStatus;
    final prevLabel = _academicStatusLabel;
    final labelMap = {'aktif': 'Aktif', 'cuti': 'Cuti', 'lulus': 'Lulus'};

    setState(() {
      _updatingStatus = true;
      _academicStatus = targetStatus;
      _academicStatusLabel = labelMap[targetStatus] ?? targetStatus;
    });

    try {
      final res = await widget.api.updateStudentAcademicStatus(widget.student.id, targetStatus);
      if (!mounted) return;
      MonsiFeedback.success();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
      if (res.removedFromActive) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _academicStatus = res.academicStatus;
        _academicStatusLabel = res.academicStatusLabel;
      });
    } catch (e) {
      if (!mounted) return;
      MonsiFeedback.error();
      setState(() {
        _academicStatus = prevStatus;
        _academicStatusLabel = prevLabel;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  Future<void> _selectStage(ThesisStageItem target) async {
    if (_updatingStage || target.isCurrent) return;
    MonsiFeedback.tap();
    final previousStages = List<ThesisStageItem>.from(_stages);
    final previousLabel = _currentStageLabel;
    final previousPct = _progressActual;
    final targetIdx = _stages.indexWhere((s) => s.key == target.key);

    // Instant optimistic update
    setState(() {
      _updatingStage = true;
      _currentStageLabel = target.label;
      if (targetIdx >= 0 && _stages.isNotEmpty) {
        _progressActual = ((targetIdx + 1) / _stages.length) * 100.0;
        _stages = [
          for (var i = 0; i < _stages.length; i++)
            ThesisStageItem(
              key: _stages[i].key,
              label: _stages[i].label,
              isReached: i <= targetIdx,
              isCurrent: i == targetIdx,
            ),
        ];
      }
    });

    try {
      final res = await widget.api.updateStudentStage(widget.student.id, target.key);
      if (!mounted) return;
      MonsiFeedback.success();
      setState(() {
        _currentStageLabel = res.stageLabel;
        _progressActual = res.progressActual;
        _stages = res.stages;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
    } catch (e) {
      if (!mounted) return;
      MonsiFeedback.error();
      setState(() {
        _stages = previousStages;
        _currentStageLabel = previousLabel;
        _progressActual = previousPct;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _updatingStage = false);
    }
  }

  Future<void> _changeRange(String range) async {
    if (_range == range) return;
    setState(() => _range = range);
    await _load();
  }

  Future<void> _showAddNoteDialog(AttendanceHistoryItem item) async {
    final controller = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Catatan Bimbingan (${item.date})', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(hintText: 'Tulis arahan atau masukan...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Batal')),
          FilledButton(
            onPressed: () async {
              if (controller.text.trim().isEmpty) return;
              try {
                await widget.api.sendNote(item.id, controller.text);
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
            child: Text('Kirim'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (sent == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Catatan bimbingan terkirim.')));
      _load();
    }
  }

  Widget _buildCollapsibleCard({
    required String title,
    required String subtitle,
    Widget? badge,
    required bool expanded,
    required VoidCallback onToggle,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: MonsiColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MonsiColors.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () {
              MonsiFeedback.tap();
              onToggle();
            },
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: MonsiColors.ink),
                        ),
                        SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(fontSize: 11, color: MonsiColors.muted),
                        ),
                      ],
                    ),
                  ),
                  if (badge != null) ...[
                    badge,
                    SizedBox(width: 6),
                  ],
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0.0,
                    duration: Duration(milliseconds: 180),
                    child: Icon(Icons.keyboard_arrow_down, size: 20, color: MonsiColors.muted),
                  ),
                ],
              ),
            ),
          ),
          if (expanded) ...[
            Divider(height: 1, color: MonsiColors.borderSoft),
            Padding(
              padding: EdgeInsets.all(14),
              child: child,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTodayTargetCard(StudentItem st) {
    final now = DateTime.now();
    final todayKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    AttendanceHistoryItem? foundToday;
    for (final a in _attendances) {
      if (a.date == todayKey) {
        foundToday = a;
        break;
      }
    }
    final todayAtt = foundToday;
    final goalText = (todayAtt?.dailyGoal?.trim().isNotEmpty == true)
        ? todayAtt!.dailyGoal!.trim()
        : (st.dailyGoal?.trim().isNotEmpty == true ? st.dailyGoal!.trim() : null);
    final logbookText = todayAtt?.logbookSummary?.trim().isNotEmpty == true ? todayAtt!.logbookSummary!.trim() : null;
    final mins = todayAtt?.totalPresenceMinutes ?? st.todayMinutes;
    final focus = todayAtt != null ? todayAtt.focusScore : st.focusScore;

    return SheetBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Target & Progres Hari Ini',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: MonsiColors.ink),
              ),
              (_todayLeaveLabel != null && _todayLeaveLabel!.isNotEmpty)
                  ? StatusPill.amber(_todayLeaveLabel!)
                  : (mins > 0
                      ? StatusPill.teal('${formatMinutes(mins)} • Fokus $focus%')
                      : StatusPill.slate('Belum hadir')),
            ],
          ),
          if (_todayLeaveLabel != null && _todayLeaveLabel!.isNotEmpty) ...[
            SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: MonsiColors.amberSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: MonsiColors.primary.withValues(alpha: 0.45)),
              ),
              child: Text(
                'Bebas wajib lab hari ini${(_todayLeaveReason != null && _todayLeaveReason!.isNotEmpty) ? ': $_todayLeaveReason' : ''}',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: MonsiColors.amber),
              ),
            ),
          ],
          SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: MonsiColors.canvas,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: MonsiColors.borderSoft),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Target hari ini', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: MonsiColors.muted)),
                SizedBox(height: 3),
                Text(
                  goalText ?? 'Mahasiswa belum mengisi target hari ini.',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: goalText != null ? FontWeight.w700 : FontWeight.w500,
                    color: goalText != null ? MonsiColors.ink : MonsiColors.muted,
                  ),
                ),
                if (logbookText != null) ...[
                  SizedBox(height: 8),
                  Text('Catatan logbook', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: MonsiColors.muted)),
                  SizedBox(height: 2),
                  Text(logbookText, style: TextStyle(fontSize: 12, color: MonsiColors.ink)),
                ],
              ],
            ),
          ),
          if (todayAtt != null) ...[
            SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size(0, 30),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _showAddNoteDialog(todayAtt),
                child: Text('Beri catatan hari ini', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLineChartContent(LineChartDataModel chart) {
    const ranges = [
      ('week', 'Minggu ini'),
      ('month', 'Bulan ini'),
      ('90d', '3 Bulan'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          children: ranges.map((r) {
            final active = _range == r.$1;
            return ChoiceChip(
              label: Text(r.$2, style: TextStyle(fontSize: 11, color: active ? Colors.white : MonsiColors.ink)),
              selected: active,
              selectedColor: MonsiColors.teal,
              backgroundColor: MonsiColors.canvas,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => _changeRange(r.$1),
            );
          }).toList(),
        ),
        SizedBox(height: 12),
        SizedBox(
          height: 140,
          width: double.infinity,
          child: CustomPaint(
            painter: _HoursLinePainter(chart: chart),
          ),
        ),
        if (chart.points.isNotEmpty) ...[
          SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(chart.points.first.label, style: TextStyle(fontSize: 10, color: MonsiColors.muted)),
              if (chart.points.length > 2)
                Text(chart.points[chart.points.length ~/ 2].label, style: TextStyle(fontSize: 10, color: MonsiColors.muted)),
              Text(chart.points.last.label, style: TextStyle(fontSize: 10, color: MonsiColors.muted)),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.student;
    return Scaffold(
      appBar: AppBar(
        title: Text('Detail Mahasiswa'),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(height: 1, color: MonsiColors.border),
        ),
      ),
      body: _loading && _attendances.isEmpty
          ? Center(child: CircularProgressIndicator(color: MonsiColors.teal))
          : _error != null && _attendances.isEmpty
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: SheetBox(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Gagal memuat detail mahasiswa',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: MonsiColors.ink),
                          ),
                          SizedBox(height: 6),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                          ),
                          SizedBox(height: 14),
                          FilledButton(onPressed: _load, child: Text('Coba Lagi')),
                        ],
                      ),
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: MonsiColors.teal,
                  onRefresh: _load,
                  child: ListView(
                    padding: EdgeInsets.all(16),
                    children: [
                      FocalBox(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              st.name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.2,
                              ),
                            ),
                            SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(st.nim, style: TextStyle(fontWeight: FontWeight.w700, color: MonsiColors.mint)),
                                InkWell(
                                  onTap: _updatingStatus ? null : _openStatusPickerSheet,
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _academicStatus == 'cuti'
                                          ? MonsiColors.amber.withValues(alpha: 0.35)
                                          : Colors.white.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'Status: $_academicStatusLabel',
                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                                        ),
                                        SizedBox(width: 4),
                                        Icon(Icons.edit_outlined, size: 12, color: MonsiColors.mint),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (st.thesisTitle != null && st.thesisTitle!.isNotEmpty) ...[
                              SizedBox(height: 10),
                              Text(st.thesisTitle!, style: TextStyle(fontSize: 13, color: Colors.white, height: 1.4)),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(height: 12),
                      _buildTodayTargetCard(st),
                      if (_stages.isNotEmpty) ...[
                        SizedBox(height: 12),
                        _buildCollapsibleCard(
                          title: 'Tahap & Status Mahasiswa',
                          subtitle: '${_currentStageLabel.isNotEmpty ? _currentStageLabel : st.stageLabel} • Status $_academicStatusLabel',
                          badge: _academicStatus == 'cuti'
                              ? StatusPill.amber('Cuti')
                              : StatusPill.teal('${_progressActual.toStringAsFixed(0)}%'),
                          expanded: _openStage,
                          onToggle: () => setState(() => _openStage = !_openStage),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tahap Skripsi (ketuk untuk ubah)',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: MonsiColors.ink),
                              ),
                              SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (var i = 0; i < _stages.length; i++)
                                    ChoiceChip(
                                      label: Text(
                                        '${i + 1}. ${_stages[i].label}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: _stages[i].isCurrent || _stages[i].isReached
                                              ? MonsiColors.ink
                                              : MonsiColors.muted,
                                        ),
                                      ),
                                      selected: _stages[i].isCurrent,
                                      selectedColor: MonsiColors.primary,
                                      backgroundColor: _stages[i].isReached ? MonsiColors.tealSoft : MonsiColors.canvas,
                                      side: BorderSide(
                                        color: _stages[i].isCurrent
                                            ? MonsiColors.border
                                            : (_stages[i].isReached ? MonsiColors.teal : MonsiColors.borderSoft),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      onSelected: _updatingStage ? null : (_) => _selectStage(_stages[i]),
                                    ),
                                ],
                              ),
                              SizedBox(height: 14),
                              Divider(height: 1, color: MonsiColors.borderSoft),
                              SizedBox(height: 12),
                              Text(
                                'Status Mahasiswa',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: MonsiColors.ink),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Cuti menonaktifkan Wi-Fi sementara. Lulus otomatis mengeluarkan dari bimbingan aktif.',
                                style: TextStyle(fontSize: 10, color: MonsiColors.muted),
                              ),
                              SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final item in const [
                                    ('aktif', 'Aktif'),
                                    ('cuti', 'Cuti'),
                                    ('lulus', 'Lulus'),
                                  ])
                                    ChoiceChip(
                                      label: Text(
                                        item.$2,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: _academicStatus == item.$1 ? MonsiColors.ink : MonsiColors.muted,
                                        ),
                                      ),
                                      selected: _academicStatus == item.$1,
                                      selectedColor: item.$1 == 'cuti' ? MonsiColors.amberSoft : MonsiColors.primary,
                                      backgroundColor: MonsiColors.canvas,
                                      side: BorderSide(
                                        color: _academicStatus == item.$1 ? MonsiColors.border : MonsiColors.borderSoft,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      onSelected: _updatingStatus ? null : (_) => _selectAcademicStatus(item.$1),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_lineChart != null) ...[
                        SizedBox(height: 12),
                        _buildCollapsibleCard(
                          title: 'Grafik Kehadiran (${_lineChart!.rangeLabel})',
                          subtitle: 'Total ${_lineChart!.totalHours} jam • Puncak ${_lineChart!.maxHours} jam',
                          expanded: _openChart,
                          onToggle: () => setState(() => _openChart = !_openChart),
                          child: _buildLineChartContent(_lineChart!),
                        ),
                      ],
                      SizedBox(height: 12),
                      _buildCollapsibleCard(
                        title: 'Riwayat Kehadiran & Logbook',
                        subtitle: '${_attendances.length} hari tercatat',
                        badge: StatusPill.slate('${_attendances.length}'),
                        expanded: _openHistory,
                        onToggle: () => setState(() => _openHistory = !_openHistory),
                        child: _attendances.isEmpty
                            ? Text(
                                'Belum ada riwayat kehadiran tercatat.',
                                style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                              )
                            : Column(
                                children: _attendances.map((att) => Container(
                                      margin: EdgeInsets.only(bottom: 10),
                                      padding: EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: MonsiColors.canvas,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(color: MonsiColors.borderSoft),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(att.date, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                              Row(
                                                children: [
                                                  Text(
                                                    '${formatMinutes(att.totalPresenceMinutes)}  ',
                                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                                  ),
                                                  StatusPill.teal('Fokus ${att.focusScore}%'),
                                                ],
                                              ),
                                            ],
                                          ),
                                          if (att.dailyGoal != null && att.dailyGoal!.isNotEmpty) ...[
                                            SizedBox(height: 6),
                                            Text('Target: ${att.dailyGoal}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                          ],
                                          SizedBox(height: 4),
                                          Text(
                                            att.logbookSummary ?? 'Belum mengisi catatan progres.',
                                            style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                                          ),
                                          if (att.notes.isNotEmpty) ...[
                                            SizedBox(height: 8),
                                            ...att.notes.map((n) => Container(
                                                  width: double.infinity,
                                                  margin: EdgeInsets.only(bottom: 6),
                                                  padding: EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: MonsiColors.tealSoft,
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    '${n.supervisor}: ${n.note}',
                                                    style: TextStyle(fontSize: 12, color: MonsiColors.ink),
                                                  ),
                                                )),
                                          ],
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: TextButton(
                                              style: TextButton.styleFrom(
                                                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                minimumSize: Size(0, 30),
                                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                              ),
                                              onPressed: () => _showAddNoteDialog(att),
                                              child: Text('Beri catatan bimbingan', style: TextStyle(fontSize: 11)),
                                            ),
                                          ),
                                        ],
                                      ),
                                    )).toList(),
                              ),
                      ),
                      SizedBox(height: 12),
                      Builder(
                        builder: (_) {
                          final visibleDns = _dnsPrimaryOnly
                              ? _dns.where((d) => d.isPrimary).toList()
                              : _dns;
                          final primaryCount = _dns.where((d) => d.isPrimary).length;
                          return _buildCollapsibleCard(
                            title: 'Aktivitas Domain ($_dnsDateLabel)',
                            subtitle: '$primaryCount situs utama • ${_dns.length} total domain',
                            badge: StatusPill.slate('$primaryCount'),
                            expanded: _openDns,
                            onToggle: () => setState(() => _openDns = !_openDns),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (_dns.isNotEmpty)
                                      Expanded(
                                        child: Wrap(
                                          spacing: 6,
                                          children: [
                                            ChoiceChip(
                                              label: Text(
                                                'Utama',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: _dnsPrimaryOnly ? MonsiColors.ink : MonsiColors.muted,
                                                ),
                                              ),
                                              selected: _dnsPrimaryOnly,
                                              selectedColor: MonsiColors.primary,
                                              backgroundColor: MonsiColors.canvas,
                                              side: BorderSide(color: _dnsPrimaryOnly ? MonsiColors.border : MonsiColors.borderSoft),
                                              visualDensity: VisualDensity.compact,
                                              onSelected: (_) => setState(() => _dnsPrimaryOnly = true),
                                            ),
                                            ChoiceChip(
                                              label: Text(
                                                'Semua (${_dns.length})',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: !_dnsPrimaryOnly ? MonsiColors.ink : MonsiColors.muted,
                                                ),
                                              ),
                                              selected: !_dnsPrimaryOnly,
                                              selectedColor: MonsiColors.primary,
                                              backgroundColor: MonsiColors.canvas,
                                              side: BorderSide(color: !_dnsPrimaryOnly ? MonsiColors.border : MonsiColors.borderSoft),
                                              visualDensity: VisualDensity.compact,
                                              onSelected: (_) => setState(() => _dnsPrimaryOnly = false),
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      Spacer(),
                                    if (_dnsDateLabel != 'Hari Ini')
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          minimumSize: Size(0, 30),
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () {
                                          setState(() => _dnsDate = null);
                                          _load();
                                        },
                                        child: Text('Hari ini', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                      ),
                                    IconButton(
                                      icon: Icon(Icons.calendar_today_outlined, size: 18),
                                      tooltip: 'Pilih tanggal aktivitas domain',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: _pickDnsDate,
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                if (visibleDns.isEmpty)
                                  Text(
                                    _dns.isEmpty
                                        ? 'Belum ada aktivitas domain tercatat pada tanggal ini.'
                                        : 'Belum ada situs utama tercatat. Ketuk "Semua" untuk melihat domain lain.',
                                    style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                                  )
                                else
                                  Container(
                                    decoration: BoxDecoration(
                                      color: MonsiColors.surface,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: MonsiColors.borderSoft),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Column(
                                      children: [
                                        Container(
                                          color: MonsiColors.canvas,
                                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                          child: Row(
                                            children: [
                                              SizedBox(
                                                width: 42,
                                                child: Text(
                                                  'Jam',
                                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: MonsiColors.muted),
                                                ),
                                              ),
                                              Expanded(
                                                child: Text(
                                                  'Domain (Terbaru)',
                                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: MonsiColors.muted),
                                                ),
                                              ),
                                              SizedBox(
                                                width: 72,
                                                child: Text(
                                                  'Kategori',
                                                  textAlign: TextAlign.right,
                                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: MonsiColors.muted),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Divider(height: 1, color: MonsiColors.borderSoft),
                                        ConstrainedBox(
                                          constraints: BoxConstraints(maxHeight: 280),
                                          child: Scrollbar(
                                            controller: _dnsScrollCtrl,
                                            thumbVisibility: visibleDns.length > 6,
                                            child: ListView.separated(
                                              controller: _dnsScrollCtrl,
                                              shrinkWrap: true,
                                              itemCount: visibleDns.length,
                                              separatorBuilder: (_, __) => Divider(height: 1, color: MonsiColors.borderSoft),
                                              itemBuilder: (_, idx) {
                                                final d = visibleDns[idx];
                                                final pill = d.category == 'productive'
                                                    ? StatusPill.teal('produktif')
                                                    : (d.category == 'distraction'
                                                        ? StatusPill.crimson('distraksi')
                                                        : StatusPill.slate('netral'));
                                                return Padding(
                                                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                                  child: Row(
                                                    crossAxisAlignment: CrossAxisAlignment.center,
                                                    children: [
                                                      SizedBox(
                                                        width: 42,
                                                        child: Text(
                                                          d.lastSeenTime ?? '-',
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.w600,
                                                            color: MonsiColors.muted,
                                                          ),
                                                        ),
                                                      ),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment: CrossAxisAlignment.start,
                                                          children: [
                                                            Text(
                                                              d.domain,
                                                              maxLines: 2,
                                                              overflow: TextOverflow.ellipsis,
                                                              style: TextStyle(
                                                                fontSize: 12,
                                                                fontWeight: FontWeight.w600,
                                                                color: MonsiColors.ink,
                                                              ),
                                                            ),
                                                            Text(
                                                              '${d.hitCount}x akses',
                                                              style: TextStyle(fontSize: 10, color: MonsiColors.muted),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      SizedBox(width: 8),
                                                      pill,
                                                    ],
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _HoursLinePainter extends CustomPainter {
  final LineChartDataModel chart;
  _HoursLinePainter({required this.chart});

  @override
  void paint(Canvas canvas, Size size) {
    final pts = chart.points;
    if (pts.isEmpty) return;

    final gridPaint = Paint()
      ..color = MonsiColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final maxH = chart.maxHours > 0 ? chart.maxHours : 1.0;
    final offsets = <Offset>[];
    for (var i = 0; i < pts.length; i++) {
      final x = pts.length > 1 ? (i / (pts.length - 1)) * size.width : size.width / 2;
      final y = size.height - ((pts[i].hours / maxH) * (size.height - 12)) - 6;
      offsets.add(Offset(x, y));
    }

    final areaPath = Path()..moveTo(offsets.first.dx, size.height);
    for (final o in offsets) {
      areaPath.lineTo(o.dx, o.dy);
    }
    areaPath.lineTo(offsets.last.dx, size.height);
    areaPath.close();
    canvas.drawPath(
      areaPath,
      Paint()..color = MonsiColors.teal.withValues(alpha: 0.14),
    );

    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      linePath.lineTo(offsets[i].dx, offsets[i].dy);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = MonsiColors.teal
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final dotPaint = Paint()..color = MonsiColors.teal;
    for (final o in offsets) {
      canvas.drawCircle(o, 3, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HoursLinePainter oldDelegate) => oldDelegate.chart != chart;
}
