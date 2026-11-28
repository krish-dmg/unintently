#!/usr/bin/env python3
"""Auto-calibrator for ruled paper templates (3-strip L/M/R tilt-aware tracing) and handwriting fonts."""

import json
import math
import statistics
from pathlib import Path
from PIL import Image, ImageDraw
from fontTools.ttLib import TTFont
from fontTools.pens.boundsPen import BoundsPen

PDF_INNER_W = 595.28 - 24.0
PDF_INNER_H = 841.89 - 28.0

DATE_BOX_CLEARANCE = {
    "ruled1.jpg": 135.0,
    "ruled2.jpg": 145.0,
    "ruled4.jpg": 215.0,
    "ruled5.jpg": 150.0,
    "ruledAssignment.jpeg": 145.0,
}

# Empirically tuned scales, above-line baselines, and nib stroke boosts
EMPIRICAL_FONT_CALIBRATION = {
    "Writing1": {"ascentRatio": 1.015, "scale": 0.84, "strokeBoost": 0.0},
    "Writing2": {"ascentRatio": 0.795, "scale": 1.54, "strokeBoost": 0.25},
    "Writing3": {"ascentRatio": 1.055, "scale": 1.24, "strokeBoost": 0.0},
    "Writing4": {"ascentRatio": 1.035, "scale": 0.96, "strokeBoost": 0.0},
    "Writing7": {"ascentRatio": 0.775, "scale": 1.24, "strokeBoost": 0.28},
    "Writing8": {"ascentRatio": 1.025, "scale": 0.90, "strokeBoost": 0.0},
    "intentlyR1": {"ascentRatio": 1.025, "scale": 1.30, "strokeBoost": 0.0},
    "intentlyR8": {"ascentRatio": 1.025, "scale": 1.22, "strokeBoost": 0.0},
    "intentlyR11": {"ascentRatio": 0.565, "scale": 1.06, "strokeBoost": 0.0},
    "intentlyR12": {"ascentRatio": 0.975, "scale": 1.08, "strokeBoost": 0.0},
}


def _strip_profile(px, w: int, h: int, x0_f: float, x1_f: float):
    xs = list(range(int(x0_f * w), int(x1_f * w), 3))
    row_dark = []
    row_red = []
    for y in range(h):
        d_sum = 0.0
        r_sum = 0.0
        for x in xs:
            r, g, b = px[x, y]
            lum = 0.299 * r + 0.587 * g + 0.114 * b
            d_sum += (255.0 - lum)
            r_sum += max(0.0, r - 0.5 * (g + b))
        row_dark.append(d_sum / len(xs))
        row_red.append(r_sum / len(xs))
    win = max(8, int(0.006 * h))
    hp = []
    for y in range(h):
        y0, y1 = max(0, y - win), min(h, y + win + 1)
        hp.append(row_dark[y] - (sum(row_dark[y0:y1]) / (y1 - y0)))
    return hp, row_red


def _refine_peak(hp: list[float], y: int) -> float:
    if 1 <= y < len(hp) - 1:
        ym, y0, yp = hp[y - 1], hp[y], hp[y + 1]
        denom = 2.0 * (ym - 2.0 * y0 + yp)
        delta = (ym - yp) / denom if abs(denom) > 1e-6 else 0.0
        return y + max(-0.5, min(0.5, delta))
    return float(y)


def _despike_chain(ys: list[float], pitch: float) -> list[float]:
    """Smooth out isolated single-line detection glitches (> 4px off local neighbor trend)."""
    if len(ys) < 4:
        return ys
    out = list(ys)
    for i in range(1, len(out) - 1):
        pred = 0.5 * (out[i - 1] + out[i + 1])
        if abs(out[i] - pred) > max(4.0, 0.08 * pitch):
            out[i] = pred
    # Check endpoints against local slope
    if len(out) >= 3:
        p0 = 2.0 * out[1] - out[2]
        if abs(out[0] - p0) > max(4.0, 0.09 * pitch):
            out[0] = p0
        pn = 2.0 * out[-2] - out[-3]
        if abs(out[-1] - pn) > max(4.0, 0.09 * pitch):
            out[-1] = pn
    return out


