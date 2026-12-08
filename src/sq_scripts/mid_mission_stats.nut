// Mid-Mission Stats (mid_mission_stats.kpf)
// Standalone DarkOverlay stats window styled after Thief Remastered's native menu.
// Press your bound key ("set mid_stats_open 1") or default I (when unbound) to toggle.

if ("g_MidMissionStatsOverlay" in getroottable() && g_MidMissionStatsOverlay != null) {
	try {
		g_MidMissionStatsOverlay.Cleanup();
	} catch (e) {
	}
	try {
		DarkOverlay.RemoveHandler(g_MidMissionStatsOverlay);
	} catch (e) {
	}
	g_MidMissionStatsOverlay = null;
}

g_MidStatsState <- {
	initialized = false,
	isOpen = false,
	lastPlayer = 0,
	lastSimTime = -1,
	cachedLootMis = -1,
	cachedLootTotal = -1,
	lastSnapshotTime = -1,
	snapshot = null,
	layout = null,
	bmScrim = -1,
	bmPanel = -1,
	hScrim = -1,
	hPanel = -1,
	swallowEscUp = false,
	lastW = -1,
	lastH = -1,
	lastPx = -1,
	lastPy = -1,
	lastPw = -1,
	lastPh = -1,
	lastScrimAlpha = -1,
	lastBgAlpha = -1,
	bgPct = 85
};

class MidMissionStatsOverlay extends IDarkOverlayHandler {
	static CMD_OPEN = "set mid_stats_open 1";
	m_sawKeyDown = false;

	// Thief Options taste palette (taste/thief-options/index.html)
	static COL_INK_R = 57;
	static COL_INK_G = 150;
	static COL_INK_B = 16;

	static COL_FOCUS_R = 148;
	static COL_FOCUS_G = 255;
	static COL_FOCUS_B = 82;

	static COL_ACTIVE_R = 222;
	static COL_ACTIVE_G = 223;
	static COL_ACTIVE_B = 66;

	static COL_VALUE_R = 251;
	static COL_VALUE_G = 251;
	static COL_VALUE_B = 254;

	static COL_WARM_R = 239;
	static COL_WARM_G = 215;
	static COL_WARM_B = 191;

	static COL_MUTED_R = 148;
	static COL_MUTED_G = 150;
	static COL_MUTED_B = 148;

	static COL_KEYCAP_BORDER_R = 105;
	static COL_KEYCAP_BORDER_G = 105;
	static COL_KEYCAP_BORDER_B = 105;

	static COL_KEYCAP_BG_R = 89;
	static COL_KEYCAP_BG_G = 89;
	static COL_KEYCAP_BG_B = 89;

	static COL_KEYCAP_INK_R = 205;
	static COL_KEYCAP_INK_G = 205;
	static COL_KEYCAP_INK_B = 205;

	static COL_IRON_OUTER_R = 50;
	static COL_IRON_OUTER_G = 49;
	static COL_IRON_OUTER_B = 55;

	static COL_IRON_GROOVE_R = 8;
	static COL_IRON_GROOVE_G = 8;
	static COL_IRON_GROOVE_B = 10;

	static COL_IRON_INNER_R = 36;
	static COL_IRON_INNER_G = 35;
	static COL_IRON_INNER_B = 41;

	static COL_RUST_ACCENT_R = 90;
	static COL_RUST_ACCENT_G = 45;
	static COL_RUST_ACCENT_B = 26;

	static COL_FOOTER_RULE_R = 30;
	static COL_FOOTER_RULE_G = 30;
	static COL_FOOTER_RULE_B = 34;

	function ClampInt(val, minVal, maxVal) {
		if (val < minVal) {
			return minVal;
		}
		if (val > maxVal) {
			return maxVal;
		}
		return val;
	}

	function GetConfigInt(name, defaultVal) {
		if (Engine.ConfigIsDefined(name)) {
			local v = int_ref();
			Engine.ConfigGetInt(name, v);
			return v.tointeger();
		}
		return defaultVal;
	}

	function GetQuestInt(name) {
		if (!Quest.Exists(name)) {
			return 0;
		}
		try {
			return Quest.Get(name).tointeger();
		} catch (e) {
			return 0;
		}
	}

	function IsHudHidden() {
		return GetQuestInt("HideInterface") != 0;
	}

	function HasCustomBind() {
		try {
			return DarkUI.IsCommandBound(CMD_OPEN);
		} catch (e) {
			return false;
		}
	}

