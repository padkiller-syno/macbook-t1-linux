#!/usr/bin/env python3
"""Icônes de la page Plexamp (T2), ajoutées à la fin de stock_icons.rs de t1bridge (branche t2-port).

Les autres masques de stock_icons.rs viennent de debian13/touchbar/touchbar-icons.py (généré sur le 2016) :
on ne régénère pas tout ici, l'Adwaita du T2 n'est pas la même version. Relancer = remplacer le bloc.

  python3 plexamp-icons.py ~/git/t1/t1bridge-t2/crates/t1-touchbar/src/stock_icons.rs
"""
import math
import sys

import cairo
import gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf

ADW = "/usr/share/icons/Adwaita/symbolic/"
ICON = 28
MARK = "// --- page Plexamp (plexamp-icons.py) ---"


def svg_mask(path, size):
    pb = GdkPixbuf.Pixbuf.new_from_file_at_size(ADW + path, size, size)
    w, h, n, rs = pb.get_width(), pb.get_height(), pb.get_n_channels(), pb.get_rowstride()
    data = pb.get_pixels()
    return w, h, [data[y * rs + x * n + 3] for y in range(h) for x in range(w)]


def drawn(w, h, painter):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    ctx = cairo.Context(surf)
    ctx.set_source_rgba(1, 1, 1, 1)
    painter(ctx)
    surf.flush()
    data, stride = surf.get_data(), surf.get_stride()
    return w, h, [data[y * stride + x * 4 + 3] for y in range(h) for x in range(w)]


def heart(size, filled):
    def p(ctx):
        s = size
        ctx.move_to(s / 2, s * 0.86)
        ctx.curve_to(s * 0.10, s * 0.58, s * 0.02, s * 0.34, s * 0.16, s * 0.20)
        ctx.curve_to(s * 0.30, s * 0.06, s * 0.46, s * 0.12, s / 2, s * 0.26)
        ctx.curve_to(s * 0.54, s * 0.12, s * 0.70, s * 0.06, s * 0.84, s * 0.20)
        ctx.curve_to(s * 0.98, s * 0.34, s * 0.90, s * 0.58, s / 2, s * 0.86)
        ctx.close_path()
        if filled:
            ctx.fill()
        else:
            ctx.set_line_width(2.2)
            ctx.set_line_join(cairo.LINE_JOIN_ROUND)
            ctx.stroke()
    return drawn(size, size, p)


def radio_waves(size):
    """Point central et deux paires d'ondes : la radio de l'artiste."""
    def p(ctx):
        c = size / 2
        ctx.arc(c, c, size * 0.09, 0, 2 * math.pi)
        ctx.fill()
        ctx.set_line_width(2.2)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        for radius in (size * 0.24, size * 0.40):
            for start in (-0.28 * math.pi, 0.72 * math.pi):
                ctx.new_sub_path()
                ctx.arc(c, c, radius, start, start + 0.56 * math.pi)
            ctx.stroke()
    return drawn(size, size, p)


icons = {
    "HEART": heart(ICON, True),
    "HEART_OUTLINE": heart(ICON, False),
    "SHUFFLE": svg_mask("status/media-playlist-shuffle-symbolic.svg", ICON),
    "REPEAT": svg_mask("status/media-playlist-repeat-symbolic.svg", ICON),
    "REPEAT_ONE": svg_mask("status/media-playlist-repeat-song-symbolic.svg", ICON),
    "QUEUE": svg_mask("actions/view-list-symbolic.svg", ICON),
    "RADIO": radio_waves(ICON),
    "MORE": svg_mask("actions/view-more-horizontal-symbolic.svg", ICON),
}


def main(path):
    with open(path, encoding="utf-8") as handle:
        source = handle.read()
    source = source.split("\n" + MARK)[0].rstrip() + "\n"
    out = ["", MARK, ""]
    for name, (w, h, px) in icons.items():
        out.append(f"const {name}_PIXELS: &[u8] = &[")
        for i in range(0, len(px), 24):
            out.append("    " + ", ".join(str(v) for v in px[i:i + 24]) + ",")
        out += ["];", "", f"pub(crate) const {name}: AlphaMask = AlphaMask {{",
                f"    width: {w},", f"    height: {h},", f"    pixels: {name}_PIXELS,", "};", ""]
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(source + "\n".join(out).rstrip() + "\n")


if __name__ == "__main__":
    main(sys.argv[1])
