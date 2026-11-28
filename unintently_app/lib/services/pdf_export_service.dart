import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/assignment_doc.dart';
import 'layout_engine.dart';

class PdfExportService {
  /// Sanitizes text strings to safe Latin-1 representation for PDF TTF glyph encoding
  static String sanitizeForPdf(String input) {
    if (input.isEmpty) return '';

    String s = input
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('„', '"')
        .replaceAll('‚', "'")
        .replaceAll('′', "'")
        .replaceAll('″', '"')
        .replaceAll('—', ' - ')
        .replaceAll('–', '-')
        .replaceAll('−', '-')
        .replaceAll('…', '...')
        .replaceAll('•', '*')
        .replaceAll('‣', '*')
        .replaceAll('⁃', '-')
        .replaceAll('◦', '*')
        .replaceAll('\u00A0', ' ')
        .replaceAll('\u200B', '')
        .replaceAll('\u200C', '')
        .replaceAll('\u200D', '')
        .replaceAll('\uFEFF', '');

    final buffer = StringBuffer();
    for (final char in s.runes) {
      if (char <= 255) {
        buffer.writeCharCode(char);
      } else {
        if (char == 0x2018 || char == 0x2019) {
          buffer.write("'");
        } else if (char == 0x201C || char == 0x201D) {
          buffer.write('"');
        } else if (char == 0x2013 || char == 0x2014) {
          buffer.write('-');
        }
        // Drop emoji and unsupported high-unicode glyphs to avoid pdf latin1 encoding errors
      }
    }

    return buffer.toString();
  }