	function GetToggleKeyLabel() {
		local keyText = "I";
		try {
			if (HasCustomBind()) {
				local desc = DarkUI.DescribeKeyBinding(CMD_OPEN);
				if (desc != null) {
					local s = TrimString(desc.tostring());
					if (s != "") {
						local sep = s.find(" or ");
						if (sep != null) {
							s = TrimString(s.slice(0, sep));
						}
						if (s.len() >= 2 && s[0] == '[' && s[s.len() - 1] == ']') {
							s = TrimString(s.slice(1, s.len() - 1));
						}
						if (s != "") {
							keyText = s;
						}
					}
				}
			}
		} catch (e) {
		}
		return keyText;
	}

	function MeasureKeycapWidth(label) {
		return MeasureTextWidth(label) + 14;
	}

	function FormatSimTime(ms) {
		if (ms < 0) {
			ms = 0;
		}
		local totalSec = (ms / 1000).tointeger();
		local hours = (totalSec / 3600).tointeger();
		local mins = ((totalSec % 3600) / 60).tointeger();
		local secs = (totalSec % 60).tointeger();
		local minStr = (mins < 10 && hours > 0) ? ("0" + mins) : ((mins < 10) ? ("0" + mins) : ("" + mins));
		local secStr = (secs < 10) ? ("0" + secs) : ("" + secs);
		if (hours > 0) {
			return hours + ":" + minStr + ":" + secStr;
		}
		return minStr + ":" + secStr;
	}

	function TrimString(raw) {
		if (raw == null || raw == "") {
			return "";
		}
		local start = 0;
		local end = raw.len();
		while (start < end && (raw[start] == ' ' || raw[start] == '\t' || raw[start] == '\r' || raw[start] == '\n')) {
			start += 1;
		}
		while (end > start && (raw[end - 1] == ' ' || raw[end - 1] == '\t' || raw[end - 1] == '\r' || raw[end - 1] == '\n')) {
			end -= 1;
		}
		return raw.slice(start, end);
	}

	function CleanTitleText(raw) {
		if (raw == null || raw == "") {
			return "";
		}
		local out = "";
		for (local i = 0; i < raw.len(); i++) {
			local ch = raw[i];
			if (ch == '\r' || ch == '\n' || ch == '\t') {
				out += " ";
			} else {
				out += raw.slice(i, i + 1);
			}
		}
		return TrimString(out);
	}

	function GetMissionTitle() {
		local curMis = DarkGame.GetCurrentMission();
		local title = "";
		try {
			title = CleanTitleText(Data.GetString("titles", "title_" + curMis, "", "strings"));
			if (title == "") {
				title = CleanTitleText(Data.GetString("titles", "short_" + curMis, "", "strings"));
			}
		} catch (e) {
		}
		if (title == "") {
			return "Mission " + curMis;
		}
		return title;
	}

	function GetDifficultyLabel() {
		local diff = GetQuestInt("difficulty");
		if (diff == 0) {
			return "Normal";
		}
		if (diff == 1) {
			return "Hard";
		}
		if (diff == 2) {
			return "Expert";
		}
		return "Difficulty " + diff;
	}

	function GetLootFieldInt(obj, field) {
		if (obj <= 0 || !Object.Exists(obj) || !Property.Possessed(obj, "Loot")) {
			return 0;
		}
		local val = Property.Get(obj, "Loot", field);
		if (val == null) {
			return 0;
		}
		return val.tointeger();
	}

	function GetObjLootValue(obj) {
		if (obj <= 0 || !Object.Exists(obj) || !Property.Possessed(obj, "Loot")) {
			return 0;
		}
		return GetLootFieldInt(obj, "Gold") +
			GetLootFieldInt(obj, "Gems") +
			GetLootFieldInt(obj, "Art");
	}

	function ComputePlayerLoot(player) {
		local total = GetQuestInt("TOTAL_LOOT");
		foreach (l in Link.GetAll("Contains", player, 0)) {
			local item = sLink(l).dest;
			total += GetObjLootValue(item);
		}
		return total;
	}

	function ComputeMissionTotalLoot() {
		local total = GetQuestInt("TOTAL_LOOT");
		local seen = {};
		foreach (obj in Object.GetDescendants("Object")) {
			if (obj <= 0 || (obj in seen)) {
				continue;
			}
			seen[obj] <- true;
			total += GetObjLootValue(obj);
		}
		foreach (obj in Object.GetDescendants("Physical")) {
			if (obj <= 0 || (obj in seen)) {
				continue;
			}
			seen[obj] <- true;
			total += GetObjLootValue(obj);
		}
		return total;
	}

	function MeasureTextWidth(str) {
		local w = int_ref();
		local h = int_ref();
		DarkOverlay.GetStringSize(str, w, h);
		return w.tointeger();
	}

	function MeasureFontHeight() {
		local w = int_ref();
		local h = int_ref();
		DarkOverlay.GetStringSize("Ag09:", w, h);
		local fh = h.tointeger();
		if (fh < 12) {
			fh = 14;
		}
		return fh;
	}

