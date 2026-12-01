#!/bin/sh
# DSP t2-dsp chargés par WirePlumber, sorties brutes masquées (01/12/2026). Lancer en utilisateur (sudo pour le détournement).
set -e
cd "$(dirname "$0")"
f=/etc/pipewire/pipewire.conf.d/51-t2-dsp.conf
[ -e "$f.off" ] || sudo dpkg-divert --local --rename --divert "$f.off" --add "$f"
python3 extraire-graphes.py
install -Dm644 52-t2-dsp.conf ~/.config/wireplumber/wireplumber.conf.d/52-t2-dsp.conf
install -Dm644 10-min-quantum.conf ~/.config/pipewire/pipewire.conf.d/10-min-quantum.conf
systemctl --user restart pipewire pipewire-pulse wireplumber
# Retour arrière : rm des deux fichiers ci-dessus, sudo dpkg-divert --rename --remove "$f", relance.
