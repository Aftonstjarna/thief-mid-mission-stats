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
                desc = "Keyboard/mouse hotkey to open live Mission & Campaign Stats (built-in default I when unbound)."
            },
            {
                type = "bind",
                filter = "gamepad",
                label = "Open Mission Stats (Gamepad)",
                command = "set mid_stats_open 1",
                desc = "Optional gamepad binding to open live Mission & Campaign Stats."
            },

            { type = "header", label = "Appearance (cam_user.cfg)" },
            {
                type = "int",
                var = "mid_stats_bg_opacity",
                label = "Panel Background Opacity",
                default = 85,
                min = 10,
                max = 100,
                step = 5,
                suffix = "%",
                desc = "Background opacity percentage of the stats window (default 85%)."
            },
            {
                type = "int",
                var = "mid_stats_scrim_opacity",
                label = "Backdrop Dim Opacity",
                default = 40,
                min = 0,
                max = 90,
                step = 5,
                suffix = "%",
                zero_label = "Off (0%)",
                desc = "Darkness opacity of the full-screen backdrop behind the stats window (default 40%)."
            },
            {
                type = "enum",
                var = "mid_stats_position",
                label = "Panel Position",
                default = 0,
                options = {
                    { 0, "Center" },
                    { 1, "Top-Left" },
                    { 2, "Top-Right" }
                },
                desc = "Where on the screen the Mission Stats window appears."
            },
            {
                type = "bool",
                var = "mid_stats_show_campaign",
                label = "Show Campaign Stats",
                default = 1,
                desc = "Show cumulative Campaign Stats beneath Mission Stats."
            }
        }
    })
end