	function TruncateText(text, maxWidth) {
		if (MeasureTextWidth(text) <= maxWidth) {
			return text;
		}
		local ell = "...";
		local ellW = MeasureTextWidth(ell);
		if (maxWidth <= ellW) {
			return ell;
		}
		local cur = text;
		while (cur.len() > 0 && MeasureTextWidth(cur) + ellW > maxWidth) {
			cur = cur.slice(0, cur.len() - 1);
		}
		return TrimString(cur) + ell;
	}

	function BuildSnapshot(player, simTime) {
		local st = g_MidStatsState;
		local curMis = DarkGame.GetCurrentMission();
		if (st.cachedLootMis != curMis || st.cachedLootTotal < 0) {
			st.cachedLootMis = curMis;
			st.cachedLootTotal = ComputeMissionTotalLoot();
		}

		local playerLoot = ComputePlayerLoot(player);
		local totalLoot = (st.cachedLootTotal < playerLoot) ? playerLoot : st.cachedLootTotal;

		local pocketOk = GetQuestInt("DrSPocketOK");
		local pocketCnt = GetQuestInt("DrSPocketCnt");
		local locks = GetQuestInt("DrSLockPick");
		local secrets = GetQuestInt("DrSSecrets");
		local secretsTotal = GetQuestInt("DrSScrtCnt");
		local backstabs = GetQuestInt("DrSBackStabs");
		local knockouts = GetQuestInt("DrSKnockout");
		local aerials = GetQuestInt("DrSAerials");
		local bodies = GetQuestInt("DrSBodyFound");
		local detected = GetQuestInt("DrAchDetected");
		local dmgDealt = GetQuestInt("DrSDmgDealt");
		local dmgTaken = GetQuestInt("DrSDmgTaken");
		local healing = GetQuestInt("DrSHealing");
		local innocents = GetQuestInt("DrSInnocent");
		local kills = GetQuestInt("DrSKills");
		local othersKilled = kills - innocents;
		if (othersKilled < 0) {
			othersKilled = 0;
		}
		local robotsKilled = GetQuestInt("DrSRobotsKilled");
		local robotsDeactivated = GetQuestInt("DrSRobotsDeactivated");

		local lootStyle = (totalLoot > 0 && playerLoot >= totalLoot) ? "focus" : "boxed";
		local missionRows = [
			["Time", FormatSimTime(simTime), "value"],
			["Loot", playerLoot + " / " + totalLoot, lootStyle],
			["Pockets Picked", (pocketOk > 0) ? (pocketCnt + " / " + pocketOk) : ("" + pocketCnt), (pocketCnt > 0) ? "value" : "muted"],
			["Locks Picked", "" + locks, (locks > 0) ? "value" : "muted"],
			["Secrets", (secretsTotal > 0) ? (secrets + " / " + secretsTotal) : ("" + secrets), (secrets > 0) ? "value" : "muted"],
			["Backstabs", "" + backstabs, (backstabs > 0) ? "value" : "muted"],
			["Knockouts", "" + knockouts, (knockouts > 0) ? "value" : "muted"],
			["Aerials", "" + aerials, (aerials > 0) ? "value" : "muted"],
			["Innocents Killed", "" + innocents, (innocents > 0) ? "value" : "muted"],
			["Others Killed", "" + othersKilled, (othersKilled > 0) ? "value" : "muted"],
			["Bodies Discovered", "" + bodies, (bodies > 0) ? "value" : "muted"],
			["Detections", "" + detected, (detected > 0) ? "value" : "muted"],
			["Damage Dealt / Taken", dmgDealt + " / " + dmgTaken, (dmgDealt > 0 || dmgTaken > 0) ? "value" : "muted"],
			["Healing Taken", "" + healing, (healing > 0) ? "value" : "muted"]
		];

		if (robotsKilled > 0) {
			missionRows.append(["Robots Killed", "" + robotsKilled, "value"]);
		}
		if (robotsDeactivated > 0) {
			missionRows.append(["Robots Deactivated", "" + robotsDeactivated, "value"]);
		}

		local sections = [
			{
				title = "MISSION STATS",
				rows = missionRows
			}
		];

		if (GetConfigInt("mid_stats_show_campaign", 1) != 0) {
			local campTime = GetQuestInt("DrSCmTime") + simTime;
			local campLoot = GetQuestInt("DrSCmLoot") + playerLoot;
			local campDmgDeal = GetQuestInt("DrSCmDmgDeal") + dmgDealt;
			local campDmgTake = GetQuestInt("DrSCmDmgTake") + dmgTaken;
			sections.append({
				title = "CAMPAIGN STATS",
				rows = [
					["Time", FormatSimTime(campTime), "value"],
					["Loot", "" + campLoot, "boxed"],
					["Damage Dealt / Taken", campDmgDeal + " / " + campDmgTake, (campDmgDeal > 0 || campDmgTake > 0) ? "value" : "muted"]
				]
			});
		}

		return {
			title = GetMissionTitle(),
			difficulty = GetDifficultyLabel(),
			toggleKey = GetToggleKeyLabel(),
			sections = sections
		};
	}

