#!/bin/bash
# Test du correctif amont 92a5184787b8 (amdgpu, Apple + VRAM à 0) sur le noyau 7.2.12, démarrage unique.
#   sudo bash test-amont.sh installer   module dans updates/amdgpu-amont du 7.2.12 + initramfs + grub-reboot
#   sudo bash test-amont.sh annuler     retire le module du 7.2.12 (le 7.2.11 patché n'est jamais touché)
set -euo pipefail
K=7.2.12+deb13-amd64
KO=/home/benoit/git/t1/amdgpu-smu/amdgpu-amont.ko
DEST=/lib/modules/$K/updates/amdgpu-amont
[ "$(id -u)" = 0 ] || { echo "Lance-moi avec sudo"; exit 1; }
case "${1:-}" in
installer)
  /sbin/modinfo -F vermagic "$KO" | grep -q "^$K " || { echo "module pas pour $K"; exit 1; }
  install -D -m 644 "$KO" "$DEST/amdgpu.ko"
  depmod -a "$K"
  echo "== module retenu pour $K : $(/sbin/modinfo -n -k "$K" amdgpu)"
  update-initramfs -u -k "$K"
  # grep -F : le « + » de 7.2.12+deb13 est un opérateur en expression régulière
  ID=$(grep -oE "'gnulinux-[^']*-advanced-[^']*'" /boot/grub/grub.cfg | tr -d "'" | grep -F "gnulinux-$K-advanced-" | head -1 || true)
  SUB=$(grep -oE "'gnulinux-advanced-[^']*'" /boot/grub/grub.cfg | tr -d "'" | head -1 || true)
  [ -n "$ID" ] && [ -n "$SUB" ] || { echo "entrée GRUB introuvable"; exit 1; }
  grub-reboot "$SUB>$ID"
  grub-editenv list
  echo "== Prêt : le prochain démarrage (un seul) se fera sur $K. Ensuite, retour au 7.2.11."
  ;;
annuler)
  rm -rf "$DEST"; depmod -a "$K"; update-initramfs -u -k "$K"; echo "== module retiré de $K" ;;
*) sed -n 2,4p "$0"; exit 1 ;;
esac
