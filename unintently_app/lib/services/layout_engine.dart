import '../models/assignment_doc.dart';

class PaperMetrics {
  final double firstLineTopRatio;
  final double lineSpacingRatio;
  final List<double>? lineTopRatios;
  final List<double>? lineMarginRatios;
  final List<double>? lineTiltsRad;
  final double leftMarginRatio;
  final double marginOuterRatio;
  final double rightMarginRatio;
  final double headerTopRatio;
  final int maxLines;
  final bool hasDateBox;
  final double dateBoxClearance;
  final List<List<double>> marginAvoidZones;

  const PaperMetrics({
    required this.firstLineTopRatio,
    required this.lineSpacingRatio,
    this.lineTopRatios,
    this.lineMarginRatios,
    this.lineTiltsRad,
    required this.leftMarginRatio,
    double? marginOuterRatio,
    required this.rightMarginRatio,
    required this.headerTopRatio,
    required this.maxLines,
    this.hasDateBox = true,
    this.dateBoxClearance = 135.0,
    this.marginAvoidZones = const [],
  }) : marginOuterRatio = marginOuterRatio ?? leftMarginRatio;

  double lineTopRatioAt(int lineIdx) {
    if (lineTopRatios != null && lineIdx >= 0 && lineIdx < lineTopRatios!.length) {
      return lineTopRatios![lineIdx];
    }
    return firstLineTopRatio + (lineIdx * lineSpacingRatio);
  }

  double lineMarginRatioAt(int lineIdx) {
    if (lineMarginRatios != null && lineIdx >= 0 && lineIdx < lineMarginRatios!.length) {
      return lineMarginRatios![lineIdx];
    }
    return lineTopRatioAt(lineIdx);
  }

  double lineTiltRadAt(int lineIdx) {
    if (lineTiltsRad != null && lineIdx >= 0 && lineIdx < lineTiltsRad!.length) {
      return lineTiltsRad![lineIdx];
    }
    return 0.0;
  }

  bool isMarginBlocked(int lineIdx) {
    if (marginAvoidZones.isEmpty) return false;
    final y = lineMarginRatioAt(lineIdx);
    for (final zone in marginAvoidZones) {
      if (zone.length >= 2 && y >= zone[0] && y <= zone[1]) {
        return true;
      }
    }
    return false;
  }

  factory PaperMetrics.fromMap(Map<String, dynamic> map) {
    final bool hasBox = map['hasDateBox'] as bool? ?? true;
    final double leftM = (map['leftMarginRatio'] as num?)?.toDouble() ?? 0.160;
    List<double>? toDoubles(dynamic raw) =>
        raw is List ? raw.map((e) => (e as num).toDouble()).toList() : null;
    final List<double>? exactLines = toDoubles(map['lineTopRatios']);
    final List<double>? exactMarginLines = toDoubles(map['lineMarginRatios']);
    final List<double>? tilts = toDoubles(map['lineTiltsRad']);
    final List<List<double>> zones = map['marginAvoidZones'] is List
        ? (map['marginAvoidZones'] as List)
            .whereType<List>()
            .map((z) => z.map((e) => (e as num).toDouble()).toList())
            .toList()
        : const [];
    return PaperMetrics(
      firstLineTopRatio: (map['firstLineTopRatio'] as num?)?.toDouble() ?? 0.0965,
      lineSpacingRatio: (map['lineSpacingRatio'] as num?)?.toDouble() ?? 0.02787,
      lineTopRatios: exactLines,
      lineMarginRatios: exactMarginLines,
      lineTiltsRad: tilts,
      leftMarginRatio: leftM,
      marginOuterRatio: (map['marginOuterRatio'] as num?)?.toDouble() ?? leftM,
      rightMarginRatio: (map['rightMarginRatio'] as num?)?.toDouble() ?? 0.065,
      headerTopRatio: (map['headerTopRatio'] as num?)?.toDouble() ?? 0.024,
      maxLines: (map['maxLines'] as num?)?.toInt() ?? (exactLines?.length ?? 28),
      hasDateBox: hasBox,
      dateBoxClearance: (map['dateBoxClearance'] as num?)?.toDouble() ?? (hasBox ? 135.0 : 0.0),
      marginAvoidZones: zones,
    );
  }

