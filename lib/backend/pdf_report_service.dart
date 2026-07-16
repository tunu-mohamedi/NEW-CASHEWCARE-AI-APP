import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../features/leaf_ai/models/leaf_result.dart';

class PdfReportService {
  PdfReportService._();
  static final instance = PdfReportService._();

  static const _green = PdfColor.fromInt(0xFF1B5E20);
  static const _lightGreen = PdfColor.fromInt(0xFFE8F5E9);
  static const _orange = PdfColor.fromInt(0xFFE65100);
  static const _amber = PdfColor.fromInt(0xFFF57F17);
  static const _lightGrey = PdfColor.fromInt(0xFFF5F5F5);

  Future<void> shareReport(LeafResult result, String? imagePath) async {
    final pdf = pw.Document();

    pw.MemoryImage? leafImage;
    if (imagePath != null && File(imagePath).existsSync()) {
      final bytes = await File(imagePath).readAsBytes();
      leafImage = pw.MemoryImage(bytes);
    }

    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (ctx) => _buildPage(ctx, result, leafImage, dateStr),
      ),
    );

    final bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/cashewcare_report.pdf');
    await file.writeAsBytes(bytes);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'CashewCare AI Scan Report',
      text: 'CashewCare AI Scan Report — $dateStr',
    );
  }

  pw.Widget _buildPage(
    pw.Context ctx,
    LeafResult result,
    pw.MemoryImage? image,
    String date,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // ── Header ──────────────────────────────────────────────────────────
        pw.Container(
          padding:
              const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: const pw.BoxDecoration(color: _green),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'CashewCare AI',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    'Leaf Disease Scan Report',
                    style: const pw.TextStyle(
                        color: PdfColors.grey300, fontSize: 11),
                  ),
                ],
              ),
              pw.Text(
                date,
                style:
                    const pw.TextStyle(color: PdfColors.grey300, fontSize: 11),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 20),

        // ── Image + Diagnosis row ────────────────────────────────────────────
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            if (image != null) ...[
              pw.Container(
                width: 150,
                height: 150,
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.ClipRRect(
                  horizontalRadius: 8,
                  verticalRadius: 8,
                  child: pw.Image(image, fit: pw.BoxFit.cover),
                ),
              ),
              pw.SizedBox(width: 16),
            ],
            pw.Expanded(child: _diagnosisBlock(result)),
          ],
        ),

        if (!result.rejected) ...[
          pw.SizedBox(height: 20),

          if (result.cause != null && result.cause!.isNotEmpty)
            _infoSection('Cause', result.cause!, PdfColors.brown700),
          if (result.pesticide != null && result.pesticide!.isNotEmpty)
            _infoSection('Pesticide', result.pesticide!, _orange),
          if (result.management != null && result.management!.isNotEmpty)
            _infoSection(
                'Farm Management', result.management!, PdfColors.blue800),

          pw.SizedBox(height: 12),

          if (result.disclaimer != null && result.disclaimer!.isNotEmpty)
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFFFF8E1),
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: _amber),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Disclaimer',
                      style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 11,
                          color: _amber)),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    result.disclaimer!,
                    style: const pw.TextStyle(
                        fontSize: 10, color: PdfColors.grey700),
                  ),
                ],
              ),
            ),
        ],

        pw.Spacer(),

        // ── Footer ───────────────────────────────────────────────────────────
        pw.Divider(color: PdfColors.grey300),
        pw.SizedBox(height: 6),
        pw.Center(
          child: pw.Text(
            'Model v1.0 · Decision-support tool, not a substitute for professional agronomic advice.',
            style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey600,
                fontStyle: pw.FontStyle.italic),
          ),
        ),
      ],
    );
  }

  pw.Widget _diagnosisBlock(LeafResult result) {
    if (result.rejected) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color: const PdfColor.fromInt(0xFFFFEBEE),
          borderRadius: pw.BorderRadius.circular(8),
          border: pw.Border.all(color: PdfColors.red200),
        ),
        child: pw.Text(
          'No valid cashew leaf detected.',
          style: const pw.TextStyle(fontSize: 14, color: PdfColors.red700),
        ),
      );
    }

    final isHealthy = result.disease == 'healthy';
    final accentColor = isHealthy ? _green : _orange;
    final pct = ((result.confidence ?? 0) * 100).toStringAsFixed(1);
    final confPct = ((result.confidence ?? 0) * 100).round().clamp(1, 100);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Container(
          padding:
              const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: pw.BoxDecoration(
            color: accentColor,
            borderRadius: pw.BorderRadius.circular(20),
          ),
          child: pw.Text(
            (result.disease ?? '').toUpperCase(),
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(height: 10),
        pw.Text('Confidence: $pct%',
            style: const pw.TextStyle(
                fontSize: 12, color: PdfColors.grey700)),
        pw.SizedBox(height: 6),
        // Confidence bar using Row + Flexible (FractionallySizedBox unavailable)
        pw.SizedBox(
          height: 8,
          child: pw.Row(
            children: [
              pw.Flexible(
                flex: confPct,
                child: pw.Container(
                  decoration: pw.BoxDecoration(
                    color: accentColor,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                ),
              ),
              pw.Flexible(
                flex: 100 - confPct,
                child: pw.Container(
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey200,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (result.lowConfidence) ...[
          pw.SizedBox(height: 8),
          pw.Text(
            'Low confidence — treat as preliminary guidance only.',
            style: const pw.TextStyle(fontSize: 10, color: _amber),
          ),
        ],
      ],
    );
  }

  pw.Widget _infoSection(String title, String content, PdfColor color) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 10),
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: _lightGrey,
          borderRadius: pw.BorderRadius.circular(6),
          border: pw.Border(left: pw.BorderSide(color: color, width: 4)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              title,
              style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 12,
                  color: color),
            ),
            pw.SizedBox(height: 6),
            pw.Text(content,
                style: const pw.TextStyle(
                    fontSize: 11, color: PdfColors.grey900)),
          ],
        ),
      ),
    );
  }
}
