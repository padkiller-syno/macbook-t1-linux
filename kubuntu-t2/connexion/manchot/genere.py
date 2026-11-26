#!/usr/bin/env python3
# Fond de l'écran de connexion : aurore.svg (CC0) → aurore.png en 2880x1800 (écran Retina du MacBook Pro 15").
import os
import gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf

ICI = os.path.dirname(os.path.abspath(__file__))
GdkPixbuf.Pixbuf.new_from_file_at_size(os.path.join(ICI, "aurore.svg"), 2880, 1800).savev(
    os.path.join(ICI, "aurore.png"), "png", [], [])
print("aurore.png généré dans", ICI)