  static PaperMetrics forAsset(String assetPath) {
    if (assetPath.contains('ruled5')) {
      return const PaperMetrics(
        firstLineTopRatio: 0.1215,
        lineSpacingRatio: 0.03129,
        leftMarginRatio: 0.1571,
        rightMarginRatio: 0.065,
        headerTopRatio: 0.0358,
        maxLines: 28,
        hasDateBox: true,
      );
    } else if (assetPath.contains('ruled4')) {
      return const PaperMetrics(
        firstLineTopRatio: 0.11915,
        lineSpacingRatio: 0.02911,
        leftMarginRatio: 0.1602,
        rightMarginRatio: 0.065,
        headerTopRatio: 0.0346,
        maxLines: 29,
        hasDateBox: true,
      );
    } else if (assetPath.contains('ruled2')) {
      return const PaperMetrics(
        firstLineTopRatio: 0.0985,
        lineSpacingRatio: 0.02787,
        leftMarginRatio: 0.1603,
        rightMarginRatio: 0.065,
        headerTopRatio: 0.027,
        maxLines: 29,
        hasDateBox: true,
      );
    } else if (assetPath.contains('ruled3')) {
      return const PaperMetrics(
        firstLineTopRatio: 0.1227,
        lineSpacingRatio: 0.03181,
        leftMarginRatio: 0.1337,
        rightMarginRatio: 0.065,
        headerTopRatio: 0.0372,
        maxLines: 27,
        hasDateBox: false,
      );
    } else if (assetPath.contains('ruledAssignment')) {
      return const PaperMetrics(
        firstLineTopRatio: 0.13818,
        lineSpacingRatio: 0.03076,
        leftMarginRatio: 0.1469,
        rightMarginRatio: 0.065,
        headerTopRatio: 0.0435,
        maxLines: 28,
        hasDateBox: true,
      );
    } else if (assetPath.contains('ruled.') || assetPath.endsWith('ruled.jpg')) {
      return const PaperMetrics(
        firstLineTopRatio: 0.06268,
        lineSpacingRatio: 0.03894,
        leftMarginRatio: 0.1242,
        rightMarginRatio: 0.065,
        headerTopRatio: 0.02,
        maxLines: 23,
        hasDateBox: false,
      );
    } else if (assetPath.contains('blank')) {
      return const PaperMetrics(
        firstLineTopRatio: 0.120,
        lineSpacingRatio: 0.0320,
        leftMarginRatio: 0.100,
        rightMarginRatio: 0.080,
        headerTopRatio: 0.045,
        maxLines: 26,
        hasDateBox: false,
      );
    }
    return const PaperMetrics(
      firstLineTopRatio: 0.17437,
      lineSpacingRatio: 0.0295,
      leftMarginRatio: 0.1203,
      rightMarginRatio: 0.065,
      headerTopRatio: 0.0481,
      maxLines: 26,
      hasDateBox: true,
    );
  }
}

class FontCalibration {
  final double scale;
  final double ascentRatio;
  final double strokeBoost;
  final int maxCharsPerLine;
  final Map<String, double>? charWidths;

  const FontCalibration({
    required this.scale,
    required this.ascentRatio,
    this.strokeBoost = 0.0,
    this.maxCharsPerLine = 52,
    this.charWidths,
  });

  factory FontCalibration.fromMap(Map<String, dynamic> map) {
    Map<String, double>? widths;
    if (map['charWidths'] is Map) {
      widths = {};
      (map['charWidths'] as Map).forEach((k, v) {
        if (v is num) widths![k.toString()] = v.toDouble();
      });
    }
    return FontCalibration(
      scale: (map['scale'] as num?)?.toDouble() ?? 1.10,
      ascentRatio: (map['ascentRatio'] as num?)?.toDouble() ?? 0.90,
      strokeBoost: (map['strokeBoost'] as num?)?.toDouble() ?? 0.0,
      maxCharsPerLine: (map['maxCharsPerLine'] as num?)?.toInt() ?? 52,
      charWidths: widths,
    );
  }

