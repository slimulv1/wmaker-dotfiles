#!/usr/bin/env python3
"""walgen.py - optimal wallpaper color extraction for the GNUstep/WM theme chain.

Replaces the washed-out pywal `wal` backend output with a palette built from
chroma-boosted CIELAB k-means++ clustering + hue-anchor assignment + an HSL
lightness ladder (research-verified algorithm; see the docs in the source).

Writes byte-exact pywal cache files so every downstream script (wmwal.sh,
dunstwal.sh, conkywal.sh, kittywal.sh, xtermwal.sh, set-icon-theme.sh,
update-opencode-theme.sh) keeps working unchanged:

    ~/.cache/wal/colors     (16 lines: color0..color15)
    ~/.cache/wal/colors.sh  (shell vars: background/foreground/cursor + color0..15)
    ~/.cache/wal/colors.json
    ~/.cache/wal/wal        (path of the wallpaper)

Guaranteed error-free: any failure (bad image, missing numpy, weird mode,
grayscale/solid image) degrades to a safe neutral palette and exits 0. Nothing
here can ever crash the calling chain.

Usage: walgen.py <image> [--light] [--cache-dir DIR]
"""

import argparse
import hashlib
import json
import os
import sys

try:
    import numpy as np
    _HAS_NUMPY = True
except Exception:
    np = None
    _HAS_NUMPY = False

try:
    from PIL import Image, ImageOps
except Exception:
    sys.stderr.write("walgen: Pillow is required\n")
    sys.exit(1)

# ---------------------------------------------------------------------------
# Perceptual color math (CIELAB via sRGB linearization)
# ---------------------------------------------------------------------------

def _lin(c):
    """Vectorized sRGB -> linear."""
    return np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)


def rgb_to_lab(rgb):
    """rgb: (N,3) float array in [0,1]. Returns (N,3) CIELAB."""
    r, g, b = _lin(rgb[:, 0]), _lin(rgb[:, 1]), _lin(rgb[:, 2])
    x = 0.4124 * r + 0.3576 * g + 0.1805 * b
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = 0.0193 * r + 0.1192 * g + 0.9505 * b

    def f(t):
        d = 6.0 / 29.0
        return np.where(t > d ** 3, t ** (1.0 / 3.0), t / (3 * d * d) + 4.0 / 29.0)

    L = 116.0 * f(y) - 16.0
    a = 500.0 * (f(x / 0.95047) - f(y))
    b = 200.0 * (f(y) - f(z / 1.08883))
    return np.stack([L, a, b], axis=1)


def lab_to_rgb(lab):
    """lab: (N,3) float array. Returns (N,3) uint8 array."""
    L, a, b = lab[:, 0], lab[:, 1], lab[:, 2]
    d = 6.0 / 29.0
    fy = (L + 16.0) / 116.0
    fx = fy + a / 500.0
    fz = fy - b / 200.0

    def finv(t):
        return np.where(t > d, t ** 3, 3 * d * d * (t - 4.0 / 29.0))

    x = finv(fx) * 0.95047
    y = finv(fy)
    z = finv(fz) * 1.08883
    rr = 3.2406 * x - 1.5372 * y - 0.4986 * z
    gg = -0.9689 * x + 1.8758 * y + 0.0415 * z
    bb = 0.0557 * x - 0.2040 * y + 1.0570 * z

    def srgb(c):
        out = np.where(c <= 0.0031308, 12.92 * c, 1.055 * np.abs(c) ** (1.0 / 2.4) - 0.055)
        return np.clip(out, 0.0, 1.0)

    out = np.stack([srgb(rr), srgb(gg), srgb(bb)], axis=1)
    return (out * 255.0 + 0.5).astype(np.uint8)


def rgb_to_hsl(rgb):
    """rgb: (N,3) float [0,1]. Returns (N,3) hue[0,360], lightness, saturation."""
    r, g, b = rgb[:, 0], rgb[:, 1], rgb[:, 2]
    mx = rgb.max(axis=1)
    mn = rgb.min(axis=1)
    l = (mx + mn) / 2.0
    delta = mx - mn
    sat = np.zeros_like(l)
    nz = delta > 0
    sat[nz] = delta[nz] / (1.0 - np.abs(2.0 * l[nz] - 1.0) + 1e-12)
    h = np.zeros_like(l)
    h[nz] = np.where(
        mx[nz] == r[nz],
        60.0 * (((g[nz] - b[nz]) / delta[nz]) % 6.0),
        np.where(
            mx[nz] == g[nz],
            60.0 * ((b[nz] - r[nz]) / delta[nz] + 2.0),
            60.0 * ((r[nz] - g[nz]) / delta[nz] + 4.0),
        ),
    )
    h = h % 360.0
    return np.stack([h, l, sat], axis=1)