	function ComputeLayout(canvasW, canvasH, snap) {
		local fontH = MeasureFontHeight();
		local bezel = 12;
		local padX = bezel + 18;
		local colGap = 28;

		local maxLabelW = 0;
		local maxValueW = 0;
		local totalRows = 0;
		foreach (sec in snap.sections) {
			local sw = MeasureTextWidth(sec.title);
			if (sw > maxLabelW) {
				maxLabelW = sw;
			}
			foreach (row in sec.rows) {
				local lw = MeasureTextWidth(row[0]);
				local vw = MeasureTextWidth(row[1]);
				if (row[2] == "boxed" || row[2] == "focus") {
					vw += 12;
				}
				if (lw > maxLabelW) {
					maxLabelW = lw;
				}
				if (vw > maxValueW) {
					maxValueW = vw;
				}
				totalRows += 1;
			}
		}

		local footerLeftW = MeasureKeycapWidth("Esc") + 8 + MeasureTextWidth("Close");
		local footerRightW = MeasureKeycapWidth(snap.toggleKey) + 8 + MeasureTextWidth("Toggle");
		local footerNeededW = footerLeftW + footerRightW + 28;
		local diffW = MeasureTextWidth(snap.difficulty);
		local titleW = MeasureTextWidth(snap.title);

		local contentW = maxLabelW + colGap + maxValueW;
		if (footerNeededW > contentW) {
			contentW = footerNeededW;
		}
		if (contentW < 340) {
			contentW = 340;
		}
		local maxPanelW = canvasW - 40;
		if (maxPanelW < 300) {
			maxPanelW = canvasW - 16;
		}
		local headerNeededW = titleW + diffW + 32;
		if (headerNeededW > contentW && headerNeededW + padX * 2 <= maxPanelW) {
			contentW = headerNeededW;
		}

		local pw = ClampInt(contentW + padX * 2, 380, maxPanelW);

		// Compute vertical spacing and compact gracefully on lower resolutions
		local rowH = fontH + 6;
		local secHeaderH = fontH + 10;
		local secGap = 12;
		local headerH = bezel + fontH + 16;
		local topGap = 14;
		local footerH = fontH + 22;
		local secCount = snap.sections.len();

		local ph = headerH + topGap + secCount * secHeaderH + totalRows * rowH + secCount * secGap + footerH + bezel;
		local maxPanelH = canvasH - 36;
		if (ph > maxPanelH && totalRows > 0) {
			rowH = fontH + 3;
			secHeaderH = fontH + 6;
			secGap = 8;
			headerH = bezel + fontH + 10;
			topGap = 8;
			footerH = fontH + 16;
			ph = headerH + topGap + secCount * secHeaderH + totalRows * rowH + secCount * secGap + footerH + bezel;
		}
		ph = ClampInt(ph, 220, maxPanelH);

		local posMode = GetConfigInt("mid_stats_position", 0);
		local px = (canvasW - pw) / 2;
		local py = (canvasH - ph) / 2;
		if (posMode == 1) {
			px = 24;
			py = 24;
		} else if (posMode == 2) {
			px = canvasW - pw - 24;
			py = 24;
		}
		px = ClampInt(px, 12, (canvasW - pw - 12 > 12) ? (canvasW - pw - 12) : 12);
		py = ClampInt(py, 12, (canvasH - ph - 12 > 12) ? (canvasH - ph - 12) : 12);

		return {
			px = px,
			py = py,
			pw = pw,
			ph = ph,
			bezel = bezel,
			padX = padX,
			fontH = fontH,
			rowH = rowH,
			secHeaderH = secHeaderH,
			secGap = secGap,
			headerH = headerH,
			topGap = topGap,
			footerH = footerH
		};
	}

	function LoadBitmapSafe(nameNoExt) {
		local bm = -1;
		try {
			bm = DarkOverlay.GetBitmap(nameNoExt);
		} catch (e) {
			bm = -1;
		}
		if (bm == null || bm < 0) {
			try {
				bm = DarkOverlay.GetBitmap(nameNoExt + ".png");
			} catch (e) {
				bm = -1;
			}
		}
		return (bm != null && bm >= 0) ? bm.tointeger() : -1;
	}

