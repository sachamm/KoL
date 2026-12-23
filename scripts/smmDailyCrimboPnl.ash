// The close-of-day Crimbo P&L (#393, council plan 5.3).
//
// Built only from what the day realised:
// - the labyrinth from its turns file (smm-crimbo26-turns.txt): turns, gems
//   by element, their value at the gem price, realised against modelled pile
//   gems, value per labyrinth turn against the floor; room fights with their
//   Meat, items and pickaxes (#433);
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
	int turns;            // labyrinth turns realised: piles, Giant Veins, veins, room fights
	int piles;
	int giants;
	int veins;
	int skips;            // pile visits that spent no turn
	int veinSkips;        // veins with nothing to mine (no turn; not a pile visit)
	int fights;           // room fights, a turn each
	int freeKills;        // free-kill rows, no turn
	int fightMeat;        // Meat gained in them (part of fightValue)
	float fightValue;     // their Meat and items as the run valued them (realizedValue; pickaxes apart)
	float fightModel;     // what the run expected of them (expectedEV, the same basis)
	int pickaxes;         // Crimbonium pickaxes they dropped
	int [string] gems;    // element -> gems gained from piles and veins
	int pileGems;
	float pileModel;      // smmDCLPileGems for the piles collected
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
	int spent;            // Meat on confirmed "buy" deliveries inside the segment
	int [string] items;   // acquired, purchases excluded
	int itemCount;
	int unfinished;       // segments with no END (interrupted): left out whole
	int [string] boughtOnHand; // delivered purchases still unconsumed across segments
	int [string] boughtAdded;  // segment-local delivered purchases (merged into boughtOnHand on END)
	int [string] boughtUsed;   // segment-local uses satisfied by boughtOnHand (merged on END)
	int [string] usedOver; // a segment's uses beyond boughtOnHand and its own gains: take back earlier gains
};

// Reusable copiers whose sheet or box comes back after the copied fight:
// getting one back is no gain.
boolean [string] kSmmDCPnlReturns = $strings[Spooky Putty sheet, Rain-Doh black box, 4-d camera, unfinished ice sculpture];

// One segment's totals, added to its task only at its matching END.
// epochBought tracks committed delivered purchases across all garbo tasks in
// the epoch; taskOrder lists tasks with committed segments so cross-task
// consumption (e.g. garbo.final consuming what garbo farmed) takes back the
// originating task's gain transactionally when the consuming segment ends.
void smmDCPnlAddSegment(SmmDCPnlGarbo [string] out, string task, string [int] taskOrder, int [string] epochBought, SmmDCPnlGarbo seg) {
	SmmDCPnlGarbo into = out[task];
	into.segments += 1;
	into.rawMeat += seg.rawMeat;
	into.turns += seg.turns;
	into.barfTurns += seg.barfTurns;
	into.barfMeat += seg.barfMeat;
	into.spent += seg.spent;
	foreach name, n in seg.boughtAdded epochBought[name] += n;
	foreach name, n in seg.boughtUsed {
		int drop = min(n, epochBought[name]);
		if (drop <= 0) continue;
		epochBought[name] -= drop;
		if (epochBought[name] == 0) remove epochBought[name];
	}
	// what this segment used beyond all delivered purchases and its own gains
	// takes back earlier segments' farmed gains (same task first, then earlier
	// committed tasks of the epoch; never stock held before the run)
	foreach name, n in seg.usedOver {
		int rem = n;
		int back = min(rem, into.items[name]);
		if (back > 0) {
			into.items[name] -= back;
			into.itemCount -= back;
			if (into.items[name] == 0) remove into.items[name];
			rem -= back;
		}
		if (rem <= 0) continue;
		foreach ti, otherTask in taskOrder {
			if (rem <= 0) break;
			if (otherTask == task) continue;
			SmmDCPnlGarbo other = out[otherTask];
			int oback = min(rem, other.items[name]);
			if (oback <= 0) continue;
			other.items[name] -= oback;
			other.itemCount -= oback;
			if (other.items[name] == 0) remove other.items[name];
			rem -= oback;
		}
	}
	foreach name, n in seg.items into.items[name] += n;
	into.itemCount += seg.itemCount;
}

