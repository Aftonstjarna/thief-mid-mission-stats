// Mid-Mission Stats mod (mid_mission_stats.kpf)
// Syncs live mid-level mission and campaign stats into non-colliding MidStat* quest variables
// and handles the mid_stats_open hotkey flag to open the native pause menu directly on the stats view.

if ("g_MidMissionStatsOverlay" in getroottable() && g_MidMissionStatsOverlay != null) {
	try {
		DarkOverlay.RemoveHandler(g_MidMissionStatsOverlay);
	} catch (e) {
	}
	g_MidMissionStatsOverlay = null;
}

g_MidMissionStatsState <- {
	initialized = false,
	lastPlayer = 0,
	lastSimTime = -1,
	viewOpenedAtSimTime = -1
};

class MidMissionStatsOverlay extends IDarkOverlayHandler {
	function GetLootFieldInt(obj, field) {
		try {
			local val = Property.Get(obj, "Loot", field);
			if (typeof val == "integer" || typeof val == "float") {
				return val.tointeger();
			}
		} catch (e) {
		}
		return 0;
	}

	function GetObjLootValue(obj) {
		if (obj <= 0 || !Object.Exists(obj)) {
			return 0;
		}
		if (!Property.Possessed(obj, "Loot")) {
			return 0;
		}
		return GetLootFieldInt(obj, "Gold") + GetLootFieldInt(obj, "Gems") + GetLootFieldInt(obj, "Art");
	}

	function GetQuestInt(name) {
		if (Quest.Exists(name)) {
			local val = Quest.Get(name);
			if (typeof val == "integer" || typeof val == "float") {
				return val.tointeger();
			}
		}
		return 0;
	}

	function ComputePlayerLoot(player) {
		local total = GetQuestInt("TOTAL_LOOT");
		foreach (l in Link.GetAll("Contains", player, 0)) {
			total += GetObjLootValue(sLink(l).dest);
		}
		return total;
	}

	function ComputeMissionTotalLoot() {
		local total = GetQuestInt("TOTAL_LOOT");
		local root = (Object.Named("Object") != 0) ? "Object" : "Physical";
		local seen = {};
		foreach (obj in Object.GetDescendants(root)) {
			if (obj <= 0 || (obj in seen)) {
				continue;
			}
			seen[obj] <- true;
			total += GetObjLootValue(obj);
		}
		return total;
	}

	function SyncStats(player, simTime) {
		local scannedLootTotal = ComputeMissionTotalLoot();
		local playerLoot = ComputePlayerLoot(player);
		local totalLoot = (scannedLootTotal < playerLoot) ? playerLoot : scannedLootTotal;
		local dmgDealt = GetQuestInt("DrSDmgDealt");
		local dmgTaken = GetQuestInt("DrSDmgTaken");

		Quest.Set("MidStatTime", simTime);
		Quest.Set("MidStatLoot", playerLoot);
		Quest.Set("MidStatLootTotal", totalLoot);
		Quest.Set("MidStatCampTime", GetQuestInt("DrSCmTime") + simTime);
		Quest.Set("MidStatCampLoot", GetQuestInt("DrSCmLoot") + playerLoot);
		Quest.Set("MidStatCampDmgDeal", GetQuestInt("DrSCmDmgDeal") + dmgDealt);
		Quest.Set("MidStatCampDmgTake", GetQuestInt("DrSCmDmgTake") + dmgTaken);
	}

	function DrawHUD() {
		try {
			local player = Object.Named("Player");
			if (!player || !Object.Exists(player)) {
				return;
			}

			local st = g_MidMissionStatsState;
			local simTime = Engine.SimTime();
			local reloaded = (
				!st.initialized ||
				player != st.lastPlayer ||
				simTime < st.lastSimTime ||
				(st.lastSimTime >= 0 && simTime - st.lastSimTime > 5000)
			);
			st.lastPlayer = player;
			st.lastSimTime = simTime;

			if (reloaded) {
				st.initialized = true;
				st.viewOpenedAtSimTime = -1;
				Quest.Set("MidStatView", 0);
			}

			if (st.viewOpenedAtSimTime >= 0 && simTime != st.viewOpenedAtSimTime) {
				st.viewOpenedAtSimTime = -1;
				Quest.Set("MidStatView", 0);
			}

			if (Engine.ConfigIsDefined("mid_stats_open")) {
				Debug.Command("unset", "mid_stats_open");
				SyncStats(player, simTime);
				Quest.Set("MidStatView", 1);
				st.viewOpenedAtSimTime = simTime;
				Debug.Command("objectives");
				return;
			}
		} catch (e) {
			print("[MidStats] Error in DrawHUD: " + e);
		}
	}
}

g_MidMissionStatsOverlay <- MidMissionStatsOverlay();
DarkOverlay.AddHandler(g_MidMissionStatsOverlay);
print("[MidStats] Mid-Mission Stats v1.1.0 registered.");
