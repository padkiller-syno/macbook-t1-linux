#!/usr/bin/env python3
# Génère les images du thème Plymouth « manchot » à la taille de l'écran Retina (2880x1800), comme le thème pomme
# (../../../debian13/demarrage/genere.py) : le script du thème les met à l'échelle H/1800 de façon uniforme.
# Logo : manchot.svg (dessin original, CC0), versionné ; les PNG ne le sont pas.
# --apercu : dessine aussi apercu/*.png (écran complet réduit de moitié, pour juger sans redémarrer).
import os
import sys
import gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf

ICI = os.path.dirname(os.path.abspath(__file__))


def svg(nom, largeur, hauteur, corps):
    chemin = os.path.join(ICI, nom)
    src = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{largeur}" height="{hauteur}" '
           f'viewBox="0 0 {largeur} {hauteur}">{corps}</svg>')
    tmp = chemin + ".svg"
    with open(tmp, "w") as f:
        f.write(src)
    GdkPixbuf.Pixbuf.new_from_file_at_size(tmp, largeur, hauteur).savev(chemin, "png", [], [])
    os.remove(tmp)


# Manchot blanc : 130 px de haut sur 1800 (un peu plus que la pomme, 104 px : la silhouette est plus chargée)
LW, LH = 110, 130
GdkPixbuf.Pixbuf.new_from_file_at_size(os.path.join(ICI, "manchot.svg"), LW, LH).savev(
    os.path.join(ICI, "manchot.png"), "png", [], [])

# Champ du mot de passe : pilule blanche translucide, texte d'invite gris
CW, CH = 400, 56
svg("champ.png", CW, CH,
    f'<rect width="{CW}" height="{CH}" rx="{CH / 2}" fill="#fff" fill-opacity="0.18"/>'
    f'<text x="26" y="{CH / 2 + 9}" font-family="Inter" font-size="26" fill="#fff" fill-opacity="0.55">'
    'Saisir le mot de passe</text>')
svg("champ-vide.png", CW, CH,
    f'<rect width="{CW}" height="{CH}" rx="{CH / 2}" fill="#fff" fill-opacity="0.18"/>')

# Point de saisie et bouton flèche (apparaît dès le premier caractère)
svg("point.png", 14, 14, '<circle cx="7" cy="7" r="7" fill="#fff"/>')
svg("fleche.png", 40, 40,
    '<circle cx="20" cy="20" r="19" fill="none" stroke="#fff" stroke-opacity="0.85" stroke-width="2.5"/>'
    '<path d="M12 20h15M21 13.5l6.5 6.5-6.5 6.5" fill="none" stroke="#fff" stroke-width="3" '
    'stroke-linecap="round" stroke-linejoin="round"/>')

# Barre de progression du démarrage : piste grise et remplissage blanc
BW, BH = 280, 8
svg("barre-piste.png", BW, BH, f'<rect width="{BW}" height="{BH}" rx="{BH / 2}" fill="#fff" fill-opacity="0.25"/>')
svg("barre-plein.png", BW, BH, f'<rect width="{BW}" height="{BH}" rx="{BH / 2}" fill="#fff"/>')
print("images générées dans", ICI)

if "--apercu" in sys.argv:
    # Mêmes positions que manchot.script, écran 2880x1800 (k = 1), réduit de moitié
    W, H = 2880, 1800
    os.makedirs(os.path.join(ICI, "apercu"), exist_ok=True)

    def img(nom):
        return GdkPixbuf.Pixbuf.new_from_file(os.path.join(ICI, nom))

    def poser(fond, p, x, y):
        p.composite(fond, x, y, p.get_width(), p.get_height(), x, y, 1, 1, GdkPixbuf.InterpType.BILINEAR, 255)

    def ecran(nom, saisie, progression=0.0):
        fond = GdkPixbuf.Pixbuf.new(GdkPixbuf.Colorspace.RGB, True, 8, W, H)
        fond.fill(0x000000ff)
        logo = img("manchot.png")
        ly = int(H / 2 - logo.get_height() * 0.8)
        poser(fond, logo, (W - logo.get_width()) // 2, ly)
        if saisie is not None:
            champ = img("champ-vide.png" if saisie else "champ.png")
            cx, cy = (W - champ.get_width()) // 2, ly + logo.get_height() + 84
            poser(fond, champ, cx, cy)
            pt = img("point.png")
            for i in range(min(saisie, 13)):
                poser(fond, pt, cx + 28 + i * 24, cy + (champ.get_height() - pt.get_height()) // 2)
            if saisie:
                fl = img("fleche.png")
                poser(fond, fl, cx + champ.get_width() - fl.get_width() - 8, cy + (champ.get_height() - fl.get_height()) // 2)
        else:
            piste = img("barre-piste.png")
            bx, by = (W - piste.get_width()) // 2, ly + logo.get_height() + 96
            poser(fond, piste, bx, by)
            l = max(int(piste.get_width() * progression), piste.get_height())
            poser(fond, img("barre-plein.png").scale_simple(l, piste.get_height(), GdkPixbuf.InterpType.BILINEAR), bx, by)
        fond.scale_simple(W // 2, H // 2, GdkPixbuf.InterpType.HYPER).savev(
            os.path.join(ICI, "apercu", nom), "png", [], [])

    ecran("apercu-saisie-vide.png", 0)
    ecran("apercu-saisie.png", 9)
    ecran("apercu-demarrage.png", None, 0.45)
    print("aperçus dans", os.path.join(ICI, "apercu"))
