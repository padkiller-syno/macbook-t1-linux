# MacBook Pro 13,3 (2016, Touch Bar) sous Debian 13

Même machine que la version Fedora, cette fois sous **Debian 13 (trixie)**,
GNOME 48 / **Wayland**, LUKS + LVM. Session de remise en état du 20/10/2026.

**Noyau** : **`7.2.11+deb13-amd64` (trixie-backports) par défaut depuis le
07/11/2026** ; les `6.12` de trixie restent installés en secours (voir
[Noyau 7.2](#noyau-72-trixie-backports)). L'installation a d'abord été faite en
**6.12**, alors que t1bridge cible les kernels **7.x** : deux modules ont dû
être portés (patchs conservés pour les 6.12, code d'origine en 7.2).

## Statut

| Chantier | Statut | Dossier |
|---|---|---|
| **Wi-Fi** BCM43602 (5 GHz, signal) | ✅ -55 dBm en 5 GHz (contre -89 dBm en 2,4 GHz avant) | [`wifi/`](wifi/) |
| **Son** CS8409 (haut-parleurs + micro interne) | ✅ + préréglages EasyEffects (basses, micro débruité) — ❌ micro du casque jack non pris en charge | [`son/`](son/) |
| **T1 en recovery** (`05ac:1281`) | ✅ régénérée avec t1-revive | [`t1-revive/`](#t1-revive-t1-bloquée-en-recovery) |
| **Noyau 7.2** (trixie-backports) | ✅ par défaut, 6.12 en secours ; tous les modules sous DKMS pour les deux | [`noyau-7.2/`](#noyau-72-trixie-backports) |
| **Touch Bar** | ✅ (t1bridge : modules portés en 6.12, d'origine en 7.2), allumée dès l'écran de connexion | [`touchbar/`](touchbar/) |
| **Caméra** FaceTime HD | ✅ caméra virtuelle à la demande (Meet, Firefox, GNOME Caméra) | [`camera/`](camera/) |
| **Écran noir / gel** (amdgpu Polaris) | ✅ niveau DPM fixe (`high`, ou `low` en économie d'énergie) |
| **Profils d'énergie** (CPU, turbo, secteur) | ✅ économie 2000 MHz + EPP `balance_power` (mesuré), équilibré sans turbo, performance turbo ; secteur → équilibré | [`display/`](#écran-noir--gel--amdgpu-polaris) |
| **Clavier** `@` / `<` inversés | ✅ `applespi iso_layout=1` | [`../fedora44/keyboard/`](../fedora44/keyboard/README.md) |
| **Touch ID** (sudo, polkit, verrouillage, GDM) | ✅ 2 doigts, 3 essais avant le mot de passe, Touch Bar en français | [`touchid/`](#touch-id) |
| **Touch Bar : volume / média** | ✅ fournisseur bureau GNOME + PipeWire, jauges dans la Touch Bar | [`touchbar/desktop-provider/`](#touch-bar--volume-sourdine-média) |
| **Touch Bar : look** | ✅ touches en capsules, icônes vectorielles, jauges, couleurs d'état | [`touchbar/`](#touch-bar--style-capsules-et-jauges) |
| **Capteur de lumière ambiante** | ✅ déjà fonctionnel (luminosité auto GNOME) | [ici](#capteur-de-lumière-ambiante) |
| **Modules T1 sous DKMS** | ✅ reconstruits à chaque nouveau kernel | [`dkms/`](#après-une-mise-à-jour-du-kernel--dkms) |
| **Thunderbolt 3 : USB 3 des écrans** (Ethernet) | ✅ runtime PM désactivé sur les contrôleurs USB 3 Alpine Ridge | [ici](#thunderbolt-3--usb-3-des-écrans--docks-perdu-ethernet-etc) |
| **Écran de démarrage** (LUKS) | ✅ pomme blanche sur fond noir, saisie façon macOS (Plymouth) | [`demarrage/`](#écran-de-démarrage--pomme--plymouth) |
| Veille S3 | ✅ depuis le 16/11/2026 (amdgpu patché) : écran, Thunderbolt, Touch Bar, Touch ID et son reviennent ; Wi-Fi limité au 2,4 GHz jusqu'au redémarrage ; hibernation toujours interdite | [`veille/`](veille/README.md) |

---

## Wi-Fi — BCM43602 (`brcmfmac`)

**Symptôme** : carte interne à 17–24 % de signal, **aucun réseau 5 GHz**,
`country 99` (non défini). Une clé USB au même endroit captait à 100 %.

**Cause** : `linux-firmware` ne fournit **aucun fichier NVRAM** (étalonnage
radio) pour cette carte → le front-end radio est mal piloté
(`Direct firmware load for brcm/brcmfmac43602-pcie.txt failed`).

**Fix** :
1. Fichier NVRAM de
   [ysonggit/macbookpro13-3-bcm43602-wifi-fix](https://github.com/ysonggit/macbookpro13-3-bcm43602-wifi-fix)
   (issu du [bug kernel 193121](https://bugzilla.kernel.org/show_bug.cgi?id=193121),
   avec le correctif `swctrlmap_2g`), installé sous
   `/lib/firmware/brcm/brcmfmac43602-pcie.txt` **et**
   `brcmfmac43602-pcie.Apple Inc.-MacBookPro13,3.txt` → `wifi/fix-wifi-nvram.sh`.
2. `options brcmfmac feature_disable=0x82000 roamoff=1`, régulation FR,
   `wifi.powersave = 3` (économie activée ; 2 = coupée jusqu’au 30/11, sans utilité mesurée) dans NetworkManager → `wifi/fix-macbook.sh wifi`.

**Résultat** : 5 GHz (canal 64), -55 dBm, 405 Mbit/s en réception.
Le NVRAM est le vrai correctif ; les options seules ne changeaient rien.

## Son — Cirrus CS8409 / CS42L83

**Symptôme** : seules les sorties HDMI dans `aplay -l`, PipeWire sur
« Dummy Output ».

**Fix** : pilote [davidjo/snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro)
en DKMS (`wifi/fix-macbook.sh son`).

⚠️ **Piège Debian** : le script du pilote lit la version kernel avec
`cut -d '-' -f1` → `6.12.113+deb13` → le téléchargement de
`linux-6.12.113+deb13.tar.xz` échoue et il **retombe sur `linux-6.12.tar.xz`
(6.12.0)**. Le module compile, mais `struct hda_gen_spec` diffère entre 6.12.0
et 6.12.113 → **Oops noyau** dès que WirePlumber touche « Auto-Mute Mode »
(`automute_mode_put` → `call_update_outputs` → saut dans une page NX),
WirePlumber bloqué en état D.

→ `son/fix-son-rebuild.sh` corrige la détection (`| cut -d '+' -f1`) et
recompile contre les vraies sources **6.12.113**.

Micro interne : fonctionnel (source « Audio interne Stéréo analogique »).

### ❌ Micro du casque jack : non pris en charge

| Situation | Sortie | Micro |
|---|---|---|
| Sans casque | ✅ haut-parleurs | ✅ micro interne |
| Casque jack branché | ✅ casque | ❌ **aucun** (ni casque, ni interne) |
| Casque débranché ensuite | ✅ haut-parleurs | ✅ interne — mais l'état jack reste « branché » |

Constaté (`amixer -c <PCH> contents`, `pw-dump <device>` EnumRoute/Route) :

- Branchement : `Mic Jack` et `Headphone Jack` passent à `on`, PipeWire
  bascule sur la route `analog-input-mic` (« Microphone ») et marque
  `analog-input-internal-mic` indisponible. `Capture Source` reste sur
  `Internal Mic` (0) : la bascule vers `Mic` (1) ne tient pas, et
  l'enregistrement est un **silence numérique** (-91 dB).
- Forcer la route micro interne
  (`pw-cli s <device> Route '{ index: 0, device: 0, save: false }'`) avec le
  casque branché : toujours -91 dB → le pilote coupe aussi le micro interne
  quand un casque est présent.
- Débranchement : les deux contrôles jack **restent à `on`** (le pilote ne
  voit pas le retrait). Le son et le micro interne refonctionnent quand
  même ; seules les routes PipeWire restent « casque ». Remise en ordre
  manuelle : `pw-cli s <device> Route '{ index: <speaker>, device: <n>, save: false }'`.

Cause : limite du pilote [snd_hda_macbookpro](https://github.com/davidjo/snd_hda_macbookpro)
(« Sound recording from internal mike and headset mike is not yet fully
interfaced with Linux user side », `spec->headset_enable = 0`) ; le codec
jack **CS42L83** n'a pas de documentation publique. Rien de simple à
corriger côté système.

Confirmé ensuite avec un casque 4 pôles **et des écouteurs Apple d'origine**
(EarPods jack) : le pilote détecte bien le micro et les boutons
(`headset has mike`, `buttons detected` dans `journalctl -k`), mais
l'enregistrement direct (`arecord -D hw:<PCH>,0`) ne rend rien d'utile :
erreur d'E/S (aucun échantillon) quand une capture était déjà ouverte au
branchement, sinon une **valeur constante** (`-1024` sur les deux canaux, aucun
son). `Capture Source` revient aussitôt sur `Internal Mic` : le flux lit
l'entrée que le pilote vient de couper. Une fiche mal enfoncée donne en plus
`headset does not have mike` (pôles 3 et 4 à la masse) : l'enfoncer jusqu'au
déclic.

Pour un micro de casque : casque **USB** ou adaptateur **USB-C → jack avec
micro** (carte son USB, sans pilote), ou casque **Bluetooth** (profil HFP).

### DSP « macOS » des 4 haut-parleurs (recommandé)

`son/dsp-macos/installer-dsp-macos.sh` : profil 4.0 (tweeters FL/FR, boomers RL/RR) et
traitement du profil macOS `15_1` de t2-dsp, chargé par WirePlumber, sortie brute masquée.
Remplace le préréglage HP d'EasyEffects (garder EasyEffects pour le micro seulement).
Inclut le correctif « pas de son sous Wine/WoW » (`min-quantum = 1024`). Détails :
[`son/dsp-macos/`](son/dsp-macos/README.md).

### EasyEffects : haut-parleurs, micro débruité, volume

`son/easyeffects/installer-easyeffects.sh` (en utilisateur, après
`sudo apt install easyeffects lsp-plugins-lv2 calf-plugins`) installe :

- **« MacBook HP »** (sortie), chargé seulement sur la route
  `analog-output-speaker` (pas au casque) : Bass Enhancer calf (9 dB,
  harmoniques des graves sous 160 Hz, que l'oreille rattache à la note) →
  égaliseur LSP (passe-haut 60 Hz, +9 dB à 160 Hz, +2,2 dB à 480 Hz,
  +0,8 dB à 3,2 kHz, +12,3 dB au-dessus de 9 kHz) → limiteur (+6 dB, seuil
  −1 dB) : ne sature pas même à fond. Réglé à l'oreille, sans mesure.
- **« Micro MacBook »** (entrée) : débruitage **DeepFilterNet**. Le paquet
  Debian d'EasyEffects 7.2 est compilé sans RNNoise ni DeepFilterNet
  (« Enlèvement du bruit profond indisponible ») : le script télécharge le
  plugin officiel v0.5.6 dans `~/.ladspa` (SHA-256 vérifié) et ajoute ce
  dossier à `LADSPA_PATH` (`~/.config/environment.d/60-ladspa.conf`).
  ~7 % d'un cœur micro ouvert.
- **Correctif du volume** : EasyEffects crée sa sortie avec
  `monitor.passthrough = true` → le volume (touches, GNOME, Touch Bar) ne
  s'applique pas au son traité. Un script WirePlumber
  (`ee-sink-volume.lua`) repasse `monitor.passthrough = false` et
  `monitor.channel-volumes = true` à chaque apparition de la sortie.

⚠️ Quitter puis relancer EasyEffects fait retomber la sortie par défaut sur
la carte son, qui ne revient pas seule sur « Easy Effects Sink » :
`wpctl set-default <id>` (le script d'installation le fait).
Le script relance WirePlumber : les applis audio qui passent par ALSA
(Plexamp en Flatpak) perdent leur sortie et doivent être relancées.

## t1-revive — T1 bloquée en recovery

**Symptôme** : `lsusb` → `05ac:1281 Apple Mobile Device [Recovery Mode]`,
pas de Touch Bar, pas de caméra. Les fichiers
`EFI/APPLE/EMBEDDEDOS/{combined.memboot,FDRData,version.plist}` étaient
présents sur l'ESP, mais **recopiés** (tous datés de la même minute, logs
`EFI/APPLE/LOG` jamais mis à jour aux reboots suivants) → la T1 les refusait,
même après un arrêt complet.

**Fix** : [niconistal/t1-revive](https://github.com/niconistal/t1-revive) v0.1.5,
prévu pour Arch, utilisé tel quel sous Debian :

```sh
sudo apt install autoconf automake libtool pkgconf libzip-dev libusb-1.0-0-dev \
  libssl-dev libcurl4-openssl-dev zlib1g-dev libreadline-dev acpi-call-dkms
git clone https://github.com/niconistal/t1-revive && cd t1-revive
bash build.sh                                  # sans root, dans ./prefix
sudo bin/t1-revive preflight                   # 24/25 ok : seul « package checks Arch only » est NO
sudo bin/t1-revive backup --to ~/t1/backup-efi
sudo bin/t1-revive regenerate                  # secteur branché, ~4 min
```

`preflight` sort en code 3 à cause du contrôle de paquets Arch, mais
`regenerate` ne dépend pas de ce contrôle. Résultat : **T1 en `05ac:8600`**
en 3 min 57 s, caméra visible immédiatement.

> Garder `~/t1/backup-efi/` **hors de la machine** : c'est la seule clé de
> Touch ID pour ce Mac.

## Touch Bar — t1bridge porté sur kernel 6.12

t1bridge v0.1.12 (`standardagents/t1bridge`, commit `81cbdf8`) n'a que des
paquets Arch. Compilé à la main :

- **Rust ≥ 1.88** requis, Debian n'a que 1.85 → `rustup` (utilisateur).
- `libsystemd-dev` pour `t1-touchbar-hw`.
- Modules : `t1_cfgsel` ✅ tel quel, `apple_t1_ncm` ✅ tel quel,
  **`appletbdrm`** ❌ → patch [`appletbdrm-6.12-drm_dev_set_dma_dev.patch`](touchbar/patches/appletbdrm-6.12-drm_dev_set_dma_dev.patch)
  (`drm_dev_set_dma_dev` n'existe qu'à partir de 6.16 ; ne sert qu'au
  partage de buffers, inutile ici), **`uvcvideo-t1`** ❌ (basé sur 7.1) →
  voir caméra.

Installation : [`touchbar/install-touchbar.sh`](touchbar/install-touchbar.sh)
(modules dans `/lib/modules/$(uname -r)/updates/t1bridge/`, `t1_cfgsel` dans
l'initramfs, services systemd + udev, groupe `t1bridge`).
`sudo bash install-touchbar.sh annuler` retire tout.

**Touch Bar dès l'écran de connexion** : le rendu (`t1-touchbar.service`) est
une unité *user* globale (`/etc/systemd/user`), donc lancée aussi pour le
compte de GDM. Mais le socket `/run/t1bridge/touchbar.sock` est
`root:t1bridge 0660` : sans le groupe, le journal boucle sur *Touch Bar
hardware service is unavailable; reconnecting* jusqu'à l'ouverture de session.

```sh
sudo usermod -aG t1bridge Debian-gdm     # effet au prochain démarrage
```

La session du greeter se ferme à la connexion : pas de conflit avec la Touch
Bar de l'utilisateur (volume et média restent propres à la session).

### ⚠️ Piège : usbmuxd déconfigure la T1

Après installation, Touch Bar noire **et** plus de caméra :
`bConfigurationValue` vide alors que `t1_cfgsel` avait bien choisi la config 2
au boot (interfaces `1-3:2.x` dans dmesg). Coupable :
`/usr/lib/udev/rules.d/39-usbmuxd.rules` cible `5ac/8600/*` et fait
`ATTR{bConfigurationValue}="0"` à chaque `add`.

→ [`touchbar/fix-usbmuxd.sh`](touchbar/fix-usbmuxd.sh) : copie de la règle
dans `/etc/udev/rules.d/` **sans** `|5ac/8600/*` (iPhone/iPad toujours gérés),
puis `echo 2 > bConfigurationValue`. Touch Bar allumée immédiatement.

À vérifier côté Fedora : même règle usbmuxd possible.

## Caméra — H.264 seulement en config 2

En config 2 (celle de la Touch Bar), la caméra T1 n'expose **que du H.264**
(1280×720 / 640×480). Le `uvcvideo` de 6.12 ne parse pas les descripteurs
H.264 → [`uvcvideo-6.12.113-h264-t1.patch`](touchbar/patches/uvcvideo-6.12.113-h264-t1.patch) :
les 2 patches upstream de t1bridge (`0001-parse-h264-descriptors`,
`0002-disable-autosuspend`) adaptés à 6.12.113 (2 hunks réécrits à la main :
la boucle de parsing des frames n'est pas encore factorisée en
`uvc_parse_frame()` dans 6.12).

Puis même architecture que sous Fedora (caméra virtuelle v4l2loopback), en
une seule boucle bash au lieu de 3 services :

- [`camera/install-webcam-virtuelle.sh`](camera/install-webcam-virtuelle.sh) :
  `v4l2loopback video_nr=10 card_label="FaceTime HD" exclusive_caps=1`.
- [`camera/facetime-auto`](camera/facetime-auto) + [`.service`](camera/facetime-auto.service)
  (service **utilisateur**) : au repos ffmpeg pousse du **noir 1 fps** (voyant
  éteint ; `sustain_framerate=1` fait répéter l'image aux lecteurs ; à 5 fps ce
  noir coûtait ~6 % d'un cœur en permanence, ~1 % à 1 fps, mesuré le 13/11) ; dès qu'un process lit `/dev/video10` (`fuser`, poll 1 s)
  → bascule sur `ffmpeg H.264 → yuyv422 720p30` ; 5 s sans lecteur → retour au
  noir.
- [`camera/51-masquer-ibridge.conf`](camera/51-masquer-ibridge.conf)
  (WirePlumber) : désactive les nodes « iBridge » (H.264 inutilisables) pour
  que PipeWire ne propose que « FaceTime HD ».

Pièges rencontrés :
- Sans producteur, `v4l2loopback` 0.15 refuse `VIDIOC_G_INPUT` → il faut un
  producteur permanent (le noir), pas seulement `keep_format`.
- `keep_format=1` garde l'ancien format au redémarrage du service → remis à 0
  au lancement, puis 1 une fois la source noire en place.
- WirePlumber énumère `/dev/video10` au boot **avant** la source noire → il le
  voit en sortie, pas en capture → `ExecStartPost` relance WirePlumber.
- Sortie en **YUY2** (format validé sous Fedora) plutôt qu'en I420.

### Firefox : `media.webrtc.camera.allow-pipewire`

GNOME Caméra marchait, **Firefox ESR 153 ne voyait ni caméra ni micro**.
Firefox ouvrait `/dev/video0` (la T1 brute, H.264) en **V4L2 direct**, échouait,
et `getUserMedia({audio, video})` échouait en bloc → micro absent aussi.

Fix, **dans chaque profil** (`~/.config/mozilla/firefox/*/user.js`) :

```js
user_pref("media.webrtc.camera.allow-pipewire", true);
```

Firefox passe alors par le portail / PipeWire et ne voit que « FaceTime HD ».
Penser aux profils créés plus tard (ou `about:config`).

## Écran noir / gel — amdgpu Polaris

**Symptôme** : débrancher l'écran Dell externe → écran noir quelques secondes
après, machine figée (reboot forcé). Aussi un gel **au login GDM** sans écran
externe. Déjà présent avant la Touch Bar. Températures normales
(CPU 55–58 °C, GPU 49 °C, ventilateurs ~2000 tr/min).

**Journal** :

```
amdgpu: [drm] *ERROR* [CRTC:57:crtc-0] flip_done timed out
amdgpu: ring gfx timeout, signaled seq=94, emitted seq=95
amdgpu: Process information: process gnome-shell ...
amdgpu: GPU reset begin!            (et ne revient jamais)
INFO: task Xwayland blocked for more than 120 seconds (amdgpu_vm_fini / dma_fence_wait)
```

**Le fix qui marche** — [`display/fix-amdgpu-high.sh`](display/fix-amdgpu-high.sh) :

```
# /etc/udev/rules.d/80-amdgpu-high.rules
ACTION=="add|change", SUBSYSTEM=="drm", KERNEL=="card[0-9]", DRIVERS=="amdgpu", ATTR{device/power_dpm_force_performance_level}="high"
```

En `auto`, la VRAM bascule sans arrêt **300 ↔ 1270 MHz** (`pp_dpm_mclk`) ;
sur Polaris, une bascule MCLK pendant le scan-out est une cause connue de
`flip_done timed out`. Typiquement : 2 écrans → MCLK bloquée haute ;
débranchement → 1 seul écran → la carte redescend → gel. En `high`, MCLK reste
à 1270 MHz. Coût : un peu plus de chaleur et de conso. **Applicable à chaud,
réversible sans reboot** :

```sh
echo auto | sudo tee /sys/class/drm/card*/device/power_dpm_force_performance_level
```

### Surveillance et capture des plantages amdgpu (`gpu-watch`)

Gel du 13/11/2026 en jeu (World of Warcraft, Proton experimental, Mesa 25.0.7) :
`ring gfx timeout` sur `WoW.exe`, échec de la réinitialisation de la partie
affichage (`REG_WAIT timeout … dce_mi_free_dmif`), puis fautes mémoire
(`VM_CONTEXT1_PROTECTION_FAULT`, lecture `TC0`) répétées toutes les 2 s. La
Radeon pilotant l'écran, tout l'affichage se fige, alors que **le noyau tourne
encore** (90 s ce jour-là, jusqu'à l'arrêt forcé). Profil équilibré, Radeon en
`high` depuis 7 min : pas de lien avec un changement de niveau DPM.

[`display/gpu-watch`](display/gpu-watch) (service root, installé par
[`display/install-gpu-watch.sh`](display/install-gpu-watch.sh)) :
- **chaque seconde**, une ligne CSV `fsync()`ée dans `/var/log/gpu-watch/`
  (charge, fréquences, puissance, température, VRAM et niveau DPM de la Radeon ;
  température, fréquence et charge CPU, mémoire, secteur) : elle survit à
  l'arrêt forcé ; 15 fichiers gardés ;
- **suit le journal du noyau** : au premier message d'erreur de la carte
  (`amdgpu 0000:…` + timeout/fault/reset/hang/error/failed, mots entiers :
  « default » de la ligne de commande noyau déclenchait sinon), sauvegarde dans
  `incident-<date>/` le **devcoredump** de la carte, les 500 dernières lignes du
  noyau, les 60 dernières mesures, les processus et les versions (noyau, Mesa,
  Proton), puis `sync`. Zéro déclenchement sur les démarrages normaux, et le
  gel du 13/11 aurait été pris dès sa première ligne.

### Mise à jour : `low` en mode économie d'énergie

Le `high` permanent coûte de la batterie. Comme ce qui gèle la carte est la
**bascule** MCLK en cours d'affichage (mode `auto`), un niveau **fixe** bas est
aussi sûr qu'un niveau fixe haut : `low` bloque MCLK à 300 MHz.

[`display/install-amdgpu-profils.sh`](display/install-amdgpu-profils.sh)
(remplace `fix-amdgpu-high.sh`) installe `/usr/local/sbin/amdgpu-power-sync`,
un service qui sonde toutes les 2 s le profil power-profiles-daemon (menu
GNOME) et les écrans externes de la Radeon :

| Profil GNOME | Écran externe | Niveau |
|---|---|---|
| Économie d'énergie | non | `low` (MCLK 300 MHz) — **après 6 s stables** |
| Économie d'énergie | oui | `high` — **immédiat** (2 écrans : le DC imposerait de toute façon 1270 MHz) |
| Équilibré / Performance | — | `high` — immédiat |

- **Jamais `auto`.** Au boot, la règle udev `80-amdgpu-high.rules`
  (`ACTION=="add"` seulement) met `high` dès l'apparition de la carte, et le
  service démarre `Before=display-manager.service`.
- **Asymétrie volontaire** : `high` tout de suite (direction sûre), `low`
  seulement après 3 sondages d'affilée. Au débranchement du Dell, la carte est
  donc encore en `high` (MCLK ne bouge pas), et ne descend qu'ensuite, avec un
  seul écran.

Pièges des versions précédentes :
1. Règle udev `RUN+=` sur `change` : l'événement de branchement arrive
   **avant** que `card0-DP-1/status` passe à `connected` → script exécuté
   « sans écran externe » → reste `low` avec le Dell branché (le DC remonte
   alors MCLK à 1270 MHz tout seul… et la redescendra en plein affichage au
   débranchement : le scénario de gel).
2. `udevadm monitor` + `gdbus monitor` (événementiel) : le Dell a
   brièvement disparu (renégociation / veille de l'écran) → passage en `low`,
   et aucun événement au retour → `low` avec le Dell branché. D'où le
   sondage avec anti-rebond.

Tests (machine restée en marche tout du long) :

| Heure | Action | Résultat |
|---|---|---|
| 22:00:16 → 22:01:48 | 5 bascules de profil, écran interne seul | `low`↔`high` à chaud, aucun gel |
| 22:08:21 | économie, Dell débranché | `low` (stable 6 s) |
| 22:08:40 | Équilibré | `high` |
| 22:08:46 | économie | `low` (stable 6 s) |
| 22:08:48 | Dell rebranché | `high` 2 s après |

### CPU et secteur (même service)

La même boucle de 2 s règle aussi le processeur (`intel_pstate`) et réagit au
chargeur :

| Profil GNOME | Turbo | Fréquence max (8 cœurs) | EPP (par power-profiles-daemon) |
|---|---|---|---|
| Économie d'énergie | off | **2000 MHz** (1200 jusqu'au 11/11/2026, 800 = trop lent) | **`balance_power`** (réécrit par le service, voir la mesure plus bas) |
| Équilibré | off | 2700 MHz | `balance_performance` sur secteur, `balance_power` sur batterie |
| Performance | **on** | **3600 MHz** | `performance` |

- Sans ce service, power-profiles-daemon ne change **que l'EPP** : aucune
  limite de fréquence, quel que soit le profil.
- Turbo coupé par défaut dès le boot par un `disable-turbo.service` maison
  (`echo 1 > /sys/devices/system/cpu/intel_pstate/no_turbo`) ; le service ne
  le réactive qu'en Performance.
- **Secteur** : au **branchement** du chargeur (`ADP1/online` 0 → 1), si le
  profil est Économie d'énergie, il passe en **Équilibré**
  (`busctl set-property … ActiveProfile s balanced`). Seule la transition
  déclenche : repasser à la main en Économie sur secteur reste possible.

Vérifié (journal `amdgpu-power-sync`) : économie → `cpu: max 2000 MHz` et
`cpu: EPP balance_power`, puis
`card0: low` 4 s plus tard ; chargeur branché → `secteur branché : économie
d'énergie -> équilibré`, `card0: high`, `cpu: max 2700 MHz` dans la même
seconde ; Performance → `turbo activé`, `max 3600 MHz`.

### Mesure énergie / performance (11/11/2026)

Script [`energie/mesure-energie.sh`](energie/mesure-energie.sh) (sudo, **sur
batterie**) : pour chaque réglage `plafond:EPP`, 30 s de repos puis une tâche
fixe (`xz -T0 -6` sur 256 Mo) ; énergie totale par la batterie (courant ×
tension, 1/s), CPU par Intel RAPL, Radeon par le capteur `amdgpu` (PPT). Il
met `amdgpu-power-sync` en pause et restaure tout en sortie. Résultats bruts :
[`energie/resultats-2026-11-11.txt`](energie/resultats-2026-11-11.txt).

| Réglage (Radeon `low`) | Tâche | Énergie tâche | Repos |
|---|---|---|---|
| 1200 MHz, EPP `power` (ancienne économie) | 88 s | 1 985 J | 19,0 W |
| 1600 MHz, EPP `power` | 89 s | 1 993 J | 18,5 W |
| 1600 MHz, EPP `balance_power` | 48 s | 1 318 J | 18,6 W |
| **2000 MHz, EPP `balance_power`** (nouvelle économie) | **39 s** | **1 202 J** | 18,9 W |
| 2700 MHz, EPP `balance_power` | 37 s | 1 265 J | 19,7 W |
| 2700 MHz, EPP `balance_performance` | 30 s | 1 185 J | 19,5 W |
| turbo, EPP `performance` | 25 s | 1 407 J | 23,4 W |

- Avec l'EPP `power`, le CPU reste vers **900 MHz quel que soit le plafond** :
  c'est l'EPP qui décide, pas `scaling_max_freq` (HWP : le processeur choisit
  sa fréquence lui-même).
- La machine consomme **~19 W au repos** (Radeon 7 W même en `low`, CPU 5,4 W,
  écran et reste ~6,5 W) : une tâche lente paie ce socle plus longtemps,
  l'ancienne économie coûtait 65 % d'énergie en plus par tâche.
- Le turbo ajoute ~4 W **au repos** : à garder pour le profil Performance.
- ⚠️ Forcer la Radeon de `low` à `high` sur batterie pendant le test a figé la
  machine (reboot) : cas non mesuré, ne pas le rejouer.
- Piège : ne pas modifier un script bash pendant qu'il tourne (bash le lit au
  fil de l'eau ; le premier essai a exécuté du texte décalé).

Lire le journal sans sudo : `sudo usermod -aG systemd-journal $USER`, puis se
reconnecter ; ensuite `journalctl -t amdgpu-power-sync -b`.

Annuler (retour au `high` permanent, CPU sans limite, turbo laissé off) :
`sudo bash display/install-amdgpu-profils.sh annuler`.

**Ce qui n'a pas marché / à éviter** :

| Essai | Résultat |
|---|---|
| `amdgpu.dcdebugmask=0x10` (désactive PSR) | gel toujours présent (laissé en place, inoffensif) |
| `apple_gmux.force_igd=1` | **paramètre inexistant** en 6.12 (`unknown parameter 'force_igd' ignored`) |
| `echo IGD > /sys/kernel/debug/vgaswitcheroo/switch` avant GDM (service systemd) | ❌ **écran noir complet** : i915 a déjà abandonné l'eDP au probe (`failed to retrieve link info, disabling eDP`), basculer le mux après coup ne le réveille pas. Récupéré via SSH. |
| Variable EFI `gpu-power-prefs-fa4ce28d-b62f-4c99-9cc3-6815686e30f9` à 1 (le firmware branche l'eDP sur l'Intel avant Linux, comme macOS) | non tenté (jugé trop risqué) ; valeur actuelle `07 00 00 80 00 00 00 00` = 0. Retour arrière : réécrire 0 ou reset NVRAM (⌘⌥PR). Les ports externes restent câblés sur la Radeon. |
| `outb 0x728/0x710/0x740` dans GRUB | non tenté : le gmux est **indexed** (v4.0.29), ces ports sont ceux des anciens gmux |
| `amdgpu.dc=0` | non retenté (cassait l'affichage sous Fedora) |
| `amdgpu.sg_display=0` (piste Fedora) | non tenté : ce paramètre concerne les APU, a priori sans effet sur une Polaris dédiée |

## Touch ID

Fait **après** la Touch Bar (même t1bridge v0.1.12, commit `81cbdf8`).
La T1 avait été régénérée par t1-revive : son `FDRData` est accepté par
l'import (`t1bridge machine-data import`).

### Phase 1 — services + libfprint/fprintd patchés (sans toucher à PAM)

1. [`touchid/touchid-deps.sh`](touchid/touchid-deps.sh) : dépendances de
   compilation (`libudev-dev`, `libarchive-dev`, `meson`, `libgusb-dev`,
   `libgudev-1.0-dev`, `libpam0g-dev`, `libpolkit-gobject-1-dev`…) **+ pin APT**
   `/etc/apt/preferences.d/no-debian-fprintd` (priorité -1 sur `fprintd`,
   `libfprint-2-2`, `libpam-fprintd`) pour que Debian n'écrase jamais les
   versions patchées. Il faut aussi `gettext` (msgfmt) pour fprintd.
2. Binaires Rust (`--locked --release`, Rust ≥ 1.88 via rustup) :
   `t1-xart-storage`, `t1-ncm-ready`, `t1-keybag-relay`
   (`--features keybag-relay-service`), `t1-touchid-auth`
   (`--features auth-broker-service`), `t1-touchid`, `t1-legacy-recovery`
   (`--features legacy-recovery`), `t1bridge` (importer, `-p t1-import`).
3. libfprint commit `3f1e281` + patches t1bridge `0001`/`0002`, fprintd
   commit `b54a007` + patches `0001`/`0002` (sha256 identiques aux PKGBUILD) :

   ```sh
   meson setup build-libfprint --prefix=/usr -Ddrivers=all -Dinstalled-tests=false \
     -Ddoc=false -Dintrospection=false \
     -Dudev_rules_dir=/usr/lib/udev/rules.d -Dudev_hwdb_dir=/usr/lib/udev/hwdb.d
   PKG_CONFIG_PATH=$PWD/build-libfprint/meson-uninstalled \
   meson setup build-fprintd --prefix=/usr --sysconfdir=/etc -Dgtk_doc=false -Dman=false \
     -Dpam=true -Dpam_modules_dir=/usr/lib/x86_64-linux-gnu/security \
     -Dsystemd_system_unit_dir=/usr/lib/systemd/system
   ```

   (`-Dudev_*_dir` explicites : sans `systemd-dev`, `udev.pc` est absent.)
4. [`touchid/install-touchid.sh`](touchid/install-touchid.sh) : module
   `apple_t1_ncm` (compile tel quel en 6.12), binaires, unités systemd, lien
   `50-t1bridge-ncm.link`, règle `90-t1bridge-xart.rules`, `meson install`
   des deux projets (manifeste gardé pour `annuler`). Puis **poweroff**.

Après reboot : `apple_t1_ncm` chargé, interface privée `eth0` (link-local
IPv6, non gérée par NetworkManager), `t1-xart-storage@eth0` actif, port
`[::]%eth0:61500` en écoute. **Aucun pare-feu actif** sur cette machine
(nftables/firewalld/ufw inactifs) → rien à ouvrir.

```sh
sudo systemctl start t1bridge-import.service   # import FDRData depuis l'ESP
sudo t1bridge status                           # tout « ready », keybag: not-enrolled
fprintd-enroll -f right-index-finger
fprintd-verify                                 # verify-match
```

⚠️ **Premier `fprintd-enroll` : `enroll-unknown-error`**
(`t1bridge keybag: prepare device keybag failed`). Réseau T1 sain. Avec
`/etc/t1bridge/diagnostics.conf` → `T1BRIDGE_DIAGNOSTICS=1` et
`systemctl restart t1-touchid-auth.service`, la **2ᵉ tentative a réussi**
(keybag créé, relais démarré, `phase=enroll result=ok`). Probablement un
broker démarré trop tôt après le boot. Ne pas boucler ni effacer
`/var/lib/t1bridge` : une seule nouvelle tentative, diagnostics activés.
Penser à retirer `diagnostics.conf` ensuite.

### Phase 2 — PAM

- **GDM et l'écran de verrouillage** : `/etc/pam.d/gdm-fingerprint` (fourni
  par gdm3) et `org.gnome.login-screen enable-fingerprint-authentication`
  étaient déjà là ; il manquait juste `pam_fprintd.so`. Rien à modifier.
- **sudo, polkit, su** : profil `pam-auth-update` (copie de celui de
  `libpam-fprintd`) → [`touchid/touchid-pam.sh`](touchid/touchid-pam.sh) :

  ```
  auth  [success=2 default=ignore]  pam_fprintd.so max-tries=3 timeout=30
  auth  [success=1 default=ignore]  pam_unix.so nullok try_first_pass
  ```

  Empreinte d'abord (3 essais en 30 s ; au départ `max-tries=1 timeout=10`,
  un seul essai), mot de passe ensuite. Garder un shell root ouvert
  pendant le test (`sudo -k; sudo true`). Annuler :
  `sudo pam-auth-update --disable t1bridge-fprintd`.

Restent au mot de passe : LUKS au boot, et la 1ʳᵉ connexion après boot
(trousseau GNOME).

**Si Touch ID cesse de répondre** (`sep-lease … code=-110`,
`verify-disconnected`) : un antivirus qui redirige tout le TCP sortant vers
son proxy (constaté avec la protection web d'ESET Endpoint, règles nftables
`eset_eea_wap6`) intercepte aussi le lien IPv6 *link-local* vers la T1
(`fe80::` sur l'interface iBridge). Exclure `fe80::/10` dans l'antivirus ; ne
pas refaire les empreintes.

### Touch Bar en français

Les messages Touch ID de la Touch Bar ne sont pas des chaînes traduisibles :
ce sont **5 masques alpha précalculés** (`overlay_labels.rs`, Inter Medium
4.1). Régénérés en français avec la même police (`fonts-inter` Debian = 4.1)
à **26 px** (taille étalonnée sur les originaux) :

| Libellé | Original | Français |
|---|---|---|
| `ENROLLMENT` | Lift and rest your finger on Touch ID repeatedly | Posez et levez le doigt sur Touch ID plusieurs fois |
| `AUTHENTICATE` | Unlock with Touch ID | Déverrouiller avec Touch ID |
| `APPROVE` | Approve with Touch ID | Autoriser avec Touch ID |
| `RETRY` | Try Again | Réessayez |
| `SUCCESS` | Unlocked | Déverrouillé |

[`touchid/gen-labels-fr.py`](touchid/gen-labels-fr.py) (ou le patch
[`touchbar-labels-fr.patch`](touchid/patches/touchbar-labels-fr.patch)), puis
`cargo build -p t1-touchbar`, `install` dans `/usr/lib/t1bridge/` et
`systemctl --user restart t1-touchbar.service`. Les 96 tests du crate passent
(la largeur des libellés est libre, mise à l'échelle par le renderer).

### Touch Bar : ce qu'on autorise, essais, délai

![Touch ID sur la Touch Bar](touchid/apercu-touchid.png)

Pendant l'attente du doigt, la partie libre de la barre affiche **ce que l'on
autorise** (« sudo : apt full-upgrade », « Déverrouiller la session de
benoit », « Autorisation administrateur (polkit) »…), **les essais restants**
(points ; rouge juste après un échec) et **le délai** de l'essai en cours
(barre qui se vide en 30 s, orange dans les 5 dernières).

- [`touchid/touchid-context`](touchid/touchid-context), appelé par `pam_exec`
  **juste avant `pam_fprintd`** (`common-auth`, `gdm-fingerprint`), écrit
  `/run/t1bridge/touch-id-context` (`root:t1bridge 0640`) : service PAM, texte,
  essais, délai. Pour sudo, la commande est la ligne de commande du processus
  parent (sudo lui-même). Il sort toujours en 0 ; la ligne est `optional`.
- Installation / retrait :
  [`touchid/install-touchid-context.sh`](touchid/install-touchid-context.sh)
  (`… annuler` pour retirer ; sauvegardes dans `/root/backup-pam/`). Essais et
  délai sont repris de la ligne `pam_fprintd` de `common-auth`.
- **Touch ID après un premier mot de passe** (16/11) : comme macOS, Touch ID
  n'est proposé qu'après une saisie du mot de passe depuis le démarrage
  (connexion, sudo, polkit…), ce qui déverrouille aussi le trousseau GNOME.
  [`touchid/touchid-verrou`](touchid/touchid-verrou) (`verrouille` / `ouvert` /
  `marquer`, témoin `/run/touchid-mot-de-passe-saisi`), installé par
  [`touchid/install-touchid-premier-login.sh`](touchid/install-touchid-premier-login.sh)
  (`… annuler`). `common-auth` : `verrouille` en `[success=2 default=ignore]`
  avant le contexte (un échec du script laisse Touch ID proposé, au lieu de
  faire échouer la pile), `pam_fprintd` passe à `success=3`, `marquer` en
  `optional` juste après `pam_deny` (atteint seulement par le saut de
  `pam_unix`) ; `gdm-fingerprint` : `ouvert` en `requisite`.
- **Piège** : sans l'option `seteuid`, `pam_exec` lance le script sous
  l'utilisateur **réel** (pas root) : il ne peut pas écrire dans
  `/run/t1bridge` et rien ne s'affiche, sans aucune erreur (`quiet`).
- Chaque essai de `pam_fprintd` est une séance Touch ID distincte : le
  renderer compte les échecs tant que l'horodatage du contexte ne change pas
  (même demande PAM) ; un contexte de plus de 2 min est ignoré.
- Texte : police Inter embarquée en masques alpha
  ([`touchbar/touchbar-font.py`](touchbar/touchbar-font.py) →
  `overlay_font.rs`, 134 caractères dont les accents), sans moteur de police
  dans le renderer.
- polkit ne transmet pas l'action demandée à PAM : texte générique.

**La croix = mot de passe tout de suite.** À l'origine, annuler depuis la Touch
Bar comptait comme un essai raté : le service renvoie « annulé » (code 5),
`libfprint` en fait `G_IO_ERROR_CANCELLED`, que `fprintd` traduit en
`verify-no-match`, et `pam_fprintd` relance un essai (3 croix pour atteindre
le mot de passe, sans que les points bougent).
[`touchid/patches/libfprint-t1bridge-croix-mot-de-passe.patch`](touchid/patches/libfprint-t1bridge-croix-mot-de-passe.patch) :
une annulation **non demandée par fprintd** (`cancel_sent` faux, donc venue de
la Touch Bar) devient `FP_DEVICE_ERROR_GENERAL` → `verify-unknown-error` →
`PAM_AUTHINFO_UNAVAIL` : PAM passe directement au mot de passe. Les
annulations de fprintd (délai, Ctrl-C) gardent leur comportement. Recompiler
`libfprint` puis remplacer `/usr/lib/x86_64-linux-gnu/libfprint-2.so.2.0.0`
et `systemctl stop fprintd` (relancé à la demande). Si l'ancien dossier de
compilation pointe vers un chemin disparu : nouveau `meson setup` avec
`-Dudev_rules=disabled -Dudev_hwdb=disabled` si `libudev-dev` manque (seules
les règles udev en dépendent).

## Réglages système (revue du syslog)

Revue de `journalctl -b -p warning` + kernel : aucune unité en échec,
microcode à jour (`0xf0`, dernier pour ce Skylake). Deux corrections :

**Veille désactivée** — la veille casse la pile t1bridge et la reprise amdgpu
(risque d'écran noir / gel au réveil). Par défaut, GNOME mettait en veille
après 15 min sur batterie, et logind à la fermeture du capot.

```sh
# veille auto sur batterie -> rien (l'écran s'éteint et se verrouille quand même)
gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing'
```

```ini
# /etc/systemd/logind.conf.d/10-capot-verrouille.conf
[Login]
HandleLidSwitch=lock
HandleLidSwitchExternalPower=lock
HandleLidSwitchDocked=ignore
```

⚠️ Capot fermé = machine allumée : l'éteindre avant de la ranger dans un sac.

**Firmware Realtek** — l'adaptateur Ethernet USB 2,5 Gbit (RTL8156B, `r8152`)
tournait sans son firmware (`failed to load rtl_nic/rtl8156b-2.fw`) →
`apt install firmware-realtek`.

Les deux : [`systeme/fix-veille-realtek.sh`](systeme/fix-veille-realtek.sh).

**Ignorés volontairement** (bruit sans effet) : erreurs ACPI `_PDC`/`GCAP`/
`OSCP` (tables Apple pour macOS), `brcm/BCM.hcd` absent (firmware Bluetooth
Apple non distribuable, le Bluetooth marche), `clm_blob`/`txcap_blob`
brcmfmac (n'existent pas pour la 43602), avertissements MDS/MMIO « SMT on »,
`hid_field_extract() n (64) > 32` sur l'iBridge, warnings GNOME/ALSA/keyring.

### Trackpad désactivé quand une souris externe est branchée

Rien à installer : c'est une option libinput exposée par GNOME (absente de
l'interface Paramètres) :

```sh
gsettings set org.gnome.desktop.peripherals.touchpad send-events 'disabled-on-external-mouse'
# annuler : ... send-events 'enabled'
```

Vérifié avant d'activer, avec `udevadm info -q property -n /dev/input/eventN` :

| Périphérique | Classement udev | Effet |
|---|---|---|
| Apple SPI Touchpad | `ID_INPUT_TOUCHPAD` | le trackpad, désactivé/réactivé |
| Apple Inc. iBridge Touchpad (T1) | `ID_INPUT_TOUCHPAD` | **pas** pris pour une souris → ne bloque pas le trackpad |
| Souris USB (ex. Cherry `046a:b103` via le hub du Dell) | `ID_INPUT_MOUSE` | déclenche la désactivation |

Une souris Bluetooth déclenche aussi la désactivation.

## Thunderbolt 3 : USB 3 des écrans / docks perdu (Ethernet, etc.)

**Symptôme** : écrans USB-C branchés et affichés, souris/clavier sur leur
hub OK, mais **leurs cartes Ethernet n'apparaissent pas** (aucune interface
`enx…`, rien dans GNOME Réseau). Débrancher/rebrancher n'y change rien.

**Diagnostic** (`lsusb -t`, `lspci`, `journalctl -k`) :

- Les ports USB-C passent par deux contrôleurs Thunderbolt 3 **Alpine Ridge**
  (JHL6540) ; chacun a un contrôleur USB 3 `8086:15d4` (`07:00.0`,
  `7d:00.0` → bus USB 4 et 6, 10 Gbit/s). L'image passe en DisplayPort, et
  l'USB 2 des écrans arrive par le contrôleur du PCH (bus 1) : c'est pour ça
  que écran, souris et clavier marchent toujours.
- Au boot, les deux **RTL8153** (une par écran, `r8152`) sont bien vues
  (`enxb04f13fce492: carrier on`), puis vers **+89 s** :
  `Tx status -71`, puis `usb 4-2: USB disconnect`, `6-1.4: USB disconnect`.
- Ensuite les deux contrôleurs `15d4` sont en **runtime suspend**
  (`power/control=auto`, `runtime_status=suspended`) et **ne se réveillent
  pas au branchement** : aucun événement USB 3 dans le journal en rebranchant.

**Fix** : interdire leur mise en veille.

```sh
# test immédiat (perdu au reboot)
echo on | sudo tee /sys/bus/pci/devices/0000:07:00.0/power/control /sys/bus/pci/devices/0000:7d:00.0/power/control
```

→ les deux RTL8153 réapparaissent dans la seconde, la connexion filaire
remonte et tient (2 min surveillées, 0 `Tx status` / `USB disconnect`).
Permanent, par identifiant PCI (pas d'adresse figée) :
[`systeme/fix-thunderbolt-usb3.sh`](systeme/fix-thunderbolt-usb3.sh)

```
# /etc/udev/rules.d/81-thunderbolt-usb3-on.rules
ACTION=="add|bind", SUBSYSTEM=="pci", ATTR{vendor}=="0x8086", ATTR{device}=="0x15d4", ATTR{power/control}="on"
```

Non établi : si la veille a **provoqué** la coupure de +89 s ou l'a seulement
suivie ; en pratique, l'empêcher suffit. Coût énergétique négligeable.
À vérifier après un reboot : Ethernet toujours connecté au-delà de 2 min.

## Veille et hibernation

**Mise à jour du 16/11/2026 : la veille S3 fonctionne**, avec le pilote amdgpu
patché et le hook de [`veille/install-veille.sh`](veille/install-veille.sh)
(détails dans [`veille/README.md`](veille/README.md)). L'hibernation reste
interdite (jamais testée). La suite de cette section est l'historique.

**Verdict d'origine : ni la veille ni l'hibernation ne fonctionnaient** sur ce Mac sous
Linux 6.12, à cause de la reprise de la **Radeon Polaris** (qui pilote l'eDP).
La T1, le Wi-Fi, le son et le clavier, eux, revenaient bien.

### Monitoring

[`veille/install-sleep-debug.sh`](veille/install-sleep-debug.sh) :

- `pm_debug_messages` + `pm_print_times` (persistants via tmpfiles) ;
- crochet `/usr/lib/systemd/system-sleep/t1-sleep-debug` : photo d'état
  (T1 USB/interfaces/pilotes, DRM, amdgpu niveau/MCLK, vidéo, réseau,
  services t1bridge, `t1bridge status`) **avant**, **au réveil** et
  **+30 s**, dans `/var/log/t1-sleep/` ;
- journal persistant (`/var/log/journal`) + `systemd-pstore` : l'Oops d'un
  gel est récupéré au boot suivant dans `/var/lib/systemd/pstore/`.

Piège : l'app **claude-desktop** (Electron) pose un inhibiteur « sleep »
bloquant → `systemctl suspend` refusé ; tester avec `systemctl suspend -i`.

### Résultats

| Essai | Résultat |
|---|---|
| `deep` (S3), amdgpu `high` | réveil, puis gel |
| `deep`, amdgpu `auto` pendant la veille ([`sleep-amdgpu-auto.sh`](veille/sleep-amdgpu-auto.sh)) | même gel |
| `s2idle` | aucun réveil |
| hibernation (`HibernateMode=shutdown`) | gel pendant l'écriture de l'image (rétroéclairage clavier resté allumé) |

Trace du 1er essai (pstore) :

```
amdgpu: SMU load firmware failed
amdgpu: smu firmware loading failed
amdgpu 0000:01:00.0: amdgpu: amdgpu_device_ip_resume failed (-22).
amdgpu 0000:01:00.0: PM: failed to resume async: error -22
PM: suspend exit
BUG: kernel NULL pointer dereference
RIP: dce110_fill_display_configs+0x1a [amdgpu]
  dce11_pplib_apply_display_requirements / dce112_update_clocks
  dc_commit_state_no_check / amdgpu_dm_atomic_commit_tail   (commit atomique de gnome-shell)
```

Au réveil, le SMU (contrôleur d'énergie de la Polaris) ne recharge pas son
firmware → GPU mort → le premier commit d'affichage de gnome-shell
déréférence un pointeur nul dans le code DC → gel. L'hibernation repasse
par le même `resume`/`thaw` d'amdgpu avant d'écrire l'image, d'où le même
résultat. Ce n'est **pas** un problème t1bridge (contrairement à ce que
laissait penser sa doc) : sur cette machine, c'est amdgpu qui tombe d'abord.

### Ce qui est en place

[`systeme/fix-pas-de-veille.sh`](systeme/fix-pas-de-veille.sh) :

```ini
# /etc/systemd/sleep.conf.d/pas-de-veille.conf
[Sleep]
AllowSuspend=no
AllowHibernation=no
AllowHybridSleep=no
AllowSuspendThenHibernate=no
```

- `CanSuspend`/`CanHibernate` → `no` : GNOME masque « Mettre en veille ».
- **UPower** : `CriticalPowerAction=HybridSleep` (défaut Debian) remplacé par
  `PowerOff` — sinon, à 2 % de batterie, l'hybrid-sleep gèle la machine et la
  batterie se vide sans rien sauvegarder.
- Capot fermé = verrouillage ; pour ranger la machine : **l'éteindre**.

Pour retester après une mise à jour du kernel : supprimer
`/etc/systemd/sleep.conf.d/pas-de-veille.conf`, puis `systemctl suspend -i`
et lire `/var/log/t1-sleep/` + `journalctl -k -b -1`.

## Touch Bar : volume, sourdine, média

t1bridge ne fournit aucun contrôle de volume/média : il définit un contrat
« **Desktop provider v1** » (`docs/interfaces.md`) — un exécutable utilisateur
appelé par le renderer avec `v1 status | set-volume N | toggle-mute |
media-previous | media-play-pause | media-next` (délai max 500 ms, sortie
`T1BRIDGE-DESKTOP 1 <caps> <volume> <muet> [<écran>]`, plus des champs `clé=valeur`
facultatifs ajoutés par notre patch, voir [plus bas](#touch-bar--style-capsules-et-jauges)).

[`touchbar/desktop-provider/t1-desktop-provider`](touchbar/desktop-provider/t1-desktop-provider)
(bash, ~45 ms) :

- **volume / sourdine** : `wpctl` sur `@DEFAULT_AUDIO_SINK@` ;
- **média** : premier lecteur MPRIS du bus de session (Firefox, Spotify, VLC…),
  boutons affichés seulement si un lecteur existe ;
- **extinction avec l'écran** (capacité 16) : `PowerSaveMode` de
  `org.gnome.Mutter.DisplayConfig` ≠ 0 → Touch Bar sombre.

Branchement (sans root) :
[`desktop-provider.conf`](touchbar/desktop-provider/desktop-provider.conf) →
`~/.config/systemd/user/t1-touchbar.service.d/`, script → `~/.local/bin/`, puis
`systemctl --user daemon-reload && systemctl --user restart t1-touchbar.service`.

Pièges :
- `LC_ALL=C` obligatoire : en locale `fr_FR`, `awk` lit `0.38` comme `0`
  (virgule décimale) → volume affiché à 0.
- `busctl --user list` coûte ~230 ms (introspection de chaque nom) : utiliser
  un seul `ListNames` pour trouver `org.mpris.MediaPlayer2.*`.

### Bulle de niveau (OSD) — retirée le 2026-11-10

Avant les jauges, les réglages faits depuis la Touch Bar affichaient une bulle
GNOME via une mini-extension,
[`t1-osd@benoit`](touchbar/desktop-provider/t1-osd@benoit/extension.js)
(`org.gnome.Shell.ShowOSD` est refusé aux programmes extérieurs depuis GNOME 41).
Les niveaux sont maintenant dans la Touch Bar elle-même : le fournisseur
n'appelle plus l'extension (conservée ici pour mémoire, désactivable).

Le fournisseur garde la capacité **8 (level feedback)** : après chaque cran de
luminosité, le renderer appelle `show-display-brightness`, qui **recopie la
valeur dans gsd-power** (propriété D-Bus `Brightness`). La Touch Bar règle
l'écran via logind sans passer par GNOME : sans cette recopie, la luminosité
automatique ignore le réglage et le défait quelques secondes plus tard.

## Touch Bar : style capsules et jauges

![Aperçu de la Touch Bar : barre principale et pages volume, éclairage, système, énergie, appel](touchbar/apercu-pages.png)

Le rendu d'origine de t1bridge (plaques grises plates, icônes bitmap) est
remplacé par
[`t1bridge-touchbar-pages.patch`](touchbar/patches/t1bridge-touchbar-pages.patch)
(sur t1bridge `81cbdf8`, appliqué par `install-touchbar.sh` ; il contient aussi
les pages du 16/11, voir [plus bas](#pages-curseurs-et-état-natif-1611)). La
disposition décrite ici est celle du 10/11 ; les jauges et couleurs d'état
restent, réparties sur les pages :

- **groupes** : touches regroupées par fonction (luminosité, clavier, média,
  volume) dans une même plaque, séparateurs fins, touche enfoncée plus claire ;
  coins de 10 px, proches des touches du clavier (d'abord des pilules de 30 px) ;
  léger dégradé vertical ;
- **icônes** : Adwaita symboliques + soleils et rétroéclairage dessinés à la
  taille native (2170×60, aucune mise à l'échelle) par
  [`touchbar-icons.py`](touchbar/touchbar-icons.py)
  (`python3 touchbar-icons.py apercu.png crates/t1-touchbar/src/stock_icons.rs`) ;
- **jauges** sous luminosité écran, clavier et volume ; **barre d'avancement
  verte** du morceau sous la capsule média ;
- **couleurs d'état** (seulement pour un état, le reste reste gris) :

  | Couleur | Signification |
  |---|---|
  | pilule verte sous ⏸ | lecture en cours (▶/⏸ selon MPRIS) |
  | icône muet + jauge rouges | son coupé |
  | icônes volume bleues | sortie casque (prise jack) ou Bluetooth |
  | jauge volume orange | volume > 80 % |
  | soleils orange | veilleuse GNOME active |
  | icônes clavier ambre | rétroéclairage éteint |
  | point au bout de la jauge luminosité | luminosité automatique désactivée |

Les niveaux viennent du fournisseur : `status` ajoute en fin de ligne
`play=0|1 pos=<ms> len=<ms> out=0|1 night=0|1 auto=0|1 disp=<%> kbd=<%>`
(MPRIS en un seul `busctl` : `PlaybackStatus Position Metadata` ; sortie
`bluez_output` ou contrôle ALSA `Headphone Jack` ; `NightLightActive` de
gsd-color ; `ambient-enabled` lu par `dconf` ; `gmux_backlight`,
`spi::kbd_backlight`). Le parseur patché lit ces extras (valeur inconnue ou
hors bornes → refus) ; **le binaire t1bridge d'origine refuse la ligne entière**
et ignore alors le fournisseur : avec l'ancien binaire, retirer `$extras` de
l'`echo` du script.

Fluidité (l'état n'est relu qu'une fois par seconde) :
- appui luminosité/clavier → jauge avancée tout de suite de ~6 % (1 cran sur 16) ;
- relevés du fournisseur ignorés 1,2 s après un appui local (un relevé en
  retard faisait reculer la jauge pendant un appui maintenu) ;
- la jauge glisse vers sa cible (un tiers de l'écart toutes les 16 ms, ~120 ms).

- l'avancement du morceau est extrapolé par le renderer entre deux relevés
  (horloge locale, recalé chaque seconde) : pas de relevé plus fréquent.

Coût du fournisseur, appelé chaque seconde : en mode économie (CPU à 1,2 GHz),
chaque processus lancé coûte 30-60 ms ; la 1re version (~10 processus, `awk`,
`grep`…) prenait 300-550 ms, au bord du délai de 500 ms. Désormais : analyse en
bash pur, 3 appels par seconde (`wpctl get-volume`, MPRIS, Mutter) et un cache
de 5 s (`$XDG_RUNTIME_DIR/t1-desktop-provider.cache`) rafraîchi **en
arrière-plan** (`flock -n … v1 refresh-cache`) pour le lecteur, la sortie, la
veilleuse et la luminosité auto → ~150 ms en mode économie.

Consommation au repos (13/11/2026) : la boucle du renderer lisait son socket
en non bloquant toutes les 5 ms (200 réveils/s, ~2,2 % d'un cœur, même sans
rien à faire). Elle **attend maintenant sur le socket** (`poll`, nouvelle
fonction `t1_seqpacket_wait_readable` dans le C de t1bridge) : 100 ms au plus
au repos, 5 ms dès qu'il y a une image à envoyer, un appui ou une répétition,
un fondu, une jauge qui glisse ou un écran Touch ID. Un appui ou un accusé
réception réveille la boucle aussitôt. Mesure : 2,2 % → 0,8 % d'un cœur.

### Pages, curseurs et état natif (16/11)

Aperçu : voir l'image en tête de cette section.

- **barre principale** : esc, grille des applications, éclairage (écran et
  clavier, avec leurs jauges), média resserré, **vumètre CPU** (historique de la
  charge sur une échelle racine carrée, valeur au dixième sous 10 % et
  température), sourdine, volume ;
- un **appui** sur l'éclairage, le vumètre ou le volume ouvre sa **page** ; un
  **glissement** sur la touche volume règle le volume directement ; × ou 6 s
  sans toucher ramènent la barre principale ;
- **volume** : curseur, sortie par défaut (bascule entre les sorties
  matérielles, EasyEffects exclu), coupure du micro, EasyEffects (contournement
  global) ;
- **éclairage** : curseurs écran et clavier (valeurs absolues via gsd-power, la
  luminosité automatique reste cohérente), luminosité auto, veilleuse, clavier
  éteint / rallumé à son niveau précédent ;
- **système** : charge CPU, température et ventilateur, mémoire, batterie
  (% et watts), mode et puissance de la Radeon, lus **en Rust** dans `/proc` et
  `/sys` (`system_info.rs`), seulement quand le vumètre ou la page est affiché ;
- **énergie** (17/11, derrière la page système : appui sur la batterie ou la
  Radeon) : batterie, Radeon, et les trois profils de `power-profiles-daemon`
  **Économie / Équilibré / Performance** (actif en vert / blanc / orange). Profil
  lu par le renderer sur le bus système (`ActiveProfile`), changé par l'action
  `set-power-profile` du fournisseur ; la Radeon suit par `amdgpu-power-sync`,
  le menu de GNOME reste d'accord. Coût nul (barre toujours ~1,05 %) ;
- **état du bureau lu par le renderer** (`native_status.rs`, crates `pulseaudio`
  et `zbus`) : abonnement aux événements de `pipewire-pulse` (volume, sortie,
  micro), connexion D-Bus permanente (Mutter, MPRIS, veilleuse), réglages GNOME
  relus seulement quand dconf change. Le script du fournisseur ne sert plus
  qu'aux actions et en secours (`T1BRIDGE_NATIVE_STATUS=0` pour y revenir,
  `T1_NATIVE_DEBUG=1` pour tracer les événements son) ;
- **appel** (17/11) : dès qu'une application enregistre le micro (flux
  PipeWire), la page Appel s'ouvre seule : appli (Meet reconnu au titre
  « Meet – … » du flux Firefox, Talk, WhatsApp/Karere, Teams, Zoom…) et durée,
  **micro coupé au niveau du système** (toutes les applis reçoivent du silence),
  **caméra coupée** (témoin `$XDG_RUNTIME_DIR/facetime-auto.off` :
  [`facetime-auto`](camera/facetime-auto) envoie du noir et éteint la vraie
  caméra, voyant compris), sourdine, volume ; × la cache, la case du vumètre
  affiche alors l'appel (rouge si micro coupé) et la rouvre ; retour à la barre
  principale à la fin de l'appel. Testé avec Meet (Firefox) et Nextcloud Talk.
  Pas de bouton « raccrocher » : aucune interface commune sous Linux (piste :
  extension Firefox pour Meet) ;
- masques des plaques arrondies mis en cache (la barre est redessinée par le
  vumètre).

Consommation (% d'un cœur, renderer + script du fournisseur) :

| Version | Renderer | Script | Total |
|---|---|---|---|
| capsules du 13/11 | 0,33 | 6,6 | 6,9 |
| pages, état lu par le script | 0,88 | 6,75 | 7,6 |
| **pages, état natif** | **1,07** | **0** | **1,1** |

Installation : `cargo build --release -p t1-touchbar` dans t1bridge patché, puis
[`touchbar/installer-renderer.sh`](touchbar/installer-renderer.sh) (binaire épuré,
fournisseur, redémarrage du service ; `annuler` pour revenir en arrière).
Aperçu des pages sans la Touch Bar :
`T1_PREVIEW_DIR=/tmp cargo test -p t1-touchbar preview_pages -- --ignored`.

### Panneau d'applications

La touche **grille** est dans la **rangée Fn**, juste après esc (fn maintenue :
esc, grille, F1…F12 sur 14 touches ; sans application configurée, la rangée Fn
reste à 13 touches). Un appui ouvre la page d'icônes en couleur, affichée une
fois fn relâchée : esc, **×** pour refermer, puis les applications ; un appui
sur une icône lance l'application et ramène la page normale. Depuis le 16/11,
la touche grille est aussi sur la barre principale, juste après esc.

- liste : [`apps.conf`](touchbar/desktop-provider/apps.conf) →
  `~/.config/t1bridge/apps.conf`, un identifiant `.desktop` par ligne (Flatpak
  compris : `com.plexamp.Plexamp`…) ;
- [`t1-touchbar-apps`](touchbar/desktop-provider/t1-touchbar-apps) (à relancer
  après chaque modification de la liste) : retrouve l'icône du thème via GTK
  (SVG ou PNG), l'écrit en 40 px dans `~/.cache/t1bridge/apps/N.rgba` (largeur et
  hauteur en u32 petit-boutiste, puis RGBA brut) avec l'identifiant dans `N.id` ;
  une appli introuvable est sautée pour l'icône **et** le lancement ;
- le renderer relit ce dossier à chaque relevé (1 s) : pas de redémarrage ; il
  ne décode aucune image, il recopie les pixels ;
- lancement : action `launch-app N` du fournisseur, qui relit `N.id` et lance
  `systemd-run --user --collect -p ExitType=cgroup -- gtk-launch <id>`. Piège :
  un simple `setsid -f gtk-launch` ne lançait rien depuis la Touch Bar. Le
  service démarre avant que GNOME publie `WAYLAND_DISPLAY`/`DISPLAY` (l'appli ne
  trouve pas l'écran), et l'appli vivrait dans le cgroup du service Touch Bar
  (tuée avec lui). Via `systemd-run`, elle reçoit l'environnement à jour du
  gestionnaire de session et sa propre unité ; `ExitType=cgroup` garde l'unité
  tant que l'appli tourne.

La touche Option gauche aurait pu ouvrir ce panneau, mais le clavier SPI n'est
pas lu par la Touch Bar : il aurait fallu donner à la session l'accès à tout le
clavier (groupe `input`, toutes les frappes lisibles) ou patcher le service
matériel root. D'où la touche sur la barre.

Rendu d'une image : ~4 ms (release). Annuler : réinstaller le binaire d'origine
(`git -C t1bridge checkout -- crates/t1-touchbar` puis rebuild).

## Écran de démarrage « pomme » (Plymouth)

Sans `splash`, le mot de passe du disque chiffré se saisit en mode texte.
Thème Plymouth maison dans [`demarrage/`](demarrage/), dans l'esprit d'un Mac :

- pomme blanche centrée sur fond noir, à la taille du logo du firmware ;
- champ « Saisir le mot de passe » en pilule translucide, points blancs et
  bouton flèche dès le premier caractère (écran de connexion macOS) ;
- fine barre de progression sous la pomme une fois le disque déverrouillé.

Toutes les formes sont des images dessinées pour l'écran 2880×1800
([`genere.py`](demarrage/genere.py), via GdkPixbuf/librsvg, police Inter) puis
mises à l'échelle `H/1800` par le [script](demarrage/pomme.script) : pas de
dépendance aux polices de l'initramfs. Le logo (marque Apple) n'est pas dans le
dépôt, `genere.py` le récupère sur Wikimedia Commons.

```sh
cd demarrage && python3 genere.py && sudo bash install-pomme.sh
```

`install-pomme.sh` copie le thème, ajoute `splash` dans GRUB, le choisit et
régénère l'initramfs (le pilote `amdgpu` y est déjà avec `MODULES=most`).
Secours si l'écran reste noir : la saisie marche en aveugle ; ou dans GRUB
`e`, effacer `splash`, Ctrl+X. Annuler :
`sudo plymouth-set-default-theme -R debian-theme`, retirer `splash` de
`/etc/default/grub`, `sudo update-grub`.

## Capteur de lumière ambiante

Rien à faire : le capteur de la T1 apparaît en `iio:device0` (`als`, via
`hid-sensor-hub` sur l'iBridge), `iio-sensor-proxy` le voit
(`HasAmbientLight = true`, valeur en lux) et GNOME a déjà
`org.gnome.settings-daemon.plugins.power ambient-enabled = true`
(Paramètres → Énergie → Luminosité automatique).

## Noyau 7.2 (trixie-backports)

Passage au **7.2.11** de trixie-backports, **par défaut depuis le 07/11/2026**,
pour des gels et glitches amdgpu au branchement d'un écran MST. Testé le 06/11 :
modules DKMS, Touch Bar (aussi sur l'écran de connexion), Touch ID, son,
caméra, Wi-Fi, profils d'énergie. Les noyaux 6.12 restent installés en secours.

Scripts dans [`noyau-7.2/`](noyau-7.2/) :

1. [`install-noyau-7.2.sh`](noyau-7.2/install-noyau-7.2.sh) : `GRUB_DEFAULT=saved`
   (le 6.12 reste par défaut pendant l'essai), DKMS préparé pour les deux
   familles, puis `linux-image-amd64` + `linux-headers-amd64` depuis
   `trixie-backports`, et contrôle de chaque module compilé pour la 7.2 ;
2. [`fix-son-dkms.sh`](noyau-7.2/fix-son-dkms.sh) +
   [`finir-7.2.sh`](noyau-7.2/finir-7.2.sh) : reprise après l'échec DKMS du son
   (voir pièges), fin de configuration du paquet noyau, entrée GRUB vérifiée ;
3. essai unique : `sudo grub-reboot '<entrée 7.2>' && sudo reboot` (en cas de
   plantage, le redémarrage suivant revient au 6.12) ;
4. une fois validé : `sudo grub-set-default '<entrée 7.2>'`.

| Module | 6.12 | 7.2 |
|---|---|---|
| t1bridge (`t1_cfgsel`, `appletbdrm`, `apple_t1_ncm`, `uvcvideo`) | `t1bridge-debian` (patché), `BUILD_EXCLUSIVE_KERNEL="^6\."` | `t1bridge-upstream` 0.1.12, code d'origine (`/usr/src/t1bridge-upstream-0.1.12`), `BUILD_EXCLUSIVE_KERNEL="^7\."` |
| son `snd-hda-codec-cs8409` | `build/hda` | `build/hda/codecs/cirrus` (arborescence HDA réorganisée en 6.17) |
| `v4l2loopback` (caméra) | 0.15.4 | 0.15.4 de **sid** (`v4l2loopback-dkms_0.15.4-2_all.deb`, à placer à côté du script) : la 0.15.0 de trixie ne compile pas en 7.2 |

Pièges :
- `dkms.conf` est lu comme un script shell avec `$kernelver` : un `case` y
  choisit l'emplacement du module son selon la version
  ([`fix-son-dkms.sh`](noyau-7.2/fix-son-dkms.sh)).
- **Un module DKMS en échec fait échouer la configuration du paquet noyau
  avant `update-grub`** : le noyau est installé mais absent du menu. Corriger le
  module puis `dpkg --configure -a`.
- Menu GRUB caché : `Échap` ne marche qu'au clavier externe ; sinon
  `grub-reboot` depuis Linux.

## Après une mise à jour du kernel — DKMS

Les 4 modules T1 sont sous **DKMS** (`t1bridge-debian/0.1.12`) et sont
reconstruits automatiquement à chaque nouveau kernel Debian, comme le son
(`snd_hda_macbookpro`) et `v4l2loopback` :

| Module | Source |
|---|---|
| `t1_cfgsel` | t1bridge tel quel |
| `appletbdrm` | t1bridge + [garde `drm_dev_set_dma_dev`](touchbar/patches/appletbdrm-6.12-drm_dev_set_dma_dev.patch) |
| `apple_t1_ncm` | t1bridge tel quel |
| `uvcvideo` | uvcvideo **6.12.113** + [parsing H.264 T1](touchbar/patches/uvcvideo-6.12.113-h264-t1.patch) |

```sh
bash dkms/build-dkms-tree.sh          # ~/t1/dkms/t1bridge-debian-0.1.12 (t1bridge 81cbdf8 + patches)
sudo bash dkms/install-dkms-t1.sh     # dkms add/build/install, retire les copies manuelles, initramfs
dkms status                           # t1bridge-debian/0.1.12 ... installed
```

[`dkms.conf`](dkms/dkms.conf) installe les 4 modules dans `updates/dkms`
(prioritaires sur le `uvcvideo` du kernel) ; `t1_cfgsel` reste dans
l'initramfs via `/etc/initramfs-tools/modules` (hook `dkms` exécuté avant
`update-initramfs` au postinst du kernel).

⚠️ Limite : `uvcvideo` est figé sur les sources **6.12.113**. Si une future
6.12.x modifie ce driver, sa compilation DKMS peut échouer → seule la caméra
tombe ; régénérer le patch sur les nouvelles sources.

Annuler : `sudo bash dkms/install-dkms-t1.sh annuler`
(`touchbar/install-touchbar.sh annuler` le fait aussi).
