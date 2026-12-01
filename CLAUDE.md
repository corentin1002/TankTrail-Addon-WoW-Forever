# TankTrail — addon WoW Forever

En donjon, un petit cadre affiche la **cible du tank** ; sa bordure pulse en rouge quand le joueur tape autre
chose, verte quand il est sur le même mob ; un clic sur le cadre fait cibler le mob du tank, **en combat aussi**
(bouton sécurisé). **Auteur : Matsu.** Les auteurs sont francophones : répondre, commenter le code et écrire en
**français**, de façon simple.

**Ce qui est propre à une machine** (chemins exacts, compte de jeu, identité git, commandes de déploiement) va
dans **`CLAUDE.local.md`**, lu aussi par Claude mais **jamais envoyé** (`.gitignore`, exclu des zips). Ce
fichier-ci est public (dépôt GitHub) : **rien de personnel dedans**.

## Règle : tenir `CHANGELOG.md` à jour

**Toute modification de l'addon (code, `.toc`, comportement) ajoute une entrée en haut de `CHANGELOG.md`**, dans
le même passage, avant de refaire le zip :
- titre : `## JJ/MM/AAAA — <ce qui a été demandé ou constaté en jeu>` (les mots de l'utilisateur si c'est un bug) ;
- **cause** (pour un bug), **changement** (côté joueur d'abord) ;
- si la sauvegarde change de format : le dire, et que la migration est automatique ;
- « pas encore testé en jeu » tant que l'utilisateur n'a pas confirmé ; mettre à jour l'entrée ensuite.

**Le développement se fait en français** (conversation, commentaires, `CHANGELOG.md`, ce fichier). Textes
**publiés** en anglais :
- `CHANGELOG-EN.md` : journal anglais **par version publiée** ; à chaque nouvelle version (`## Version:` du
  `.toc` augmenté), une entrée qui résume les entrées françaises. Publié par le packager (`.pkgmeta`).
- `CURSEFORGE.md` : nom, résumé d'une phrase, description et champs du formulaire CurseForge.
- `README.md` : présentation (dépôt GitHub).

## Environnement

- **Jeu** : WoW Forever, client 1.60.x, `## Interface: 16001`, interface « moderne » (moteur 12.x : Settings,
  Menu.ModifyMenu, MenuUtil, C_CurveUtil… peuvent exister — toujours prévoir un repli).
- **Valeurs secrètes de WoW Forever** : vie, nom, marqueur, et même `UnitIsUnit` peuvent renvoyer des valeurs
  « secrètes » ; les comparer ou les concaténer provoque une erreur Lua. Toute lecture passe par `Safe()` /
  `clean()` (`issecretvalue`) ; un booléen secret est converti en alpha par le client
  (`SetAlphaFromBoolean` / `C_CurveUtil.EvaluateColorValueFromBoolean`), jamais lu dans un `if`.
- **Installé** : `<dossier de WoW>\_forever_\Interface\AddOns\TankTrail\`
- **Sauvegarde** : `TankTrailDB` (par personnage), dans `<dossier de WoW>\_forever_\WTF\Account\<COMPTE>\<serveur>\<perso>\SavedVariables\TankTrail.lua`
- **Git** : branche `main`, publié sur GitHub (`origin`). **Jamais de commit ni de push sans demande explicite
  de l'utilisateur.** Rien de personnel dans les fichiers suivis par git.
- Sans interpréteur Lua, la syntaxe ne peut pas être vérifiée avant le jeu : relire soigneusement.
- Fichiers hors du jeu : `README.md`, `CHANGELOG.md` (français), `CHANGELOG-EN.md` (anglais), `CURSEFORGE.md`,
  `CLAUDE.md`, `CLAUDE.local.md` (non suivi), `LICENSE` (MIT), `Media\` (avatar CurseForge et son script),
  `.pkgmeta`, `.gitignore`, `.gitattributes`.

## Déployer et tester

- **Dossier du jeu** : seulement ce que WoW charge : `TankTrail.toc`, `*.lua`, `Locales\*.lua`, `Bindings.xml`.
- **Zip d'une version publiée** (CurseForge, release GitHub) : depuis l'étiquette git `v<version>`, dossier
  `TankTrail/` à la racine avec `.toc`, `.lua`, `Locales/*.lua`, `Bindings.xml`, `LICENSE`, `CHANGELOG-EN.md` ;
  chemins en `/` dans le zip.
- Commandes exactes : `CLAUDE.local.md`.
- Fichier modifié : `/reload` suffit. Fichier ajouté/supprimé/renommé ou `.toc` modifié : **relancer WoW**.
- Commandes en jeu : `/tt` (aide), `/tt test` (cadre hors donjon avec sa propre cible), `/tt diag`, `/tt options`.

Version : `## Version:` du `.toc` (1.0.0 : première version publique). L'augmenter à chaque publication, avec
une entrée dans `CHANGELOG-EN.md` et une étiquette git `v<version>`.

## Carte du code

Tous les fichiers partagent l'espace de noms : `local ADDON_NAME, ns = ...`. Ordre de chargement : `.toc`.

| Fichier | Rôle |
|---|---|
| `Locale.lua` | Registre des langues, choix d'après `GetLocale()` (`ns.SelectLocale`, appelé en tête de `TankTrail.lua`), repli sur l'anglais pour un texte manquant. **Explique comment ajouter une langue.** |
| `Locales\fr.lua`, `en.lua`, `de.lua`, `es.lua`, `pt.lua` | Une langue par fichier : `clients` (codes GetLocale) et `L` (tous les textes affichés ; `L.help` = lignes de `/tt`). Le français est la langue d'origine. |
| `TankTrail.lua` | Tout le fonctionnement : bouton sécurisé `TankTrailButton` (zone de clic invisible, `type1=target`, `unit=<tank>target`) + visuel non protégé `content` ; détection du tank ; surbrillance (portes `redGate` / `greenGate`) ; verrouillage et glisser ; menu clic droit ; menu du portrait (`Menu.ModifyMenu`) ; `/tt` ; diagnostic ; événements. Expose `ns.SetManualTank`, `ns.SetRaid`, `ns.SetPortrait`, `ns.SetTest`, `ns.SetLocked`, `ns.ResetPosition`, `ns.TankStatus`, `ns.GetDB`, `ns.Print`. |
| `Options.lua` | Page Options > AddOns > TankTrail (cases et boutons qui appellent les `ns.*`). Ne touche jamais au bouton sécurisé. |
| `Minimap.lua` | Bouton sur le contour de la minimap (non sécurisé) : clic gauche = options, clic droit = mode test, glisser = déplacer. Créé à `PLAYER_LOGIN`. Expose `ns.SetMinimapShown`, `ns.IsMinimapShown`. Icône du jeu `Ability_Defend` (permise dans le jeu). |
| `Bindings.xml` | Raccourci « Cibler la cible du tank » (`CLICK TankTrailButton:LeftButton`), chargé automatiquement par le jeu. |

### Règles du bouton sécurisé (ne pas casser)

- Toute action protégée sur `TankTrailButton` (`SetAttribute`, `Show/Hide`, `SetPoint`, `SetSize`,
  `RegisterForDrag`, `StartMoving`) passe par `ApplySecure()` / `RestorePosition()` / les gestionnaires de glisser,
  qui vérifient `InCombatLockdown()`. En combat : mis en attente (`S.pending`, `S.needPos`), appliqué à
  `PLAYER_REGEN_ENABLED`.
- Tout le visuel est dans `content` (non protégé, souris désactivée) : modifiable librement en combat.
- En combat, cacher le cadre = `content:SetAlpha(0)` (le bouton reste cliquable jusqu'à la fin du combat).
- Le menu du portrait ne s'installe qu'après le premier menu ouvert par le jeu (évite de souiller les menus).

### Sauvegarde `TankTrailDB`

`locked`, `raid`, `portrait`, `manualTank` (nom du tank forcé), `pos` (`{ point, relPoint, x, y }`), `version`
(2 : portrait activé par défaut), `minimap` (`{ angle, hide }`, créé par `Minimap.lua`). Migration dans `LoadDB()`.

## Conventions

- **Tout texte affiché dans `ns.L`** (fichiers `Locales\*.lua`). Un nouveau texte s'ajoute dans **chaque** langue
  (sinon il s'affiche en anglais). Les mots des commandes (`lock`, `tank`, `auto`, `raid on`…) ne se traduisent pas.
- Noms techniques (fonctions du jeu dans `/tt diag`) laissés en anglais.
- Les seuls globaux : `TankTrailDB`, `TankTrailButton`, `TankTrailMenu`, `TankTrailMinimapButton`, `SLASH_TANKTRAIL1/2`,
  `BINDING_HEADER_TANKTRAIL`, `BINDING_NAME_CLICK TankTrailButton:LeftButton`.

## Limites connues

- Changement de tank en combat : le clic ne suit le nouveau tank qu'à la fin du combat (note orange sous le cadre).
- Groupe modifié en combat : les numéros `party1..4` peuvent se décaler jusqu'à la fin du combat.
- Valeurs secrètes : vie / nom / marqueur non affichés ; surbrillance neutre si la conversion n'est pas disponible.
- Déverrouillé : le clic gauche déplace le cadre au lieu de cibler ; reverrouillage automatique en combat.
- Menu du portrait : absent du tout premier menu ouvert après la connexion.

## Publication CurseForge

Mêmes règles que les autres addons du dossier (nom en anglais, description en anglais d'abord, avatar
400 × 400 sans image du jeu, journal par fichier publié, pas de lien externe de téléchargement). Textes prêts
dans `CURSEFORGE.md`.
