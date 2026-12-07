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
	lastBgAlpha = -1
};

class MidMissionStatsOverlay extends IDarkOverlayHandler {
	static CMD_OPEN = "set mid_stats_open 1";
	m_sawKeyDown = false;

	// Native menu palette (matches base.kpf:menu/rcss/common.rcss)
	static COL_TEXT_R = 239;
	static COL_TEXT_G = 215;
	static COL_TEXT_B = 191;

	static COL_WHITE_R = 251;
	static COL_WHITE_G = 251;
	static COL_WHITE_B = 254;

	static COL_GOLD_R = 222;
	static COL_GOLD_G = 223;
	static COL_GOLD_B = 66;

	static COL_MUTED_R = 148;
	static COL_MUTED_G = 150;
	static COL_MUTED_B = 148;

	static COL_FRAME_R = 128;
	static COL_FRAME_G = 107;
	static COL_FRAME_B = 78;

	static COL_FRAME_INNER_R = 58;
	static COL_FRAME_INNER_G = 49;
	static COL_FRAME_INNER_B = 38;

	static COL_CORNER_R = 192;
	static COL_CORNER_G = 160;
	static COL_CORNER_B = 110;

	static COL_DIVIDER_R = 78;
	static COL_DIVIDER_G = 65;
	static COL_DIVIDER_B = 49;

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

