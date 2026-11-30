# Chaîne DSP PipeWire des haut-parleurs (MacBook Pro 13,3, 2016)

Remplace le préréglage EasyEffects des haut-parleurs par un module `filter-chain` chargé par PipeWire au démarrage.
Même structure que `t2-dsp` des Mac T2 : gain d'entrée −5 dB, passe-haut 60 Hz, basses virtuelles `bankstown`,
égaliseur (+9 dB à 160 Hz, +2,2 dB à 480 Hz, +0,8 dB à 3,2 kHz, plateau +12,3 dB au-dessus de 9 kHz), élargissement
centre/côtés (côtés à 0,65, 0,5 = neutre), limiteur lsp (+6 dB, plafond −1 dB).

Installation (utilisateur) :

    sudo apt install bankstown-lv2 lsp-plugins-lv2
    install -D -m644 60-mbp2016-dsp.conf ~/.config/pipewire/pipewire.conf.d/60-mbp2016-dsp.conf
    install -D -m755 hp-ab ~/.local/bin/hp-ab
    systemctl --user restart pipewire wireplumber
    wpctl set-default <id de « Haut-parleurs MacBook (DSP) »>     # carte son à 100 %, volume réglé sur le DSP
    gsettings set com.github.wwmm.easyeffects process-all-outputs false   # EasyEffects garde le micro seulement

`hp-ab [dsp|brut]` bascule entre la chaîne et la carte brute au même volume (comparaison à l'oreille).

Pièges : ne pas mettre `node.dont-reconnect` sur le flux de sortie (la carte n'existe pas encore au démarrage, le
module se décharge sans trace) ; avec `process-all-outputs` à true, EasyEffects capte les applications et contourne la chaîne.
Le casque branché sur la prise jack passe par la même sortie, donc par la chaîne.

## Profil macOS 15,1 en 4 voies (30/11)

`61-mbp2016-dsp-macos.conf` reprend le profil t2-dsp 15_1 du MacBook Pro T2 : graves vers les boomers, aigus vers les tweeters.
- Carte en profil `output:analog-surround-40+input:analog-stereo` : FL/FR = tweeters, RL/RR = boomers.
- Convolueurs XTC copiés dans `~/.local/share/t2-dsp/15_1/`.
- Pas de `node.dont-fallback` : si la cible manque au démarrage, le module se décharge sans erreur.
- La chaîne stéréo `60-…` est à désactiver dans ce mode, sinon elle envoie tout le spectre aux seuls tweeters.
