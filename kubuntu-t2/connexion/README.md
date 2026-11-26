# Écrans « manchot » : démarrage (Plymouth) et connexion (SDDM)

Style sobre façon Mac, version Linux : un manchot blanc (clin d'œil à Tux) à la place de la pomme.

- `../demarrage/manchot/` : thème Plymouth (fond noir, manchot centré, saisie LUKS en pilule, fine barre de progression).
  `python3 genere.py --apercu` dessine les PNG et des aperçus plein écran ; `sudo sh ../install-manchot-kubuntu.sh [debug]`.
- `manchot/` : thème SDDM (aurore australe sur la banquise, horloge, avatar et mot de passe en verre dépoli, veille /
  redémarrer / éteindre, session et clavier). Aperçu sans root : `sddm-greeter-qt6 --test-mode --theme manchot` ;
  `sudo sh install-manchot-sddm.sh`.

## Licences

- `manchot.svg` et `aurore.svg` : dessins originaux, **CC0 1.0** (domaine public). Tux, dont le manchot s'inspire, a été
  créé par Larry Ewing avec The GIMP ; aucun fichier de Tux n'est repris ici.
- Scripts et QML : comme le reste du dépôt.
- Aucun logo Apple ni logo de marque dans ces dossiers (le thème « pomme » du 2016 télécharge le sien hors dépôt).
