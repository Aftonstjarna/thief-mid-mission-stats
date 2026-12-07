if mcm_registry and mcm_registry.register then
    mcm_registry.register({
        id = "mid_mission_stats",
        title = "Mid-Mission Stats",
        subtitle = "View live Mission & Campaign stats mid-level",
        items = {
            { type = "header", label = "Keybinds (user.bnd)" },
            {
                type = "bind",
                filter = "kbm",
                label = "Open Mission Stats (KBM)",
                command = "set mid_stats_open 1",
                desc = "Keyboard/mouse hotkey to open live Mission & Campaign Stats (default I)."
            },
            {
                type = "bind",
                filter = "gamepad",
                label = "Open Mission Stats (Gamepad)",
                command = "set mid_stats_open 1",
                desc = "Optional gamepad binding to open live Mission & Campaign Stats."
            }
        }
    })
end