  static const Map<String, FontCalibration> _calibrations = {
    'intentlyR1': FontCalibration(scale: 1.30, ascentRatio: 1.014),
    'intentlyR2': FontCalibration(scale: 1.05, ascentRatio: 0.786),
    'intentlyR8': FontCalibration(scale: 1.40, ascentRatio: 1.001),
    'intentlyR11': FontCalibration(scale: 1.18, ascentRatio: 0.697),
    'intentlyR12': FontCalibration(scale: 0.95, ascentRatio: 0.924),
    'Writing1': FontCalibration(scale: 1.00, ascentRatio: 0.924),
    'Writing2': FontCalibration(scale: 1.25, ascentRatio: 0.812),
    'Writing3': FontCalibration(scale: 1.02, ascentRatio: 1.044),
    'Writing4': FontCalibration(scale: 1.00, ascentRatio: 0.963),
    'Writing5': FontCalibration(scale: 0.72, ascentRatio: 1.690),
    'Writing7': FontCalibration(scale: 1.12, ascentRatio: 0.795),
    'Writing8': FontCalibration(scale: 0.90, ascentRatio: 0.960),
  };

  static FontCalibration forFont(String fontFamily) {
    return _calibrations[fontFamily] ?? const FontCalibration(scale: 1.10, ascentRatio: 0.90);
  }
}

class RuledLineItem {
  final String marginLabel; // Question/Answer index placed in the left margin (e.g. Q.1, Ans.)
  final String text;        // Body text placed to the right of the margin line
  final bool isQuestion;
  final bool isBlank;

  RuledLineItem({
    this.marginLabel = '',
    required this.text,
    required this.isQuestion,
    this.isBlank = false,
  });

  factory RuledLineItem.blank() => RuledLineItem(marginLabel: '', text: '', isQuestion: false, isBlank: true);
}

class _AnswerBlock {
  final List<RuledLineItem> lines;
  final bool isHeading;
  final bool isBlank;

  _AnswerBlock({
    required this.lines,
    this.isHeading = false,
    this.isBlank = false,
  });

  factory _AnswerBlock.blank() => _AnswerBlock(lines: [RuledLineItem.blank()], isBlank: true);
}

class AssignmentLayoutEngine {
  static const int maxCharsPerLine = 52;