	function EnsureBitmaps() {
		local st = g_MidStatsState;
		if (st.bmScrim < 0) {
			st.bmScrim = LoadBitmapSafe("mms_scrim");
		}
		if (st.bmPanel < 0) {
			st.bmPanel = LoadBitmapSafe("mms_panel");
		}
	}

	function DestroyOverlayItems() {
		local st = g_MidStatsState;
		if (st.hPanel >= 0) {
			try {
				DarkOverlay.DestroyTOverlayItem(st.hPanel);
			} catch (e) {
			}
			st.hPanel = -1;
		}
		if (st.hScrim >= 0) {
			try {
				DarkOverlay.DestroyTOverlayItem(st.hScrim);
			} catch (e) {
			}
			st.hScrim = -1;
		}
		st.lastW = -1;
		st.lastH = -1;
		st.lastPx = -1;
		st.lastPy = -1;
		st.lastPw = -1;
		st.lastPh = -1;
		st.lastScrimAlpha = -1;
		st.lastBgAlpha = -1;
	}

	function Cleanup() {
		local st = g_MidStatsState;
		st.isOpen = false;
		st.swallowEscUp = false;
		st.snapshot = null;
		st.layout = null;
		DestroyOverlayItems();
		if (st.bmPanel >= 0) {
			try {
				DarkOverlay.FlushBitmap(st.bmPanel);
			} catch (e) {
			}
			st.bmPanel = -1;
		}
		if (st.bmScrim >= 0) {
			try {
				DarkOverlay.FlushBitmap(st.bmScrim);
			} catch (e) {
			}
			st.bmScrim = -1;
		}
	}

	function EnsureOverlayItems(canvasW, canvasH, scrimAlpha, lay, bgAlpha) {
		local st = g_MidStatsState;
		EnsureBitmaps();

		// Create scrim item before panel item so scrim stays behind panel in slot order.
		if (st.hScrim < 0 && st.bmScrim >= 0) {
			st.hScrim = DarkOverlay.CreateTOverlayItemFromBitmap(0, 0, scrimAlpha, st.bmScrim, false);
			if (st.hScrim >= 0) {
				DarkOverlay.UpdateTOverlaySize(st.hScrim, canvasW, canvasH);
				st.lastW = canvasW;
				st.lastH = canvasH;
				st.lastScrimAlpha = scrimAlpha;
			}
		} else if (st.hScrim >= 0) {
			if (canvasW != st.lastW || canvasH != st.lastH) {
				DarkOverlay.UpdateTOverlaySize(st.hScrim, canvasW, canvasH);
				st.lastW = canvasW;
				st.lastH = canvasH;
			}
			if (scrimAlpha != st.lastScrimAlpha) {
				DarkOverlay.UpdateTOverlayAlpha(st.hScrim, scrimAlpha);
				st.lastScrimAlpha = scrimAlpha;
			}
		}

		if (st.hPanel < 0 && st.bmPanel >= 0) {
			st.hPanel = DarkOverlay.CreateTOverlayItemFromBitmap(lay.px, lay.py, bgAlpha, st.bmPanel, false);
			if (st.hPanel >= 0) {
				DarkOverlay.UpdateTOverlaySize(st.hPanel, lay.pw, lay.ph);
				st.lastPx = lay.px;
				st.lastPy = lay.py;
				st.lastPw = lay.pw;
				st.lastPh = lay.ph;
				st.lastBgAlpha = bgAlpha;
			}
		} else if (st.hPanel >= 0) {
			if (lay.px != st.lastPx || lay.py != st.lastPy) {
				DarkOverlay.UpdateTOverlayPosition(st.hPanel, lay.px, lay.py);
				st.lastPx = lay.px;
				st.lastPy = lay.py;
			}
			if (lay.pw != st.lastPw || lay.ph != st.lastPh) {
				DarkOverlay.UpdateTOverlaySize(st.hPanel, lay.pw, lay.ph);
				st.lastPw = lay.pw;
				st.lastPh = lay.ph;
			}
			if (bgAlpha != st.lastBgAlpha) {
				DarkOverlay.UpdateTOverlayAlpha(st.hPanel, bgAlpha);
				st.lastBgAlpha = bgAlpha;
			}
		}
	}

	function OpenOverlay(player, simTime) {
		local st = g_MidStatsState;
		st.isOpen = true;
		st.snapshot = BuildSnapshot(player, simTime);
		st.lastSnapshotTime = simTime;
	}

	function CloseOverlay() {
		local st = g_MidStatsState;
		st.isOpen = false;
		st.snapshot = null;
		st.layout = null;
		DestroyOverlayItems();
	}

	function ToggleOverlay(player, simTime) {
		if (g_MidStatsState.isOpen) {
			CloseOverlay();
		} else {
			OpenOverlay(player, simTime);
		}
	}

