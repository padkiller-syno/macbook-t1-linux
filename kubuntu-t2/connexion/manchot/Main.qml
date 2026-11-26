// Thème SDDM « manchot » : écran de connexion façon macOS, version Linux.
// Fond : aurore australe sur la banquise (aurore.svg, CC0) ; horloge en haut ; avatar, nom et pilule de mot de passe
// en verre dépoli en bas ; veille / redémarrer / éteindre ; manchot et nom de la machine en bas à gauche.
// Uniquement QtQuick + QtQuick.Effects (pas de composants Plasma) : survit aux mises à jour de KDE.
// SDDM charge ce fichier une fois par écran : sur la Touch Bar (appletbdrm, très étroite) on n'affiche qu'un fond noir.
import QtQuick
import QtQuick.Effects

Rectangle {
    id: racine
    color: "black"

    // Unité : 1 px logique pour un écran de 900 px de haut (1440x900 = MacBook Pro 15" en échelle 2)
    readonly property real u: Math.max(0.6, height / 900)
    readonly property bool ecranUtile: width > 400 && height > 300
    property int utilisateur: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int session: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool occupe: false
    readonly property string police: "Inter"

    LayoutMirroring.enabled: Qt.locale().textDirection === Qt.RightToLeft

    // Utilisateurs et sessions lus par des Repeater invisibles (un ListView invisible ne crée aucun délégué)
    Item {
        visible: false
        Repeater {
            id: listeUtilisateurs
            model: userModel
            delegate: Item {
                property string nom: model.name
                property string nomComplet: model.realName
                property string avatar: model.icon
            }
        }
        Repeater {
            id: listeSessions
            model: sessionModel
            delegate: Item { property string nom: model.name }
        }
    }
    readonly property var courant: listeUtilisateurs.count > racine.utilisateur ? listeUtilisateurs.itemAt(racine.utilisateur) : null
    readonly property string nomCourant: courant ? courant.nom : userModel.lastUser
    readonly property string nomAffiche: courant ? (courant.nomComplet !== "" ? courant.nomComplet : courant.nom) : ""
    readonly property var sessionCourante: listeSessions.count > racine.session ? listeSessions.itemAt(racine.session) : null

    Connections {
        target: sddm
        function onLoginFailed() {
            racine.occupe = false
            motDePasse.text = ""
            erreur.opacity = 1
            secousse.start()
            motDePasse.forceActiveFocus()
        }
        function onLoginSucceeded() { racine.occupe = false }
    }

    function connecter() {
        if (racine.occupe || motDePasse.text.length === 0) return
        racine.occupe = true
        erreur.opacity = 0
        sddm.login(racine.nomCourant, motDePasse.text, racine.session)
    }

    // ------------------------------------------------------------------ fond
    Item {
        id: fond
        anchors.fill: parent
        visible: racine.ecranUtile

        Image {
            id: image
            anchors.fill: parent
            source: config.background
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            smooth: true
            visible: false
        }
        // Le fond se floute dès que l'on commence à taper, comme sur macOS
        MultiEffect {
            anchors.fill: parent
            source: image
            blurEnabled: true
            blurMax: 64
            blur: motDePasse.text.length > 0 || racine.occupe ? 0.55 : 0.0
            Behavior on blur { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
            brightness: motDePasse.text.length > 0 ? -0.08 : 0.0
            Behavior on brightness { NumberAnimation { duration: 450 } }
        }
    }

    // ------------------------------------------------------------------ horloge
    Column {
        visible: racine.ecranUtile
        anchors.horizontalCenter: parent.horizontalCenter
        y: 62 * racine.u
        spacing: -6 * racine.u

        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            color: "white"
            opacity: 0.88
            font.family: racine.police
            font.weight: Font.DemiBold
            font.pixelSize: 21 * racine.u
            text: { const t = Qt.locale().toString(horloge.maintenant, "dddd d MMMM"); return t.charAt(0).toUpperCase() + t.slice(1) }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: "white"
            opacity: 0.94
            font.family: "Inter Display"
            font.weight: Font.Bold
            font.pixelSize: 108 * racine.u
            text: Qt.formatTime(horloge.maintenant, "HH:mm")
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowOpacity: 0.25; shadowBlur: 0.6; shadowVerticalOffset: 2 }
        }
    }
    Timer {
        id: horloge
        property date maintenant: new Date()
        interval: 1000; running: true; repeat: true
        onTriggered: maintenant = new Date()
    }

    // ------------------------------------------------------------------ utilisateur et mot de passe
    Column {
        id: bloc
        visible: racine.ecranUtile
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height - 150 * racine.u
        spacing: 12 * racine.u

        // Plusieurs comptes : rangée d'avatars à choisir (un seul compte : rien)
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18 * racine.u
            visible: userModel.count > 1
            Repeater {
                model: userModel
                delegate: Avatar {
                    taille: 34 * racine.u
                    source: model.icon
                    opacity: index === racine.utilisateur ? 1 : 0.55
                    MouseArea { anchors.fill: parent; onClicked: { racine.utilisateur = index; motDePasse.forceActiveFocus() } }
                }
            }
        }

        Avatar {
            anchors.horizontalCenter: parent.horizontalCenter
            taille: 76 * racine.u
            source: racine.courant ? racine.courant.avatar : ""
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: "white"
            font.family: racine.police
            font.weight: Font.DemiBold
            font.pixelSize: 15 * racine.u
            text: racine.nomAffiche
            layer.enabled: true
            layer.effect: MultiEffect { shadowEnabled: true; shadowOpacity: 0.35; shadowBlur: 0.5 }
        }

        // Pilule de mot de passe (verre dépoli)
        Item {
            id: pilule
            anchors.horizontalCenter: parent.horizontalCenter
            width: 214 * racine.u
            height: 32 * racine.u

            SequentialAnimation {
                id: secousse
                loops: 1
                NumberAnimation { target: pilule; property: "anchors.horizontalCenterOffset"; to: -14 * racine.u; duration: 50 }
                NumberAnimation { target: pilule; property: "anchors.horizontalCenterOffset"; to: 12 * racine.u; duration: 70 }
                NumberAnimation { target: pilule; property: "anchors.horizontalCenterOffset"; to: -8 * racine.u; duration: 60 }
                NumberAnimation { target: pilule; property: "anchors.horizontalCenterOffset"; to: 5 * racine.u; duration: 50 }
                NumberAnimation { target: pilule; property: "anchors.horizontalCenterOffset"; to: 0; duration: 40 }
            }

            Verre { anchors.fill: parent; rayon: height / 2 }

            TextInput {
                id: motDePasse
                anchors.left: parent.left
                anchors.right: fleche.left
                anchors.leftMargin: 14 * racine.u
                anchors.rightMargin: 6 * racine.u
                anchors.verticalCenter: parent.verticalCenter
                color: "white"
                echoMode: TextInput.Password
                passwordCharacter: "●"
                font.family: racine.police
                font.pixelSize: 11 * racine.u
                font.letterSpacing: 2 * racine.u
                selectionColor: "#5fd3ff"
                clip: true
                focus: true
                enabled: !racine.occupe
                Component.onCompleted: forceActiveFocus()
                onAccepted: racine.connecter()
                onTextChanged: if (text.length > 0) erreur.opacity = 0
                Keys.onEscapePressed: text = ""

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: motDePasse.text.length === 0
                    color: "white"
                    opacity: 0.6
                    font.family: racine.police
                    font.pixelSize: 13 * racine.u
                    font.letterSpacing: 0
                    text: racine.occupe ? "Ouverture de la session…" : "Saisir le mot de passe"
                }
            }

            // Bouton flèche (apparaît dès le premier caractère)
            Item {
                id: fleche
                anchors.right: parent.right
                anchors.rightMargin: 4 * racine.u
                anchors.verticalCenter: parent.verticalCenter
                width: 24 * racine.u
                height: width
                opacity: motDePasse.text.length > 0 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        const c = getContext("2d"), w = width
                        c.reset()
                        c.strokeStyle = "rgba(255,255,255,0.9)"
                        c.lineWidth = w * 0.065
                        c.beginPath(); c.arc(w / 2, w / 2, w / 2 - c.lineWidth, 0, 2 * Math.PI); c.stroke()
                        c.lineWidth = w * 0.08; c.lineCap = "round"; c.lineJoin = "round"
                        c.beginPath(); c.moveTo(w * 0.3, w / 2); c.lineTo(w * 0.68, w / 2)
                        c.moveTo(w * 0.52, w * 0.34); c.lineTo(w * 0.68, w / 2); c.lineTo(w * 0.52, w * 0.66); c.stroke()
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: racine.connecter() }
            }
        }

        // Majuscules verrouillées / erreur
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 260 * racine.u
            height: 16 * racine.u
            Text {
                id: erreur
                anchors.centerIn: parent
                opacity: 0
                Behavior on opacity { NumberAnimation { duration: 200 } }
                color: "white"
                font.family: racine.police
                font.pixelSize: 12 * racine.u
                text: "Mot de passe incorrect"
            }
            Text {
                anchors.centerIn: parent
                visible: erreur.opacity === 0 && keyboard.capsLock
                color: "white"
                opacity: 0.8
                font.family: racine.police
                font.pixelSize: 12 * racine.u
                text: "⇪  Majuscules verrouillées"
            }
        }
    }

    // ------------------------------------------------------------------ boutons d'alimentation
    Row {
        visible: racine.ecranUtile
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 34 * racine.u
        spacing: 34 * racine.u
        BoutonAlim { genre: "veille"; libelle: "Suspendre"; visible: sddm.canSuspend; onActive: sddm.suspend() }
        BoutonAlim { genre: "redemarrer"; libelle: "Redémarrer"; visible: sddm.canReboot; onActive: sddm.reboot() }
        BoutonAlim { genre: "eteindre"; libelle: "Éteindre"; visible: sddm.canPowerOff; onActive: sddm.powerOff() }
    }

    // ------------------------------------------------------------------ bas gauche : manchot, machine, système
    Row {
        visible: racine.ecranUtile
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 26 * racine.u
        anchors.bottomMargin: 26 * racine.u
        spacing: 9 * racine.u
        opacity: 0.8
        Image {
            source: "manchot.svg"
            sourceSize.height: 26 * racine.u
            anchors.verticalCenter: parent.verticalCenter
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text { color: "white"; font.family: racine.police; font.weight: Font.DemiBold; font.pixelSize: 11 * racine.u; text: sddm.hostName }
            Text { color: "white"; opacity: 0.75; font.family: racine.police; font.pixelSize: 10 * racine.u; text: config.systeme + " · GNU/Linux" }
        }
    }

    // ------------------------------------------------------------------ bas droite : session et clavier
    Row {
        visible: racine.ecranUtile
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 26 * racine.u
        anchors.bottomMargin: 26 * racine.u
        spacing: 8 * racine.u

        Pastille {
            texte: racine.sessionCourante ? racine.sessionCourante.nom : ""
            visible: sessionModel.count > 0
            infobulle: sessionModel.count > 1 ? "Changer de session" : ""
            onActive: if (sessionModel.count > 1) racine.session = (racine.session + 1) % sessionModel.count
        }
        Pastille {
            visible: keyboard.layouts.length > 0
            texte: keyboard.layouts.length > 0 ? keyboard.layouts[keyboard.currentLayout].shortName.toUpperCase() : ""
            onActive: if (keyboard.layouts.length > 1) keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length
        }
    }

    // ================================================================== composants
    // Avatar rond (~/.face.icon), initiale si absent
    component Avatar: Item {
        property real taille: 64
        property alias source: photo.source
        width: taille
        height: taille
        Rectangle { anchors.fill: parent; radius: width / 2; color: "#33ffffff"; border.color: "#59ffffff"; border.width: 1 }
        Text {
            anchors.centerIn: parent
            visible: photo.status !== Image.Ready
            color: "white"
            font.family: racine.police
            font.weight: Font.DemiBold
            font.pixelSize: parent.taille * 0.42
            text: racine.nomAffiche.length > 0 ? racine.nomAffiche.charAt(0).toUpperCase() : ""
        }
        Image {
            id: photo
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: width * 2
            sourceSize.height: height * 2
            visible: false
            smooth: true
        }
        Rectangle { id: masque; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true; antialiasing: true }
        MultiEffect {
            anchors.fill: parent
            visible: photo.status === Image.Ready
            source: photo
            maskEnabled: true
            maskSource: masque
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
            shadowEnabled: true
            shadowOpacity: 0.3
            shadowBlur: 0.6
        }
    }

    // Verre dépoli : blanc translucide, liseré clair en haut
    component Verre: Item {
        property real rayon: 10
        Rectangle {
            anchors.fill: parent
            radius: parent.rayon
            color: "#2effffff"
            border.width: 1
            border.color: "#4dffffff"
        }
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: parent.rayon
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#1affffff" }
                GradientStop { position: 0.5; color: "#00ffffff" }
            }
        }
    }

    // Petite pastille de texte en verre (session, clavier)
    component Pastille: Item {
        id: p
        property string texte
        property string infobulle
        signal active()
        width: etiquette.implicitWidth + 22 * racine.u
        height: 24 * racine.u
        Verre { anchors.fill: parent; rayon: height / 2; opacity: zone.containsMouse ? 1 : 0.75 }
        Text { id: etiquette; anchors.centerIn: parent; color: "white"; font.family: racine.police; font.weight: Font.Medium; font.pixelSize: 11 * racine.u; text: p.texte }
        MouseArea { id: zone; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: p.active() }
    }

    // Bouton rond d'alimentation, icône dessinée, libellé au survol (comme macOS)
    component BoutonAlim: Column {
        id: b
        property string genre
        property string libelle
        signal active()
        spacing: 6 * racine.u
        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 38 * racine.u
            height: width
            Verre { anchors.fill: parent; rayon: width / 2; opacity: zoneB.containsMouse ? 1 : 0.7; scale: zoneB.pressed ? 0.94 : 1 }
            Canvas {
                anchors.centerIn: parent
                width: parent.width * 0.46
                height: width
                onPaint: {
                    const c = getContext("2d"), w = width
                    c.reset()
                    c.strokeStyle = "white"; c.fillStyle = "white"
                    c.lineWidth = w * 0.11; c.lineCap = "round"
                    const r = w / 2 - c.lineWidth
                    c.beginPath()
                    if (b.genre === "eteindre") {
                        c.arc(w / 2, w / 2 + w * 0.04, r, -Math.PI / 2 + 0.75, -Math.PI / 2 - 0.75 + 2 * Math.PI); c.stroke()
                        c.beginPath(); c.moveTo(w / 2, w * 0.04); c.lineTo(w / 2, w * 0.46); c.stroke()
                    } else if (b.genre === "redemarrer") {
                        c.arc(w / 2, w / 2, r, -Math.PI / 2 + 0.5, -Math.PI / 2 + 2 * Math.PI - 0.15); c.stroke()
                        c.beginPath(); c.lineJoin = "round"
                        c.moveTo(w * 0.36, w * 0.02); c.lineTo(w * 0.56, w * 0.10); c.lineTo(w * 0.40, w * 0.26); c.stroke()
                    } else {
                        c.arc(w / 2, w / 2, r, 0, 2 * Math.PI); c.fill()
                        c.globalCompositeOperation = "destination-out"
                        c.beginPath(); c.arc(w * 0.72, w * 0.32, r * 0.86, 0, 2 * Math.PI); c.fill()
                    }
                }
            }
            MouseArea { id: zoneB; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.active() }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: "white"
            opacity: zoneB.containsMouse ? 0.95 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }
            font.family: racine.police
            font.pixelSize: 11 * racine.u
            text: b.libelle
        }
    }
}