  static List<List<RuledLineItem>> paginateDoc(
    AssignmentDoc doc,
    PaperMetrics metrics, {
    int? maxCharsOverride,
    double? maxBodyWidthPt,
    double? renderedFontSize,
    Map<String, double>? charWidths,
  }) {
    final int effectiveMaxChars = maxCharsOverride ?? maxCharsPerLine;
    List<String> wrapLine(String text) => (charWidths != null && maxBodyWidthPt != null && renderedFontSize != null)
        ? _wrapWordsByWidth(text, maxBodyWidthPt, renderedFontSize, charWidths)
        : _wrapWords(text, effectiveMaxChars);
    final int linesPerPage = metrics.maxLines;
    // Exactly 1 line skipped from top (index 0) and exactly 1 line skipped from bottom (index linesPerPage - 1)
    final int maxContentLines = linesPerPage - 1;
    final List<List<RuledLineItem>> pages = [];
    List<RuledLineItem> currentPage = [RuledLineItem.blank()]; // Skip Line 0 from top on Page 1

    void startNewPage() {
      if (currentPage.isNotEmpty) {
        // Ensure the last line of currentPage is blank (skip 1 line from bottom)
        while (currentPage.length < linesPerPage) {
          currentPage.add(RuledLineItem.blank());
        }
        pages.add(List.from(currentPage));
        currentPage.clear();
        // Skip Line 0 from top on the new page
        currentPage.add(RuledLineItem.blank());
      }
    }

    if (doc.docType == 'general') {
      final text = doc.generalContent.trim().isEmpty && doc.items.isEmpty
          ? 'General Handwritten Document\n\nThis is a preview of your handwritten notes.'
          : _cleanMarkdown(doc.generalContent);

      final paragraphs = text.split('\n');
      for (final para in paragraphs) {
        if (para.trim().isEmpty) {
          if (currentPage.length >= maxContentLines) startNewPage();
          if (currentPage.length > 1) {
            currentPage.add(RuledLineItem.blank());
          }
          continue;
        }
        final wrapped = wrapLine(para);
        for (final line in wrapped) {
          if (currentPage.length >= maxContentLines) startNewPage();
          currentPage.add(RuledLineItem(marginLabel: '', text: line, isQuestion: false));
        }
      }
      if (currentPage.isNotEmpty) {
        final bool hasContent = currentPage.skip(1).any((item) => !item.isBlank || item.marginLabel.isNotEmpty);
        if (hasContent) {
          while (currentPage.length < linesPerPage) {
            currentPage.add(RuledLineItem.blank());
          }
          pages.add(currentPage);
        }
      }
      return pages.isEmpty ? [[]] : pages;
    }

    // Q&A document
    final List<QAItem> activeItems = doc.items.isNotEmpty ? doc.items : [];
    if (activeItems.isEmpty) return [[]];

    for (int i = 0; i < activeItems.length; i++) {
      final item = activeItems[i];
      final qNum = i + 1;

      String label = item.marginLabel ?? '';
      String qText = _cleanMarkdown(item.question).trim();

      if (label.isEmpty) {
        final m = RegExp(
          r'^(?:Question\s*([0-9]+(?:\([a-z0-9]+\))?)|(?:SQL\s*)?Query\s*([0-9]+)|Section\s*([A-Za-z0-9\(\)]+)|Q\s*\.?\s*([0-9]+(?:\([a-z0-9]+\))?|\([a-z]\)))\s*[\:\.\-]?',
          caseSensitive: false,
        ).firstMatch(qText);
        if (m != null) {
          final qTag = m.group(1);
          final sqlTag = m.group(2);
          final secTag = m.group(3);
          final defaultTag = m.group(4);
          if (sqlTag != null) {
            label = 'SQL $sqlTag';
          } else if (secTag != null) {
            label = 'Sec.$secTag';
          } else {
            label = 'Q.${qTag ?? defaultTag ?? '$qNum'}';
          }
          qText = qText.substring(m.end).trim();
        } else {
          label = 'Q.$qNum';
          qText = qText.replaceFirst(
            RegExp(r'^(?:Q(?:uestion)?\s*\.?\s*\d*[\.\:\-\)]\s*|Q\s*[\:\.]\s*)', caseSensitive: false),
            '',
          ).trim();
        }
      } else {
        qText = qText.replaceFirst(
          RegExp(r'^(?:Q(?:uestion)?\s*\.?\s*[0-9]+(?:\([a-z0-9]+\))?\s*[\:\.\-]?|(?:SQL\s*)?Query\s*[0-9]+\s*[\:\.\-]?)', caseSensitive: false),
          '',
        ).trim();
      }

      // Build question lines
      final List<RuledLineItem> itemQLines = [];
      if (qText.isNotEmpty) {
        final wrappedQ = wrapLine(qText);
        for (int lIdx = 0; lIdx < wrappedQ.length; lIdx++) {
          itemQLines.add(RuledLineItem(
            marginLabel: (lIdx == 0) ? label : '',
            text: wrappedQ[lIdx],
            isQuestion: true,
          ));
        }
      }

      // Build answer blocks with margin indicators and orphan control
      final List<_AnswerBlock> answerBlocks = [];
      String aText = _cleanMarkdown(item.answer).trim();
      aText = aText.replaceFirst(
        RegExp(r'^(?:Ans(?:wer)?\s*\.?\s*\d*[\.\:\-\)]\s*|Ans\s*[\:\.]\s*)', caseSensitive: false),
        '',
      ).trim();

      if (aText.isNotEmpty) {
        final aParas = aText.split('\n');
        bool hasShownAns = false;

        final subPartRegex = RegExp(
          r'^(?:'
          r'(?:Proof\s+)?Method\s*([0-9]+(?:\([a-z0-9]+\))?)' // Proof Method 1 / Method 1
          r'|Part\s*([0-9a-zA-Z]+(?:\([a-z0-9]+\))?)'          // Part 1 / Part A / Part (a)
          r'|Section\s*([A-Za-z0-9]+)'                         // Section A
          r'|Step\s*([0-9]+)'                                  // Step 1
          r'|Case\s*([0-9]+)'                                  // Case 1
          r'|\(([a-zA-Z0-9]+)\)(?:\s+|$)'                      // (a), (b), (1), (i)
          r'|([0-9]+)\.(?:\s+|$)'                              // 1., 2., 3. (must be followed by whitespace/EOL, not 1.5)
          r'|([a-zA-Z])\.(?:\s+|$)'                            // a., b. (must be followed by whitespace/EOL, not e.g.)
          r')\s*[\:\.\-]?',
          caseSensitive: false,
        );

        final headingRegex = RegExp(
          r'^(?:(?:Proof\s+)?Method\s*[0-9]|Part\s*[0-9a-zA-Z]|Section\s*[A-Za-z0-9]|Complexity Analysis|Algorithm|Initial Condition|Boundary Condition|C\+\+ Implementation|C Implementation|Output Printout|Definition|Advantages|Disadvantages|Example|Syntax|Conclusion|Note|Summary)',
          caseSensitive: false,
        );

        for (final rawPara in aParas) {
          final trimmed = rawPara.trim();
          if (trimmed.isEmpty) {
            answerBlocks.add(_AnswerBlock.blank());
            continue;
          }

          final bool isAccessSpec = RegExp(r'^(?:public|private|protected|default)\s*:$', caseSensitive: false).hasMatch(trimmed);
          final bool isIndented = rawPara.startsWith(' ') || rawPara.startsWith('\t');
          final bool isHeading = !isIndented &&
              !isAccessSpec &&
              (headingRegex.hasMatch(trimmed) ||
                  (trimmed.endsWith(':') && trimmed.length <= 45 && !trimmed.contains(';') && !trimmed.contains('=')));

          // Extract margin label if present
          String paraMargin = '';
          String bodyPara = rawPara;

          final match = subPartRegex.firstMatch(trimmed);
          if (match != null) {
            final mtd = match.group(1);
            final part = match.group(2);
            final sec = match.group(3);
            final step = match.group(4);
            final cse = match.group(5);
            final paren = match.group(6);
            final numDot = match.group(7);
            final letterDot = match.group(8);

            if (mtd != null) {
              paraMargin = 'Part $mtd';
              // Keep the heading title in bodyPara
            } else if (part != null) {
              paraMargin = 'Part $part';
            } else if (sec != null) {
              paraMargin = 'Sec.$sec';
            } else if (step != null) {
              paraMargin = 'Step $step';
              bodyPara = trimmed.substring(match.end).trim();
            } else if (cse != null) {
              paraMargin = 'Case $cse';
              bodyPara = trimmed.substring(match.end).trim();
            } else if (paren != null) {
              paraMargin = '($paren)';
              bodyPara = trimmed.substring(match.end).trim();
            } else if (numDot != null) {
              paraMargin = '$numDot.';
              bodyPara = trimmed.substring(match.end).trim();
            } else if (letterDot != null) {
              paraMargin = '$letterDot.';
              bodyPara = trimmed.substring(match.end).trim();
            }
          }

          // If this is the first answer line, make sure Ans. is indicated!
          if (!hasShownAns) {
            if (paraMargin.isEmpty) {
              paraMargin = 'Ans.';
            } else {
              paraMargin = 'Ans. $paraMargin';
            }
            hasShownAns = true;
          }

          final wrapped = wrapLine(bodyPara);
          final List<RuledLineItem> bLines = [];
          for (int lIdx = 0; lIdx < wrapped.length; lIdx++) {
            bLines.add(RuledLineItem(
              marginLabel: (lIdx == 0) ? paraMargin : '',
              text: wrapped[lIdx],
              isQuestion: false,
            ));
          }

          answerBlocks.add(_AnswerBlock(
            lines: bLines,
            isHeading: isHeading,
          ));
        }
      }

      // ORPHAN PREVENTION & NATURAL STUDENT SPACING:
      // If currentPage is not empty, calculate minimum lines required to start this question on this page.
      // We need: 1 blank spacer line + question lines + at least 3 answer lines.
      final int qCount = itemQLines.length;
      int minAnsCount = 0;
      if (answerBlocks.isNotEmpty) {
        int counted = 0;
        for (final b in answerBlocks) {
          if (!b.isBlank) {
            counted += b.lines.length;
            if (counted >= 3) break;
          }
        }
        minAnsCount = counted < 3 ? counted : 3;
      }
      final int minLinesNeeded = 1 + qCount + minAnsCount;
      final int remainingOnPage = maxContentLines - currentPage.length;

      if (currentPage.length > 1 && remainingOnPage < minLinesNeeded) {
        // Not enough room to start question and meaningful answer -> Start fresh on next page!
        startNewPage();
      }

      // Add 1 blank line before question if page already has previous content
      if (currentPage.length > 1) {
        currentPage.add(RuledLineItem.blank());
      }

      // If this question starts on a punch-hole row, skip past the blocked zone cleanly
      while (metrics.isMarginBlocked(currentPage.length) &&
          currentPage.length + qCount + minAnsCount < maxContentLines) {
        currentPage.add(RuledLineItem.blank());
      }

      // Add question lines
      currentPage.addAll(itemQLines);

      // Add answer blocks with intelligent orphan & heading keep-together
      for (final block in answerBlocks) {
        if (block.isBlank) {
          if (currentPage.length > 1 && currentPage.length < maxContentLines) {
            currentPage.add(RuledLineItem.blank());
          }
          continue;
        }

        final int rem = maxContentLines - currentPage.length;

        // If it's a heading, it must have breathing room before it and at least 2 lines of content after it!
        if (block.isHeading) {
          // If previous line wasn't blank and we are not at top of page, insert 1 blank line before heading if room exists
          if (currentPage.length > 1 && !currentPage.last.isBlank) {
            if (rem > 3) {
              currentPage.add(RuledLineItem.blank());
            } else {
              startNewPage();
            }
          }
          // Now check if at least 3 lines remain for the heading + content
          if (maxContentLines - currentPage.length < 3) {
            startNewPage();
          }
        } else if (block.lines.length == 2 && rem == 1) {
          // Don't leave a 2-line point split with 1 line at the bottom
          startNewPage();
        } else if (block.lines.length >= 3 && rem == 1) {
          startNewPage();
        }

        // Add the block lines
        for (final line in block.lines) {
          if (currentPage.length >= maxContentLines) {
            startNewPage();
          }
          currentPage.add(line);
        }
      }
    }

    if (currentPage.isNotEmpty) {
      // Avoid adding a trailing empty page that only has the top blank line
      final bool hasContent = currentPage.skip(1).any((item) => !item.isBlank || item.marginLabel.isNotEmpty);
      if (hasContent) {
        while (currentPage.length < linesPerPage) {
          currentPage.add(RuledLineItem.blank());
        }
        pages.add(currentPage);
      }
    }

    return pages.isEmpty ? [[]] : pages;
  }

