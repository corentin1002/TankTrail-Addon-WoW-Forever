# Historique des changements — TankTrail

Chaque entrée dit **ce qui a été demandé ou constaté en jeu**, **pourquoi ça se produisait** et **ce qui a été
changé**. Les plus récentes en haut.

---

## 01/01/2027 — « Fais de 1 à 7 » (améliorations proposées après relecture) — version 1.2.0

- **Soigneur : plus d'alerte rouge quand vous ciblez un allié** pour le soigner, le cadre reste neutre. Cause :
  l'addon regardait si la cible du tank était un allié, mais pas la vôtre. Les autres rôles gardent l'alerte dans
  ce cas (demande de Matsu). Le rôle vient du groupe ; si aucun n'est attribué, de la spécialisation quand le
  client la donne. `/tt diag` affiche le rôle reconnu et d'où il vient.
- **Plus d'alerte quand le mob du tank est mort** : cadre neutre. Avant, il passait au rouge si le tank gardait le
  cadavre en cible pendant que vous passiez au mob suivant.
- **`/tt raid`, `portrait`, `sound`, `minimap` sans « on » ni « off »** affichent l'état actuel. Avant, la commande
  désactivait le réglage sans prévenir.
- **Option « actif aussi hors donjon, en groupe »** (désactivée par défaut) : `/tt world on|off` ou case dans les
  options. Dans un groupe de raid hors instance, il faut aussi l'option raid. Jamais en champ de bataille.
- **Signe « ≠ »** sur le coin du cadre pendant l'alerte rouge, pour ne pas dépendre que des couleurs (daltoniens).
  Il marche aussi avec les valeurs secrètes.
- **Aperçu de l'alerte en mode test** : avec une cible, la bordure alterne rouge et vert toutes les 3 secondes. Si
  le son est activé, il est joué une fois. Activer le son le fait aussi entendre tout de suite.
- Page d'options : cases un peu plus serrées, pour faire de la place à la nouvelle.
- Choisir le tank par clic droit sur son portrait existait déjà : rien de changé.
- Sauvegarde : un réglage en plus, `world`, ajouté automatiquement (rien à faire).
- Vérifié hors du jeu (syntaxe et simulation des cas). Chargée en jeu le 01/01/2027 ; les cas en donjon (soigneur, mob
  mort) n'y sont **pas encore confirmés**. Publiée le 01/01/2027 à la demande de Matsu.

## 13/12/2026 — « On peut faire de la release automatique ? On tag le commit, et ça l'envoie sur Curse »

- Nouvelle **publication automatique** : pousser une étiquette `v<version>` sur GitHub lance une GitHub Action
  (`.github/workflows/release.yml`) qui fabrique le zip, crée la release GitHub et envoie le fichier sur
  CurseForge **au même format que la 1.0.0** : nom « TankTrail 1.1.0 », version de jeu 1.60.1, type Release,
  journal anglais de la version. Elle refuse de publier si l'étiquette ne correspond pas à la version du `.toc`
  ou si `CHANGELOG-EN.md` n'a pas d'entrée pour cette version.
- Le BigWigs Packager prévu au départ n'est pas utilisé : il nomme le fichier « v1.1.0 » sans pouvoir garder le
  format « TankTrail 1.0.0 ».
- `.toc` : numéro du projet CurseForge (`## X-Curse-Project-ID`) et version **1.1.0** (prochaine publication,
  avec les améliorations ci-dessous). `CHANGELOG-EN.md`, `README.md` et `CURSEFORGE.md` complétés pour la 1.1.0.
- Aucun changement dans le jeu. Première publication par l'Action : version 1.1.0, le 13/12/2026.

## 13/12/2026 — « Applique les propositions » (relecture du code)

- **Plus d'alerte rouge quand vous n'avez aucune cible** : le cadre reste neutre (vous ne tapez rien). Avant, il
  clignotait en rouge en continu hors combat.
- **Plus d'alerte quand le tank vise un allié** (soigneur, joueur inspecté) : cadre neutre.
- **Barre de vie** : quand la vie est « secrète » (WoW Forever), elle est maintenant donnée telle quelle à la
  barre ; si le client sait l'afficher, la barre apparaît. Sinon, rien ne change (barre cachée). `/tt diag`
  indique l'état de la barre.
- **Taille du cadre** : `/tt scale 0.5` à `2` (ou `50` à `200`), ou boutons − / + dans la page d'options. Le
  centre du cadre ne bouge pas. En combat, appliqué à la fin du combat.
- **Son d'alerte (option, désactivé par défaut)** : `/tt sound on|off` ou case dans les options. Un son quand
  vous passez sur un autre mob que le tank, en combat seulement. Ne fonctionne que si le jeu laisse lire la
  comparaison des cibles (« surbrillance : lisible » dans `/tt diag`) ; avec une valeur secrète, pas de son.
- Le message « appliqué à la fin du combat » ne s'affiche plus quand rien ne change vraiment.
- Le portrait du mob n'est plus redessiné toutes les 0,2 s, seulement quand la cible du tank change.
- Aide `/tt` et page d'options complétées ; textes dans les 5 langues.
- Sauvegarde : deux réglages en plus, `scale` et `sound`, ajoutés automatiquement (rien à faire).
- Testé en jeu le 13/12/2026 : fonctionne.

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
