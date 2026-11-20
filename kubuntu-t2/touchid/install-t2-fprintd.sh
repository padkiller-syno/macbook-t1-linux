#!/bin/sh
# MacBook Pro T2 : Touch ID à 3 essais et 30 s (au lieu de 1 et 10 s), invite de la Touch Bar comprise.
# Profil PAM « t2-fprintd » à la place de celui du paquet libpam-fprintd : pam-auth-update le garde,
# alors qu'une ligne ajoutée à la main dans common-auth disparaît à la prochaine régénération.
# Annuler : sudo sh install-t2-fprintd.sh annuler
set -eu
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo"; exit 1; }
ICI=$(cd "$(dirname "$0")" && pwd)

if [ "${1:-}" = annuler ]; then
  pam-auth-update --package --force --disable t2-fprintd
  pam-auth-update --package --enable fprintd
  rm -f /usr/share/pam-configs/t2-fprintd
  grep -nE 'fprintd|touchid' /etc/pam.d/common-auth
  echo "== profil du paquet remis (1 essai, 10 s, sans invite Touch Bar : la ligne touchid-context est à remettre à la main)"
  exit 0
fi

B=/root/backup_pam/$(date +%Y%m%d%H%M%S)-fprintd-3-30
mkdir -p "$B"
cp -a /etc/pam.d/common-* "$B"/
cp -a /var/lib/pam "$B"/var-lib-pam
install -m 0644 "$ICI"/t2-fprintd.pam-config /usr/share/pam-configs/t2-fprintd
# --force : common-auth contient la ligne touchid-context ajoutée à la main, reprise dans le profil
pam-auth-update --package --force --disable fprintd
pam-auth-update --package --enable t2-fprintd
echo "== sauvegarde : $B"
grep -v '^#' /etc/pam.d/common-auth | sed '/^$/d'
