#!/bin/bash
# DSP « macOS 15,1 » des 4 haut-parleurs du MacBookPro13,3 (Debian 13, PipeWire 1.4 / WirePlumber 0.5).
# Chargé par WirePlumber (node.software-dsp) quand la sortie 4.0 apparaît ; la sortie brute est masquée.
# À lancer en utilisateur normal (pas de sudo). Prérequis :
#   sudo apt install lsp-plugins-lv2 bankstown-lv2
# Annuler : bash installer-dsp-macos.sh annuler
set -euo pipefail
cd "$(dirname "$0")"

WP=~/.config/wireplumber
PW=~/.config/pipewire/pipewire.conf.d
IR=~/.local/share/t2-dsp/15_1
CARTE=alsa_card.pci-0000_00_1f.3

relancer() { systemctl --user restart pipewire pipewire-pulse wireplumber; }

if [ "${1:-}" = annuler ]; then
  rm -f "$WP/wireplumber.conf.d/52-masquer-sortie-brute.conf" "$WP/dsp/mbp2016-macos.json" "$PW/10-rates.conf"
  relancer; echo "DSP retiré (sortie brute de nouveau visible)"; exit 0
fi

for p in lsp-plugins-lv2 bankstown-lv2; do
  dpkg -s "$p" >/dev/null 2>&1 || { echo "manque $p : sudo apt install lsp-plugins-lv2 bankstown-lv2"; exit 1; }
done

mkdir -p "$WP/wireplumber.conf.d" "$WP/dsp" "$PW" "$IR"
install -m644 ir/*.wav "$IR/"
sed "s#@IR_DIR@#$IR#g" wireplumber/mbp2016-macos.json > "$WP/dsp/mbp2016-macos.json"
sed "s#@DSP_JSON@#$WP/dsp/mbp2016-macos.json#" wireplumber/52-masquer-sortie-brute.conf \
  > "$WP/wireplumber.conf.d/52-masquer-sortie-brute.conf"
install -m644 pipewire/10-rates.conf "$PW/"

relancer
sleep 3
# Profil 4.0 : sans lui, le pilote envoie la stéréo aux 4 HP et le DSP n'a pas de cible.
id=$(pw-dump | python3 -c "import json,sys
print(next((o['id'] for o in json.load(sys.stdin) if o.get('info',{}).get('props',{}).get('device.name')=='$CARTE'),''))")
[ -n "$id" ] && wpctl set-profile "$id" 5 || echo "carte $CARTE non trouvée : choisir le profil « Surround 4.0 + entrée stéréo » à la main"
sleep 2
wpctl status | sed -n '/Filters:/,/Streams:/p'
