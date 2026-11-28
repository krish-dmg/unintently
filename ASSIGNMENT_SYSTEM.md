# Unintently Handwritten Assignment System (Official AI & CLI Guide)

This repository (`/Users/otzua/CODE/unintently`) is the official, deterministic handwritten assignment PDF generator. It uses the Flutter `PdfExportService` + `AssignmentLayoutEngine` inside `unintently_app/` and wraps it in a single CLI (`bin/assigngen`) so any AI agent or user can generate submission-ready handwritten PDFs from a plain JSON file.

---

## 1. Quickstart (1 Command)

```bash
# List the 5 locked-in ready-to-use styles
/Users/otzua/CODE/unintently/bin/assigngen list-styles

# List all verified fonts and paper templates
/Users/otzua/CODE/unintently/bin/assigngen list-assets

# Render an assignment JSON spec using any locked-in style (1..5)
/Users/otzua/CODE/unintently/bin/assigngen render path/to/assignment.json --style 1 -o out.pdf

# Auto-calibrate paper templates & fonts if you add new assets
/Users/otzua/CODE/unintently/bin/assigngen calibrate --debug-dir /tmp/assigngen_traces

# Render with PNG previews of pages 1-2
/Users/otzua/CODE/unintently/bin/assigngen render path/to/assignment.json -o out.pdf --preview
```

---

## 2. JSON Input Contract

See [examples/sample_assignment.json](examples/sample_assignment.json) for a minimal working template.

### Top-level fields
- `persona` *(optional)*: `"krish"` | `"shivam"` | `"saurav"` | `"shubham"` — pre-fills `fontFamily`, `paperAsset`, `questionColorValue`, `answerColorValue`, and `hasMobileShadow`. Any explicit field overrides the persona.
- `title` *(string)*: Document title.
- `heading` *(string)*: Header text printed in the notebook top box.
- `docType` *(optional, default `"qa"`)*: `"qa"` for `items` list, or `"general"` for freeform `generalContent`.
- `items` *(array of objects)*:
  - `question` *(string)*: Question text (prefix like `Q1:` is automatically placed in the left margin).
  - `answer` *(string)*: Answer text (`Ans.` is automatically placed in the left margin; numbered/lettered steps `1.`, `a.`, `Step 1` are also placed in the margin).
  - `marginLabel` *(optional string)*: Explicit left-margin label override.
- `generalContent` *(string, when `docType == "general"`)*: Freeform multi-paragraph text.
- `fontFamily` *(optional string)*: Default `"Writing7"` (or from persona).
- `paperAsset` *(optional string)*: Default `"assets/images/ruled2.jpg"`.
- `questionColor` / `questionColorValue` *(optional hex string `"#1C1D24"` or int)*
- `answerColor` / `answerColorValue` *(optional hex string `"#1B3D8A"` or int)*
- `hasMobileShadow` *(optional bool, default `true`)*: Applies `PE.jpeg` mobile scan lighting overlay.
- `outputPath` *(optional string)*: Default output PDF path if `-o` is not passed.
- **Optional PDF Prepending (merged in order via `pdfunite`):**
  - `coverPagePdf` *(optional path)*
  - `idCardPdf` *(optional path)*
  - `questionPaperPdf` *(optional path)*
  - `prependPdfs` *(optional array of paths)*

---

## 3. Locked-In Styles (5 Official Presets) & Verified Assets

Pass `--style 1` .. `--style 5` on the CLI or `"style": "1"` .. `"5"` in your JSON spec:

| Style | Alias | Font | Paper | Best For |
| :---: | :--- | :--- | :--- | :--- |
| **`1`** | `classic_register` / `krish` | `Writing7` | `assets/images/ruled2.jpg` | Bold dark royal-blue technical cursive on Classmate register |
| **`2`** | `cursive_red` / `saurav` | `intentlyR1` | `assets/images/ruled5.jpg` | Natural flowing cursive on bright red-margin register |
| **`3`** | `assignment_sheet` / `shubham` | `Writing2` | `assets/images/ruledAssignment.jpeg` | Smooth ballpoint on Red Winge assignment sheet |
| **`4`** | `looseleaf_exam` | `intentlyR11` | `assets/images/ruled3.jpg` | Crisp upright exam pen on 2-hole punch loose-leaf paper |
| **`5`** | `ornate_register` | `intentlyR12` | `assets/images/ruled4.jpg` | Smooth bold ballpoint on Date/Page ornate register |

- **Verified 100% ASCII fonts:** `Writing1`, `Writing2`, `Writing3`, `Writing4`, `Writing7`, `Writing8`, `intentlyR1`, `intentlyR8`, `intentlyR11`, `intentlyR12`.
- **Avoid for math/code:** `Writing5` (18 missing ASCII symbols) and `intentlyR2` (4 missing ASCII symbols). `assigngen` blocks these by default.

---

## 4. Built-in Assignment Rules & Alignment

- **Top & bottom skip:** Line `0` (first line below header) and the bottom-most ruled line (`maxLines - 1`) are always left blank.
- **Per-line grid tracking:** `calibrator.py` traces every individual line (`lineTopRatios`), both outer & inner vertical margin lines (`marginOuterRatio`, `leftMarginRatio`), and any hole-punch zones (`marginAvoidZones`) so handwriting stays locked to every ruling even on keystone-warped scans and never writes over punch holes or red margins.
- **Left margin dictation:** `Q.1`, `Ans.`, `Part 1`, `Sec. A`, `Step 1`, `Case 1`, `1.`, `a.`, `(a)`, and `SQL 1` sit strictly left of the outer margin line (`marginOuterRatio`). If a row overlaps a hole punch (`marginAvoidZones`), Questions skip past it and mid-list labels print cleanly inline past the margin line.
- **Body alignment:** All question/answer text starts strictly to the right of the vertical margin (`bodyLeft`), wrapped by exact measured font advance width (`charWidths` + `bodyWidthPt`) so no word ever clips at the right edge, with orphan and heading keep-together protection.
- **Header alignment:** On page 1, `heading` centers cleanly inside the top header strip (automatically avoiding the `Page No. / Date` box when `hasDateBox` is true).
- **Clean markdown sanitization:** Bold (`**...**`), inline code (`` `...` ``), code fences (```` ``` ````), and `#` heading markers are automatically stripped into natural handwritten formatting.
- **Plain ASCII / Latin-1:** Prefer `<=`, `>=`, `!=`, `->`, `*` over exotic Unicode math symbols.
- **IGNOU submission sequence:** Pass `coverPagePdf`, `idCardPdf`, `questionPaperPdf` in the JSON spec whenever available.
- **Visual verification:** Run with `--preview` if adding a new paper template or font.