	function UpdateSimAndTrigger() {
		local player = Object.Named("Player");
		if (!player || !Object.Exists(player)) {
			if (g_MidStatsState.isOpen) {
				CloseOverlay();
			}
			return null;
		}

		local st = g_MidStatsState;
		local simTime = Engine.SimTime();
		local curMis = DarkGame.GetCurrentMission();
		local reloaded = (
			!st.initialized ||
			player != st.lastPlayer ||
			simTime < st.lastSimTime ||
			(st.lastSimTime >= 0 && simTime - st.lastSimTime > 5000) ||
			curMis != st.cachedLootMis
		);
		st.lastPlayer = player;
		st.lastSimTime = simTime;

		if (reloaded) {
			st.initialized = true;
			st.cachedLootTotal = -1;
			st.cachedLootMis = curMis;
			if (st.isOpen) {
				CloseOverlay();
			}
		}

		if (GetConfigInt("mid_stats_open", 0) != 0) {
			Debug.Command("unset", "mid_stats_open");
			ToggleOverlay(player, simTime);
		}

		if (st.isOpen && (st.snapshot == null || simTime - st.lastSnapshotTime >= 250)) {
			st.snapshot = BuildSnapshot(player, simTime);
			st.lastSnapshotTime = simTime;
		}

		return player;
	}

	function DrawTOverlay() {
		try {
			local player = UpdateSimAndTrigger();
			local st = g_MidStatsState;
			if (player == null || !st.isOpen || IsHudHidden() || st.snapshot == null) {
				return;
			}

			local cwRef = int_ref();
			local chRef = int_ref();
			Engine.GetCanvasSize(cwRef, chRef);
			local canvasW = cwRef.tointeger();
			local canvasH = chRef.tointeger();
			if (canvasW <= 0 || canvasH <= 0) {
				return;
			}

			local lay = ComputeLayout(canvasW, canvasH, st.snapshot);
			st.layout = lay;

			local bgPct = ClampInt(GetConfigInt("mid_stats_bg_opacity", 85), 10, 100);
			local scrimPct = ClampInt(GetConfigInt("mid_stats_scrim_opacity", 40), 0, 90);
			st.bgPct = bgPct;
			local bgAlpha = (bgPct * 255 + 50) / 100;
			local scrimAlpha = (scrimPct * 255 + 50) / 100;

			EnsureOverlayItems(canvasW, canvasH, scrimAlpha, lay, bgAlpha);

			if (scrimAlpha > 0 && st.hScrim >= 0) {
				DarkOverlay.DrawTOverlayItem(st.hScrim);
			}
			if (st.hPanel >= 0) {
				DarkOverlay.DrawTOverlayItem(st.hPanel);
			}
		} catch (e) {
			print("[MidStats] Error in DrawTOverlay: " + e);
		}
	}

	function DrawRectFrame(x, y, w, h, r, g, b) {
		DarkOverlay.SetTextColor(r, g, b);
		DarkOverlay.DrawLine(x, y, x + w - 1, y);
		DarkOverlay.DrawLine(x, y + h - 1, x + w - 1, y + h - 1);
		DarkOverlay.DrawLine(x, y, x, y + h - 1);
		DarkOverlay.DrawLine(x + w - 1, y, x + w - 1, y + h - 1);
	}

	function DrawCornerBrackets(x, y, w, h, armLen, r, g, b) {
		local x2 = x + w - 1;
		local y2 = y + h - 1;
		DarkOverlay.SetTextColor(r, g, b);
		// Top-left
		DarkOverlay.DrawLine(x, y, x + armLen, y);
		DarkOverlay.DrawLine(x, y, x, y + armLen);
		// Top-right
		DarkOverlay.DrawLine(x2 - armLen, y, x2, y);
		DarkOverlay.DrawLine(x2, y, x2, y + armLen);
		// Bottom-left
		DarkOverlay.DrawLine(x, y2, x + armLen, y2);
		DarkOverlay.DrawLine(x, y2 - armLen, x, y2);
		// Bottom-right
		DarkOverlay.DrawLine(x2 - armLen, y2, x2, y2);
		DarkOverlay.DrawLine(x2, y2 - armLen, x2, y2);
	}

	function DrawHLine(x1, x2, y, r, g, b) {
		DarkOverlay.SetTextColor(r, g, b);
		DarkOverlay.DrawLine(x1, y, x2, y);
	}

	function DrawText(text, x, y, r, g, b, useFallbackShadow) {
		if (useFallbackShadow) {
			DarkOverlay.SetTextColor(0, 0, 0);
			DarkOverlay.DrawString(text, x + 1, y + 1);
		}
		DarkOverlay.SetTextColor(r, g, b);
		DarkOverlay.DrawString(text, x, y);
	}

