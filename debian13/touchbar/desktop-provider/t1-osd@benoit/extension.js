// Bulle de niveau GNOME (OSD) accessible en D-Bus pour la Touch Bar (t1-desktop-provider).
// org.gnome.Shell.ShowOSD est refusé aux programmes extérieurs depuis GNOME 41 :
// cette extension tourne dans gnome-shell et appelle l'OSD natif.
//   gdbus call --session --dest org.gnome.Shell --object-path /fr/benoit/T1Osd \
//     --method fr.benoit.T1Osd.Show 'audio-volume-medium-symbolic' 0.4
//
// Historique du presse-papiers (30/11) :
// - SetClipboard(texte) remet un élément de l'historique dans le presse-papiers (t1-clipboard copy N) ;
//   un programme extérieur ne peut pas écrire le presse-papiers sous GNOME Wayland (pas de data-control).
// - Chaque nouvelle sélection de texte (sélection primaire) touche $XDG_RUNTIME_DIR/t1bridge-selection :
//   la Touch Bar ouvre alors sa page Historique.
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Meta from 'gi://Meta';
import St from 'gi://St';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

const IFACE = `
<node>
  <interface name="fr.benoit.T1Osd">
    <method name="Show">
      <arg type="s" name="icon" direction="in"/>
      <arg type="d" name="level" direction="in"/>
    </method>
    <method name="SetClipboard">
      <arg type="s" name="text" direction="in"/>
    </method>
  </interface>
</node>`;

// Une sélection à la souris change le propriétaire en continu : un repère au plus toutes les 300 ms.
const SELECTION_MIN_INTERVAL_US = 300 * 1000;

export default class T1OsdExtension extends Extension {
    enable() {
        this._dbus = Gio.DBusExportedObject.wrapJSObject(IFACE, this);
        this._dbus.export(Gio.DBus.session, '/fr/benoit/T1Osd');
        this._marker = GLib.build_filenamev([GLib.get_user_runtime_dir(), 't1bridge-selection']);
        this._markedAt = 0;
        this._selection = global.display.get_selection();
        this._selectionId = this._selection.connect('owner-changed', (_selection, type, source) => {
            if (type !== Meta.SelectionType.SELECTION_PRIMARY || !source)
                return;
            const now = GLib.get_monotonic_time();
            if (now - this._markedAt < SELECTION_MIN_INTERVAL_US)
                return;
            this._markedAt = now;
            try {
                GLib.file_set_contents(this._marker, '');
            } catch (e) {
                // repère facultatif : la page s'ouvre aussi par sa touche
            }
        });
    }

    disable() {
        if (this._selectionId)
            this._selection.disconnect(this._selectionId);
        this._selectionId = 0;
        this._selection = null;
        this._dbus?.unexport();
        this._dbus = null;
    }

    Show(icon, level) {
        const gicon = Gio.ThemedIcon.new(icon);
        const value = Math.max(0, Math.min(1, level));
        Main.osdWindowManager.show(-1, gicon, null, value, 1);  // -1 = tous les écrans (GNOME 48)
    }

    SetClipboard(text) {
        St.Clipboard.get_default().set_text(St.ClipboardType.CLIPBOARD, text);
    }
}
