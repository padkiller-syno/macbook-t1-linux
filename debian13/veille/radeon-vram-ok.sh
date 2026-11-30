#!/bin/sh
# La Radeon (Polaris, MacBookPro13,3) survivra-t-elle à la veille ? Code de sortie 0 = oui.
#
# Le firmware Apple laisse la VRAM à l'adresse 0. Après une veille (re-POST), le pilote d'origine
# perd alors la trace du tampon et le SMU ne redémarre pas (« SMU load firmware failed »).
# Un reset au chargement de amdgpu replace la VRAM à l'adresse du VBIOS (0xF400000000). Deux
# modules le font : amdgpu-t1 (patch local, vi_reset_quirks) et le pilote officiel à partir de
# la 7.4 (commit 92a5184787b8, « reset VI ASIC on Apple boards with VRAM at 0 »).
# On lit donc le résultat, pas le module : la ligne « VRAM: … 0x<base> » du journal noyau.
#
#   radeon-vram-ok             vérifie une fois
#   radeon-vram-ok --attendre  attend jusqu'à 90 s que amdgpu ait affiché sa ligne (démarrage)
n=1; [ "${1:-}" = --attendre ] && n=90
i=0
while [ $i -lt $n ]; do
  base=$(journalctl -k -b -o cat 2>/dev/null | sed -n 's/^amdgpu [0-9a-f:.]*: VRAM: [0-9]*M 0x\([0-9A-Fa-f]*\) .*/\1/p' | tail -1)
  if [ -n "$base" ]; then
    case "$base" in
      *[1-9A-Fa-f]*) exit 0 ;;          # adresse non nulle : reset fait
      *) echo "VRAM de la Radeon à l'adresse 0 : pas de reset au chargement" >&2; exit 1 ;;
    esac
  fi
  i=$((i + 1)); [ $i -lt $n ] && sleep 1
done
echo "Pas de ligne VRAM d'amdgpu dans le journal noyau" >&2
exit 1