	function DrawKeycap(label, x, y, fontH, useFallbackShadow) {
		local kw = MeasureKeycapWidth(label);
		local kh = fontH + 6;
		DrawRectFrame(x, y, kw, kh, COL_KEYCAP_BORDER_R, COL_KEYCAP_BORDER_G, COL_KEYCAP_BORDER_B);
		DrawRectFrame(x + 1, y + 1, kw - 2, kh - 2, COL_KEYCAP_BORDER_R, COL_KEYCAP_BORDER_G, COL_KEYCAP_BORDER_B);
		DrawRectFrame(x + 2, y + 2, kw - 4, kh - 4, COL_KEYCAP_BG_R, COL_KEYCAP_BG_G, COL_KEYCAP_BG_B);
		DrawText(label, x + 7, y + 3, COL_KEYCAP_INK_R, COL_KEYCAP_INK_G, COL_KEYCAP_INK_B, useFallbackShadow);
		return kw;
	}

	function DrawHUD() {
		try {
			local st = g_MidStatsState;
			local player = Object.Named("Player");
			if (!player || !Object.Exists(player)) {
				return;
			}

			if (!HasCustomBind() || st.isOpen) {
				DarkOverlay.SetKeyboardInputCapture(true);
			}

			if (!st.isOpen || IsHudHidden() || st.snapshot == null) {
				return;
			}

			local lay = st.layout;
			if (lay == null) {
				local cwRef = int_ref();
				local chRef = int_ref();
				Engine.GetCanvasSize(cwRef, chRef);
				lay = ComputeLayout(cwRef.tointeger(), chRef.tointeger(), st.snapshot);
				st.layout = lay;
			}

			local bgPct = ClampInt(GetConfigInt("mid_stats_bg_opacity", st.bgPct), 10, 100);
			local useFallbackShadow = bgPct < 50;

			local px = lay.px;
			local py = lay.py;
			local pw = lay.pw;
			local ph = lay.ph;
			local bezel = lay.bezel;
			local innerL = px + lay.padX;
			local innerR = px + pw - lay.padX;

			// Cast-iron vault bezel + recessed groove + inner viewport seam
			DrawRectFrame(px, py, pw, ph, COL_IRON_OUTER_R, COL_IRON_OUTER_G, COL_IRON_OUTER_B);
			if (pw > bezel * 2 + 8 && ph > bezel * 2 + 8) {
				DrawRectFrame(px + 2, py + 2, pw - 4, ph - 4, COL_IRON_GROOVE_R, COL_IRON_GROOVE_G, COL_IRON_GROOVE_B);
				DrawCornerBrackets(px + 4, py + 4, pw - 8, ph - 8, 8, COL_RUST_ACCENT_R, COL_RUST_ACCENT_G, COL_RUST_ACCENT_B);
				DrawRectFrame(px + bezel, py + bezel, pw - bezel * 2, ph - bezel * 2, COL_IRON_INNER_R, COL_IRON_INNER_G, COL_IRON_INNER_B);
			}

			// Header: Mission title (warm parchment) + Difficulty (active yellow)
			local snap = st.snapshot;
			local diffW = MeasureTextWidth(snap.difficulty);
			local diffX = innerR - diffW;
			local headerInnerH = lay.headerH - bezel;
			local headerTextY = py + bezel + (headerInnerH - lay.fontH) / 2;
			local maxTitleW = diffX - innerL - 16;
			local displayTitle = (maxTitleW > 40) ? TruncateText(snap.title, maxTitleW) : snap.title;

			DrawText(displayTitle, innerL, headerTextY, COL_WARM_R, COL_WARM_G, COL_WARM_B, useFallbackShadow);
			DrawText(snap.difficulty, diffX, headerTextY, COL_ACTIVE_R, COL_ACTIVE_G, COL_ACTIVE_B, useFallbackShadow);

			// Solid warm parchment header divider (matching Application .head)
			local headerSepY = py + lay.headerH;
			DrawHLine(innerL, innerR, headerSepY, COL_WARM_R, COL_WARM_G, COL_WARM_B);

			// Sections and stat rows
			local curY = headerSepY + lay.topGap;
			local accentW = 28;
			if (innerR - innerL < accentW) {
				accentW = innerR - innerL;
			}
			foreach (sec in snap.sections) {
				DrawText(sec.title, innerL, curY, COL_WARM_R, COL_WARM_G, COL_WARM_B, useFallbackShadow);
				local ulY = curY + lay.fontH + 4;
				DrawHLine(innerL, innerR, ulY, COL_IRON_INNER_R, COL_IRON_INNER_G, COL_IRON_INNER_B);
				if (accentW > 0) {
					DrawHLine(innerL, innerL + accentW, ulY, COL_INK_R, COL_INK_G, COL_INK_B);
				}
				curY += lay.secHeaderH;

				foreach (row in sec.rows) {
					local label = row[0];
					local valText = row[1];
					local style = row[2];
					DrawText(label, innerL, curY, COL_INK_R, COL_INK_G, COL_INK_B, useFallbackShadow);
					local vw = MeasureTextWidth(valText);
					if (style == "boxed" || style == "focus") {
						local boxW = vw + 12;
						local boxH = lay.fontH + 2;
						local boxX = innerR - boxW;
						local boxY = curY - 1;
						if (style == "focus") {
							DrawRectFrame(boxX, boxY, boxW, boxH, COL_FOCUS_R, COL_FOCUS_G, COL_FOCUS_B);
							DrawText(valText, boxX + 6, curY, COL_FOCUS_R, COL_FOCUS_G, COL_FOCUS_B, useFallbackShadow);
						} else {
							DrawRectFrame(boxX, boxY, boxW, boxH, COL_INK_R, COL_INK_G, COL_INK_B);
							DrawText(valText, boxX + 6, curY, COL_VALUE_R, COL_VALUE_G, COL_VALUE_B, useFallbackShadow);
						}
					} else if (style == "muted") {
						DrawText(valText, innerR - vw, curY, COL_MUTED_R, COL_MUTED_G, COL_MUTED_B, useFallbackShadow);
					} else {
						DrawText(valText, innerR - vw, curY, COL_VALUE_R, COL_VALUE_G, COL_VALUE_B, useFallbackShadow);
					}
					curY += lay.rowH;
				}
				curY += lay.secGap;
			}

			// Footer action bar with bevelled keycap badges
			local footerSepY = py + ph - bezel - lay.footerH;
			DrawHLine(px + bezel + 1, px + pw - bezel - 2, footerSepY, COL_FOOTER_RULE_R, COL_FOOTER_RULE_G, COL_FOOTER_RULE_B);
			local capY = footerSepY + (lay.footerH - (lay.fontH + 6)) / 2;
			local actionY = capY + 3;

			local escW = DrawKeycap("Esc", innerL, capY, lay.fontH, useFallbackShadow);
			DrawText("Close", innerL + escW + 8, actionY, COL_WARM_R, COL_WARM_G, COL_WARM_B, useFallbackShadow);

			local togCapW = MeasureKeycapWidth(snap.toggleKey);
			local togTextW = MeasureTextWidth("Toggle");
			local togStartX = innerR - (togCapW + 8 + togTextW);
			DrawKeycap(snap.toggleKey, togStartX, capY, lay.fontH, useFallbackShadow);
			DrawText("Toggle", togStartX + togCapW + 8, actionY, COL_WARM_R, COL_WARM_G, COL_WARM_B, useFallbackShadow);
		} catch (e) {
			print("[MidStats] Error in DrawHUD: " + e);
		}
	}