	function GetCloseHintText() {
		local keyText = "[I]";
		try {
			if (HasCustomBind()) {
				local desc = DarkUI.DescribeKeyBinding(CMD_OPEN);
				if (desc != null) {
					local s = TrimString(desc.tostring());
					if (s != "") {
						keyText = s;
					}
				}
			}
		} catch (e) {
		}
		return keyText + " or [Esc] Close";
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
		local secrets = GetQuestInt("DrSSecrets");
		local secretsTotal = GetQuestInt("DrSScrtCnt");
		local dmgDealt = GetQuestInt("DrSDmgDealt");
		local dmgTaken = GetQuestInt("DrSDmgTaken");
		local innocents = GetQuestInt("DrSInnocent");
		local kills = GetQuestInt("DrSKills");
		local othersKilled = kills - innocents;
		if (othersKilled < 0) {
			othersKilled = 0;
		}
		local robotsKilled = GetQuestInt("DrSRobotsKilled");
		local robotsDeactivated = GetQuestInt("DrSRobotsDeactivated");

		local missionRows = [
			["Time", FormatSimTime(simTime), false],
			["Loot", playerLoot + " / " + totalLoot, true],
			["Pockets Picked", (pocketOk > 0) ? (pocketCnt + " / " + pocketOk) : ("" + pocketCnt), pocketCnt > 0],
			["Locks Picked", "" + GetQuestInt("DrSLockPick"), GetQuestInt("DrSLockPick") > 0],
			["Secrets", (secretsTotal > 0) ? (secrets + " / " + secretsTotal) : ("" + secrets), secrets > 0],
			["Backstabs", "" + GetQuestInt("DrSBackStabs"), GetQuestInt("DrSBackStabs") > 0],
			["Knockouts", "" + GetQuestInt("DrSKnockout"), GetQuestInt("DrSKnockout") > 0],
			["Aerials", "" + GetQuestInt("DrSAerials"), GetQuestInt("DrSAerials") > 0],
			["Innocents Killed", "" + innocents, innocents > 0],
			["Others Killed", "" + othersKilled, othersKilled > 0],
			["Bodies Discovered", "" + GetQuestInt("DrSBodyFound"), GetQuestInt("DrSBodyFound") > 0],
			["Detections", "" + GetQuestInt("DrAchDetected"), GetQuestInt("DrAchDetected") > 0],
			["Damage Dealt / Taken", dmgDealt + " / " + dmgTaken, dmgDealt > 0 || dmgTaken > 0],
			["Healing Taken", "" + GetQuestInt("DrSHealing"), GetQuestInt("DrSHealing") > 0]
		];

		if (robotsKilled > 0) {
			missionRows.append(["Robots Killed", "" + robotsKilled, true]);
		}
		if (robotsDeactivated > 0) {
			missionRows.append(["Robots Deactivated", "" + robotsDeactivated, true]);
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
					["Time", FormatSimTime(campTime), false],
					["Loot", "" + campLoot, true],
					["Damage Dealt / Taken", campDmgDeal + " / " + campDmgTake, campDmgDeal > 0 || campDmgTake > 0]
				]
			});
		}

		return {
			title = GetMissionTitle(),
			difficulty = GetDifficultyLabel(),
			hint = GetCloseHintText(),
			sections = sections
		};
	}

	function ComputeLayout(canvasW, canvasH, snap) {
		local fontH = MeasureFontHeight();
		local padX = 24;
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
				if (lw > maxLabelW) {
					maxLabelW = lw;
				}
				if (vw > maxValueW) {
					maxValueW = vw;
				}
				totalRows += 1;
			}
		}

		local hintW = MeasureTextWidth(snap.hint);
		local diffW = MeasureTextWidth(snap.difficulty);
		local titleW = MeasureTextWidth(snap.title);

		local contentW = maxLabelW + colGap + maxValueW;
		if (hintW + 16 > contentW) {
			contentW = hintW + 16;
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

		local pw = ClampInt(contentW + padX * 2, 360, maxPanelW);

		// Compute vertical spacing and compact gracefully on lower resolutions
		local rowH = fontH + 5;
		local secHeaderH = fontH + 8;
		local secGap = 12;
		local headerH = fontH + 28;
		local topGap = 12;
		local footerH = fontH + 18;
		local secCount = snap.sections.len();

		local ph = headerH + topGap + secCount * secHeaderH + totalRows * rowH + secCount * secGap + footerH;
		local maxPanelH = canvasH - 36;
		if (ph > maxPanelH && totalRows > 0) {
			rowH = fontH + 2;
			secHeaderH = fontH + 5;
			secGap = 8;
			headerH = fontH + 20;
			topGap = 8;
			footerH = fontH + 14;
			ph = headerH + topGap + secCount * secHeaderH + totalRows * rowH + secCount * secGap + footerH;
		}
		ph = ClampInt(ph, 200, maxPanelH);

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

	function DrawShadowText(text, x, y, r, g, b) {
		DarkOverlay.SetTextColor(8, 9, 12);
		DarkOverlay.DrawString(text, x + 1, y + 1);
		DarkOverlay.SetTextColor(r, g, b);
		DarkOverlay.DrawString(text, x, y);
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

			local px = lay.px;
			local py = lay.py;
			local pw = lay.pw;
			local ph = lay.ph;
			local innerL = px + lay.padX;
			local innerR = px + pw - lay.padX;

			// Double antique-bronze frame + corner L-brackets matching Thief menus
			DrawRectFrame(px, py, pw, ph, COL_FRAME_R, COL_FRAME_G, COL_FRAME_B);
			if (pw > 16 && ph > 16) {
				DrawRectFrame(px + 3, py + 3, pw - 6, ph - 6, COL_FRAME_INNER_R, COL_FRAME_INNER_G, COL_FRAME_INNER_B);
				DrawCornerBrackets(px + 3, py + 3, pw - 6, ph - 6, 12, COL_CORNER_R, COL_CORNER_G, COL_CORNER_B);
			}

			// Header band: Mission title (left) + Difficulty (right)
			local snap = st.snapshot;
			local diffW = MeasureTextWidth(snap.difficulty);
			local diffX = innerR - diffW;
			local headerTextY = py + (lay.headerH - lay.fontH) / 2;
			local maxTitleW = diffX - innerL - 16;
			local displayTitle = (maxTitleW > 40) ? TruncateText(snap.title, maxTitleW) : snap.title;

			DrawShadowText(displayTitle, innerL, headerTextY, COL_WHITE_R, COL_WHITE_G, COL_WHITE_B);
			DrawShadowText(snap.difficulty, diffX, headerTextY, COL_GOLD_R, COL_GOLD_G, COL_GOLD_B);

			// Header divider
			local headerSepY = py + lay.headerH;
			DrawHLine(px + 12, px + pw - 12, headerSepY, COL_FRAME_R, COL_FRAME_G, COL_FRAME_B);
			DrawHLine(px + 12, px + pw - 12, headerSepY + 1, COL_FRAME_INNER_R, COL_FRAME_INNER_G, COL_FRAME_INNER_B);

			// Sections and rows
			local curY = headerSepY + lay.topGap;
			foreach (sec in snap.sections) {
				DrawShadowText(sec.title, innerL, curY, COL_GOLD_R, COL_GOLD_G, COL_GOLD_B);
				local ulY = curY + lay.fontH + 3;
				DrawHLine(innerL, innerR, ulY, COL_DIVIDER_R, COL_DIVIDER_G, COL_DIVIDER_B);
				curY += lay.secHeaderH;

				foreach (row in sec.rows) {
					local label = row[0];
					local valText = row[1];
					local highlight = row[2];
					DrawShadowText(label, innerL, curY, COL_TEXT_R, COL_TEXT_G, COL_TEXT_B);
					local vw = MeasureTextWidth(valText);
					if (highlight) {
						DrawShadowText(valText, innerR - vw, curY, COL_WHITE_R, COL_WHITE_G, COL_WHITE_B);
					} else {
						DrawShadowText(valText, innerR - vw, curY, COL_TEXT_R, COL_TEXT_G, COL_TEXT_B);
					}
					curY += lay.rowH;
				}
				curY += lay.secGap;
			}

			// Footer divider + close hint
			local footerSepY = py + ph - lay.footerH;
			DrawHLine(px + 16, px + pw - 16, footerSepY, COL_DIVIDER_R, COL_DIVIDER_G, COL_DIVIDER_B);
			local hintW = MeasureTextWidth(snap.hint);
			local hintX = px + (pw - hintW) / 2;
			local hintY = footerSepY + (lay.footerH - lay.fontH) / 2;
			DrawShadowText(snap.hint, hintX, hintY, COL_MUTED_R, COL_MUTED_G, COL_MUTED_B);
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
