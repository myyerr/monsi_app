import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';

class ReportExportService {
  static Future<void> printOrSavePdf(
    ReportResponseModel report, {
    required String supervisorName,
  }) async {
    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Laporan Kehadiran & Progres Skripsi (MonSI)',
                    style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Pembimbing: $supervisorName  |  Periode: ${report.rangeLabel} (${report.periodText})',
                    style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                  ),
                ],
              ),
              pw.Text(
                'Total: ${report.totalStudents} mhs | ${report.totalHours} jam | Terlambat: ${report.behindCount}',
                style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromInt(0xFF1E2A3B)),
            cellStyle: pw.TextStyle(fontSize: 9),
            cellPadding: pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            headers: [
              'NIM',
              'Nama Mahasiswa',
              'Status',
              'Tahap',
              'Hadir',
              'Tuntas',
              'Izin/Sakit',
              'Total Jam',
              'Fokus',
              'Progres',
              'Jadwal',
            ],
            data: report.rows
                .map((r) => [
                      r.nim,
                      r.name,
                      r.academicStatus,
                      r.stageLabel,
                      '${r.presentDays} hr',
                      '${r.fullDays} hr',
                      r.leaveDays > 0
                          ? (r.leaveDetail.isNotEmpty ? '${r.leaveDays} hr (${r.leaveDetail})' : '${r.leaveDays} hr')
                          : '-',
                      r.durationLabel,
                      r.hasActivity ? '${r.avgFocus}%' : '-',
                      '${r.progressActual.toStringAsFixed(0)}%',
                      r.isBehind ? 'Terlambat' : 'Sesuai jadwal',
                    ])
                .toList(),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    await Printing.layoutPdf(
      name: 'laporan-monsi-${report.preset}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  static String _safeCsvCell(String value) {
    var v = value;
    if (v.isNotEmpty && ['=', '+', '-', '@', '\t', '\r'].contains(v[0])) {
      v = "'$v";
    }
    if (v.contains(',') || v.contains('"') || v.contains('\n')) {
      v = '"${v.replaceAll('"', '""')}"';
    }
    return v;
  }

  static String _formatCsvNim(String nim) {
    final clean = nim.trim();
    if (clean.length >= 10 && RegExp(r'^\d+$').hasMatch(clean)) {
      return '"=""$clean"""';
    }
    return _safeCsvCell(clean);
  }

  static Future<void> exportCsv(ReportResponseModel report) async {
    final buf = StringBuffer();
    buf.writeln(
      'NIM,Nama,Status Akademik,Tahap,Hari Hadir,Hari Tuntas,Hari Izin/Sakit,Detail Izin/Sakit,Total Jam Lab,Rata-rata Fokus (%),Progres Skripsi (%),Target Jadwal (%),Status Jadwal',
    );
    for (final r in report.rows) {
      final cols = [
        _formatCsvNim(r.nim),
        ...[
          r.name,
          r.academicStatus,
          r.stageLabel,
          '${r.presentDays}',
          '${r.fullDays}',
          '${r.leaveDays}',
          r.leaveDetail.isNotEmpty ? r.leaveDetail : '-',
          '${r.totalHours}',
          '${r.avgFocus}',
          '${r.progressActual}',
          '${r.progressExpected}',
          r.isBehind ? 'Terlambat' : 'Sesuai jadwal',
        ].map(_safeCsvCell),
      ].join(',');
      buf.writeln(cols);
    }

    final dir = await getTemporaryDirectory();
    final filename = 'laporan-monsi-${report.preset}.csv';
    final file = File('${dir.path}/$filename');
    // UTF-8 with BOM so Microsoft Excel opens Indonesian characters cleanly
    await file.writeAsBytes([0xEF, 0xBB, 0xBF, ...utf8.encode(buf.toString())]);

    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv', name: filename)],
      subject: 'Laporan MonSI (${report.rangeLabel})',
      text: 'Laporan Kehadiran & Progres Skripsi (${report.periodText})',
    );
  }
}
