sim = {}

sim.STATS_KEY = "I"

function sim.refresh_stats()
    thief.clear_stats()
    thief.push_stat("MidStatView")         -- stats[0]
    thief.push_stat("MidStatTime")         -- stats[1]
    thief.push_stat("MidStatLoot")         -- stats[2]
    thief.push_stat("MidStatLootTotal")    -- stats[3]
    thief.push_stat("DrSPocketOK")         -- stats[4]
    thief.push_stat("DrSPocketCnt")        -- stats[5]
    thief.push_stat("DrSLockPick")         -- stats[6]
    thief.push_stat("DrSBackStabs")        -- stats[7]
    thief.push_stat("DrSKnockout")         -- stats[8]
    thief.push_stat("DrSAerials")          -- stats[9]
    thief.push_stat("DrSDmgDealt")         -- stats[10]
    thief.push_stat("DrSDmgTaken")         -- stats[11]
    thief.push_stat("DrSHealing")          -- stats[12]
    thief.push_stat("DrSInnocent")         -- stats[13]
    thief.push_stat("DrSKills")            -- stats[14]
    thief.push_stat("DrSBodyFound")        -- stats[15]
    thief.push_stat("MidStatCampTime")     -- stats[16]
    thief.push_stat("MidStatCampLoot")     -- stats[17]
    thief.push_stat("MidStatCampDmgDeal")  -- stats[18]
    thief.push_stat("MidStatCampDmgTake")  -- stats[19]
    thief.push_stat("DrAchDetected")       -- stats[20]
    thief.push_stat("DrSSecrets")          -- stats[21]
    thief.push_stat("DrSScrtCnt")          -- stats[22]
    thief.push_stat("DrSRobotsKilled")     -- stats[23]
    thief.push_stat("DrSRobotsDeactivated") -- stats[24]
    thief.refresh_stats()
end

function sim.is_showing_stats(doc)
    if kex.get_document_path() ~= "menu/sim_goals.rml" then
        return false
    end
    local root = doc:GetElementById("sim_root")
    return root ~= nil and root:IsClassSet("midstats")
end

-- Cycle between the goals and map screens.
function sim.cycle()
    local doc = kex.get_document_path()
    if doc == "menu/sim_goals.rml" then
        kex.swap_menu("sim_map.rml")
        thief.meta_snd_play("select")
    elseif doc == "menu/sim_map.rml" then
        kex.swap_menu("sim_goals.rml")
        thief.meta_snd_play("select")
    end
end

-- Someone clicked on the meta sound.
function sim.swap_menu(doc)
    thief.meta_snd_play("select")
    kex.swap_menu(doc)
end

-- Functions to run on both sim pages.
function sim.on_show(doc)
    -- Ensure the sim buttons are audible.
    local eles = doc:GetElementsByTagName("sim_tbutton")
    for _, ele in ipairs(eles) do
        gscript.hover_tick(ele)
    end

    -- And the paginator buttons.
    eles = doc:GetElementsByTagName("map_paginator_button")
    for _, ele in ipairs(eles) do
        gscript.hover_tick(ele)
    end

    -- Handle our per-page refreshing.
    local kexdoc = kex.get_document_path()
    if kexdoc == "menu/sim_goals.rml" then
        thief.refresh_objectives()
        sim.refresh_stats()
    elseif kexdoc == "menu/sim_map.rml" then
        local starting = thief.map_get_player_page()
        if starting ~= nil then
            thief.map_set_page(starting)
        end
        thief.map_refresh()
    end
end

-- Keydown checking on both sim pages.
function sim.on_keydown(ev, doc)
    local key = ev.parameters["key_identifier"]
    if sim.is_showing_stats(doc) then
        if key == rmlui.key_identifier[sim.STATS_KEY] or
            key == rmlui.key_identifier["RETURN"] or
            key == rmlui.key_identifier["JOY_FACE_DOWN"] then
            gscript.pop_or_continue()
        end
        return
    end

    if key == rmlui.key_identifier["JOY_LEFTSHOULDER"] or
        key == rmlui.key_identifier["JOY_RIGHTSHOULDER"] then
        sim.cycle()
    elseif "menu/sim_goals.rml" == kex.get_document_path() then
        if key == rmlui.key_identifier["JOY_FACE_UP"] then
            thief.set_selected_slot(15)
            kex.open_dialog("dialog_saving.rml")
        end
    elseif "menu/sim_map.rml" == kex.get_document_path() then
        gscript.on_map_keydown(ev)
    end
end
