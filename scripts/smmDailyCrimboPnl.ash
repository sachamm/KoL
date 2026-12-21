// The close-of-day Crimbo P&L (#393, council plan 5.3).
//
// Built only from what the day realised:
// - the labyrinth from its turns file (smm-crimbo26-turns.txt): turns, gems
//   by element, their value at the gem price, realised against modelled pile
//   gems, value per labyrinth turn against the floor;
// - garbo's share from the session log between smmDaily's "garbo BEGIN/END"
//   markers: raw Meat from encounters (smmDailyMetricsParseRawMeat), the items
//   acquired (session item deltas; purchases apart) and the Meat it spent.
//   garboResultsItems is never read: garbo counts its own way.
// - what crimbo.shop made and crimbo.store listed today.
// The pure parts take their inputs as arguments and are tested offline
// (tests/ash/smmDailyCrimboPnlTest.ash). The report reads only cached prices.
//
// The floor is today's max(crimboStopValue, effective turn value) until the
// turn split's O lands (lane B, #392); lane B's telemetry fields on pile and
// vein rows add outcome classes and the garbo.final spend-down split.

import <smmDailyMetrics.ash>
import <smmDailyCrimboLabyrinth.ash>

record SmmDCPnlLab {
	int turns;            // labyrinth turns realised: piles, Giant Veins, veins
	int piles;
	int giants;
	int veins;
	int skips;            // pile visits that spent no turn
	int [string] gems;    // element -> gems gained
	int pileGems;
	int pileModel;        // smmDCLPileGems for the piles collected
	int giantGems;
	int veinGems;
	float value;          // gems at the day's gem prices
	int belowFloor;       // turns whose realised value was under the floor
};

record SmmDCPnlGarbo {
	int segments;
	int rawMeat;          // encounter Meat (store receipts, autosell and transfers excluded)
	int turns;            // encounter turns
	int barfTurns;
	int barfMeat;
	int spent;            // Meat on "buy" lines inside the segment
	int [string] items;   // acquired, purchases excluded
	int itemCount;
};

// "x,y" -> distance from 0,0 to two decimals, as smmCrimboMap.js stores it.
float smmDCPnlDistance(string pos) {
	string [int] p = split_string(pos, ",");
	if (count(p) != 2 || !p[0].is_integer() || !p[1].is_integer()) return 0.0;
	float x = p[0].to_float();
	float y = p[1].to_float();
	return round(square_root(x * x + y * y) * 100.0) / 100.0;
}

SmmDCPnlLab smmDCPnlLabFrom(SmmDCLTurn [string] log, string epoch, float [string] gemValues, float floorValue) {
	SmmDCPnlLab lab;
	string prefix = epoch + "|";
	foreach key, t in log {
		if (!key.starts_with(prefix)) continue;
		if (t.kind == "skip") { lab.skips += 1; continue; }
		if (t.kind != "pile" && t.kind != "vein") continue;
		int gems = 0;
		float rowValue = 0.0;
		foreach i, part in split_string(t.items, ",") {
			int colon = last_index_of(part, ":");
			if (colon <= 0) continue;
			string elem = smmDCLGemNameToElement(substring(part, 0, colon));
			string qty = substring(part, colon + 1);
			if (elem == "" || !qty.is_integer()) continue;
			gems += qty.to_int();
			lab.gems[elem] += qty.to_int();
			rowValue += qty.to_int() * gemValues[elem];
		}
		lab.turns += 1;
		lab.value += rowValue;
		if (rowValue < floorValue) lab.belowFloor += 1;
		if (t.kind == "vein") { lab.veins += 1; lab.veinGems += gems; continue; }
		if (gems > 102) { lab.giants += 1; lab.giantGems += gems; continue; }
		lab.piles += 1;
		lab.pileGems += gems;
		float dist = t.distance > 0 ? t.distance : smmDCPnlDistance(t.pos);
		lab.pileModel += smmDCLPileGems(t.pos, dist).to_int();
	}
	return lab;
}

