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
//
// Historique propre (09/12, remplace l'extension Copyous, désactivée pour économiser du CPU) :
// - chaque nouveau texte du presse-papiers (CLIPBOARD) est ajouté à $XDG_RUNTIME_DIR/t1-clipboard.json
//   (tmpfs : effacé à la fin de session, donc pas de mots de passe copiés sur le disque), 20 éléments, le plus récent d'abord.
//
// Raccourcis par application (01/12) :
// - la fenêtre active est écrite dans $XDG_RUNTIME_DIR/t1-focus (classe WM en minuscules, à chaque changement) ;
// - Keys('ctrl+shift+t') envoie un raccourci par un clavier virtuel (un programme extérieur ne peut pas, sans root).
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Clutter from 'gi://Clutter';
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
    <method name="Keys">
      <arg type="s" name="combo" direction="in"/>
    </method>
  </interface>
</node>`;

// Une sélection à la souris change le propriétaire en continu : un repère au plus toutes les 300 ms.
const SELECTION_MIN_INTERVAL_US = 300 * 1000;

const HISTORY_MAX = 20;
const ENTRY_MAX = 4000;  // caractères conservés par élément

const MODIFIERS = {
    ctrl: Clutter.KEY_Control_L, shift: Clutter.KEY_Shift_L, alt: Clutter.KEY_Alt_L, super: Clutter.KEY_Super_L,
};
const NAMED = {
    left: Clutter.KEY_Left, right: Clutter.KEY_Right, up: Clutter.KEY_Up, down: Clutter.KEY_Down,
    tab: Clutter.KEY_Tab, return: Clutter.KEY_Return, enter: Clutter.KEY_Return, escape: Clutter.KEY_Escape,
    backspace: Clutter.KEY_BackSpace, delete: Clutter.KEY_Delete, home: Clutter.KEY_Home, end: Clutter.KEY_End,
    pageup: Clutter.KEY_Page_Up, pagedown: Clutter.KEY_Page_Down, space: Clutter.KEY_space,
    plus: Clutter.KEY_plus, minus: Clutter.KEY_minus, equal: Clutter.KEY_equal,
};

// 'ctrl+shift+t' → touches à appuyer (modificateurs d'abord) ; null si un nom est inconnu.
function parseCombo(combo) {
    const parts = combo.toLowerCase().split('+').map(part => part.trim()).filter(Boolean);
    if (parts.length === 0)
        return null;
    const keys = [];
    for (const part of parts) {
        let keyval = MODIFIERS[part] ?? NAMED[part];
        if (keyval === undefined && /^f([1-9]|1[0-2])$/.test(part))
            keyval = Clutter.KEY_F1 + Number(part.slice(1)) - 1;
        if (keyval === undefined && /^[a-z0-9]$/.test(part))
            keyval = part.charCodeAt(0);
        if (keyval === undefined)
            return null;
        keys.push(keyval);
    }
    return keys;
}

export default class T1OsdExtension extends Extension {
    enable() {
        this._focusFile = GLib.build_filenamev([GLib.get_user_runtime_dir(), 't1-focus']);
        this._focusId = global.display.connect('notify::focus-window', () => this._writeFocus());
        this._writeFocus();
        this._dbus = Gio.DBusExportedObject.wrapJSObject(IFACE, this);
        this._dbus.export(Gio.DBus.session, '/fr/benoit/T1Osd');
        this._marker = GLib.build_filenamev([GLib.get_user_runtime_dir(), 't1bridge-selection']);
        this._markedAt = 0;
        this._selection = global.display.get_selection();
        this._historyFile = GLib.build_filenamev([GLib.get_user_runtime_dir(), 't1-clipboard.json']);
        this._selectionId = this._selection.connect('owner-changed', (_selection, type, source) => {
            if (type === Meta.SelectionType.SELECTION_CLIPBOARD && source) {
                this._recordClipboard();
                return;
            }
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
        if (this._focusId)
            global.display.disconnect(this._focusId);
        this._focusId = 0;
        this._vkbd = null;
        if (this._selectionId)
            this._selection.disconnect(this._selectionId);
        this._selectionId = 0;
        this._selection = null;
        this._dbus?.unexport();
        this._dbus = null;
    }

    _recordClipboard() {
        St.Clipboard.get_default().get_text(St.ClipboardType.CLIPBOARD, (_clipboard, text) => {
            try {
                if (!text || !text.trim())
                    return;
                let entries = [];
                try {
                    const [ok, bytes] = GLib.file_get_contents(this._historyFile);
                    if (ok)
                        entries = JSON.parse(new TextDecoder().decode(bytes));
                } catch (e) {
                    entries = [];
                }
                const kept = text.slice(0, ENTRY_MAX);
                entries = [kept, ...entries.filter(entry => entry !== kept)].slice(0, HISTORY_MAX);
                GLib.file_set_contents(this._historyFile, JSON.stringify(entries));
            } catch (e) {
                console.error(`t1-osd historique : ${e}`);
            }
        });
    }

    Show(icon, level) {
        const gicon = Gio.ThemedIcon.new(icon);
        const value = Math.max(0, Math.min(1, level));
        Main.osdWindowManager.show(-1, gicon, null, value, 1);  // -1 = tous les écrans (GNOME 48)
    }

    _writeFocus() {
        try {
            const window = global.display.focus_window;
            const wmClass = window ? (window.get_wm_class() ?? '').toLowerCase() : '';
            GLib.file_set_contents(this._focusFile, `${wmClass}\n`);
        } catch (e) {
            // facultatif : la page de raccourcis retombe sur les raccourcis communs
        }
    }

    Keys(combo) {
        const keys = parseCombo(combo);
        if (!keys)
            return;
        try {
            this._vkbd ??= Clutter.get_default_backend().get_default_seat()
                .create_virtual_device(Clutter.InputDeviceType.KEYBOARD_DEVICE);
            const stamp = () => GLib.get_monotonic_time();
            for (const keyval of keys)
                this._vkbd.notify_keyval(stamp(), keyval, Clutter.KeyState.PRESSED);
            for (const keyval of [...keys].reverse())
                this._vkbd.notify_keyval(stamp(), keyval, Clutter.KeyState.RELEASED);
        } catch (e) {
            console.error(`t1-osd Keys(${combo}) : ${e}`);
        }
    }

    SetClipboard(text) {
        St.Clipboard.get_default().set_text(St.ClipboardType.CLIPBOARD, text);
    }
}
