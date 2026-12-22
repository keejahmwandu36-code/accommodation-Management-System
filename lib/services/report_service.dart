import 'dart:io';

import 'package:excel/excel.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class ReportTable {
  final String title;
  final List<String> headers;
  final List<List<String>> rows;

  const ReportTable(
      {required this.title, required this.headers, required this.rows});
}

class ReportService {
  Future<String?> exportPdf(ReportTable t) async {
    pw.MemoryImage? logo;
    try {
      final data = await rootBundle.load('assets/images/logo.png');
      logo = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      logo = null;
    }

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (_) => [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logo != null)
                pw.Image(logo, width: 40, height: 40),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('ICU — Information and Communications University',
                        style: pw.TextStyle(
                            fontSize: 11, fontWeight: pw.FontWeight.bold)),
                    pw.Text(t.title, style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: t.headers,
            data: t.rows,
            cellStyle: const pw.TextStyle(fontSize: 8),
            headerStyle:
                pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final location = await getSaveLocation(
        suggestedName: _safeName(t.title) + '.pdf',
        acceptedTypeGroups: const [
          XTypeGroup(label: 'PDF', extensions: ['pdf'])
        ]);
    if (location == null) return null;
    final file = File(location.path);
    await file.writeAsBytes(bytes);
    return file.path;
  }

  Future<String?> exportExcel(ReportTable t) async {
    final excel = Excel.createExcel();
    final sheet = excel['Report'];
    sheet.appendRow(t.headers.map((h) => TextCellValue(h)).toList());
    for (final r in t.rows) {
      sheet.appendRow(r.map((c) => TextCellValue(c)).toList());
    }
    final bytes = excel.save();
    if (bytes == null) return null;

    final location = await getSaveLocation(
        suggestedName: _safeName(t.title) + '.xlsx',
        acceptedTypeGroups: const [
          XTypeGroup(label: 'Excel', extensions: ['xlsx'])
        ]);
    if (location == null) return null;
    final file = File(location.path);
    await file.writeAsBytes(bytes);
    return file.path;
  }

  String _safeName(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
}