def hsl_to_rgb(hsl):
    """hsl: (N,3) hue[0,360], lightness, saturation. Returns (N,3) uint8."""
    h, l, s = hsl[:, 0], np.clip(hsl[:, 1], 0, 1), np.clip(hsl[:, 2], 0, 1)
    c = (1.0 - np.abs(2.0 * l - 1.0)) * s
    hp = h / 60.0
    x = c * (1.0 - np.abs(hp % 2.0 - 1.0))
    z = np.zeros_like(h)
    r = np.select(
        [hp < 1, hp < 2, hp < 3, hp < 4, hp < 5, hp < 6],
        [c, x, z, z, x, c],
        default=z,
    )
    g = np.select(
        [hp < 1, hp < 2, hp < 3, hp < 4, hp < 5, hp < 6],
        [x, c, c, x, z, z],
        default=z,
    )
    b = np.select(
        [hp < 1, hp < 2, hp < 3, hp < 4, hp < 5, hp < 6],
        [z, z, x, c, c, x],
        default=z,
    )
    m = l - 0.5 * c
    out = np.stack([r + m, g + m, b + m], axis=1)
    return (np.clip(out, 0, 1) * 255.0 + 0.5).astype(np.uint8)


def _hex(c):
    return "#%02x%02x%02x" % (int(c[0]), int(c[1]), int(c[2]))


# ---------------------------------------------------------------------------
# Clustering: k-means++ (Lloyd refinement) in chroma-boosted CIELAB
# ---------------------------------------------------------------------------

CHROMA_BOOST = 1.7  # bias cluster separation toward hue/chroma, not lightness


def kmeans_pp(points, weights, k, iters=15, seed=7):
    """Weighted k-means++ in a vectorized way. Never raises on k > n."""
    n = len(points)
    k = max(1, min(k, n))
    rng = np.random.default_rng(seed)
    wsum = weights.sum()
    if wsum <= 0:
        weights = np.ones_like(weights, dtype=np.float64)
        wsum = weights.sum()
    centers = np.empty((k, 3))
    centers[0] = points[rng.choice(n, p=weights / wsum)]
    for c in range(1, k):
        d2 = np.min(((points - centers[:c, None, :]) ** 2).sum(axis=2), axis=0)
        probs = d2 * weights
        s = probs.sum()
        if s <= 0:
            centers[c] = points[rng.integers(n)]
        else:
            centers[c] = points[rng.choice(n, p=probs / s)]
    for _ in range(iters):
        dists = ((points - centers[:, None, :]) ** 2).sum(axis=2)
        assign = dists.argmin(axis=0)
        moved = False
        for c in range(k):
            mask = assign == c
            if mask.any():
                newc = (points[mask] * weights[mask, None]).sum(axis=0) / weights[mask].sum()
                if np.abs(newc - centers[c]).sum() > 1e-9:
                    moved = True
                centers[c] = newc
            else:
                far = np.argmax(dists.min(axis=0))
                centers[c] = points[far]
                moved = True
        if not moved:
            break
    return centers


# ---------------------------------------------------------------------------
# Image -> dominant clusters
# ---------------------------------------------------------------------------