  /// Strips markdown syntax (bold, italic, inline code, headings, code fences) into natural handwritten text.
  static String _cleanMarkdown(String input) {
    final List<String> cleaned = [];
    for (final rawLine in input.split('\n')) {
      final trimmed = rawLine.trim();
      if (trimmed.startsWith('```')) continue; // Drop fenced code block markers
      String line = rawLine;
      // Strip leading markdown heading hashes (e.g., "### Title" -> "Title")
      line = line.replaceFirst(RegExp(r'^\s*#{1,6}\s+'), '');
      // Strip bold/italic/backtick markers
      line = line
          .replaceAllMapped(RegExp(r'\*\*(.+?)\*\*'), (m) => m.group(1)!)
          .replaceAllMapped(RegExp(r'__(.+?)__'), (m) => m.group(1)!)
          .replaceAllMapped(RegExp(r'`([^`]+)`'), (m) => m.group(1)!);
      // Convert "* bullet" at line start to "- bullet" while preserving indent
      line = line.replaceFirstMapped(RegExp(r'^(\s*)\*\s+'), (m) => '${m.group(1)}- ');
      cleaned.add(line);
    }
    return cleaned.join('\n');
  }

  static double _measureWidth(String text, double fontSize, Map<String, double> charWidths) {
    double sum = 0.0;
    for (int i = 0; i < text.length; i++) {
      sum += charWidths[text[i]] ?? 0.45;
    }
    // 1.03 safety factor accounts for italic slant overhang at line end
    return sum * fontSize * 1.03;
  }