string smmDCPnlTrim(string s) { return replace_all(create_matcher("^\\s+|\\s+$", s), ""); }

// "x,y" -> distance from 0,0 to two decimals, as smmCrimboMap.js stores it.
float smmDCPnlDistance(string pos) {
	string [int] p = split_string(pos, ",");
	if (count(p) != 2 || !p[0].is_integer() || !p[1].is_integer()) return 0.0;
	float x = p[0].to_float();
	float y = p[1].to_float();
	return round(square_root(x * x + y * y) * 100.0) / 100.0;
}

// How many of one item an items column ("name:count,name:count") holds.
int smmDCPnlItemCount(string items, string name) {
	int n = 0;
	foreach i, rawPart in split_string(items, ",") {
		string part = smmDCPnlTrim(rawPart);
		int colon = last_index_of(part, ":");
		if (colon <= 0 || smmDCPnlTrim(substring(part, 0, colon)) != name) continue;
		string qty = smmDCPnlTrim(substring(part, colon + 1));
		if (qty.is_integer()) n += qty.to_int();
	}
	return n;
}

string kSmmDCPnlPickaxe = "Crimbonium pickaxe";

SmmDCPnlLab smmDCPnlLabFrom(SmmDCLTurn [string] log, string epoch, float [string] gemValues, float floorValue) {
	SmmDCPnlLab lab;
	string prefix = epoch + "|";
	foreach key, t in log {
		if (!key.starts_with(prefix)) continue;
		if (t.kind == "skip") {
			// a vein with nothing to mine is written as a skip too; it is no pile visit (#433)
			if (t.poiType == "vein") lab.veinSkips += 1;
			else lab.skips += 1;
			continue;
		}
		if (t.kind == "fight" || t.kind == "freekill") {
			// room fights (#433): the run's own figures for the fight, so both
			// sides of "realised against modelled" are on one basis
			if (t.kind == "fight") { lab.turns += 1; lab.fights += 1; }
			else lab.freeKills += 1;
			lab.fightMeat += max(0, t.meat);
			lab.fightValue += t.realizedValue;
			lab.fightModel += t.expectedEV;
			lab.pickaxes += smmDCPnlItemCount(t.items, kSmmDCPnlPickaxe);
			continue;
		}
		if (t.kind != "pile" && t.kind != "vein") continue;
		int gems = 0;
		float rowValue = 0.0;
		foreach i, rawPart in split_string(t.items, ",") {
			string part = smmDCPnlTrim(rawPart);
			int colon = last_index_of(part, ":");
			if (colon <= 0) continue;
			string elem = smmDCLGemNameToElement(smmDCPnlTrim(substring(part, 0, colon)));
			string qty = smmDCPnlTrim(substring(part, colon + 1));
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
		lab.pileModel += smmDCLPileGems(t.pos, dist);
	}
	return lab;
}

int smmDCPnlInt(string digits) { return digits.replace_string(",", "").to_string().to_int(); }

// "You acquire an item: X", "You acquire an item: X (n)" or "You acquire
// X (n)" -> name and count.
boolean smmDCPnlAcquire(string line, int [string] items) {
	if (line.starts_with("You acquire an effect") || line.starts_with("You acquire the effect")) return false;
	matcher m = create_matcher("^You acquire (an item: )?(.+?)(?: \\(([0-9,]+)\\))?\\s*$", line);
	if (!m.find()) return false;
	boolean counted = m.group(3) != "";
	if (!counted && m.group(1) == "") return false; // "You acquire X" with no count is not an item line
	items[m.group(2)] += counted ? smmDCPnlInt(m.group(3)) : 1;
	return true;
}

// garbo's segments of one epoch in a session log, by task ("garbo", "garbo.final").
// A segment counts only when its END (same epoch|task|id) is found; one cut
// short (a new BEGIN, or the log's end, first) is left out whole and counted
// as unfinished; any BEGIN, or any END but its own, of any epoch, ends an
// open segment. What a
// "buy N X for P each" line bought is matched against the next acquisitions
// of X and is spend, not gain; other acquisitions, before or after, are
// gains. A "use/eat/drink/chew N X" takes back what the segment gained of X
// before it (an item acquired and consumed is no gain); it never charges
// stock held before the segment (reusable IoTMs are "used" every day).
SmmDCPnlGarbo [string] smmDCPnlGarboFrom(string sessionLog, string epoch) {
	SmmDCPnlGarbo [string] out;
	if (sessionLog == "" || epoch == "") return out;
	string task = "";
	string segmentId = "";
	buffer segment;
	SmmDCPnlGarbo seg;
	int [string] boughtQty;   // pending purchase quantity awaiting delivery
	int [string] boughtPrice; // unit price of the pending purchase
	int [string] epochBought; // committed delivered purchases across all garbo tasks in the epoch
	int [string] availBought; // transactional working copy of epochBought + seg deliveries
	string [int] taskOrder;   // insertion order of tasks in out
	foreach i, raw in split_string(sessionLog, "\n") {
		string line = raw.ends_with("\r") ? raw.substring(0, length(raw) - 1) : raw;
		matcher mark = create_matcher("^\\s*>?\\s*smmDaily garbo (BEGIN|END) ([^|]+)\\|([^|]+)\\|(\\S+)", line);
		if (mark.find()) {
			if (mark.group(1) == "BEGIN" && task != "") {
				out[task].unfinished += 1;
				task = "";
			}
			// Another segment's END (any epoch) while this one is open: neither is trusted.
			if (mark.group(1) == "END" && task != "" && (mark.group(2) != epoch || mark.group(3) != task || mark.group(4) != segmentId)) {
				out[task].unfinished += 1;
				task = "";
				continue;
			}
			if (mark.group(2) != epoch) continue;
			if (mark.group(1) == "BEGIN") {
				task = mark.group(3);
				segmentId = mark.group(4);
				if (!(out contains task)) {
					out[task] = new SmmDCPnlGarbo();
					taskOrder[count(taskOrder)] = task;
				}
				segment.set_length(0);
				seg = new SmmDCPnlGarbo();
				clear(boughtQty);
				clear(boughtPrice);
				clear(availBought);
				foreach bName, bQty in epochBought availBought[bName] = bQty;
				continue;
			}
			if (task != "") {
				SmmRawMeatSummary meat = smmDailyMetricsParseRawMeat(segment.to_string());
				seg.rawMeat = meat.totalRawMeat;
				seg.turns = meat.totalEncounterTurns;
				seg.barfTurns = meat.barfTurns;
				seg.barfMeat = meat.barfRawMeat;
				smmDCPnlAddSegment(out, task, taskOrder, epochBought, seg);
				task = "";
			}
			continue;
		}
		if (task == "") continue;
		segment.append(line);
		segment.append("\n");
		// A new encounter expires any unfulfilled purchase request before it, so a
		// failed or partial buy never charges undelivered units or absorbs later drops.
		if (create_matcher("^(\\[[0-9]+\\]|Encounter:)", line).find()) {
			clear(boughtQty);
			clear(boughtPrice);
			continue;
		}
		matcher buy = create_matcher("^buy ([0-9,]+) (.+?) for ([0-9,]+) each", line);
		if (buy.find()) {
			string bName = buy.group(2);
			boughtQty[bName] = smmDCPnlInt(buy.group(1));
			boughtPrice[bName] = smmDCPnlInt(buy.group(3));
			continue;
		}
		matcher used = create_matcher("^(use|eat|drink|chew|overdrink) ([0-9,]+) (.+?)\\s*$", line);
		if (used.find()) {
			clear(boughtQty);
			clear(boughtPrice);
			string name = used.group(3);
			int qty = smmDCPnlInt(used.group(2));
			int fromBought = min(qty, availBought[name]);
			if (fromBought > 0) {
				availBought[name] -= fromBought;
				if (availBought[name] == 0) remove availBought[name];
				seg.boughtUsed[name] += fromBought;
				qty -= fromBought;
			}
			int back = min(qty, seg.items[name]);
			if (back > 0) {
				seg.items[name] -= back;
				seg.itemCount -= back;
				if (seg.items[name] == 0) remove seg.items[name];
				qty -= back;
			}
			if (qty > 0) seg.usedOver[name] += qty;
			continue;
		}
		int [string] got;
		if (!smmDCPnlAcquire(line, got)) continue;
		foreach name, n in got {
			int delivered = min(n, boughtQty[name]);
			if (delivered > 0) {
				boughtQty[name] -= delivered;
				seg.spent += delivered * boughtPrice[name];
				availBought[name] += delivered;
				seg.boughtAdded[name] += delivered;
				if (boughtQty[name] == 0) { remove boughtQty[name]; remove boughtPrice[name]; }
			}
			int gain = n - delivered;
			if (gain <= 0 || (kSmmDCPnlReturns contains name)) continue;
			seg.items[name] += gain;
			seg.itemCount += gain;
		}
	}
	if (task != "") out[task].unfinished += 1;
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

// The labyrinth values a gem at 0.7 x its market price (smmDCLabyrinthRuleValue);
// garbo's items are priced at the market. The report shows garbo's items on the
// gems' basis as well, so the two sides can be compared (#433).
float kSmmDCPnlSaleBasis = 0.7;

// Whether the day has a rooms line (it sits after the two labyrinth lines).
boolean smmDCPnlHasRooms(SmmDCPnlLab lab) { return lab.fights > 0 || lab.freeKills > 0; }

// The report's lines; itemValues prices garbo's items and the pickaxe
// (missing = unvalued). itemSaleValues is the same items on the gems' basis;
// empty leaves that figure out.
string [int] smmDCPnlLines(string epoch, SmmDCPnlLab lab, float [string] gemValues, float floorValue,
		SmmDCPnlGarbo [string] garbo, float [string] itemValues, float [string] itemSaleValues, int made, int listed) {
	string [int] lines;
	lines[count(lines)] = "Crimbo P&L " + epoch;
	boolean pickaxeValued = itemValues contains kSmmDCPnlPickaxe;
	float pickaxeValue = pickaxeValued ? lab.pickaxes * itemValues[kSmmDCPnlPickaxe] : 0.0;
	// every labyrinth turn's value: pile and vein gems, and what the room fights gave
	// per turn on the gems' 0.7 x basis where a sale value is given (#433 pre-review)
	float pickaxeTurnValue = itemSaleValues contains kSmmDCPnlPickaxe ? lab.pickaxes * itemSaleValues[kSmmDCPnlPickaxe] : pickaxeValue;
	float perTurn = lab.turns > 0 ? (lab.value + lab.fightValue + pickaxeTurnValue) / lab.turns : 0.0; // room value is 0 on a day without room rows
	lines[count(lines)] = "labyrinth: " + lab.turns + " turns (" + lab.piles + " piles, " + lab.giants + " Giant Vein, " + lab.veins + " veins"
		+ (lab.fights > 0 ? ", " + lab.fights + " room fights" : "") + "), "
		+ lab.skips + " zero-turn pile visits" + (lab.veinSkips > 0 ? ", " + lab.veinSkips + " veins with nothing to mine" : "")
		+ "; gems " + smmDCPnlGemsText(lab.gems) + "; value " + round(lab.value)
		+ " at " + smmDCPnlPricesText(gemValues) + "; " + round(perTurn) + " a turn against the floor " + round(floorValue)
		+ " (" + lab.belowFloor + (lab.fights > 0 ? " pile and vein" : "") + " turns under it)";
	string ratio = lab.pileModel > 0.0 ? to_string(round(100.0 * lab.pileGems / lab.pileModel)) + "%" : "n/a";
	lines[count(lines)] = "realised against modelled: piles " + lab.pileGems + " of " + round(lab.pileModel) + " gems (" + ratio + ")"
		+ "; Giant Vein " + lab.giantGems + " (" + (lab.giants * round(smmDCLGiantVeinGems())) + " modelled)"
		+ "; veins " + lab.veinGems + " (" + (lab.veins > 0 ? to_string(round(10.0 * lab.veinGems / lab.veins) / 10.0) : "0") + " a vein)";
	if (smmDCPnlHasRooms(lab))
		lines[count(lines)] = "rooms: " + lab.fights + " fights" + (lab.freeKills > 0 ? " and " + lab.freeKills + " free kills" : "")
			+ "; Meat and items worth " + round(lab.fightValue) + " (Meat " + lab.fightMeat + ") against " + round(lab.fightModel) + " modelled"
			+ "; " + lab.pickaxes + " " + kSmmDCPnlPickaxe + (lab.pickaxes == 1 ? "" : "s")
			+ (lab.pickaxes > 0 ? (pickaxeValued ? " worth " + round(pickaxeValue) : " (unvalued)") : "");
	// garbo and garbo.final first, then any other task that ran garbo
	// (diet.finish's spend-down).
	string [int] tasks;
	foreach task in $strings[garbo, garbo.final] if (garbo contains task) tasks[count(tasks)] = task;
	foreach task in garbo if (task != "garbo" && task != "garbo.final") tasks[count(tasks)] = task;
	foreach ti, task in tasks {
		SmmDCPnlGarbo g = garbo[task];
		float itemsValue = 0.0;
		int unvalued = 0;
		foreach name, n in g.items {
			if (itemValues contains name) itemsValue += n * itemValues[name];
			else unvalued += n;
		}
		// the same items on the labyrinth gems' basis (an item with no figure there keeps its own)
		float itemsSale = 0.0;
		foreach name, n in g.items {
			if (itemSaleValues contains name) itemsSale += n * itemSaleValues[name];
			else if (itemValues contains name) itemsSale += n * itemValues[name];
		}
		boolean showSale = count(itemSaleValues) > 0 && g.itemCount > unvalued;
		lines[count(lines)] = task + ": raw Meat " + g.rawMeat + " over " + g.turns + " encounter turns (Barf " + g.barfTurns
			+ " turns, " + g.barfMeat + " Meat; other " + (g.turns - g.barfTurns) + " turns, " + (g.rawMeat - g.barfMeat) + " Meat); items " + g.itemCount
			+ " worth " + round(itemsValue) + (unvalued > 0 ? " (" + unvalued + " unvalued)" : "") + "; bought " + g.spent
			+ "; net " + round(g.rawMeat + itemsValue - g.spent)
			+ (showSale ? " (items " + round(itemsSale) + " and net " + round(g.rawMeat + itemsSale - g.spent) + " on the gems' " + kSmmDCPnlSaleBasis + " x basis)" : "")
			+ (g.unfinished > 0 ? " (" + g.unfinished + " unfinished segment" + (g.unfinished == 1 ? "" : "s") + " left out)" : "");
	}
	lines[count(lines)] = "store: made " + made + " items at A Demonic Store, listed " + listed + " copies";
	return lines;
}
string [int] smmDCPnlLines(string epoch, SmmDCPnlLab lab, float [string] gemValues, float floorValue,
		SmmDCPnlGarbo [string] garbo, float [string] itemValues, int made, int listed) {
	float [string] noSaleValues;
	return smmDCPnlLines(epoch, lab, gemValues, floorValue, garbo, itemValues, noSaleValues, made, listed);
}

// An item's value from cached prices only: the market price, never under
// autosell; 0 when it has neither. saleBasis scales the market price.
float smmDCPnlCachedValue(int market, int autosell, float saleBasis) {
	return max(saleBasis * max(0, market), max(0, autosell).to_float());
}

// ---------------------------------------------------------------------------
// The report (close.report), read-only: cached prices, the turns file, the
// session log and today's counters.

// What the shop tasks made today, from their journal NOTEs: "made N X ..."
// and "crafted X ..." (the 100-gem crafts and the familiar shackle do not
// update the made counter).
int smmDCPnlMadeFrom(SmmDLine [int] journal, string epoch) {
	int n = 0;
	foreach seq, line in journal {
		if (line.epoch != epoch || line.event != "NOTE" || !line.task.starts_with("crimbo.shop")) continue;
		matcher made = create_matcher("^made ([0-9,]+) ", line.note);
		if (made.find()) n += smmDCPnlInt(made.group(1));
		else if (line.note.starts_with("crafted ")) n += 1;
	}
	return n;
}

int smmDCPnlCounter(string prefix) {
	int n = 0;
	foreach i, name in smmDCItemNames() {
		item it = smmDCItem(name);
		if (it != $item[none]) n += max(0, smmDGet(prefix + it.to_int()).to_int());
	}
	return n;
}

// Print the Crimbo P&L only on days with Crimbo activity (labyrinth turns, an
// active live map, or store/shop actions), never on ordinary post-event days
// where only garbo ran.
boolean smmDCPnlShouldReport(boolean labDay, boolean liveMap, int made, int listed) {
	return labDay || liveMap || made > 0 || listed > 0;
}

void smmDCPnlReport(string sessionLog) {
	string epoch = smmDEpoch();
	smmDJournalLoad();
	smmDCLLogRead = false;
	smmDCLReadLog();
	boolean labDay = false;
	foreach key in smmDCLLog if (key.starts_with(epoch + "|")) { labDay = true; break; }
	int made = smmDCPnlMadeFrom(smmDJournal, epoch);
	int listed = smmDCPnlCounter("_smm.daily.crimboListed.");
	if (!smmDCPnlShouldReport(labDay, smmDCLHasLiveMap(), made, listed)) return;
	SmmDCPnlGarbo [string] garbo = smmDCPnlGarboFrom(sessionLog, epoch);
	float [string] gemValues;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] gemValues[elem] = smmDCLGemValueCachedOnly(elem);
	float floorValue = max(smmDSettingInt("crimboStopValue"), smmDCEffectiveTurnValue()).to_float();
	SmmDCPnlLab lab = smmDCPnlLabFrom(smmDCLLog, epoch, gemValues, floorValue);
	float [string] itemValues;
	float [string] itemSaleValues;
	boolean [string] names;
	foreach task, g in garbo foreach name in g.items names[name] = true;
	if (lab.pickaxes > 0) names[kSmmDCPnlPickaxe] = true; // dropped in a room fight
	foreach name in names {
		item it = name == kSmmDCPnlPickaxe ? smmDCItem(name) : name.to_item();
		if (it == $item[none] || it.name.to_lower_case() != name.to_lower_case()) continue;
		int market = it.tradeable ? historical_price(it) : 0;
		float value = smmDCPnlCachedValue(market, autosell_price(it), 1.0);
		if (value <= 0.0) continue; // no price: reported as unvalued, never as 0
		itemValues[name] = value;
		itemSaleValues[name] = smmDCPnlCachedValue(market, autosell_price(it), kSmmDCPnlSaleBasis);
	}
	string [int] lines = smmDCPnlLines(epoch, lab, gemValues, floorValue, garbo, itemValues, itemSaleValues,
		made, listed);
	print("smmDaily: Crimbo P&L (realised: the turns file, garbo's session-log segments, cached prices):", "blue");
	foreach i, line in lines if (i > 0) print("&nbsp;&nbsp;" + line);
	smmDLog("close.report", "NOTE", lines[1] + " | " + lines[2] + (smmDCPnlHasRooms(lab) ? " | " + lines[3] : ""));
}