	function HandleKey(ch, keycode) {
		try {
			local player = Object.Named("Player");
			if (!player || !Object.Exists(player) || Engine.SimTime() <= 0) {
				return false;
			}
			if (IsHudHidden()) {
				return false;
			}

			local isDown = (keycode & KB_FLAG_DOWN) != 0;
			if (isDown) {
				m_sawKeyDown = true;
			}

			// Escape closes the overlay if currently open (and swallows its matching key-up).
			local isEsc = (ch == 27 || (keycode & 0xFF) == 27);
			if (isEsc && g_MidStatsState.swallowEscUp && !isDown) {
				g_MidStatsState.swallowEscUp = false;
				return true;
			}
			if (isEsc && g_MidStatsState.isOpen) {
				if (isDown || !m_sawKeyDown) {
					CloseOverlay();
					if (isDown) {
						g_MidStatsState.swallowEscUp = true;
					}
				}
				return true;
			}

			// Built-in default 'I' toggle when user has no user.bnd binding for "set mid_stats_open 1".
			if (!HasCustomBind() && (ch == 'i' || ch == 'I')) {
				if (isDown || !m_sawKeyDown) {
					ToggleOverlay(player, Engine.SimTime());
				}
				return true;
			}
		} catch (e) {
			print("[MidStats] Error in HandleKey: " + e);
		}
		return false;
	}
}

g_MidMissionStatsOverlay <- MidMissionStatsOverlay();
DarkOverlay.AddHandler(g_MidMissionStatsOverlay);
// Keyboard capture is enabled inside DrawHUD() instead of here at script load
// time so loading a save from the pause menu does not attach the overlay input
// region to a suspended Game Mode's root_region.
print("[MidStats] Mid-Mission Stats DarkOverlay handler registered.");
