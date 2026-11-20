#!/bin/sh
# MacBook Pro T2 : mesure l'effet du lien PCIe de la Radeon au plus bas (2,5 GT/s x8) au repos, en économie.
# A : état actuel (DPM low, lien 8 GT/s x16) ; B : DPM manual, cœur, mémoire et lien PCIe au niveau 0.
# Retour automatique à « low » et relance de profil-energie-sync en sortie (trap), quoi qu'il arrive.
# Usage : sudo sh test-radeon-pcie.sh [secondes par mesure, 30 par défaut]
set -u
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo"; exit 1; }
N=${1:-30}
D=/sys/class/drm/card3/device
H=$(ls -d $D/hwmon/hwmon* | head -1)
BAT=/sys/class/power_supply/macsmc-battery
[ "$(basename "$(readlink -f $D/driver)")" = amdgpu ] || { echo "card3 n'est pas la Radeon"; exit 1; }

retour() {
  echo low > $D/power_dpm_force_performance_level 2>/dev/null
  systemctl start profil-energie-sync
  echo "== retour : $(cat $D/power_dpm_force_performance_level), lien $(cat $D/current_link_speed) x$(cat $D/current_link_width)"
}
trap retour EXIT INT TERM

mesure() {
  sb=0; sr=0; i=0
  while [ $i -lt $N ]; do
    sb=$((sb + $(cat $BAT/power_now))); sr=$((sr + $(cat $H/power1_input))); i=$((i + 1)); sleep 1
  done
  b=$((sb / N / 1000)); r=$((sr / N / 1000))
  printf "%-28s batterie %6s mW   Radeon %5s mW   lien %s x%s\n" "$1" "${b#-}" "$r" "$(cat $D/current_link_speed)" "$(cat $D/current_link_width)"
}

systemctl stop profil-energie-sync
echo low > $D/power_dpm_force_performance_level
sleep 5
mesure "A  low (lien au maximum)"
echo manual > $D/power_dpm_force_performance_level
echo 0 > $D/pp_dpm_sclk; echo 0 > $D/pp_dpm_mclk; echo 0 > $D/pp_dpm_pcie
sleep 5
mesure "B  manual, PCIe niveau 0"
echo low > $D/power_dpm_force_performance_level
sleep 5
mesure "A' low (contrôle)"
