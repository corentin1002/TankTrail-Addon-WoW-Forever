# Historique des changements — TankTrail

Chaque entrée dit **ce qui a été demandé ou constaté en jeu**, **pourquoi ça se produisait** et **ce qui a été
changé**. Les plus récentes en haut.

---

## 01/12/2026 — « Ajoute une icône sur la minimap »

- Nouveau **bouton sur le contour de la minimap** (icône de bouclier du jeu) :
  - **clic gauche** : ouvre la page d'options ;
  - **clic droit** : active / désactive le mode test (pour placer le cadre) ;
  - **glisser** : déplace le bouton autour de la minimap (position enregistrée par personnage).
- Il peut être masqué : case « Afficher le bouton sur la minimap » dans la page d'options, ou `/tt minimap on|off`
  (ajouté à l'aide `/tt`). Textes dans les 5 langues.
- Nouveau fichier `Minimap.lua` ; réglage enregistré dans `TankTrailDB.minimap` (créé automatiquement).
- Testé en jeu le 01/12/2026 : fonctionne.

## 01/12/2026 — « Remets le projet tout bien et prépare tout pour publier sur GitHub »

- **Langues** : l'addon était entièrement en français. Tous les textes affichés (cadre, messages, menus, aide,
  diagnostic, page d'options, raccourci clavier) sont maintenant dans des fichiers de langue : `Locales\fr.lua`,
  `en.lua`, `de.lua`, `es.lua` (Espagne et Mexique), `pt.lua` (Brésil). L'addon suit la langue du client ;
  une langue non gérée utilise l'anglais. **En français, rien ne change** : mêmes textes qu'avant.
- Les mots des commandes (`/tt lock`, `tank`, `auto`, `raid on`…) restent les mêmes dans toutes les langues.
- `.toc` : auteur **Matsu**, description traduite dans la liste des addons du jeu, chargement des fichiers de
  langue.
- Publication : licence **MIT** (`LICENSE`), `README.md` en anglais, journal anglais `CHANGELOG-EN.md`, textes
  de la page CurseForge (`CURSEFORGE.md`), avatar CurseForge (`Media\`), dépôt git.
- Aucun changement de fonctionnement.
- Testé en jeu le 01/12/2026 : fonctionne.

---

## Version d'origine (24/11/2026)

Version 1.0.0 écrite par Matsu, en français : cadre de la cible du tank en donjon, bordure rouge pulsante quand
on tape autre chose (y compris avec les valeurs secrètes de WoW Forever), ciblage en un clic par un bouton
sécurisé, détection du tank (forcé, rôle TANK, Main Tank), menu du portrait « définir comme tank », cadre
déplaçable, page d'options, raccourci clavier, `/tt diag`.
