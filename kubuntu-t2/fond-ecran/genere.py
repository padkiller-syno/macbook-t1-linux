#!/usr/bin/env python3
# Fond d'écran « Manchot » pour KDE Plasma, assorti aux écrans de démarrage et de connexion :
#   nuit (thème sombre) = ../connexion/manchot/aurore.svg (aurore australe sur la banquise, CC0) ;
#   jour (thème clair)  = même dessin repeint à l'aube : ciel pastel, banquise claire, aurore presque effacée.
# Paquet KDE écrit dans ~/.local/share/wallpapers/Manchot (contents/images = clair, contents/images_dark = sombre) ;
# Plasma bascule seul entre les deux selon le jeu de couleurs. Tailles : écran interne 3360x2100 (16:10) et 2560x1440 (16:9).
# --apercu : aperçus réduits dans apercu/.
import json
import os
import re
import sys
import gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf

ICI = os.path.dirname(os.path.abspath(__file__))
NUIT = os.path.join(ICI, "..", "connexion", "manchot", "aurore.svg")
PAQUET = os.path.expanduser("~/.local/share/wallpapers/Manchot")

# Couleurs nuit → aube (même ordre que dans aurore.svg)
AUBE = {
    "#03040d": "#6f8fc9", "#0a1230": "#a9b9e0", "#14305a": "#efc6cf", "#1d4a72": "#fbe0d2",   # ciel
    "#2a5f86": "#e9f4fb", "#173a5a": "#bcdcef", "#050a18": "#7fa9cc",                       # banquise
    "#163650": "#a7c4de", "#7fc3e8": "#ffffff",                                             # montagnes, horizon
    "#4fe3c1": "#ffd7c2", "#7dffd0": "#ffffff", "#02060e": "#24324a",                       # halo, voile, manchots
}


def jour(svg):
    svg = re.sub(r"<!-- Étoiles -->\s*<g fill=\"#fff\">.*?</g>", "", svg, flags=re.S)
    for a, b in AUBE.items():
        svg = svg.replace(a, b)
    # Aurore : rideaux très pâles (rose et lilas) au lieu du vert et du violet
    svg = svg.replace("#3dffb0", "#ffffff").replace("#1fd2c0", "#ffe6f0")
    svg = svg.replace("#b46cff", "#f4c6ff").replace("#9a5cff", "#e9c2ff").replace("#4f7dff", "#cfe0ff")
    svg = svg.replace('stop-opacity="0.55"', 'stop-opacity="0.35"')
    return svg


def rendre(src_svg, nom, w, h):
    tmp = os.path.join(PAQUET, ".tmp.svg")
    with open(tmp, "w") as f:
        f.write(src_svg)
    # Dessin en 16:10 : pour le 16:9 on le rend plus large et on recadre le haut du ciel (horizon gardé)
    rh = int(w * 1800 / 2880)
    p = GdkPixbuf.Pixbuf.new_from_file_at_size(tmp, w, rh)
    os.remove(tmp)
    if rh != h:
        p = p.new_subpixbuf(0, rh - h - int((rh - h) * 0.25), w, h).copy()
    p.savev(nom, "png", [], [])
    return p


svg_nuit = open(NUIT).read()
svg_jour = jour(svg_nuit)
for d in ("images", "images_dark"):
    os.makedirs(os.path.join(PAQUET, "contents", d), exist_ok=True)
apercus = []
for (w, h) in ((3360, 2100), (2560, 1440)):
    pj = rendre(svg_jour, os.path.join(PAQUET, "contents", "images", f"{w}x{h}.png"), w, h)
    pn = rendre(svg_nuit, os.path.join(PAQUET, "contents", "images_dark", f"{w}x{h}.png"), w, h)
    if w == 3360:
        apercus = [("jour", pj), ("nuit", pn)]
pj.scale_simple(640, 360, GdkPixbuf.InterpType.HYPER).savev(os.path.join(PAQUET, "contents", "screenshot.png"), "png", [], [])
with open(os.path.join(PAQUET, "metadata.json"), "w") as f:
    json.dump({"KPlugin": {"Id": "Manchot", "Name": "Manchot",
                           "Description": "Banquise et aurore australe, jour et nuit (CC0)",
                           "License": "CC0-1.0", "Authors": [{"Name": "benoit"}]}}, f, indent=2, ensure_ascii=False)
print("paquet écrit dans", PAQUET)

if "--apercu" in sys.argv:
    os.makedirs(os.path.join(ICI, "apercu"), exist_ok=True)
    for nom, p in apercus:
        p.scale_simple(1440, 900, GdkPixbuf.InterpType.HYPER).savev(os.path.join(ICI, "apercu", f"{nom}.png"), "png", [], [])
    print("aperçus dans", os.path.join(ICI, "apercu"))