// "You acquire an item: X" or "You acquire X (n)" -> name and count.
boolean smmDCPnlAcquire(string line, int [string] items) {
	matcher one = create_matcher("^You acquire an item: (.+?)\\s*$", line);
	if (one.find()) { items[one.group(1)] += 1; return true; }
	matcher many = create_matcher("^You acquire (.+?) \\(([0-9,]+)\\)\\s*$", line);
	if (many.find()) { items[many.group(1)] += many.group(2).replace_string(",", "").to_string().to_int(); return true; }
	return false;
}

// garbo's segments of one epoch in a session log, by task ("garbo", "garbo.final").
SmmDCPnlGarbo [string] smmDCPnlGarboFrom(string sessionLog, string epoch) {
	SmmDCPnlGarbo [string] out;
	if (sessionLog == "" || epoch == "") return out;
	string task = "";
	buffer segment;
	boolean afterBuy = false;
	foreach i, raw in split_string(sessionLog, "\n") {
		string line = raw.ends_with("\r") ? raw.substring(0, length(raw) - 1) : raw;
		matcher mark = create_matcher("^\\s*>?\\s*smmDaily garbo (BEGIN|END) ([^|]+)\\|([^|]+)\\|", line);
		if (mark.find()) {
			if (mark.group(2) != epoch) continue;
			if (mark.group(1) == "BEGIN") {
				task = mark.group(3);
				segment.set_length(0);
				afterBuy = false;
				if (!(out contains task)) out[task] = new SmmDCPnlGarbo();
				out[task].segments += 1;
				continue;
			}
			if (task != "" && mark.group(3) == task) {
				SmmRawMeatSummary meat = smmDailyMetricsParseRawMeat(segment.to_string());
				out[task].rawMeat += meat.totalRawMeat;
				out[task].turns += meat.totalEncounterTurns;
				out[task].barfTurns += meat.barfTurns;
				out[task].barfMeat += meat.barfRawMeat;
				task = "";
			}
			continue;
		}
		if (task == "") continue;
		segment.append(line);
		segment.append("\n");
		matcher buy = create_matcher("^buy ([0-9,]+) .+ for ([0-9,]+) each", line);
		if (buy.find()) {
			out[task].spent += buy.group(1).replace_string(",", "").to_string().to_int() * buy.group(2).replace_string(",", "").to_string().to_int();
			afterBuy = true;
			continue;
		}
		if (line == "") { afterBuy = false; continue; }
		if (afterBuy) continue; // what a buy delivers is a purchase, not a gain
		int [string] got;
		if (smmDCPnlAcquire(line, got))
			foreach name, n in got { out[task].items[name] += n; out[task].itemCount += n; }
	}
	return out;
}

string smmDCPnlGemsText(int [string] gems) {
	buffer out;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] {
		if (gems[elem] <= 0) continue;
		if (length(out) > 0) out.append(", ");
		out.append(elem + " " + gems[elem]);
	}
	return length(out) > 0 ? out.to_string() : "none";
}

string smmDCPnlPricesText(float [string] gemValues) {
	buffer out;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] {
		if (length(out) > 0) out.append(", ");
		out.append(elem + " " + round(gemValues[elem]));
	}
	return out.to_string();
}

