# Texts for the CurseForge project page

(Fichier de travail : à copier dans les champs de la page CurseForge. Il ne va ni dans le jeu ni dans les
paquets publiés.)

## Name

TankTrail

## Avatar

`Media/curseforge-avatar.png` (400 × 400 PNG, a plain blue shield with a gold crosshair on a dark red background, drawn from
scratch with vector shapes by `Media/make-avatar.ps1` — no game artwork, no AI image generator).

## Summary (one sentence)

Always hit what your tank hits: see the tank's target, get a red warning when you are on another mob, and target it in one click.

## Description

**TankTrail** shows your tank's target in a small frame, warns you when you are hitting something else, and lets you target the tank's mob in one click — in combat too.

**For WoW Forever.**

### What it shows

- The tank's target: mob name, raid marker, level and classification (elite, rare, boss), health bar and an optional portrait.
- A **red pulsing border** when your target is not the tank's, **green** when you are on the same mob, greyed out when the tank has no target. Neutral when you have no target, when the tank targets an ally or a dead mob, or when you are a healer targeting an ally.
- A **"≠" sign** comes with the red border, so the warning does not rely on colors only.
- Optional **alert sound** when you switch to another mob than the tank's (in combat, when the game lets the addon know).
- It keeps working when WoW Forever hides some values: the client itself lights the red or green border.

### One click to follow the tank

- **Left-click** the frame to target the tank's target, in or out of combat.
- Or bind a key: Esc > Options > Keybindings > AddOns > TankTrail > "Target the tank's target".

### Finding the tank

- Automatic: TANK role, then Main Tank assignment.
- Or force it: `/tt tank <Name>`, `/tt tank` with the player targeted, or right-click their portrait > **TankTrail: set as tank**.
- The frame is hidden when you are the tank. 5-player dungeons by default; raids and groups outside dungeons are optional.

### Settings and commands

- **Options > AddOns > TankTrail** (`/tt options`): lock the frame, test mode, portrait, raids, groups outside dungeons, alert sound, frame size, reset position, forced tank, key binding.
- Right-click the frame (out of combat): lock, unlock, reset position.
- **Minimap button**: left-click opens the options, right-click toggles test mode to place the frame, drag to move it.
- `/tt lock` / `/tt unlock` — lock or move the frame
- `/tt tank <Name>` / `/tt tank` / `/tt tank auto` — force the tank, use your target, back to automatic
- `/tt raid on|off`, `/tt world on|off`, `/tt portrait on|off`, `/tt minimap on|off`, `/tt sound on|off`, `/tt scale 0.5-2`, `/tt reset`
- `/tt test` — show the frame outside instances with your own target, to place it and preview the warning
- `/tt diag` — what the client returns about the tank's target (useful to report a problem)

### Good to know

- If the tank changes during combat, the frame shows the new tank at once, but the click only follows it after combat (the game forbids changing secure buttons in combat). An orange note says so under the frame.
- While the frame is unlocked, left-click moves it instead of targeting. It locks itself again when combat starts.

### Languages

English, French, German, Spanish (Spain and Latin America), Brazilian Portuguese. French is the original language and is tested in game; please report translation issues in the comments.

### Feedback

Found a bug or have an idea? Leave a comment on this page.

### Credits

Created by **Matsu**. License: MIT.

## Other fields of the CurseForge form

- Class: Addons — Main category: suggested **Combat** (or Unit Frames) — Additional: Unit Frames, Boss Encounters
- Allow Comments: yes — Unlisted: yes until tested in game, then public
- Social Links: none
- Project License: MIT License
- Project distribution: allow distribution outside CurseForge