  static List<String> _wrapWordsByWidth(
    String text,
    double maxWidthPt,
    double fontSize,
    Map<String, double> charWidths,
  ) {
    if (text.isEmpty) return [''];
    if (_measureWidth(text, fontSize, charWidths) <= maxWidthPt) return [text];

    final indentMatch = RegExp(r'^(\s+)').firstMatch(text);
    final String baseIndent = indentMatch != null ? indentMatch.group(1)! : '';
    final String content = text.substring(baseIndent.length);

    final List<String> lines = [];
    final words = content.split(' ');
    String current = baseIndent;

    for (final word in words) {
      if (word.isEmpty) continue;
      if (current == baseIndent) {
        if (_measureWidth(baseIndent + word, fontSize, charWidths) > maxWidthPt) {
          // Split oversized token cleanly
          String chunk = baseIndent;
          for (int i = 0; i < word.length; i++) {
            if (_measureWidth(chunk + word[i], fontSize, charWidths) > maxWidthPt && chunk != baseIndent) {
              lines.add(chunk);
              chunk = baseIndent + word[i];
            } else {
              chunk += word[i];
            }
          }
          current = chunk;
        } else {
          current = baseIndent + word;
        }
      } else {
        final candidate = '$current $word';
        if (_measureWidth(candidate, fontSize, charWidths) <= maxWidthPt) {
          current = candidate;
        } else {
          lines.add(current);
          current = baseIndent + word;
        }
      }
    }
    if (current.isNotEmpty && current != baseIndent) {
      lines.add(current);
    }

    // Orphan/runt prevention if pulled word fits on final line
    if (lines.length >= 2) {
      final lastWords = lines.last.trim().split(' ');
      if (lastWords.length == 1 && lastWords.first.length <= 14) {
        final prevWords = lines[lines.length - 2].trim().split(' ');
        if (prevWords.length >= 3) {
          final pulled = prevWords.last;
          final candLast = '$baseIndent$pulled ${lines.last.trim()}';
          if (_measureWidth(candLast, fontSize, charWidths) <= maxWidthPt) {
            prevWords.removeLast();
            lines[lines.length - 2] = baseIndent + prevWords.join(' ');
            lines[lines.length - 1] = candLast;
          }
        }
      }
    }
    return lines;
  }

