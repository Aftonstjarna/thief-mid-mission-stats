# Mid-Mission Stats (`mid_mission_stats.kpf`)

**Author:** Aftonstjarna

Press a hotkey mid-mission to toggle a standalone Mission Stats and Campaign
Stats screen styled after the end-of-level stats view. Supports both *Thief: The
Dark Project* and *Thief 2* fan mission stats (**Secrets Found**, **Robots
Destroyed**, and **Robots Disabled** when applicable) while leaving the pause
menu, achievements, and end-of-mission debriefing unaffected.

## Included Files

- `mods/mid_mission_stats.kpf`
- `local/menu/tpl_sim.rml`
- `local/menu/sim_goals.rml`
- `local/menu/lua/sim.lua`
- `local/menu/rcss/sim_goals.rcss`

## Installation

1. Open your *Thief: The Dark Project Remastered* install folder
   (In Steam: right-click the game → **Manage** → **Browse local files**).
2. Copy `mid_mission_stats.kpf` into `mods/` and extract/copy the `local/`
   folder into your install folder so the menu files sit under `local/menu/`.
3. **Add the `-local` launch option in Steam** (required so the game loads the
   menu files in `local/`):
   - In Steam, right-click **Thief: The Dark Project Remastered** → **Properties**
     → **General** → **Launch Options** and add `-local`.
   - *(If launching outside Steam, pass `-local` to `Thief1Remastered.exe`.)*
4. Launch the game, open **Extras** → **Mods**, enable **Mid-Mission Stats**,
   and click **Apply**. *(Alternatively, add `kpf:/mods/mid_mission_stats` to
   `mod_path` in `cam_user.cfg`.)*
5. **Required keybind setup (`user.bnd`):**
   Open `user.bnd` in your Saved Games config folder:

   - **Windows:**
     ```text
     %USERPROFILE%\Saved Games\Nightdive Studios\Thief Remastered\user.bnd
     ```
   - **Linux / SteamOS (Proton):**
     ```text
     ~/.local/share/Steam/steamapps/compatdata/4200960/pfx/drive_c/users/steamuser/Saved Games/Nightdive Studios/Thief Remastered/user.bnd
     ```

   Add the hotkey binding:

   ```text
   bind i "set mid_stats_open 1"
   ```

### Example `local/` folder layout

Place `local/` in the root of your game install folder (alongside the base
`menu/` folder; multiple `-local` mods share `local/menu/`):

```text
Thief The Dark Project Remastered/
└── local/
    └── menu/
        ├── lua/
        │   └── sim.lua
        ├── rcss/
        │   └── sim_goals.rcss
        ├── sim_goals.rml
        └── tpl_sim.rml
```

![Example local folder layout](docs/local-folder-layout.jpg)

## Usage & Changing the Keybind

If you have **[Mod Configuration Menu (MCM)](https://github.com/Aftonstjarna/thief-mcm)**
installed, both keybinds (KBM and Gamepad) can be configured in-game under
**Extras** → **Mod Config** → **Mid-Mission Stats** (no extra files needed).

- Press `I` during a mission to open the Mission Stats screen.
- Press `I`, `Enter`, `Escape`, or click **Continue** to close it and resume
  gameplay.
- To use a different key:
  1. Update the binding in `user.bnd`:
     ```text
     bind <key> "set mid_stats_open 1"
     ```
  2. Update `sim.STATS_KEY` in `local/menu/lua/sim.lua` to the matching key
     name (e.g. `"I"`, `"F10"`, `"TAB"`) so pressing the same key again closes
     the screen.

## Changelog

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
