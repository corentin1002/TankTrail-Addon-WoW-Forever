# TankTrail

<p align="center"><img src="Media/curseforge-avatar.png" alt="TankTrail logo: a blue shield with a gold crosshair" width="160"></p>

**WoW Forever** addon (client 1.60, Interface 16001) by **Matsu**.

In dungeons, a small frame shows **your tank's target**. Its border pulses **red** when you are hitting
something else, and turns **green** when you are on the same mob. **One click** on the frame targets the
tank's target — in combat too.

## Features

- Tank's target at a glance: mob name, raid marker, level and classification (elite, rare, boss), health bar
  and portrait (optional).
- **Red pulsing border**: your target is not the tank's. **Green**: same target. **Greyed out**: the tank has no
  target. Neutral when you have no target, when the tank targets an ally or a dead mob, or when you are a healer
  targeting an ally.
- A **"≠" sign** comes with the red border, so the warning does not rely on colors only.
- Optional alert sound when you switch to another mob than the tank's (in combat).
- Adjustable frame size (50 % to 200 %).
- **Left-click** the frame (or use the key binding) to target the tank's target, in or out of combat.
- Automatic tank detection: forced tank, then the TANK role, then the Main Tank assignment. You can force a tank
  with `/tt tank <Name>` or by right-clicking their portrait > **TankTrail: set as tank**.
- Hidden when you are the tank. 5-player dungeons by default; raids and groups outside dungeons are optional.
- Movable frame (unlock, drag, lock), options page, key binding.
- Minimap button: left-click opens the options, right-click toggles test mode (to place the frame), drag to move
  it. Can be hidden (`/tt minimap off` or in the options).

## Commands

| Command | Effect |
|---|---|
| `/tt` | Help |
| `/tt unlock` / `/tt lock` | Move the frame (left-drag, out of combat), then lock it |
| `/tt tank <Name>` | Force the tank |
| `/tt tank` | Use your current target (a player of your group) as the tank |
| `/tt tank auto` | Back to automatic detection |
| `/tt reset` | Reset the frame position |
| `/tt raid on\|off` | Also active in raid instances |
| `/tt world on\|off` | Also active outside dungeons, in a group (raid group: needs `/tt raid on` too) |
| `/tt portrait on\|off` | Show the mob portrait |
| `/tt minimap on\|off` | Show the minimap button |
| `/tt scale 0.5`–`2` | Frame size (or `50`–`200`) |
| `/tt sound on\|off` | Alert sound when you hit another mob than the tank's, in combat |
| `/tt test` | Show the frame outside instances with your own target, to place it and preview the warning |
| `/tt options` | Open the TankTrail page in Options > AddOns |
| `/tt diag` | Print what the client returns about the tank's target |

Key binding: Esc > Options > Keybindings > AddOns > TankTrail > "Target the tank's target".

## Known limitations

- **Tank change in combat**: the game forbids changing the secure button in combat. The frame shows the new tank
  at once, but the click only follows it after combat (an orange note says so under the frame).
- **Hidden values on WoW Forever**: if the mob's health, name or marker are "secret" values, they are not shown
  (no error). If the "my target = tank's target" comparison is itself secret, the client lights the red or green
  border without the addon reading the value; if that conversion is not available, the border stays neutral.
  `/tt diag` shows what your client returns.
- **Unlocked frame**: while unlocked, left-click moves the frame and no longer targets. It locks itself again when
  combat starts.

**Languages:** English, French, German, Spanish (Spain and Latin America), Brazilian Portuguese (French is the
original and is tested in game).

See [CHANGELOG-EN.md](CHANGELOG-EN.md) for the release notes ([CHANGELOG.md](CHANGELOG.md): detailed history, in
French).

**License:** [MIT](LICENSE) — © 2026 Matsu.

---

**En français :** addon WoW Forever de Matsu. En donjon, un petit cadre affiche la cible du tank ; sa bordure
pulse en rouge quand vous tapez autre chose, et un clic sur le cadre vous fait cibler le mob du tank, en combat
comme hors combat. Commande : `/tt`.