  static List<String> _wrapWords(String text, int maxChars) {
    if (text.isEmpty) return [''];
    if (text.length <= maxChars) return [text];

    // Detect and preserve leading indentation (e.g. 2 or 4 spaces for code blocks or sub-bullets)
    final indentMatch = RegExp(r'^(\s+)').firstMatch(text);
    final String baseIndent = indentMatch != null ? indentMatch.group(1)! : '';
    final String content = text.substring(baseIndent.length);

    final List<String> lines = [];
    final words = content.split(' ');
    String current = baseIndent;

    for (final word in words) {
      if (word.isEmpty) continue;
      if (current == baseIndent) {
        if (word.length > maxChars) {
          lines.add(baseIndent + word.substring(0, maxChars - baseIndent.length));
          current = baseIndent + word.substring(maxChars - baseIndent.length);
        } else {
          current = baseIndent + word;
        }
      } else if (current.length + 1 + word.length <= maxChars) {
        current += ' $word';
      } else {
        lines.add(current);
        current = baseIndent + word;
      }
    }
    if (current.isNotEmpty && current != baseIndent) {
      lines.add(current);
    }

    // ORPHAN / RUNT PREVENTION:
    // If there are 2 or more lines, and the final line consists of only a single short word,
    // pull the last word from the penultimate line to accompany it.
    if (lines.length >= 2) {
      final lastLineWords = lines.last.trim().split(' ');
      if (lastLineWords.length == 1 && lastLineWords.first.length <= 14) {
        final prevLineWords = lines[lines.length - 2].trim().split(' ');
        if (prevLineWords.length >= 3) {
          final pulledWord = prevLineWords.removeLast();
          lines[lines.length - 2] = baseIndent + prevLineWords.join(' ');
          lines[lines.length - 1] = baseIndent + '$pulledWord ${lines.last.trim()}';
        }
      }
    }

    return lines;
  }
}
