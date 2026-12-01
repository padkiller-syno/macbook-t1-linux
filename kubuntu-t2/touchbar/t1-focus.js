// Envoie la classe de la fenêtre active à t1-focus-watch (service D-Bus fr.benoit.T1Focus).
function send(w) {
    callDBus("fr.benoit.T1Focus", "/fr/benoit/T1Focus", "fr.benoit.T1Focus", "Set", w ? (w.resourceClass || "") : "");
}
workspace.windowActivated.connect(send);
send(workspace.activeWindow);
