# Mid-Mission Stats

A standalone mod for *Thief: The Dark Project Remastered* (`ae_mms.kpf`) that lets you press a hotkey mid-mission to toggle a `DarkOverlay` window showing your live Mission Stats and Campaign Stats, styled after the game's native menus with configurable panel and backdrop opacity.

Because the stats window renders directly through `DarkOverlay`, gameplay continues while it is open (the mission does not pause) and the entire mod is packaged in a single `.kpf` archive with no `local/` folder overrides required.

## What It Shows

- **Header:** Current mission title and difficulty (`Normal`, `Hard`, or `Expert`).
- **Mission Stats:** Elapsed time, Loot collected / Mission total, Pockets Picked, Locks Picked, Secrets, Backstabs, Knockouts, Aerials, Innocents Killed, Others Killed, Bodies Discovered, Detections, Damage Dealt / Taken, Healing Taken, plus *Thief 2* / fan mission Robot counters when non-zero. Total mission loot is scanned once on demand when you first open the panel in a mission or loaded save.
- **Campaign Stats (optional):** Cumulative Time, Loot, and Damage Dealt / Taken across prior completed missions plus the current mission.

## Installation

1. Open your *Thief: The Dark Project Remastered* install folder (`$GAME_DIR`)
   (In Steam: right-click the game → **Manage** → **Browse local files**).
2. Extract `ae_mms-<version>.zip` directly into `$GAME_DIR/` so
   `mods/ae_mms.kpf` goes into `$GAME_DIR/mods/`.
3. Enable **Mid-Mission Stats** in **Extras** → **Mods** if needed.

No `local/` folder setup or `-local` launch option is needed.

## Usage & Keybinds

- Press `I` during a mission to open the stats panel (built-in default when `"set mid_stats_open 1"` has no custom binding in `user.bnd`).
- Press your bound key again or `Esc` to close the panel.
- To bind a different keyboard/mouse or gamepad button, either:
  - Configure **Open Mission Stats (KBM)** / **Open Mission Stats (Gamepad)** in-game under **Extras** → **Mod Config** → **Mid-Mission Stats** with the optional [Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm), or
  - Add a binding to `user.bnd`:
    ```text
    bind <key> "set mid_stats_open 1"
    ```

## Configuration

Settings can be changed in-game through [Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm) under **Extras** → **Mod Config** → **Mid-Mission Stats**, or by adding variables directly to `cam_user.cfg`:

| Variable | Values / Range | Default | Description |
| --- | --- | --- | --- |
| `mid_stats_bg_opacity` | `10` – `100` | `85` | Panel background opacity percentage. |
| `mid_stats_scrim_opacity` | `0` – `90` | `40` | Full-screen backdrop dim opacity percentage (`0` turns off backdrop dimming). |
| `mid_stats_position` | `0`, `1`, `2` | `0` | Panel placement (`0` Center, `1` Top-Left, `2` Top-Right). |
| `mid_stats_show_campaign` | `0` or `1` | `1` | Show cumulative Campaign Stats beneath Mission Stats (`1` = on, `0` = off). |

## Changelog

### v2.1.0
- Restyled the `DarkOverlay` stats panel to match *Thief Remastered*'s options menu aesthetic: riveted cast-iron vault bezel with rusted-bronze mottling, pitch-black interior, phosphor-green stat labels, crisp white readouts, muted zero counts, and warm parchment headers and footer labels.
- Added framed loot readout boxes (highlighted bright green at 100% mission loot) and bevelled keycap badges (`Esc` `Close`, bound key/`I` `Toggle`) in the footer bar.
- Switched to flat crisp text at normal background opacities (`>= 50%`), keeping a 1px black contrast offset only below `50%` opacity.
- Shortened the archive filename to `ae_mms.kpf` and packaged releases as a single root-extract `ae_mms-2.1.0.zip`.

### v2.0.1
- Fixed a crash after loading a save from the pause menu by enabling `DarkOverlay` keyboard capture inside `DrawHUD()` instead of at script load time.

### v2.0.0
- Redesigned Mid-Mission Stats as a self-contained single-`.kpf` `DarkOverlay` window styled after the game's native menus—no `local/` folder overrides or `-local` launch option required.
- Added configurable panel background opacity (`mid_stats_bg_opacity`), full-screen backdrop dim opacity (`mid_stats_scrim_opacity`), panel placement (`mid_stats_position`), and Campaign Stats toggle (`mid_stats_show_campaign`) in `cam_user.cfg` and [Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm).
- Added built-in `I` default toggle when `"set mid_stats_open 1"` is unbound in `user.bnd`, plus `Esc` to close the panel while open.
- Added live Mission Time and stat updates while the overlay is open while keeping total mission loot cached on demand per mission/save load.

### v1.1.0
- Added optional [Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm) integration to configure both KBM and Gamepad keybinds in-game.
- Synced mission and campaign stats on demand when opening the stats screen instead of polling during gameplay, eliminating background world scans while still counting dynamically spawned loot.
- Converted README to Markdown with full `-local` Steam launch option setup instructions and folder layout example.

### v1.0
- Initial release: mid-mission hotkey to view standalone Mission Stats and
  Campaign Stats styled after the end-of-level stats screen, including
  *Thief 2* fan mission stats when applicable.

## AI Notice

This mod and its documentation were created with AI assistance.
