# TankTrail — Changelog

## 1.2.0

- **Healers: no more red warning when you target an ally** to heal them, the frame stays neutral. Other roles keep
  the warning. Your role comes from the group, or from your specialization when no role is assigned and the game
  provides it.
- **No warning when the tank's mob is dead**: neutral frame.
- **New option: also active outside dungeons, in a group** (off by default): `/tt world on|off` or in the options.
  In a raid group, the raid option must be on too.
- **"≠" sign** on the corner of the frame during the red warning, so it does not rely on colors only.
- **Warning preview in test mode**: with a target, the border alternates between red and green. The alert sound, if
  enabled, plays once; it also plays when you turn it on.
- `/tt raid`, `portrait`, `sound` and `minimap` without `on` or `off` now show the current state instead of turning
  the setting off.

## 1.1.0

- **No more red warning when you have no target**: the frame stays neutral (you are not hitting anything).
- **No warning when the tank targets an ally** (healer, inspected player): neutral frame.
- **Health bar**: when WoW Forever hides the health value, it is now passed to the bar as is; if the client can
  draw it, the bar shows. `/tt diag` tells the health bar state.
- **Frame size**: `/tt scale 0.5` to `2` (or `50` to `200`), or the − / + buttons in the options page.
- **Optional alert sound** (off by default): `/tt sound on|off` or in the options. Plays when you switch to
  another mob than the tank's, in combat only, when the game lets the addon read the comparison.
- The "applied after combat" message no longer shows when nothing actually changes; the mob portrait is redrawn
  only when the tank's target changes.

## 1.0.0 — first public release

- **Tank's target frame** in dungeons: mob name, raid marker, level and classification, health bar and optional
  portrait.
- **Red pulsing border** when your target is not the tank's, **green** when it is, greyed out when the tank has
  no target. Works even when WoW Forever hides the values ("secret" values are converted by the client).
- **One click** on the frame (or a key binding) targets the tank's target, in or out of combat.
- **Automatic tank detection** (forced tank, TANK role, Main Tank assignment); force a tank with `/tt tank <Name>`
  or by right-clicking their portrait.
- Hidden when you are the tank; 5-player dungeons by default, raids optional.
- Movable frame, right-click menu (lock, unlock, reset position), options page in Options > AddOns, `/tt diag`.
- **Minimap button**: left-click opens the options, right-click toggles test mode, drag to move it; can be hidden.
- **Languages:** English, French, German, Spanish (Spain and Latin America), Brazilian Portuguese.
