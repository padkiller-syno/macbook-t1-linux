#!/bin/sh
# MacBook Pro 2016 (Debian 13, GNOME) : thème Plymouth « manchot » du T2 à la place de « pomme ».
# Même thème que kubuntu-t2/demarrage/manchot (script multi-écrans, sans effet ici : pas de Touch Bar DRM sur le T1).
# Debian choisit le thème par plymouthd.conf (plymouth-set-default-theme), pas par une alternative comme Kubuntu.
# Tous les initramfs sont refaits : le thème est copié dedans, et GRUB peut démarrer un autre noyau que le courant.
#
#   sudo sh install-manchot-debian.sh            installe (sauvegarde plymouthd.conf + initramfs du noyau courant)
#   sudo sh install-manchot-debian.sh annuler    remet le thème pomme (le dossier manchot est gardé)
set -eu
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo"; exit 1; }
ICI=$(cd "$(dirname "$0")" && pwd)
if [ -d "$ICI/manchot" ]; then SRC=$ICI/manchot; else SRC=$ICI/../../kubuntu-t2/demarrage/manchot; fi
DEST=/usr/share/plymouth/themes/manchot
CONF=/etc/plymouth/plymouthd.conf
K=$(uname -r)

if [ "${1:-}" = annuler ]; then
  plymouth-set-default-theme pomme
  update-initramfs -u -k all
  echo "== pomme remise"; exit 0
fi

B=/root/backup_plymouth/$(date +%Y%m%d%H%M%S)-manchot
install -d -m 700 "$B"
cp -p "$CONF" "$B"/
cp -p /boot/initrd.img-"$K" "$B"/
echo "== sauvegarde : $B (thème d'avant : $(plymouth-set-default-theme))"

[ -f "$SRC"/manchot.png ] || { echo "PNG absents de $SRC (lancer genere.py)"; exit 1; }
install -d "$DEST"
install -m 644 "$SRC"/manchot.plymouth "$SRC"/manchot.script "$SRC"/*.png "$DEST"/
plymouth-set-default-theme manchot
grep -v '^#' "$CONF"
update-initramfs -u -k all
echo "== initramfs ($K) :"
lsinitramfs /boot/initrd.img-"$K" | grep -E "themes/manchot/|plymouthd.conf|renderers/drm|plymouth/script.so" | sort
echo "== OK : redémarre pour voir le manchot."
