# Maquettes TaskProgress (Figma)

Nouvelle identité visuelle de l'application, palette « Nature · Bleu » :

| Nom | Couleur | Usage |
|---|---|---|
| Brume | `#CEDDDE` | fonds légers |
| Aqua | `#9CD2D5` | avatars, accents |
| Lagon | `#82CFD8` | graphiques, sélection |
| Océan | `#007FA9` | couleur principale (boutons, liens) |
| Abysse | `#00334A` | en-têtes, titres |
| Blanc | `#FFFFFF` | surfaces |
| Vert / Rouge | `#2E9E6B` / `#D64545` | états : succès, retard, erreur |

Police : IBM Plex Sans (déjà intégrée à l'application, disponible dans Figma).

## Contenu

- `figma/00_design_system.svg` : palette, états, typographie, composants.
- `figma/01_splash.svg` → `figma/21_parametres.svg` : les 21 écrans (largeur 360, unités dp Android).
- `apercu.html` : planche de tous les écrans (ouvrir dans un navigateur).
- `generer_maquettes.py` : script qui génère les fichiers (`python generer_maquettes.py`).

## Importer dans Figma

1. Créer un fichier Figma (*Drafts → New design file*).
2. Sélectionner tous les fichiers du dossier `figma/` dans l'Explorateur et les **glisser dans le canevas**
   (ou *Menu → File → Import…*). Chaque SVG devient un frame de 360 px de large.
3. Les textes restent modifiables : si Figma signale une police manquante, choisir **IBM Plex Sans**.
4. Conseil : aligner les frames (*Tidy up*) puis créer des styles de couleur à partir du frame *Design system*.