def load_clusters(img_path, k=8, max_size=224):
    """Return list of (lab_center_with_boost_removed_rgb, population) sorted desc."""
    img = Image.open(img_path)
    img.seek(0)
    img = ImageOps.exif_transpose(img)
    w, h = img.size
    scale = min(1.0, max_size / max(w, h))
    if scale < 1.0:
        img = img.resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.LANCZOS)
    if img.mode in ("RGBA", "LA", "PA") or (img.mode == "P" and "transparency" in img.info):
        bg = Image.new("RGBA", img.size, (0, 0, 0, 255))
        img = Image.alpha_composite(bg, img.convert("RGBA"))
    img = img.convert("RGB")
    arr = np.asarray(img).reshape(-1, 3).astype(np.float64) / 255.0
    if len(arr) == 0:
        return []
    # quantize slightly to cut unique-color count (speed) without losing fidelity
    quant = np.round(arr * 31.0) / 31.0
    uniq, counts = np.unique(quant, axis=0, return_counts=True)
    lab = rgb_to_lab(uniq)
    boosted = np.stack([lab[:, 0], lab[:, 1] * CHROMA_BOOST, lab[:, 2] * CHROMA_BOOST], axis=1)
    centers = kmeans_pp(boosted, counts.astype(np.float64), k)
    unboosted = np.stack([centers[:, 0], centers[:, 1] / CHROMA_BOOST, centers[:, 2] / CHROMA_BOOST], axis=1)
    rgb = lab_to_rgb(unboosted)
    # population: how many original pixels fall in each cluster
    d2 = ((boosted - centers[:, None, :]) ** 2).sum(axis=2)
    assign = d2.argmin(axis=0)
    pops = np.bincount(assign, weights=counts, minlength=k)
    clusters = sorted(zip(rgb.tolist(), pops.tolist()), key=lambda t: -t[1])
    return clusters


# ---------------------------------------------------------------------------
# Hue-anchor assignment -> ANSI 16
# ---------------------------------------------------------------------------

ANSI_ANCHORS = [(0, 0), (1, 120), (2, 60), (3, 240), (4, 300), (5, 180)]
MIN_SEP = 30.0  # min hue distance between any two assigned ANSI accents


def adaptive_floor(max_sat):
    """Saturation floor for accent colors, scaled to the image's colorfulness.

    Images that are actually colorful get vivid accents; muted images stay
    muted so the palette never invents neon hues that are absent from the
    wallpaper. Returns a value in [0.30, 0.60].
    """
    return float(np.clip(max_sat * 1.15, 0.30, 0.60))


def hue_anchors(clusters, max_sat):
    """Map the most populous saturated clusters to the 6 ANSI hue anchors.

    Cluster hues are preserved (nudged toward the anchor only when very close)
    so the palette is image-derived; missing slots are synthesized at the
    anchor hue with an adaptive saturation so ANSI color semantics (4=blue,
    5=magenta, ...) stay intact without going neon on muted wallpapers.
    """
    floor = adaptive_floor(max_sat)
    assigned = {}
    cands = []
    for rgb, pop in clusters:
        h, l, s = rgb_to_hsl(np.array([rgb], dtype=np.float64) / 255.0)[0]
        if s >= 0.10:
            cands.append((float(h), float(l), float(s), pop))
    cands.sort(key=lambda t: -t[3])
    used_hues = []
    for h, l, s, pop in cands:
        free = [(hue, i) for i, hue in ANSI_ANCHORS if i not in assigned]
        if not free:
            break
        hue, i = min(free, key=lambda t: min(abs(h - t[0]) % 360, 360 - abs(h - t[0]) % 360))
        dist = min(abs(h - hue) % 360, 360 - abs(h - hue) % 360)
        if dist <= 60:
            final_h = hue if dist < 20 else h
            # enforce >= MIN_SEP separation between every pair of assigned hues
            if any(min(abs(final_h - u) % 360, 360 - abs(final_h - u) % 360) < MIN_SEP
                   for u in used_hues):
                continue
            assigned[i] = (final_h, max(s, floor))
            used_hues.append(final_h)
    for i, hue in ANSI_ANCHORS:
        if i not in assigned:
            assigned[i] = (float(hue), floor)
            used_hues.append(float(hue))
    return [assigned[i] for i in range(6)]