// The report's lines; itemValues prices garbo's items (missing = unvalued).
string [int] smmDCPnlLines(string epoch, SmmDCPnlLab lab, float [string] gemValues, float floorValue,
		SmmDCPnlGarbo [string] garbo, float [string] itemValues, int made, int listed) {
	string [int] lines;
	lines[count(lines)] = "Crimbo P&L " + epoch;
	float perTurn = lab.turns > 0 ? lab.value / lab.turns : 0.0;
	lines[count(lines)] = "labyrinth: " + lab.turns + " turns (" + lab.piles + " piles, " + lab.giants + " Giant Vein, " + lab.veins + " veins), "
		+ lab.skips + " zero-turn pile visits; gems " + smmDCPnlGemsText(lab.gems) + "; value " + round(lab.value)
		+ " at " + smmDCPnlPricesText(gemValues) + "; " + round(perTurn) + " a turn against the floor " + round(floorValue)
		+ " (" + lab.belowFloor + " turns under it)";
	string ratio = lab.pileModel > 0 ? to_string(round(100.0 * lab.pileGems / lab.pileModel)) + "%" : "n/a";
	lines[count(lines)] = "realised against modelled: piles " + lab.pileGems + " of " + lab.pileModel + " gems (" + ratio + ")"
		+ "; Giant Vein " + lab.giantGems + " (" + (lab.giants * round(smmDCLGiantVeinGems())) + " modelled)"
		+ "; veins " + lab.veinGems + " (" + (lab.veins > 0 ? to_string(round(10.0 * lab.veinGems / lab.veins) / 10.0) : "0") + " a vein)";
	foreach task in $strings[garbo, garbo.final] {
		if (!(garbo contains task)) continue;
		SmmDCPnlGarbo g = garbo[task];
		float itemsValue = 0.0;
		int unvalued = 0;
		foreach name, n in g.items {
			if (itemValues contains name) itemsValue += n * itemValues[name];
			else unvalued += n;
		}
		lines[count(lines)] = task + ": raw Meat " + g.rawMeat + " over " + g.turns + " encounter turns (Barf " + g.barfTurns
			+ " turns, " + g.barfMeat + " Meat; other " + (g.turns - g.barfTurns) + " turns); items " + g.itemCount
			+ " worth " + round(itemsValue) + (unvalued > 0 ? " (" + unvalued + " unvalued)" : "") + "; bought " + g.spent
			+ "; net " + round(g.rawMeat + itemsValue - g.spent);
	}
	lines[count(lines)] = "store: made " + made + " items at A Demonic Store, listed " + listed + " copies";
	return lines;
}

// ---------------------------------------------------------------------------
// The report (close.report), read-only: cached prices, the turns file, the
// session log and today's counters.

int smmDCPnlCounter(string prefix) {
	int n = 0;
	foreach i, name in smmDCItemNames() {
		item it = smmDCItem(name);
		if (it != $item[none]) n += max(0, smmDGet(prefix + it.to_int()).to_int());
	}
	return n;
}

void smmDCPnlReport(string sessionLog) {
	string epoch = smmDEpoch();
	smmDCLLogRead = false;
	smmDCLReadLog();
	boolean labDay = false;
	foreach key in smmDCLLog if (key.starts_with(epoch + "|")) { labDay = true; break; }
	SmmDCPnlGarbo [string] garbo = smmDCPnlGarboFrom(sessionLog, epoch);
	if (!labDay && count(garbo) == 0) return;
	float [string] gemValues;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] gemValues[elem] = smmDCLGemValueCachedOnly(elem);
	float floorValue = max(smmDSettingInt("crimboStopValue"), smmDCEffectiveTurnValue()).to_float();
	SmmDCPnlLab lab = smmDCPnlLabFrom(smmDCLLog, epoch, gemValues, floorValue);
	float [string] itemValues;
	foreach task, g in garbo foreach name in g.items {
		if (itemValues contains name) continue;
		item it = name.to_item();
		if (it != $item[none] && it.name.to_lower_case() == name.to_lower_case())
			itemValues[name] = max(it.tradeable ? historical_price(it) : 0, autosell_price(it)).to_float();
	}
	string [int] lines = smmDCPnlLines(epoch, lab, gemValues, floorValue, garbo, itemValues,
		smmDCPnlCounter("_smm.daily.crimboMade."), smmDCPnlCounter("_smm.daily.crimboListed."));
	print("smmDaily: Crimbo P&L (realised: the turns file, garbo's session-log segments, cached prices):", "blue");
	foreach i, line in lines if (i > 0) print("&nbsp;&nbsp;" + line);
	smmDLog("close.report", "NOTE", lines[1] + " | " + lines[2]);
}
