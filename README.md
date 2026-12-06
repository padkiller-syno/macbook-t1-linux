# MacBook Pro à Touch Bar sous Linux (2016 T1 et 2018 T2)

Tout ce qu'il a fallu pour faire tourner deux MacBook Pro à Touch Bar sous Linux : Touch Bar, caméra, Touch ID,
Wi-Fi, son, écran amdgpu, veille, énergie…

| Machine | Puce | Système | Branche | Dossier |
|---|---|---|---|---|
| **MacBook Pro 13,3** (2016, 15") | **T1** (iBridge USB `05ac:8600`, projet [t1bridge](https://github.com/standardagents/t1bridge)) | **Debian 13**, noyau 7.2 (trixie-backports), GNOME 48 / Wayland | `main` | [`debian13/`](debian13/README.md) |
| **MacBook Pro 15,1** (2018, 15") | **T2** (`t2linux`) | **Kubuntu 26.04**, noyau `t2`, KDE Plasma 6 / Wayland | `t2` | `kubuntu-t2/` (branche `t2`) |
| MacBook Pro 13,3 | T1 | Fedora 44 (archive) | `main` | [`fedora44/`](fedora44/README.md) |

Les deux Macs partagent la **même Touch Bar** (moteur t1bridge, branches `t1-2016` et `t2-port` du fork
`padkiller-syno/t1bridge`), le même thème de démarrage « manchot » et la même chaîne DSP du son. Ce qui change :
le fournisseur de bureau (GNOME ou KDE), la lecture du tactile (T1 : rapport HID ; T2 : evdev), la batterie et
la gestion de l'énergie.

## MacBook Pro 2016 (T1) — Debian 13

| | |
|---|---|
| Modèle | MacBookPro13,3 (2016, Touch Bar) |
| CPU | i7-6820HQ (Skylake) |
| GPU | Intel HD 530 (i915) + AMD Baffin/Polaris (RX 550, amdgpu), écran eDP piloté par **amdgpu via GMUX** |
| Disque | LUKS + LVM |

### Statut

| Chantier | Statut | Dossier |
|---|---|---|
| **Wi-Fi** BCM43602 | ✅ 5 GHz ; ⚠️ après une veille, le 5 GHz est refusé tant qu'on ne redémarre pas (la puce n'est jamais mise hors tension sous Linux, cause et piste dans les notes) | [`wifi/`](debian13/wifi/) |
| **Son** CS8409 | ✅ **DSP macOS 15,1 en 4 voies** chargé par WirePlumber (sortie brute masquée), graphe à 44,1 kHz, `min-quantum` 1024 (sinon plus de son sous Wine/WoW) — ❌ micro du casque jack non pris en charge | [`son/`](debian13/son/) |
| **Noyau 7.2** | ✅ 7.2.11 par défaut (gels amdgpu au branchement MST en 6.12), 6.12 en secours, modules sous DKMS | [`noyau-7.2/`](debian13/README.md#noyau-72-trixie-backports) |
| **Radeon / énergie** | ✅ DPM forcé `low` ou `high` selon le profil (en `auto` la Radeon gèle) ; économie 2000 MHz + EPP `balance_power`, équilibré sans turbo, performance turbo | [`display/`](debian13/README.md#écran-noir--gel--amdgpu-polaris), [`energie/`](debian13/energie/) |
| **Veille S3** | ✅ depuis le 16/11 : écran, Thunderbolt, Touch Bar, Touch ID et son reviennent (Radeon : `vi_reset_quirks` patché, **inutile avec un noyau ≥ 7.4**) ; hibernation interdite | [`veille/`](debian13/veille/README.md) |
| **Touch Bar** | ✅ rendu maison, voir plus bas ; allumée dès l'écran de connexion | [`touchbar/`](debian13/touchbar/) |
| **Touch ID** (sudo, polkit, verrouillage) | ✅ 3 essais en 30 s avec texte de la demande sur la Touch Bar ; **seulement après un premier mot de passe** depuis le démarrage ; pas d'empreinte à l'écran GDM ; Bitwarden de bureau déverrouillé par Touch ID | [`touchid/`](debian13/README.md#touch-id) |
| **Caméra** FaceTime HD | ✅ caméra virtuelle à la demande, décodage VAAPI | [`camera/`](debian13/camera/) |
| **Thunderbolt 3** | ✅ USB 3 des écrans (Ethernet), et rallumé après la veille | [`veille/`](debian13/veille/README.md) |
| **Écran de démarrage** | ✅ thème Plymouth **« manchot »** (le même que sur le T2), saisie LUKS, fond d'écran assorti | [`demarrage/`](debian13/demarrage/) |
| **Clavier** `@` / `<` | ✅ `applespi iso_layout=1` | [`fedora44/keyboard/`](fedora44/keyboard/README.md) |
| **Capteur de lumière** | ✅ luminosité auto GNOME | [détails](debian13/README.md#capteur-de-lumière-ambiante) |
| ESET | ⚠️ la protection web (`eset_wap`) ne se charge pas sous 7.2 ; la protection des fichiers marche | notes |

## Touch Bar

![Aperçu de la Touch Bar](debian13/touchbar/apercu-pages.png)

*(aperçu des premières pages ; la barre a beaucoup évolué depuis, voir la liste.)*

Rendu maison de [t1bridge](https://github.com/standardagents/t1bridge) : touches en capsules, jauges,
icônes vectorielles, couleurs d'état, ~0,5 % d'un cœur.

- **Accueil** : touche volume compacte (appui = se déplie, glissé = règle le volume), touche lumières
  (glissé : écran à gauche, clavier à droite), médias, **relevé du morceau** (pochette, titre, progression ;
  miniature 16:9 pour une vidéo), **prochain rendez-vous**, **prévision météo** animée, pastille **minuteur**
  (glissé = durée, appui = lance ou arrête, alarme rouge/blanc sur toute la barre à la fin).
- **Plexamp** : pages lecteur, options (aléatoire, répétition, radio) et file, forme d'onde glissable, ♥.
- **Météo** : appui long sur la prévision = page détaillée (ressenti, humidité, vent, pluie, min/max du jour),
  **double tape = mise à jour** (Open-Meteo). Sur l'agenda : double tape = ouvre l'agenda, appui long = page Système.
- **Système** : compteur CPU → page **Ressources** (CPU, RAM, GPU, VRAM), bouton **Réseau** (débit en onde) →
  page **Réseau** (Wi-Fi, IP, bascule du VPN WireGuard), batterie → dépliant des profils d'énergie.
- **Outils** : historique du presse-papiers (20 entrées, défilement, ouvert à chaque sélection), lanceur
  d'applications, capture d'écran, enregistrement de l'écran.
- **Notifications** : bandeau 10 s sur l'accueil (clignote en orange 3 s), appui = ouvre l'appli.
- **Raccourcis par application** (glissé sur la zone centrale), **thème** clair / auto / sombre, **page Appel**
  automatique (Meet, Talk, WhatsApp…), batterie du casque, veille de la barre (atténuée à 60 s, noire à 3 min).
- Touch ID : texte de la demande, essais restants et délai sur la barre.

Détails et pièges (tactile, anti-rebond, image bloquée, relance de la barre) : [`debian13/touchbar/`](debian13/touchbar/)
et [`debian13/README.md`](debian13/README.md). Le portage vers le T2 est décrit dans
[`debian13/touchbar/PORTAGE-T2.md`](debian13/touchbar/PORTAGE-T2.md).

## MacBook Pro 2018 (T2) — Kubuntu 26.04

Branche **`t2`**, dossier `kubuntu-t2/` : énergie (CPU + Radeon par profil, plafond Radeon en économie), Touch Bar
t1bridge à la place de tiny-dfr, Touch ID (`t2-touchid`, connexion macOS requise avant chaque démarrage de Linux),
LUKS avec saisie au clavier interne, écran de démarrage et de connexion « manchot », DSP son `t2-dsp`
(chargé par WirePlumber), seuil de charge 80 %. L'iGPU Intel pour l'écran reste bloqué par le noyau.

## Organisation du dépôt

```
debian13/    ← MacBook 2016, Debian 13 : un dossier par chantier (wifi, son, touchbar, veille, touchid…)
fedora44/    ← première installation sous Fedora 44 (archive)
kubuntu-t2/  ← MacBook 2018 (branche t2) : energie, touchbar, touchid, demarrage, systeme…
```

Les sources de t1bridge (patches, branches `t1-2016` et `t2-port`) sont dans le fork
`padkiller-syno/t1bridge`. Le dépôt d'origine `standardagents/t1bridge` n'est jamais poussé.
