#!/usr/bin/env python3
"""Extrait les graphes t2-dsp (« args » des modules filter-chain) pour node.software-dsp de WirePlumber.
Source : /etc/pipewire/pipewire.conf.d/51-t2-dsp.conf(.off) du paquet t2-dsp. Cible : ~/.config/wireplumber/dsp/."""
import json, os, sys
src = next(p for p in ('/etc/pipewire/pipewire.conf.d/51-t2-dsp.conf.off', '/etc/pipewire/pipewire.conf.d/51-t2-dsp.conf') if os.path.exists(p))
modele = sys.argv[1] if len(sys.argv) > 1 else '151'
s = open(src).read()
dest = os.path.expanduser('~/.config/wireplumber/dsp'); os.makedirs(dest, exist_ok=True)
for nom in ('speakers', 'mic'):
    i = s.index(f'"node.name": "audio_effect.t2-{modele}-{nom}"')
    k = s.rfind('"name": "libpipewire-module-filter-chain"', 0, i); st = s.rfind('{', 0, k); d = 0
    for p in range(st, len(s)):
        d += {'{': 1, '}': -1}.get(s[p], 0)
        if d == 0: break
    json.dump(json.loads(s[st:p + 1])['args'], open(f'{dest}/t2-{modele}-{nom}.json', 'w'), indent=1)
    print(f'{dest}/t2-{modele}-{nom}.json')