  static Future<Uint8List> generatePdf(AssignmentDoc doc) async {
    final pdf = pw.Document();

    // 1. Load Handwriting Font (prefer TTF for accurate vector glyph metrics)
    pw.Font handwritingFont;
    try {
      handwritingFont = await fontFromAssetBundle('assets/fonts/${doc.fontFamily}.ttf');
    } catch (_) {
      try {
        handwritingFont = await fontFromAssetBundle('assets/fonts/${doc.fontFamily}.otf');
      } catch (_) {
        handwritingFont = await fontFromAssetBundle('assets/fonts/intentlyR1.ttf');
      }
    }

    // 2. Load Paper Background Image
    pw.MemoryImage? paperImage;
    try {
      final ByteData data = await rootBundle.load(doc.paperAsset);
      paperImage = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      paperImage = null;
    }

    // 3. Load Mobile Shadow Overlay Image (PE.jpeg) if enabled
    pw.MemoryImage? shadowImage;
    if (doc.hasMobileShadow) {
      try {
        final ByteData data = await rootBundle.load('assets/images/PE.jpeg');
        shadowImage = pw.MemoryImage(data.buffer.asUint8List());
      } catch (_) {
        shadowImage = null;
      }
    }

    final qColor = PdfColor.fromInt(doc.questionColorValue);
    final aColor = PdfColor.fromInt(doc.answerColorValue);

    // 4. Calculate Ruling Geometry & Paginate
    final metrics = doc.paperMetricsOverride != null
        ? PaperMetrics.fromMap(doc.paperMetricsOverride!)
        : PaperMetrics.forAsset(doc.paperAsset);
    final fontCal = doc.fontCalibrationOverride != null
        ? FontCalibration.fromMap(doc.fontCalibrationOverride!)
        : FontCalibration.forFont(doc.fontFamily);

    const double pageW = 595.28; // PdfPageFormat.a4.width
    const double pageH = 841.89; // PdfPageFormat.a4.height

    // Realistic border showing app background (#F1F5F9) around the notebook sheet
    const double padX = 12.0;
    const double padY = 14.0;
    final double innerW = pageW - (padX * 2);
    final double innerH = pageH - (padY * 2);

    final double leftMargin = padX + (innerW * metrics.leftMarginRatio);
    final double marginOuter = padX + (innerW * metrics.marginOuterRatio);
    final double rightMargin = padX + (innerW * metrics.rightMarginRatio);
    final double bodyLeft = leftMargin + 7.0;
    final double lineSpacing = innerH * metrics.lineSpacingRatio;
    final double headerY = padY + (innerH * metrics.headerTopRatio);

    final double baseFontSize = lineSpacing * 0.74;
    final double fontSize = (baseFontSize * fontCal.scale).clamp(15.0, 30.0);
    final double bodyWidthPt = (pageW - rightMargin) - bodyLeft - 12.0;

    final List<List<RuledLineItem>> pages = AssignmentLayoutEngine.paginateDoc(
      doc,
      metrics,
      maxCharsOverride: fontCal.maxCharsPerLine,
      maxBodyWidthPt: bodyWidthPt,
      renderedFontSize: fontSize,
      charWidths: fontCal.charWidths,
    );

    for (int pIdx = 0; pIdx < pages.length; pIdx++) {
      final pageLines = pages[pIdx];

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (pw.Context context) {
            return pw.Stack(
              fit: pw.StackFit.expand,
              children: [
                // Layer 0: Background surface (#F1F5F9)
                pw.Container(
                  color: const PdfColor(0.945, 0.961, 0.976),
                ),

                // Layer 1: Background paper template with subtle rounded corners
                if (paperImage != null)
                  pw.Positioned(
                    left: padX,
                    top: padY,
                    right: padX,
                    bottom: padY,
                    child: pw.ClipRRect(
                      horizontalRadius: 3.0,
                      verticalRadius: 3.0,
                      child: pw.Image(paperImage, fit: pw.BoxFit.fill),
                    ),
                  ),

                // Layer 2: Mobile Shadow overlay (PE.jpeg)
                if (shadowImage != null)
                  pw.Positioned(
                    left: padX,
                    top: padY,
                    right: padX,
                    bottom: padY,
                    child: pw.ClipRRect(
                      horizontalRadius: 3.0,
                      verticalRadius: 3.0,
                      child: pw.Opacity(
                        opacity: 0.55,
                        child: pw.Image(shadowImage, fit: pw.BoxFit.fill),
                      ),
                    ),
                  ),

                // Layer 3: Top Header Box (Subject / Heading)
                if (doc.heading.isNotEmpty && pIdx == 0)
                  pw.Positioned(
                    top: headerY,
                    left: bodyLeft,
                    right: rightMargin + (metrics.hasDateBox ? metrics.dateBoxClearance : 0.0),
                    child: pw.Transform.rotate(
                      angle: metrics.lineTiltRadAt(0),
                      alignment: pw.Alignment.center,
                      child: pw.Center(
                        child: _inkText(
                          sanitizeForPdf(doc.heading),
                          font: handwritingFont,
                          fontSize: _fitHeadingFontSize(
                            sanitizeForPdf(doc.heading),
                            baseSize: (fontSize * 0.96).clamp(16.0, 25.0),
                            maxWidthPt: (pageW - bodyLeft - rightMargin - (metrics.hasDateBox ? metrics.dateBoxClearance : 0.0)) - 8.0,
                            charWidths: fontCal.charWidths,
                          ),
                          color: qColor,
                          strokeBoost: fontCal.strokeBoost,
                        ),
                      ),
                    ),
                  ),

                // Layer 4: Text lines placed with exact per-line position & tilt alignment
                ...List.generate(pageLines.length, (lineIdx) {
                  final lineItem = pageLines[lineIdx];
                  if (lineItem.isBlank && lineItem.marginLabel.isEmpty) {
                    return pw.SizedBox.shrink();
                  }

                  final double baselineY = padY + (innerH * metrics.lineTopRatioAt(lineIdx));
                  final double marginBaselineY = padY + (innerH * metrics.lineMarginRatioAt(lineIdx));
                  final double topPos = baselineY - (fontSize * fontCal.ascentRatio);
                  final double marginTopPos = marginBaselineY - (fontSize * fontCal.ascentRatio);
                  final double lineTilt = metrics.lineTiltRadAt(lineIdx);
                  final PdfColor inkColor = lineItem.isQuestion ? qColor : aColor;

                  final bool marginBlocked = lineItem.marginLabel.isNotEmpty && metrics.isMarginBlocked(lineIdx);
                  final safeMarginLabel = marginBlocked ? '' : sanitizeForPdf(lineItem.marginLabel);
                  final safeText = marginBlocked
                      ? sanitizeForPdf('${lineItem.marginLabel}  ${lineItem.text}')
                      : sanitizeForPdf(lineItem.text);

                  final double marginFontSize = (safeMarginLabel.length > 5)
                      ? (fontSize * 0.84).clamp(12.0, 19.0)
                      : (safeMarginLabel.length > 3)
                          ? (fontSize * 0.92).clamp(13.0, 22.0)
                          : fontSize;

                  return pw.Stack(
                    children: [
                      // Margin label: Q.1, Ans., Part 1, Step 1, or sub-indices placed strictly left of outer margin line
                      if (safeMarginLabel.isNotEmpty)
                        pw.Positioned(
                          top: marginTopPos,
                          left: padX + 2.0,
                          right: pageW - marginOuter + 10.0,
                          child: pw.Align(
                            alignment: pw.Alignment.centerRight,
                            child: _inkText(
                              safeMarginLabel,
                              font: handwritingFont,
                              fontSize: marginFontSize,
                              color: inkColor,
                              strokeBoost: fontCal.strokeBoost,
                            ),
                          ),
                        ),

                      // Body text placed to the right of the vertical margin line, rotated to match exact paper ruling angle
                      if (safeText.isNotEmpty)
                        pw.Positioned(
                          top: topPos,
                          left: bodyLeft,
                          right: rightMargin,
                          child: pw.Transform.rotate(
                            angle: lineTilt,
                            alignment: pw.Alignment.topLeft,
                            child: _inkText(
                              safeText,
                              font: handwritingFont,
                              fontSize: fontSize,
                              color: inkColor,
                              strokeBoost: fontCal.strokeBoost,
                            ),
                          ),
                        ),
                    ],
                  );
                }),
              ],
            );
          },
        ),
      );
    }

    return pdf.save();
  }

  static double _fitHeadingFontSize(
    String text, {
    required double baseSize,
    required double maxWidthPt,
    Map<String, double>? charWidths,
  }) {
    if (text.isEmpty || maxWidthPt <= 40.0) return baseSize;
    double estEm = 0.0;
    if (charWidths != null) {
      for (int i = 0; i < text.length; i++) {
        estEm += charWidths[text[i]] ?? 0.45;
      }
    } else {
      estEm = text.length * 0.46;
    }
    final double estWidth = estEm * baseSize * 1.05;
    if (estWidth <= maxWidthPt) return baseSize;
    return (baseSize * (maxWidthPt / estWidth)).clamp(12.5, baseSize);
  }

  /// Renders single-line handwriting, adding a subtle nib stroke-boost pass for hairline fonts when configured.
  static pw.Widget _inkText(
    String text, {
    required pw.Font font,
    required double fontSize,
    required PdfColor color,
    double strokeBoost = 0.0,
  }) {
    final style = pw.TextStyle(
      font: font,
      fontSize: fontSize,
      fontWeight: pw.FontWeight.normal,
      color: color,
    );
    final base = pw.Text(text, maxLines: 1, style: style);
    if (strokeBoost <= 0.0) return base;
    return pw.Stack(
      children: [
        pw.Transform.translate(
          offset: PdfPoint(strokeBoost, -strokeBoost * 0.5),
          child: pw.Text(text, maxLines: 1, style: style),
        ),
        base,
      ],
    );
  }

  /// Compatibility alias for direct printing
  static Future<void> printOrSharePdf(AssignmentDoc doc) async {
    await printPdf(doc);
  }

  /// Saves the generated PDF locally to device storage and returns the file path
  static Future<String> savePdfToDevice(AssignmentDoc doc) async {
    final bytes = await generatePdf(doc);
    final String cleanTitle = doc.title.trim().isEmpty
        ? 'Assignment_${DateTime.now().millisecondsSinceEpoch}'
        : sanitizeForPdf(doc.title).replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');

    String? savedPath;

    // 1. Try public Download directory on Android if accessible
    if (Platform.isAndroid) {
      try {
        final publicDownloadDir = Directory('/storage/emulated/0/Download');
        if (publicDownloadDir.existsSync()) {
          final file = File('${publicDownloadDir.path}/$cleanTitle.pdf');
          await file.writeAsBytes(bytes, flush: true);
          savedPath = file.path;
        }
      } catch (_) {
        // Fall through to app specific directory
      }
    }

    // 2. Try external storage directory
    if (savedPath == null && Platform.isAndroid) {
      try {
        final extDir = await getExternalStorageDirectory();
        if (extDir != null) {
          final file = File('${extDir.path}/$cleanTitle.pdf');
          await file.writeAsBytes(bytes, flush: true);
          savedPath = file.path;
        }
      } catch (_) {}
    }

    // 3. Fall back to application documents directory
    if (savedPath == null) {
      final appDir = await getApplicationDocumentsDirectory();
      final file = File('${appDir.path}/$cleanTitle.pdf');
      await file.writeAsBytes(bytes, flush: true);
      savedPath = file.path;
    }

    return savedPath;
  }

  /// Opens the system share sheet for the PDF
  static Future<void> sharePdf(AssignmentDoc doc) async {
    final bytes = await generatePdf(doc);
    final String cleanTitle = doc.title.trim().isEmpty
        ? 'Assignment_${DateTime.now().millisecondsSinceEpoch}'
        : sanitizeForPdf(doc.title).replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    await Printing.sharePdf(bytes: bytes, filename: '$cleanTitle.pdf');
  }

  /// Opens the system print preview
  static Future<void> printPdf(AssignmentDoc doc) async {
    final bytes = await generatePdf(doc);
    final String cleanTitle = doc.title.trim().isEmpty
        ? 'Assignment_${DateTime.now().millisecondsSinceEpoch}'
        : sanitizeForPdf(doc.title).replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
      name: '$cleanTitle.pdf',
    );
  }
}
