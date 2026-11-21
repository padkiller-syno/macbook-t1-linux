#!/bin/sh
# MacBook Pro T2 : compare la Radeon en « high » et en « auto » pendant un jeu limité par le processeur (radiateur commun).
# Phases high → auto → high (contrôle), chacune : stabilisation puis mesure. profil-energie-sync est arrêté pendant le test
# et relancé en sortie (trap), ce qui remet le niveau du profil actif.
# Usage : sudo sh test-radeon-jeu.sh [secondes de mesure par phase, 45 par défaut]
set -u
export LC_ALL=C   # printf et bc en point décimal
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo"; exit 1; }
N=${1:-45}; STAB=15
CPU=/sys/devices/system/cpu
for d in /sys/class/drm/card[0-9]; do [ "$(basename "$(readlink -f $d/device/driver)")" = amdgpu ] && D=$d/device; done
H=$(ls -d $D/hwmon/hwmon* | head -1)
for h in /sys/class/hwmon/hwmon*; do
  case "$(cat $h/name)" in coretemp) CT=$h ;; macsmc_hwmon) SMC=$h ;; esac
done
PKG=$(grep -l 'Package id 0' $CT/temp*_label | head -1); PKG=${PKG%_label}_input
THR=$CPU/cpu0/thermal_throttle/package_throttle_count
RAPL=/sys/class/powercap/intel-rapl:0/energy_uj

retour() { systemctl start profil-energie-sync; echo "== retour : $(cat $D/power_dpm_force_performance_level) (profil-energie-sync relancé)"; }
trap retour EXIT INT TERM

phase() {
  echo $1 > $D/power_dpm_force_performance_level; sleep $STAB
  t0=$(cat $THR); e0=$(cat $RAPL); sf=0; st=0; sgt=0; sgp=0; sb=0; sv=0; i=0
  while [ $i -lt $N ]; do
    sf=$((sf + $(awk '/MHz/{s+=$4;n++} END{print int(s/n)}' /proc/cpuinfo)))
    st=$((st + $(cat $PKG))); sgt=$((sgt + $(cat $H/temp1_input))); sgp=$((sgp + $(cat $H/power1_input)))
    sb=$((sb + $(cat $D/gpu_busy_percent))); sv=$((sv + $(cat $SMC/fan1_input)))
    i=$((i + 1)); sleep 1
  done
  e1=$(cat $RAPL); t1=$(cat $THR)
  printf "%-12s CPU %4d MHz %5.1f °C %5.1f W | Radeon %5.1f °C %5.1f W %3d %% | ventilo %4d | bridages %d\n" "$2" \
    $((sf / N)) "$(echo "$st / $N / 1000" | bc -l)" "$(echo "($e1 - $e0) / $N / 1000000" | bc -l)" \
    "$(echo "$sgt / $N / 1000" | bc -l)" "$(echo "$sgp / $N / 1000000" | bc -l)" $((sb / N)) $((sv / N)) $((t1 - t0))
}

systemctl stop profil-energie-sync
phase high "high"
phase auto "auto"
phase high "high (ctrl)"
