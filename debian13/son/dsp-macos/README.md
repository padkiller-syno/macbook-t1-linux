# DSP « macOS » des haut-parleurs (MacBookPro13,3)

La CS8409 du MacBook Pro 2016 pilote **4 haut-parleurs séparés**. En profil
`output:analog-surround-40+input:analog-stereo` : **FL/FR = tweeters, RL/RR = boomers**
(en profil stéréo, le pilote envoie la même chose aux 4).

Ce dossier applique le traitement du profil `15_1` de `t2-dsp` 0.2.0
(paquet des dépôts t2linux pour les MacBook T2 : égaliseurs, XTC, bankstown, compresseurs multibandes LSP, limiteurs), adapté aux
4 voies du 2016 : graves vers RL/RR, aigus vers FL/FR.

```bash
sudo apt install lsp-plugins-lv2 bankstown-lv2
bash installer-dsp-macos.sh            # en utilisateur ; « annuler » pour revenir en arrière
```

## Fonctionnement

- `wireplumber/52-masquer-sortie-brute.conf` : WirePlumber (`node.software-dsp`, comme asahi-audio)
  crée le filtre quand la sortie `…analog-surround-40` apparaît et **masque la sortie brute**
  (`hide-parent`) : le menu son ne propose que « Haut-parleurs MacBook (DSP macOS 15,1) ».
- `wireplumber/mbp2016-macos.json` : le graphe (lu `as-section`, donc l'objet directement).
- `ir/` : réponses impulsionnelles du XTC (issues de t2-dsp), installées dans `~/.local/share/t2-dsp/15_1/`.
- `pipewire/10-rates.conf` : graphe en **44,1 kHz** par défaut (la carte y tourne, évite un double
  rééchantillonnage 4 voies) et **`default.clock.min-quantum = 1024`**.

## Pièges

- **Pas de son sous un jeu Wine (WoW), puis plus de son du tout** : Wine demande une latence de
  ~5 ms → blocs de 128 échantillons (2,9 ms à 44,1 kHz). Le DSP met ~5,8 ms par bloc
  (filtre chargé par WirePlumber, sans temps réel) : il décroche et **reste muet pour tous les flux**
  jusqu'à ce que la sortie se mette en veille (~5 s sans aucun son). D'où le `min-quantum = 1024`
  (23 ms). Test à chaud sans redémarrer : `pw-metadata -n settings 0 clock.min-quantum 1024`.
- Un filter-chain chargé par PipeWire (`pipewire.conf.d`) ne voit plus la sortie masquée →
  « 4 of 4 PipeWire links failed to activate ». Il faut le chargement par WirePlumber.
- Pas de `node.dont-fallback` : si la carte revient en stéréo, le module est déchargé sans erreur.
- Diagnostic : la sortie masquée n'apparaît pas toujours dans `pw-top` (le filtre y affiche QUANT 0
  même quand tout marche). Mesures fiables : `/proc/asound/card1/pcm0p/sub0/status` (RUNNING,
  `hw_ptr` qui avance) et le moniteur de l'entrée du DSP :
  `pw-record --target audio_effect.mbp2016-macos -P stream.capture.sink=true …`.
