import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme.dart';

class StudentDetailScreen extends StatefulWidget {
  final ApiService api;
  final StudentItem student;

  const StudentDetailScreen({
    super.key,
    required this.api,
    required this.student,
  });

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  bool _loading = true;
  String? _error;
  List<AttendanceHistoryItem> _attendances = [];
  List<DnsSummaryItem> _dns = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final res = await widget.api.fetchStudentHistory(widget.student.id);
      if (!mounted) return;
      setState(() {
        _attendances = res.attendances;
        _dns = res.dns;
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

  @override
  Widget build(BuildContext context) {
    final st = widget.student;
    return Scaffold(
      appBar: AppBar(
        title: Text(st.name),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Container(height: 1, color: MonsiColors.border),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: MonsiColors.teal))
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  color: MonsiColors.teal,
                  onRefresh: _load,
                  child: ListView(
                    padding: EdgeInsets.all(16),
                    children: [
                      SheetBox(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(st.nim, style: TextStyle(fontWeight: FontWeight.w700, color: MonsiColors.muted)),
                                StatusPill.teal(st.stageLabel),
                              ],
                            ),
                            if (st.thesisTitle != null && st.thesisTitle!.isNotEmpty) ...[
                              SizedBox(height: 8),
                              Text(st.thesisTitle!, style: TextStyle(fontSize: 13, color: MonsiColors.ink)),
                            ],
                            SizedBox(height: 8),
                            Text(
                              '${st.badgesCount} badge terbuka (${st.badgePoints} poin)',
                              style: TextStyle(fontSize: 12, color: MonsiColors.amber, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 18),
                      Text(
                        'Aktivitas Domain (7 Hari Terakhir)',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: MonsiColors.ink),
                      ),
                      SizedBox(height: 8),
                      if (_dns.isEmpty)
                        SheetBox(
                          child: Text(
                            'Belum ada ringkasan log DNS dari AdGuard Home.',
                            style: TextStyle(fontSize: 12, color: MonsiColors.muted),
                          ),
                        )
                      else
                        SheetBox(
                          child: Column(
                            children: _dns.take(10).map((d) {
                              final pill = d.category == 'productive'
                                  ? StatusPill.teal('produktif')
                                  : (d.category == 'distraction'
                                      ? StatusPill.crimson('distraksi')
                                      : StatusPill.slate('netral'));
                              return Padding(
                                padding: EdgeInsets.symmetric(vertical: 5),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(d.domain, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                    ),
                                    Text('${d.hitCount}x  ', style: TextStyle(fontSize: 11, color: MonsiColors.muted)),
                                    pill,
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      SizedBox(height: 18),
                      Text(
                        'Riwayat Kehadiran & Logbook',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: MonsiColors.ink),
                      ),
                      SizedBox(height: 8),
                      ..._attendances.map((att) => Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: SheetBox(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(att.date, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                      Row(
                                        children: [
                                          Text(
                                            '${formatMinutes(att.totalPresenceMinutes)}  ',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                          ),
                                          StatusPill.teal('Fokus ${att.focusScore}%'),
                                        ],
                                      ),
                                    ],
                                  ),
                                  if (att.dailyGoal != null && att.dailyGoal!.isNotEmpty) ...[
                                    SizedBox(height: 8),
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
                                  SizedBox(height: 6),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: () => _showAddNoteDialog(att),
                                      child: Text('Beri catatan bimbingan'),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )),
                    ],
                  ),
                ),
    );
  }
}