def calibrate_paper(image_path: Path, debug_out: Path | None = None) -> dict:
    """Trace every line across 3 horizontal strips (L/M/R) to measure exact position and tilt."""
    im = Image.open(image_path).convert("RGB")
    w, h = im.size
    px = im.load()

    # Compute sharp profiles in Left, Middle, Right strips (avoids blurring tilted lines)
    hp_L, _ = _strip_profile(px, w, h, 0.18, 0.34)
    hp_M, red_M = _strip_profile(px, w, h, 0.42, 0.58)
    hp_R, _ = _strip_profile(px, w, h, 0.68, 0.84)

    # Detect red or double-line header separator in top 12.5% of middle strip
    header_sep_y = None
    top_red_slice = red_M[int(0.03 * h):int(0.13 * h)]
    top_red_max = max(top_red_slice)
    if top_red_max > 12.0:
        peak_red_y = int(0.03 * h) + top_red_slice.index(top_red_max)
        # Stay within +-18 px of the actual red peak so warm-tinted body lines below don't get included
        red_ys = [
            y for y in range(max(int(0.03 * h), peak_red_y - 18), min(int(0.13 * h), peak_red_y + 19))
            if red_M[y] > max(10.0, 0.65 * top_red_max)
        ]
        if red_ys:
            header_sep_y = max(red_ys)

    top_thresh = max(6.0, statistics.pstdev(hp_M[int(0.03 * h):int(0.13 * h)]) * 1.4)
    top_peaks = [
        y for y in range(int(0.04 * h), int(0.125 * h))
        if hp_M[y] > top_thresh and hp_M[y] >= hp_M[y - 1] and hp_M[y] >= hp_M[y + 1]
    ]
    min_dbl = max(3, int(0.002 * h))
    max_dbl = max(8, int(0.008 * h))
    for i in range(len(top_peaks) - 1):
        if min_dbl <= (top_peaks[i + 1] - top_peaks[i]) <= max_dbl:
            header_sep_y = max(header_sep_y or 0, top_peaks[i + 1])

    # Trace middle strip lines
    scan_start = (header_sep_y + int(0.012 * h)) if header_sep_y else int(0.05 * h)
    thresh = max(3.5, statistics.pstdev(hp_M[scan_start:int(0.96 * h)]) * 1.15)
    min_dist = int(0.016 * h)
    peaks = []
    for y in range(scan_start, int(0.97 * h)):
        if hp_M[y] > thresh and hp_M[y] >= hp_M[y - 1] and hp_M[y] >= hp_M[y + 1]:
            if not peaks or (y - peaks[-1]) >= min_dist:
                peaks.append(y)
            elif hp_M[y] > hp_M[peaks[-1]]:
                peaks[-1] = y

    diffs = [peaks[i + 1] - peaks[i] for i in range(len(peaks) - 1)]
    valid_diffs = [d for d in diffs if 0.020 * h <= d <= 0.050 * h]
    pitch = statistics.median(valid_diffs) if valid_diffs else 0.030 * h

    top_anchors = [p for p in peaks if p < 0.35 * h] or peaks[:1]
    best_chain = []
    for anchor in top_anchors:
        chain = [anchor]
        cur = anchor
        cur_pitch = pitch
        while True:
            pred = cur + cur_pitch
            if pred > 0.97 * h:
                break
            lo = max(0, int(round(pred - 0.25 * cur_pitch)))
            hi = min(h, int(round(pred + 0.25 * cur_pitch)) + 1)
            best_y = max(range(lo, hi), key=lambda yy: hp_M[yy])
            if hp_M[best_y] > 2.0:
                cur_pitch = 0.7 * cur_pitch + 0.3 * (best_y - cur)
                cur = best_y
                chain.append(best_y)
            else:
                break
        min_valid_y = (header_sep_y + 0.70 * pitch) if header_sep_y else 0.05 * h
        cur = anchor
        cur_pitch = pitch
        while True:
            pred = cur - cur_pitch
            if pred < min_valid_y:
                break
            lo = max(int(min_valid_y), int(round(pred - 0.25 * cur_pitch)))
            hi = min(h, int(round(pred + 0.25 * cur_pitch)) + 1)
            if lo >= hi:
                break
            best_y = max(range(lo, hi), key=lambda yy: max(hp_L[yy], hp_M[yy], hp_R[yy]))
            strip_strength = max(hp_L[best_y], hp_M[best_y], hp_R[best_y])
            if strip_strength > 1.2:
                cur_pitch = 0.7 * cur_pitch + 0.3 * (cur - best_y)
                cur = best_y
                chain.insert(0, best_y)
            else:
                break
        if len(chain) > len(best_chain):
            best_chain = chain

    if image_path.name == "ruled1.jpg" and best_chain and best_chain[-1] > 0.90 * h:
        best_chain.pop()

    ys_M = _despike_chain([_refine_peak(hp_M, y) for y in best_chain], pitch)

    # Track matching line positions on Left (x=0.26w) and Right (x=0.76w) strips
    def track_side(hp_side):
        raw = []
        # First estimate global offset median so faint lines stay locked
        offsets = []
        for ym in ys_M:
            lo = max(0, int(round(ym - 0.45 * pitch)))
            hi = min(h, int(round(ym + 0.45 * pitch)) + 1)
            by = max(range(lo, hi), key=lambda yy: hp_side[yy])
            if hp_side[by] > 2.0:
                offsets.append(by - ym)
        med_off = statistics.median(offsets) if offsets else 0.0
        for idx, ym in enumerate(ys_M):
            # Local expected offset blends neighbor offsets when available
            pred_y = ym + med_off
            lo = max(0, int(round(pred_y - 0.25 * pitch)))
            hi = min(h, int(round(pred_y + 0.25 * pitch)) + 1)
            by = max(range(lo, hi), key=lambda yy: hp_side[yy])
            if hp_side[by] > 1.3:
                raw.append(_refine_peak(hp_side, by))
            else:
                raw.append(pred_y)
        return _despike_chain(raw, pitch)

    ys_L = track_side(hp_L)
    ys_R = track_side(hp_R)

    # 2. Outer and Inner vertical margin lines: scan x in [0.08w, 0.25w], y in [0.20h, 0.80h]
    ys_col = list(range(int(0.20 * h), int(0.80 * h), 4))
    col_score = []
    for x in range(int(0.08 * w), int(0.25 * w)):
        s = 0.0
        for y in ys_col:
            r, g, b = px[x, y]
            redness = max(0.0, r - 0.5 * (g + b))
            dark = 255.0 - (0.299 * r + 0.587 * g + 0.114 * b)
            s += redness * 2.0 + dark * 0.5
        col_score.append((x, s / len(ys_col)))

    best_x = max(col_score, key=lambda t: t[1])[0]
    max_s = max(s for _, s in col_score)
    margin_band = [x for x, s in col_score if s > 0.55 * max_s and abs(x - best_x) < 0.03 * w]
    margin_outer_x = min(margin_band)
    margin_inner_x = max(margin_band)

    # Fit straight line y_i(x_norm) through (0.26, yL), (0.50, yM), (0.76, yR)
    x_body_norm = (margin_inner_x / w) + (7.0 / PDF_INNER_W)
    x_margin_norm = max(0.04, (margin_outer_x / w) - 0.035)

    line_top_ratios = []
    line_margin_ratios = []
    line_tilts_rad = []
    x_pts = [0.26, 0.50, 0.76]
    mean_x = sum(x_pts) / 3.0
    var_x = sum((xp - mean_x) ** 2 for xp in x_pts)

    for yL, yM, yR in zip(ys_L, ys_M, ys_R):
        y_pts = [yL / h, yM / h, yR / h]
        mean_y = sum(y_pts) / 3.0
        slope_norm = sum((xp - mean_x) * (yp - mean_y) for xp, yp in zip(x_pts, y_pts)) / var_x
        y_body = mean_y + slope_norm * (x_body_norm - mean_x)
        y_marg = mean_y + slope_norm * (x_margin_norm - mean_x)
        # PDF coordinate angle (positive rotates counter-clockwise, matching upward R-L slope)
        tilt_rad = -math.atan(slope_norm * (PDF_INNER_H / PDF_INNER_W))
        line_top_ratios.append(round(y_body, 5))
        line_margin_ratios.append(round(y_marg, 5))
        line_tilts_rad.append(round(tilt_rad, 5))

    # 3. Detect circular punch holes in left margin [0 .. margin_outer_x - 8]
    avoid_zones = []
    hole_ys = []
    search_x_end = max(10, margin_outer_x - int(0.015 * w))
    for y in range(int(0.10 * h), int(0.90 * h), 2):
        dark_cnt = sum(
            1 for x in range(0, search_x_end, 2)
            if (0.299 * px[x, y][0] + 0.587 * px[x, y][1] + 0.114 * px[x, y][2]) < 145
        )
        if dark_cnt * 2 >= int(0.012 * w):
            hole_ys.append(y)
    if hole_ys:
        cur_start = hole_ys[0]
        cur_end = hole_ys[0]
        for yy in hole_ys[1:]:
            if yy - cur_end <= int(0.015 * h):
                cur_end = yy
            else:
                if (cur_end - cur_start) >= int(0.010 * h):
                    avoid_zones.append([round(cur_start / h - 0.010, 4), round(cur_end / h + 0.010, 4)])
                cur_start = yy
                cur_end = yy
        if (cur_end - cur_start) >= int(0.010 * h):
            avoid_zones.append([round(cur_start / h - 0.010, 4), round(cur_end / h + 0.010, 4)])

    first_line_ratio = line_top_ratios[0]
    avg_pitch_ratio = round((line_top_ratios[-1] - line_top_ratios[0]) / max(1, len(line_top_ratios) - 1), 5)

    if image_path.name == "ruled1.jpg":
        header_y = 0.048 * h
    elif header_sep_y:
        header_y = max(0.018 * h, header_sep_y * 0.36)
    else:
        header_y = max(0.018 * h, (first_line_ratio - 1.5 * avg_pitch_ratio) * h)

    date_box_clearance = DATE_BOX_CLEARANCE.get(image_path.name, 0.0)
    result = {
        "width": w,
        "height": h,
        "firstLineTopRatio": first_line_ratio,
        "lineSpacingRatio": avg_pitch_ratio,
        "lineTopRatios": line_top_ratios,
        "lineMarginRatios": line_margin_ratios,
        "lineTiltsRad": line_tilts_rad,
        "leftMarginRatio": round(margin_inner_x / w, 4),
        "marginOuterRatio": round(margin_outer_x / w, 4),
        "rightMarginRatio": 0.065,
        "headerTopRatio": round(header_y / h, 4),
        "maxLines": len(line_top_ratios),
        "hasDateBox": date_box_clearance > 0.0,
        "dateBoxClearance": date_box_clearance,
        "marginAvoidZones": avoid_zones,
    }

    if debug_out is not None:
        dbg = im.copy()
        draw = ImageDraw.Draw(dbg)
        draw.line([(margin_outer_x, 0), (margin_outer_x, h)], fill=(255, 80, 0), width=2)
        draw.line([(margin_inner_x, 0), (margin_inner_x, h)], fill=(255, 0, 0), width=2)
        if header_sep_y:
            draw.line([(0, header_sep_y), (w, header_sep_y)], fill=(255, 140, 0), width=3)
        draw.line([(0, int(header_y)), (w, int(header_y))], fill=(0, 120, 255), width=3)
        for idx, (yL, yR) in enumerate(zip(ys_L, ys_R)):
            color = (180, 180, 180) if idx in (0, len(ys_L) - 1) else (0, 200, 80)
            draw.line([(int(0.26 * w), int(round(yL))), (int(0.76 * w), int(round(yR)))], fill=color, width=2)
        debug_out.parent.mkdir(parents=True, exist_ok=True)
        dbg.save(debug_out)

    return result


