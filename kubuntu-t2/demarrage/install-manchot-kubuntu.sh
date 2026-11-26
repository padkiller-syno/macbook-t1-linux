#!/bin/sh
# MacBook Pro T2 (Kubuntu) : thème Plymouth « manchot » (manchot blanc, clin d'œil à Tux) à la place de « pomme ».
# Même script que la pomme : plus grand écran (la Touch Bar appletbdrm est vue comme un écran), disposition recalculée
# à chaque changement d'écran, DeviceScale=1 (sinon demi-taille dans le quart haut gauche, échelle HiDPI).
# Kubuntu choisit le thème par l'alternative default.plymouth (pas de plymouth-set-default-theme).
# appletbdrm (Touch Bar) est retiré de l'initramfs (hook initramfs-sans-appletbdrm) : sinon Plymouth lâche simpledrm pour
# lui, échoue à l'ouvrir et affiche le thème texte (constaté au boot du 26/11 avec plymouth.debug).
#
#   sudo sh install-manchot-kubuntu.sh           installe (PNG générés au besoin, sauvegarde, initramfs)
#   sudo sh install-manchot-kubuntu.sh debug     idem + plymouth.debug au prochain boot (/var/log/plymouth-debug.log)
#   sudo sh install-manchot-kubuntu.sh sans-debug   retire plymouth.debug de GRUB
#   sudo sh install-manchot-kubuntu.sh annuler   remet le thème pomme (le dossier manchot est gardé)
set -eu
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo"; exit 1; }
SRC=$(cd "$(dirname "$0")/manchot" && pwd)
DEST=/usr/share/plymouth/themes/manchot
ALT=/usr/share/plymouth/themes/default.plymouth
CONF=/etc/plymouth/plymouthd.conf
DBG=/etc/default/grub.d/99-plymouth-debug.cfg
K=$(uname -r)

case "${1:-}" in
  sans-debug)
    rm -f "$DBG"; update-grub; echo "== plymouth.debug retiré"; exit 0 ;;
  annuler)
    update-alternatives --set default.plymouth /usr/share/plymouth/themes/pomme/pomme.plymouth
    rm -f /etc/initramfs-tools/hooks/zz-sans-appletbdrm
    update-initramfs -u -k "$K"; echo "== pomme remise"; exit 0 ;;
esac

# Sauvegarde de l'état d'avant : thème choisi, plymouthd.conf, initramfs du noyau courant
B=/root/backup_plymouth/$(date +%Y%m%d%H%M%S)-manchot
install -d -m 700 "$B"
update-alternatives --query default.plymouth > "$B"/alternative-default.plymouth.txt
cp -p "$CONF" "$B"/ 2>/dev/null || true
cp -p /boot/initrd.img-"$K" "$B"/
echo "== sauvegarde : $B"

[ -f "$SRC"/manchot.png ] || sudo -u "${SUDO_USER:-root}" python3 -I "$SRC"/genere.py
install -d "$DEST"
install -m 644 "$SRC"/manchot.plymouth "$SRC"/manchot.script "$SRC"/*.png "$DEST"/
update-alternatives --install "$ALT" default.plymouth "$DEST"/manchot.plymouth 210
update-alternatives --set default.plymouth "$DEST"/manchot.plymouth
if ! grep -q '^DeviceScale=1$' "$CONF" 2>/dev/null; then
  grep -q '^\[Daemon\]$' "$CONF" 2>/dev/null || printf '[Daemon]\n' >> "$CONF"
  sed -i '/^\[Daemon\]$/a DeviceScale=1' "$CONF"
fi
grep -v '^#' "$CONF"

if [ "${1:-}" = debug ]; then
  printf '# Temporaire (thème manchot) : journal de Plymouth dans /var/log/plymouth-debug.log\nGRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT plymouth.debug"\n' > "$DBG"
  update-grub
fi

install -m 755 "$(dirname "$0")"/initramfs-sans-appletbdrm /etc/initramfs-tools/hooks/zz-sans-appletbdrm
update-initramfs -u -k "$K"
echo "== initramfs ($K) :"
lsinitramfs /boot/initrd.img-"$K" | grep -E "themes/manchot/|plymouthd.conf|default.plymouth|renderers/drm|plymouth/script.so|appletbdrm" | sort
lsinitramfs /boot/initrd.img-"$K" | grep -q appletbdrm && echo "!! appletbdrm encore dans l'initramfs" || echo "== appletbdrm absent de l'initramfs : OK"
echo "== OK : redémarre pour voir le manchot."
