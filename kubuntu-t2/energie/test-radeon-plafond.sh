#!/bin/sh
# MacBook Pro T2 : en économie, compare la Radeon en « low » (214 MHz fixe) et en « manual » avec un plafond
# (paliers de cœur 0..MAXN autorisés, mémoire au palier 0 = 300 MHz). Phases low → plafond → low (contrôle).
# profil-energie-sync est arrêté pendant le test et relancé en sortie (trap), ce qui remet le niveau du profil actif.
# Usage : sudo sh test-radeon-plafond.sh [secondes de mesure par phase, 45] [palier max, 3 = 556 MHz]
set -u
export LC_ALL=C
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo"; exit 1; }
N=${1:-45}; MAXN=${2:-3}; STAB=15
CPU=/sys/devices/system/cpu
for d in /sys/class/drm/card[0-9]; do [ "$(basename "$(readlink -f $d/device/driver)")" = amdgpu ] && D=$d/device; done
H=$(ls -d $D/hwmon/hwmon* | head -1)
for h in /sys/class/hwmon/hwmon*; do [ "$(cat $h/name)" = coretemp ] && CT=$h; done
PKG=$(grep -l 'Package id 0' $CT/temp*_label | head -1); PKG=${PKG%_label}_input
RAPL=/sys/class/powercap/intel-rapl:0/energy_uj
PALIERS=$(seq -s ' ' 0 $MAXN)

retour() { systemctl start profil-energie-sync; echo "== retour : $(cat $D/power_dpm_force_performance_level) (profil-energie-sync relancé)"; }
trap retour EXIT INT TERM

regler() {
  if [ "$1" = low ]; then echo low > $D/power_dpm_force_performance_level
  else echo manual > $D/power_dpm_force_performance_level; echo "$PALIERS" > $D/pp_dpm_sclk; echo 0 > $D/pp_dpm_mclk; fi
}

phase() {
  regler $1; sleep $STAB
  e0=$(cat $RAPL); sf=0; st=0; sgt=0; sgp=0; sb=0; i=0
  while [ $i -lt $N ]; do
    sf=$((sf + $(grep '\*' $D/pp_dpm_sclk | sed -E 's/.*: ([0-9]+)Mhz.*/\1/')))
    st=$((st + $(cat $PKG))); sgt=$((sgt + $(cat $H/temp1_input))); sgp=$((sgp + $(cat $H/power1_input)))
    sb=$((sb + $(cat $D/gpu_busy_percent))); i=$((i + 1)); sleep 1
  done
  e1=$(cat $RAPL)
  printf "%-14s Radeon %4d MHz moy %3d %% %5.1f W %5.1f °C | CPU %5.1f W %5.1f °C\n" "$2" $((sf / N)) $((sb / N)) \
    "$(echo "$sgp / $N / 1000000" | bc -l)" "$(echo "$sgt / $N / 1000" | bc -l)" \
    "$(echo "($e1 - $e0) / $N / 1000000" | bc -l)" "$(echo "$st / $N / 1000" | bc -l)"
}

systemctl stop profil-energie-sync
phase low "low"
phase plafond "plafond 0-$MAXN"
phase low "low (ctrl)"