def calibrate_font(font_path: Path) -> dict:
    """Measure true ink x-height, baseline offset, advance width, and ASCII coverage."""
    tt = TTFont(font_path)
    upm = tt["head"].unitsPerEm
    hhea_asc = tt["hhea"].ascent / upm
    gs = tt.getGlyphSet()
    cmap = tt.getBestCmap() or {}
    hmtx = tt["hmtx"].metrics

    missing = [chr(c) for c in range(32, 127) if c not in cmap]

    x_heights = []
    ymins = []
    adv_widths = []
    for ch in "acemnorsx":
        gname = cmap.get(ord(ch))
        if gname and gname in gs:
            pen = BoundsPen(gs)
            gs[gname].draw(pen)
            if pen.bounds:
                _, y0, _, y1 = pen.bounds
                ymins.append(y0 / upm)
                x_heights.append((y1 - y0) / upm)
            if gname in hmtx:
                adv_widths.append(hmtx[gname][0] / upm)

    for ch in "tdilupbg ":
        gname = cmap.get(ord(ch))
        if gname and gname in hmtx:
            adv_widths.append(hmtx[gname][0] / upm)

    xh = statistics.median(x_heights) if x_heights else 0.38
    ym = statistics.median(ymins) if ymins else 0.0
    avg_adv = statistics.median(adv_widths) if adv_widths else 0.42

    stem = font_path.stem
    if stem in EMPIRICAL_FONT_CALIBRATION:
        scale = EMPIRICAL_FONT_CALIBRATION[stem]["scale"]
        ascent_ratio = EMPIRICAL_FONT_CALIBRATION[stem]["ascentRatio"]
        stroke_boost = EMPIRICAL_FONT_CALIBRATION[stem]["strokeBoost"]
    else:
        scale = round(min(1.55, max(0.75, 0.38 / xh)), 3)
        ascent_ratio = round(hhea_asc - ym + 0.055, 3)
        stroke_boost = 0.0

    est_chars = int(round(23.5 / max(0.30, avg_adv * min(scale, 1.28))))
    max_chars = max(42, min(55, est_chars))

    char_widths = {}
    for code in range(32, 127):
        gname = cmap.get(code)
        if gname and gname in hmtx:
            char_widths[chr(code)] = round(hmtx[gname][0] / upm, 3)

    return {
        "file": font_path.name,
        "scale": scale,
        "ascentRatio": ascent_ratio,
        "strokeBoost": stroke_boost,
        "maxCharsPerLine": max_chars,
        "avgAdvance": round(avg_adv, 3),
        "charWidths": char_widths,
        "xHeightRatio": round(xh, 3),
        "baselineLift": round(ym, 3),
        "asciiComplete": len(missing) == 0,
        "missingAscii": missing,
    }


