#!/bin/sh
# MacBook Pro T2 (Kubuntu) : thème SDDM « manchot » (écran de connexion façon macOS, version Linux), assorti au thème
# Plymouth du même nom (../demarrage/install-manchot-kubuntu.sh).
# Kubuntu fixe le thème dans /etc/sddm.conf.d/20-kubuntu.conf : on le surcharge par 30-manchot.conf (lu après).
# Aperçu sans root ni redémarrage : sddm-greeter-qt6 --test-mode --theme <ce dossier>/manchot
#
#   sudo sh install-manchot-sddm.sh           installe et active (pris en compte à la prochaine déconnexion / au boot)
#   sudo sh install-manchot-sddm.sh annuler   revient au thème kubuntu (le dossier du thème est gardé)
set -eu
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo"; exit 1; }
SRC=$(cd "$(dirname "$0")/manchot" && pwd)
DEST=/usr/share/sddm/themes/manchot
CONF=/etc/sddm.conf.d/30-manchot.conf

if [ "${1:-}" = annuler ]; then
  rm -f "$CONF"; echo "== thème kubuntu remis"; exit 0
fi

B=/root/backup_sddm/$(date +%Y%m%d%H%M%S)-manchot
install -d -m 700 "$B"
cp -a /etc/sddm.conf.d "$B"/
echo "== sauvegarde : $B"

[ -f "$SRC"/aurore.png ] || sudo -u "${SUDO_USER:-root}" python3 -I "$SRC"/genere.py
install -d "$DEST"
install -m 644 "$SRC"/Main.qml "$SRC"/metadata.desktop "$SRC"/manchot.svg "$SRC"/aurore.png "$DEST"/
# Nom du système affiché en bas à gauche, lu au moment de l'installation
. /etc/os-release
sed "s/^systeme=.*/systeme=${NAME} ${VERSION_ID}/" "$SRC"/theme.conf > "$DEST"/theme.conf
chmod 644 "$DEST"/theme.conf
printf '# Thème « manchot » (kubuntu-t2/connexion/install-manchot-sddm.sh)\n[Theme]\nCurrent=manchot\n' > "$CONF"
grep -h -A1 '^\[Theme\]' /etc/sddm.conf.d/*.conf
echo "== OK : visible à la prochaine déconnexion ou au prochain démarrage."
