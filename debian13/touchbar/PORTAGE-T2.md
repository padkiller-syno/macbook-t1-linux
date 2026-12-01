# Touch Bar : ce qu'il faut pour reproduire la barre du 2016 sur le T2

Source : MacBook Pro 2016 (Debian 13), branche `t1-2016` de `t1bridge-2016`, série du crate
`crates/t1-touchbar` depuis `b7f02be` (13 commits, `patches/t1bridge-2016-touchbar-crate.mbox`).

## Dans ce dossier
- `desktop-provider/t1-desktop-provider` : volume, média, lumière, minuteur, raccourcis (cas `shortcut`), réseau, notifications.
- `t1-clipboard`, `t1-screenshot`, `t1-record`, `t1-notify-watch`, `t1-shortcuts`, `t1-plexamp`, `t1-touchbar-apps`, `t1-agenda` : à poser dans `~/.local/bin/`.
- `user-config/apps.conf`, `user-config/shortcuts.conf` : à poser dans `~/.config/t1bridge/` (les noms des applications sont à adapter au KDE du T2).
- `systemd-user/` : `t1-notify-watch.service` et le drop-in `t1-touchbar.service.d/desktop-provider.conf`.

## Pas copié (volontairement)
- `~/.config/t1bridge/plex-token` : jeton personnel, à recréer sur le T2 (`t1-plexamp` le lit à cet endroit).
- `screencast-token` : généré par le portail à la première capture d'écran de la machine.

## Pièges connus
- `t1-screenshot` et `t1-record` passent par le portail XDG : sous KDE, vérifier le backend (`xdg-desktop-portal-kde`).
- Le raccourci par application lit la fenêtre active : sous Wayland/KDE la détection passe par un autre mécanisme que sous GNOME, à réécrire.
- Ne pas démarrer `t1-notify-watch` sur un bureau sans D-Bus de notifications.