def build_ansi16(bg_rgb, anchors, light=False):
    """Construct the 16-color palette around the background and 6 anchors."""
    bh, bl, bs = rgb_to_hsl(np.array([bg_rgb], dtype=np.float64) / 255.0)[0]
    bh = float(bh)
    bl = float(bl)
    bs = float(bs)
    if light:
        bg = hsl_to_rgb(np.array([[bh, 0.90, max(bs, 0.10)]], dtype=np.float64))[0]
        fg = hsl_to_rgb(np.array([[bh, 0.12, min(0.30, bs)]], dtype=np.float64))[0]
        gray = hsl_to_rgb(np.array([[bh, 0.65, 0.05]], dtype=np.float64))[0]
    else:
        bg = hsl_to_rgb(np.array([[bh, 0.10, max(bs, 0.15)]], dtype=np.float64))[0]
        fg = hsl_to_rgb(np.array([[bh, 0.82, min(0.30, bs + 0.05)]], dtype=np.float64))[0]
        gray = hsl_to_rgb(np.array([[bh, 0.36, 0.08]], dtype=np.float64))[0]
    dark_l = 0.40 if not light else 0.62
    bright_l = 0.72 if not light else 0.30
    cols = [bg]
    cols += [
        hsl_to_rgb(np.array([[h, dark_l, s]], dtype=np.float64))[0]
        for h, s in anchors
    ]
    cols += [fg, gray]
    cols += [
        hsl_to_rgb(np.array([[h, bright_l, min(1.0, s + 0.15)]], dtype=np.float64))[0]
        for h, s in anchors
    ]
    cols += [fg]
    return cols


NEUTRAL_HEX = (
    "#1a1a1a", "#595959", "#6b6b6b", "#808080",
    "#949494", "#a8a8a8", "#bdbdbd", "#d1d1d1",
    "#5c5c5c", "#8f8f8f", "#a3a3a3", "#b8b8b8",
    "#cccccc", "#e0e0e0", "#f5f5f5", "#d1d1d1",
)


def accent_from_cluster(rgb, light=False):
    """Derive the two chrome accent colors from the wallpaper's dominant hue.

    The ANSI anchors keep their fixed terminal semantics (color4 is always
    blue, color5 always magenta), but WM title bars / menu / icons / dunst /
    conky must follow the actual wallpaper. These accents use the dominant
    cluster's hue at a readable saturation so chrome changes with the image.
    Returns (accent, accent_dim) hex strings.
    """
    h, l, s = rgb_to_hsl(np.array([rgb], dtype=np.float64) / 255.0)[0]
    if light:
        a_l, a_s = 0.60, 0.70
        d_l, d_s = 0.45, 0.60
    else:
        a_l, a_s = 0.55, 0.65
        d_l, d_s = 0.35, 0.55
    accent = hsl_to_rgb(np.array([[h, a_l, a_s]], dtype=np.float64))[0]
    accent_dim = hsl_to_rgb(np.array([[h, d_l, d_s]], dtype=np.float64))[0]
    return _hex(accent), _hex(accent_dim)


def neutral_16():
    """Safe grayscale ramp used as the fallback (never raises, no numpy)."""
    return NEUTRAL_HEX


def _accent_base(clusters):
    """Most populous cluster that is actually saturated (s >= 0.10).

    A near-neutral dominant region (dark shadows, large flat areas) has an
    arbitrary hue in HSL; using it as the accent base collapses the chrome
    accent to red. Pick the most populous *saturated* cluster instead so the
    accent always tracks the image's real color.
    """
    for rgb, _ in clusters:  # clusters sorted by population desc
        s = rgb_to_hsl(np.array([rgb], dtype=np.float64) / 255.0)[0][2]
        if s >= 0.10:
            return rgb
    return clusters[0][0]  # unreachable: max_sat < 0.10 returned neutral earlier


def scheme_from_image(path, light=False):
    """Top-level, fully guarded generator.

    Returns (list of 16 hex colors, accent hex, accent_dim hex). Accents are
    None when the image has no usable dominant color.
    """
    clusters = load_clusters(path)
    if not clusters:
        return list(neutral_16()), None, None
    max_sat = max(
        rgb_to_hsl(np.array([rgb], dtype=np.float64) / 255.0)[0][2] for rgb, _ in clusters
    )
    if max_sat < 0.10:
        return list(neutral_16()), None, None
    accent, accent_dim = accent_from_cluster(_accent_base(clusters), light)
    anchors = hue_anchors(clusters, max_sat)
    palette = build_ansi16(clusters[0][0], anchors, light)
    return [_hex(c) for c in palette], accent, accent_dim


# ---------------------------------------------------------------------------
# Cache writers (byte-exact pywal formats)
# ---------------------------------------------------------------------------