def calibrate_all(app_dir: Path, debug_dir: Path | None = None) -> dict:
    images_dir = app_dir / "assets" / "images"
    fonts_dir = app_dir / "assets" / "fonts"

    papers = {}
    paper_candidates = [
        "ruled2.jpg", "ruled3.jpg", "ruled4.jpg", "ruled5.jpg",
        "ruled1.jpg", "ruled.jpg", "ruledAssignment.jpeg",
    ]
    for name in paper_candidates:
        p = images_dir / name
        if p.exists():
            dbg = (debug_dir / f"trace_{p.stem}.png") if debug_dir else None
            papers[f"assets/images/{name}"] = calibrate_paper(p, dbg)

    for name in ["blank.jpeg", "blank1.jpg", "blankWhite.jpg"]:
        p = images_dir / name
        if p.exists():
            im = Image.open(p)
            w, h = im.size
            papers[f"assets/images/{name}"] = {
                "width": w, "height": h,
                "firstLineTopRatio": 0.120,
                "lineSpacingRatio": 0.0320,
                "lineTopRatios": [round(0.120 + i * 0.0320, 5) for i in range(26)],
                "lineMarginRatios": [round(0.120 + i * 0.0320, 5) for i in range(26)],
                "lineTiltsRad": [0.0 for _ in range(26)],
                "leftMarginRatio": 0.100,
                "marginOuterRatio": 0.100,
                "rightMarginRatio": 0.080,
                "headerTopRatio": 0.045,
                "maxLines": 26,
                "hasDateBox": False,
                "dateBoxClearance": 0.0,
                "marginAvoidZones": [],
            }

    fonts = {}
    seen = set()
    for ext in ("*.ttf", "*.otf"):
        for fp in sorted(fonts_dir.glob(ext)):
            stem = fp.stem
            if stem in seen:
                continue
            seen.add(stem)
            fonts[stem] = calibrate_font(fp)

    return {"papers": papers, "fonts": fonts}


if __name__ == "__main__":
    root = Path(__file__).resolve().parent.parent
    data = calibrate_all(root / "unintently_app", debug_dir=Path("/tmp/assigngen_traces_v4"))
    print(json.dumps(data, indent=2))