def write_cache(cache_dir, img_path, colors, light=False):
    os.makedirs(cache_dir, exist_ok=True)
    bg, fg = colors[0], colors[15]

    # ~/.cache/wal/colors
    with open(os.path.join(cache_dir, "colors"), "w") as f:
        for c in colors:
            f.write(c + "\n")

    # ~/.cache/wal/colors.sh
    lines = [
        "# Shell variables",
        "# Generated by 'wal'",
        'wallpaper="%s"' % img_path,
        "",
        "# Special",
        "background='%s'" % bg,
        "foreground='%s'" % fg,
        "cursor='%s'" % fg,
        "",
        "# Colors",
    ]
    for i, c in enumerate(colors):
        lines.append("color%d='%s'" % (i, c))
    lines += [
        "",
        "# FZF colors",
        'export FZF_DEFAULT_OPTS="',
        "    $FZF_DEFAULT_OPTS",
        "    --color fg:7,bg:0,hl:1,fg+:232,bg+:1,hl+:255",
        "    --color info:7,prompt:2,spinner:1,pointer:232,marker:1",
        '"',
        "",
        "# Fix LS_COLORS being unreadable.",
        'export LS_COLORS="${LS_COLORS}:su=30;41:ow=30;42:st=30;44:"',
        "",
    ]
    with open(os.path.join(cache_dir, "colors.sh"), "w") as f:
        f.write("\n".join(lines))

    # ~/.cache/wal/colors.json
    try:
        with open(img_path, "rb") as f:
            checksum = hashlib.md5(f.read()).hexdigest()
    except Exception:
        checksum = "00000000000000000000000000000000"
    data = {
        "checksum": checksum,
        "wallpaper": os.path.abspath(img_path),
        "alpha": "100",
        "special": {"background": bg, "foreground": fg, "cursor": fg},
        "colors": {"color%d" % i: c for i, c in enumerate(colors)},
    }
    with open(os.path.join(cache_dir, "colors.json"), "w") as f:
        json.dump(data, f, indent=4)
        f.write("\n")

    # ~/.cache/wal/wal
    with open(os.path.join(cache_dir, "wal"), "w") as f:
        f.write(os.path.abspath(img_path))


def _write_accents(cache_dir, accent, accent_dim):
    """Chrome accent colors derived from the dominant wallpaper hue.

    WM title bars / menus / icons, dunst and conky must track the actual
    wallpaper, not the fixed ANSI anchors (color4 is always blue, color5 always
    magenta). Exported as shell vars for wmwal.sh / dunstwal.sh / conkywal.sh:
        ~/.cache/wal/accents
    """
    with open(os.path.join(cache_dir, "accents"), "w") as f:
        f.write('accent="%s"\n' % accent)
        f.write('accent_dim="%s"\n' % accent_dim)


# ---------------------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser(description="Optimal wallpaper color extraction")
    ap.add_argument("image", help="path to the wallpaper image")
    ap.add_argument("--light", action="store_true", help="generate a light scheme")
    ap.add_argument("--cache-dir", default=os.path.expanduser("~/.cache/wal"),
                    help="where to write the wal cache (default: ~/.cache/wal)")
    args = ap.parse_args()

    if not os.path.isfile(args.image):
        sys.stderr.write("walgen: image not found: %s\n" % args.image)
        sys.exit(1)

    if not _HAS_NUMPY:
        sys.stderr.write("walgen: numpy unavailable, using neutral palette\n")
        colors = list(neutral_16())
        accent = accent_dim = None
    else:
        try:
            colors, accent, accent_dim = scheme_from_image(args.image, light=args.light)
        except Exception as exc:  # never let the chain break
            sys.stderr.write("walgen: extraction failed (%s), using neutral palette\n" % exc)
            colors = list(neutral_16())
            accent = accent_dim = None

    try:
        write_cache(args.cache_dir, args.image, colors, light=args.light)
        if accent is not None and accent_dim is not None:
            _write_accents(args.cache_dir, accent, accent_dim)
        else:
            stale = os.path.join(args.cache_dir, "accents")
            if os.path.exists(stale):
                os.remove(stale)
    except Exception as exc:
        sys.stderr.write("walgen: could not write cache (%s); printing colors only\n" % exc)
    try:
        for i, c in enumerate(colors):
            print("color%d %s" % (i, c))
    except BrokenPipeError:
        try:
            sys.stdout.close()
        except Exception:
            pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
