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
// - what crimbo.shop and crimbo.store.lab made and crimbo.store listed today.
// The pure parts take their inputs as arguments and are tested offline
// (tests/ash/smmDailyCrimboPnlTest.ash). The report reads only cached prices,
// apart from the approved sinks' values (see smmDCPnlReport).
//
// The floor is O when the turn split is on and solved today (smmDCLFloorNow),
// else max(crimboStopValue, effective turn value). Lane B's telemetry adds
// (#392, #395): P(e) at the close, with the Museum need (c) and the approved
// sinks' remaining capacity (b); the gems sold (the income report's shop
// books); garbo.final's and diet.finish's turn split against their
// spend-down / Barf / other garbo turns and garbo's value against n x VOA +
// the assumed extras.

import <smmDailyMetrics.ash>
import <smmDailyIncome.ash>
import <smmDailyCrimboLabyrinth.ash>

record SmmDCPnlLab {
	int turns;            // labyrinth turns realised: piles, Giant Veins, veins, room fights
	int piles;
	int giants;
	int veins;
	int skips;            // pile visits that spent no turn
	int veinSkips;        // veins with nothing to mine (no turn; not a pile visit)
	int fights;           // room fights, including zero-turn wins
	int unobserved;
	int unresolved;
	int setupTurns;
	int adventures;
	int [string] freeGems;
	int freeKills;        // free-kill rows, no turn
	int paidKills;        // free-kill rows that did spend a turn (#766): paid victories
	int fightMeat;        // Meat gained in them all (part of fightValue)
	float fightValue;     // their Meat and items as the run valued them (realizedValue; pickaxes apart)
	float fightModel;     // what the run expected of them (expectedEV, the same basis: not the EV that chose the room)
	float freeValue;      // the part of both from fights that spent no turn
	float freeModel;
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
	int spent;            // Meat on the segment's "buy" lines (finished mall purchases)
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

SmmDCPnlLab smmDCPnlLabFrom(SmmDCLTurn [string] log, string epoch, float [string] gemValues, float floorValue, int [string] observed) {
	SmmDCPnlLab lab;
	string prefix = epoch + "|";
	foreach key, t in log {
		if (!key.starts_with(prefix)) continue;
		boolean measured = observed contains key;
		int paid = measured ? observed[key] : (t.kind == "fight" || t.kind == "pile" || t.kind == "vein" ? 1 : 0);
		if (!measured && t.kind != "dead") lab.unobserved += 1;
		if (measured && (t.outcome == "failed" || t.outcome == "unsafe" || t.outcome == "unknown" || t.outcome == "")) lab.unresolved += 1;
		lab.turns += paid;
		if (t.kind == "tub" || t.kind == "banish" || t.kind == "tower" || t.kind == "failed") lab.setupTurns += paid;
		if (t.kind == "skip") {
			// a vein with nothing to mine is written as a skip too; it is no pile visit (#433)
			if (t.poiType == "vein") lab.veinSkips += 1;
			else lab.skips += 1;
			continue;
		}
		if (t.kind == "fight" || t.kind == "freekill") {
			// room fights (#433): the run's own figures for the fight, so both
			// sides of "realised against modelled" are on one basis
			if (t.kind == "fight") lab.fights += 1;
			else if (paid > 0) lab.paidKills += 1;
			else lab.freeKills += 1;
			if (paid == 0) {
				foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze]
					lab.freeGems[elem] += smmDCPnlItemCount(t.items, smmDCLElementGem(elem));
				lab.freeValue += t.realizedValue;
				lab.freeModel += t.expectedEV;
			}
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
		lab.value += rowValue;
		if (rowValue < floorValue) lab.belowFloor += 1;
		if (t.kind == "vein") { lab.veins += 1; lab.veinGems += gems; continue; }
		if (t.poiType == "giant" || (t.poiType == "" && gems > 102)) { lab.giants += 1; lab.giantGems += gems; continue; }
		lab.piles += 1;
		lab.pileGems += gems;
		float dist = t.distance > 0 ? t.distance : smmDCPnlDistance(t.pos);
		lab.pileModel += t.yieldHalf > 0 ? 2.0 * t.yieldHalf : smmDCLPileGems(t.pos, dist);
	}
	return lab;
}

SmmDCPnlLab smmDCPnlLabFrom(SmmDCLTurn [string] log, string epoch, float [string] gemValues, float floorValue) {
	int [string] legacy;
	return smmDCPnlLabFrom(log, epoch, gemValues, floorValue, legacy);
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
// open segment. A "buy N X for P each from ..." line is KoLmafia's record
// of a finished mall purchase (MallPurchaseRequest writes it with the quantity
// acquired; a request that bought nothing writes none, and no "You acquire"
// follows it: none of the 868 buys in the 23 Dec session log has one), so it
// is spend at once and N bought copies on hand. A "You acquire X" straight
// after it, before the next encounter or use, repeats that delivery and is no
// gain; other acquisitions, before or after, are gains. A "use/eat/drink/chew N X" takes back what the segment gained of X
// before it (an item acquired and consumed is no gain); it never charges
// stock held before the segment (reusable IoTMs are "used" every day).
SmmDCPnlGarbo [string] smmDCPnlGarboFrom(string sessionLog, string epoch) {
	SmmDCPnlGarbo [string] out;
	if (sessionLog == "" || epoch == "") return out;
	string task = "";
	string segmentId = "";
	buffer segment;
	SmmDCPnlGarbo seg;
	int [string] boughtEcho;  // bought copies a "You acquire" straight after the buy repeats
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
				clear(boughtEcho);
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
		// A new encounter ends what a buy's echo may cover, so a later drop is a gain.
		if (create_matcher("^(\\[[0-9]+\\]|Encounter:)", line).find()) {
			clear(boughtEcho);
			continue;
		}
		matcher buy = create_matcher("^buy ([0-9,]+) (.+?) for ([0-9,]+) each", line);
		if (buy.find()) {
			string bName = buy.group(2);
			int bQty = smmDCPnlInt(buy.group(1));
			seg.spent += bQty * smmDCPnlInt(buy.group(3));
			availBought[bName] += bQty;
			seg.boughtAdded[bName] += bQty;
			boughtEcho[bName] += bQty; // a purchase split over shops may echo as one line
			continue;
		}
		matcher used = create_matcher("^(use|eat|drink|chew|overdrink) ([0-9,]+) (.+?)\\s*$", line);
		if (used.find()) {
			clear(boughtEcho);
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
			int echo = min(n, boughtEcho[name]);
			if (echo > 0) {
				boughtEcho[name] -= echo;
				if (boughtEcho[name] == 0) remove boughtEcho[name];
			}
			int gain = n - echo;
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
boolean smmDCPnlHasRooms(SmmDCPnlLab lab) { return lab.fights > 0 || lab.freeKills > 0 || lab.paidKills > 0; }

string smmDCPnlPaidKillsText(int n) { return n > 0 ? ", " + n + (n == 1 ? " paid victory" : " paid victories") : ""; }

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
		+ (lab.fights > 0 ? ", " + lab.fights + " room fights" : "") + smmDCPnlPaidKillsText(lab.paidKills) + "), "
		+ lab.skips + " zero-turn pile visits" + (lab.veinSkips > 0 ? ", " + lab.veinSkips + " veins with nothing to mine" : "")
		+ "; gems " + smmDCPnlGemsText(lab.gems) + "; value " + round(lab.value)
		+ " at " + smmDCPnlPricesText(gemValues) + "; " + round(perTurn) + " a turn against the floor " + round(floorValue)
		+ " (" + lab.belowFloor + (lab.fights + lab.paidKills > 0 ? " pile and vein" : "") + " turns under it)";
	string ratio = lab.pileModel > 0.0 ? to_string(round(100.0 * lab.pileGems / lab.pileModel)) + "%" : "n/a";
	lines[count(lines)] = "realised against modelled: piles " + lab.pileGems + " of " + round(lab.pileModel) + " gems (" + ratio + ")"
		+ "; Giant Vein " + lab.giantGems + " (" + (lab.giants * round(smmDCLGiantVeinGems())) + " modelled)"
		+ "; veins " + lab.veinGems + " (" + (lab.veins > 0 ? to_string(round(10.0 * lab.veinGems / lab.veins) / 10.0) : "0") + " a vein)";
	if (smmDCPnlHasRooms(lab))
		lines[count(lines)] = "rooms: " + lab.fights + " fights" + (lab.freeKills > 0 ? " and " + lab.freeKills + " free kills" : "") + smmDCPnlPaidKillsText(lab.paidKills)
			+ "; Meat and items worth " + round(lab.fightValue) + " (Meat " + lab.fightMeat + ") against " + round(lab.fightModel) + " modelled"
			+ (lab.paidKills > 0 ? " (without a turn " + round(lab.freeValue) + " against " + round(lab.freeModel)
				+ ", paid " + round(lab.fightValue - lab.freeValue) + " against " + round(lab.fightModel - lab.freeModel) + ")" : "")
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

// ---------------------------------------------------------------------------
// Lane B's telemetry in the P&L (#393, after #392/#395): gems sold, the day's
// gems at full P(e) with the remaining sink capacity, and the garbo.final /
// diet.finish turn split against what the task realised.

record SmmDCPnlGemSales {
	boolean known;        // an opening shop book to count from
	boolean complete;     // smmIncomeShopDiff found nothing missing
	int [string] copies;  // element -> gems sold since the opening
	int [string] meat;    // element -> Meat they sold for
};

// The day's Hell gem sales: the shop-log rows new since the opening book,
// counted the way smmIncomeShopDiff counts proceeds (rows older than the
// opening's newest row are left out).
SmmDCPnlGemSales smmDCPnlGemSalesFrom(boolean known, SmmIncomeShopBook before, SmmIncomeShopBook after) {
	SmmDCPnlGemSales sales;
	if (!known) return sales;
	SmmIncomeShopDelta delta = smmIncomeShopDiff(before, after);
	sales.known = delta.available;
	sales.complete = delta.complete;
	if (!delta.available) return sales;
	int boundary = before.newest == "" ? 0 : before.newest.split_string("\\|")[0].to_int();
	foreach key, n in after.copies {
		int fresh = max(0, n - before.copies[key]);
		if (fresh == 0) continue;
		string [int] f = key.split_string("\\|");
		if (count(f) != 4 || f[0].to_int() < boundary) continue;
		string elem = smmDCLGemNameToElement(url_decode(f[2]));
		if (elem == "") continue;
		sales.copies[elem] += fresh * f[1].to_int();
		sales.meat[elem] += fresh * f[3].to_int();
	}
	return sales;
}

string smmDCPnlGemSalesLine(SmmDCPnlGemSales sales, float [string] gemValues) {
	if (!sales.known) return "gems sold: unknown (no usable opening shop book)";
	buffer out;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] {
		if (sales.copies[elem] <= 0) continue;
		if (length(out) > 0) out.append(", ");
		out.append(elem + " " + sales.copies[elem] + " for " + sales.meat[elem] + " Meat ("
			+ round(sales.meat[elem].to_float() / sales.copies[elem]) + " a gem against " + round(gemValues[elem]) + " at (a))");
	}
	return "gems sold: " + (length(out) > 0 ? out.to_string() : "none") + (sales.complete ? "" : " (the shop log may be missing rows)");
}

// P(e) at the close: per element the ask (a), the Museum's missing copies at
// their replacement (c) and each approved sink's capacity and value (b). The
// day's gems are valued with smmDCSGemBatchSegFrom: the Museum's copies first,
// then the sinks in order, the rest at the ask. The need and capacity are the
// close's, so this is the day's gems at the P(e) the next solve starts from.
record SmmDCPnlPe {
	int [string] need;
	float [string] replacement;
	int [string, int] sinkCap;
	float [string, int] sinkVal;
};

int smmDCPnlSinkCapacity(SmmDCPnlPe pe, string elem) {
	int n = 0;
	if (pe.sinkCap contains elem) foreach i, c in pe.sinkCap[elem] n += max(0, c);
	return n;
}

float smmDCPnlFullValue(SmmDCPnlPe pe, string elem, int gems, float ask) {
	int [int] cap = smmDCSSegCapOf(pe.sinkCap, elem);
	float [int] val;
	if (pe.sinkVal contains elem) foreach i, v in pe.sinkVal[elem] val[i] = v;
	float repl = (pe.replacement contains elem) ? pe.replacement[elem] : 0.0;
	return smmDCSGemBatchSegFrom(gems, (pe.need contains elem) ? pe.need[elem] : 0, repl, cap, val, ask);
}

string smmDCPnlPeLine(SmmDCPnlLab lab, float [string] gemValues, SmmDCPnlPe pe) {
	buffer parts;
	float full = 0.0;
	foreach elem in $strings[physical, hot, cold, stench, spooky, sleaze] {
		int need = (pe.need contains elem) ? max(0, pe.need[elem]) : 0;
		int cap = smmDCPnlSinkCapacity(pe, elem);
		full += smmDCPnlFullValue(pe, elem, lab.gems[elem], gemValues[elem]);
		if (need <= 0 && cap <= 0) continue;
		if (length(parts) > 0) parts.append("; ");
		parts.append(elem + ":");
		if (need > 0) parts.append(" Museum needs " + need + " at " + round(max(gemValues[elem], (pe.replacement contains elem) ? pe.replacement[elem] : 0.0)) + " (c)");
		if (cap > 0) {
			if (need > 0) parts.append(",");
			parts.append(" sink capacity " + cap);
			buffer vals;
			foreach i, c in pe.sinkCap[elem] {
				if (c <= 0) continue;
				if (length(vals) > 0) vals.append("/");
				vals.append(round((pe.sinkVal contains elem) && (pe.sinkVal[elem] contains i) ? pe.sinkVal[elem, i] : 0.0).to_string());
			}
			if (length(vals) > 0) parts.append(" at " + vals.to_string() + " (b)");
		}
	}
	return "P(e): the day's gems worth " + round(full) + " at full P(e) against " + round(lab.value) + " at (a)"
		+ "; " + (length(parts) > 0 ? parts.to_string() : "no Museum need or sink capacity left, so P(e) is (a)");
}

// A turn split as the journal shows it: the first "turn split (<phase>)" NOTE
// of the task (its decision; later ones are re-solves during the spend-down),
// its "split: ..." outcome NOTE, the turns the task spent between its BEGIN and
// END, and the labyrinth turns its spend-down took (the rise in the running
// "labyrinth turns today" count across its own NOTEs).
record SmmDCPnlSplit {
	boolean solved;
	int solves;
	int turns;        // T
	int k;            // to the labyrinth
	int outside;      // O
	int voa;
	int ticket;
	int extras;       // assumed
	int objective;
	int bones;        // the bone term the split assumed for garbo's T - k turns (#526); -1 on a line from before P6
	string rate;      // r as the line printed it
	string outcome;   // the task's last "split: ..." NOTE, without the prefix
	int taskTurns;    // spent inside the task
	int labTurns;     // of which the labyrinth's spend-down
};

SmmDCPnlSplit smmDCPnlSplitFrom(SmmDLine [int] journal, string epoch, string task) {
	SmmDCPnlSplit sp;
	sp.bones = -1;
	int open = -1;
	int labSeen = -1;
	foreach seq, line in journal {
		if (line.epoch != epoch) continue;
		if (line.event == "NOTE") {
			matcher lt = create_matcher("^labyrinth turns today: ([0-9]+)", line.note);
			if (lt.find()) {
				int now = lt.group(1).to_int();
				if (line.task == task) sp.labTurns += max(0, now - max(0, labSeen));
				labSeen = max(labSeen, now);
				continue;
			}
		}
		if (line.task != task) continue;
		if (line.event == "BEGIN") { open = line.turns; continue; }
		if (line.event == "END" || line.event == "DONE" || line.event == "FAIL" || line.event == "STOP") {
			if (open >= 0) sp.taskTurns += max(0, line.turns - open);
			open = -1;
			continue;
		}
		if (line.event != "NOTE") continue;
		matcher m = create_matcher("^turn split \\([^)]*\\): T=([0-9]+) k=([0-9]+) O=(-?[0-9]+) .*VOA=(-?[0-9]+) ticket=(-?[0-9]+) extras=(-?[0-9]+) obj=(-?[0-9]+)", line.note);
		if (m.find()) {
			sp.solves += 1;
			if (sp.solved) continue;
			sp.solved = true;
			sp.turns = m.group(1).to_int();
			sp.k = m.group(2).to_int();
			sp.outside = m.group(3).to_int();
			sp.voa = m.group(4).to_int();
			sp.ticket = m.group(5).to_int();
			sp.extras = m.group(6).to_int();
			sp.objective = m.group(7).to_int();
			matcher bm = create_matcher(" r=([0-9.]+) .* bones=([0-9]+) ", line.note);
			if (bm.find()) { sp.rate = bm.group(1); sp.bones = bm.group(2).to_int(); }
			continue;
		}
		if (line.note.starts_with("split: ")) sp.outcome = line.note.substring(7);
	}
	return sp;
}

// garbo's net for a task: raw Meat plus its items, on the gems' sale basis
// where a sale value is given (else the market), less what it bought.
float smmDCPnlGarboNet(SmmDCPnlGarbo g, float [string] itemValues, float [string] itemSaleValues) {
	float items = 0.0;
	foreach name, n in g.items {
		if (itemSaleValues contains name) items += n * itemSaleValues[name];
		else if (itemValues contains name) items += n * itemValues[name];
	}
	return g.rawMeat + items - g.spent;
}

// garbo.final's (or diet.finish's) turns: spend-down / Barf / extras, and
// garbo's value against n x VOA + e(n) - the ticket (plan 5.3, v5 5.3 and
// Acceptance 4), e(n) being the assumed extras, linear from 0 at n = 0 to all
// of them at n >= 10 (the Definitions' G(n), #526). garbo's net already takes
// off what it bought, a Dinsey ticket included, so the extras realised are
// net - n x VOA + the ticket. The bone term the split assumed is shown beside
// it and left out of the comparison: knucklebones are not sold.
string smmDCPnlSplitLine(string task, SmmDCPnlSplit sp, boolean ranGarbo, SmmDCPnlGarbo g, float [string] itemValues, float [string] itemSaleValues) {
	string out = task + " split: ";
	if (sp.solved) out += "solved T " + sp.turns + ", k " + sp.k + " to the labyrinth and " + (sp.turns - sp.k) + " to garbo at O " + sp.outside
		+ " (VOA " + sp.voa + ", extras " + sp.extras + " assumed, ticket " + (sp.ticket >= 1000000000 ? "unpriced" : sp.ticket.to_string())
		+ (sp.bones >= 0 ? ", bone term " + sp.bones + " at r " + sp.rate : "")
		+ (sp.solves > 1 ? "; " + (sp.solves - 1) + " re-solve" + (sp.solves == 2 ? "" : "s") : "") + ")";
	else out += "no solve logged";
	int garboTurns = ranGarbo ? g.turns : 0;
	out += "; realised " + sp.taskTurns + " turns in the task: spend-down " + sp.labTurns + ", Barf " + (ranGarbo ? g.barfTurns : 0)
		+ ", other garbo " + (ranGarbo ? g.turns - g.barfTurns : 0);
	if (ranGarbo && sp.solved && garboTurns > 0) {
		float net = smmDCPnlGarboNet(g, itemValues, itemSaleValues);
		int ticket = (sp.ticket > 0 && sp.ticket < 1000000000) ? sp.ticket : 0;
		int extrasAt = round(smmDCSExtrasAtFrom(garboTurns, sp.extras, kSmmDCSExtrasRampTurns));
		out += "; garbo's net " + round(net) + " against " + garboTurns + " x VOA + " + (garboTurns >= kSmmDCSExtrasRampTurns ? "extras" : "e(" + garboTurns + ") " + extrasAt)
			+ (ticket > 0 ? " - ticket" : "") + " = " + (garboTurns * sp.voa + extrasAt - ticket) + ", so extras realised " + round(net - garboTurns * sp.voa + ticket);
	}
	if (sp.outcome != "") out += "; " + sp.outcome;
	return out;
}

// Everything lane B's telemetry adds to the report; empty leaves it out.
record SmmDCPnlExtra {
	boolean show;
	SmmDCPnlGemSales sales;
	SmmDCPnlPe pe;
	SmmDCPnlSplit [string] splits; // task -> its split
};

string [int] smmDCPnlLines(string epoch, SmmDCPnlLab lab, float [string] gemValues, float floorValue,
		SmmDCPnlGarbo [string] garbo, float [string] itemValues, float [string] itemSaleValues, int made, int listed, SmmDCPnlExtra extra) {
	string [int] base = smmDCPnlLines(epoch, lab, gemValues, floorValue, garbo, itemValues, itemSaleValues, made, listed);
	if (!extra.show) return base;
	string [int] lines;
	// The two labyrinth lines and the rooms line keep their places (close.report's NOTE reads them).
	int keep = smmDCPnlHasRooms(lab) ? 4 : 3;
	foreach i, line in base {
		if (i == count(base) - 1) break; // the store line goes last, with the gems sold
		lines[count(lines)] = line;
		if (i == keep - 1) lines[count(lines)] = smmDCPnlPeLine(lab, gemValues, extra.pe);
	}
	foreach task in $strings[garbo.final, diet.finish] {
		if (!(extra.splits contains task)) continue;
		SmmDCPnlSplit sp = extra.splits[task];
		if (!sp.solved && sp.outcome == "") continue;
		SmmDCPnlGarbo g;
		if (garbo contains task) g = garbo[task];
		lines[count(lines)] = smmDCPnlSplitLine(task, sp, garbo contains task, g, itemValues, itemSaleValues);
	}
	lines[count(lines)] = base[count(base) - 1];
	lines[count(lines)] = smmDCPnlGemSalesLine(extra.sales, gemValues);
	return lines;
}

// The pickaxe's cached mall price can be Uncle P's own (#576), so it is the
// players' price last searched today; 0 (unvalued) when none was.
int smmDCPnlMarketFrom(string name, int cachedMall, int pickaxeMall) {
	return max(0, name == kSmmDCPnlPickaxe ? pickaxeMall : cachedMall);
}
// An item's value from cached prices only: the market price, never under
// autosell; 0 when it has neither. saleBasis scales the market price.
float smmDCPnlCachedValue(int market, int autosell, float saleBasis) {
	return max(saleBasis * max(0, market), max(0, autosell).to_float());
}

// ---------------------------------------------------------------------------
// The report (close.report), read-only: cached prices, the turns file, the
// session log and today's counters.

// What the shop tasks and the post-labyrinth pass (crimbo.store.lab, #691)
// made today, from their journal NOTEs: "made N X ..."
// and "crafted X ..." (the 100-gem crafts and the familiar shackle do not
// update the made counter). Gem-to-pickaxe crafts are tracked in the pickaxe
// ledger's own P&L and excluded here so they are never double-counted.
int smmDCPnlMadeFrom(SmmDLine [int] journal, string epoch) {
	int n = 0;
	foreach seq, line in journal {
		if (line.epoch != epoch || line.event != "NOTE") continue;
		if (!line.task.starts_with("crimbo.shop") && line.task != "crimbo.store.lab") continue;
		if (line.note.contains_text("Crimbonium pickaxe from 1000 ")) continue;
		matcher made = create_matcher("^made ([0-9,]+) ", line.note);
		if (made.find()) n += smmDCPnlInt(made.group(1));
		else if (line.note.starts_with("crafted ")) n += 1;
	}
	return n;
}

// Non-double-counting gem-pickaxe P&L note: mined gems are already valued once
// in the labyrinth line above; this note reports only gem-pickaxe conversion
// count and incremental economic uplift (proceeds minus forgone basis) without
// re-adding pickaxe proceeds onto mined-gem value.
string smmDCPnlGemPickaxeNoteFrom(string gemMadeRaw, string sold) {
	SmmPXGemMade made = smmPXParseGemMadeFrom(gemMadeRaw);
	int goneGem = smmPXField(sold, 5);
	int goneGemForgone = smmPXField(sold, 6);
	if (made.total <= 0 && goneGem <= 0) return "";
	int sales = smmPXField(sold, 0);
	int saleMeat = smmPXField(sold, 1);
	int gone = smmPXField(sold, 2);
	int goneAssumed = smmPXField(sold, 4);
	int heldLost = smmPXField(sold, 7);
	int uncertain = smmPXField(sold, 8);
	int gonePaid = max(0, gone - goneGem - goneAssumed);
	boolean exactGemOnly = (sales == gone && gonePaid == 0 && goneAssumed == 0 && heldLost == 0 && uncertain == 0 && goneGem > 0);
	return "gem-pickaxe (incremental over mined gems; no double-count): crafted " + made.total
		+ ", sold/left " + goneGem + " (forgone basis " + goneGemForgone + ")"
		+ (exactGemOnly ? ", realised uplift " + (saleMeat - goneGemForgone) + " Meat"
			: (goneGem > 0 ? ", proceeds reported in pickaxe ledger (mixed/uncertain pool)" : ""));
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
	// O when the turn split is on and solved today; else max(crimboStopValue, the turn value), as before
	float floorValue = smmDCLFloorNow();
	boolean verified = smmDCLLoadActions(false);
	SmmDCPnlLab lab = smmDCPnlLabFrom(smmDCLLog, epoch, gemValues, floorValue, smmDCLObservedTurns);
	foreach id, action in smmDCLActions
		if (id.starts_with(epoch + "|") && (smmDCLObservedTurns contains action.legacyKey)
			&& smmDCLRecoverFrom(id, action, smmDCLLog) == "ok") lab.adventures += action.adventures;
	string evidence = "Crimbo observations: " + lab.turns + " turns, " + lab.adventures + " observed adventures, "
		+ lab.setupTurns + " setup/tower/failed turns, " + lab.freeGems["physical"] + " free diamonds (outside pile and vein totals)";
	if (!verified || lab.unobserved > 0 || lab.unresolved > 0 || smmDCLActionId != "")
		evidence += ". INCOMPLETE, no model acceptance. Legacy/unlinked " + lab.unobserved + ", unresolved " + lab.unresolved + " " + smmDCLActionError;
	smmDLog("close.report", "NOTE", evidence);
	print(evidence);
	float [string] itemValues;
	float [string] itemSaleValues;
	boolean [string] names;
	foreach task, g in garbo foreach name in g.items names[name] = true;
	if (lab.pickaxes > 0) names[kSmmDCPnlPickaxe] = true; // dropped in a room fight
	foreach name in names {
		item it = name == kSmmDCPnlPickaxe ? smmDCItem(name) : name.to_item();
		if (it == $item[none] || it.name.to_lower_case() != name.to_lower_case()) continue;
		int market = it.tradeable ? smmDCPnlMarketFrom(name, historical_price(it), smmDGet(kSmmDCPickaxeMallKey).to_int()) : 0;
		float value = smmDCPnlCachedValue(market, autosell_price(it), 1.0);
		if (value <= 0.0) continue; // no price: reported as unvalued, never as 0
		itemValues[name] = value;
		itemSaleValues[name] = smmDCPnlCachedValue(market, autosell_price(it), kSmmDCPnlSaleBasis);
	}
	SmmDCPnlExtra extra;
	extra.show = true;
	extra.sales = smmDCPnlGemSalesFrom(smmIncomeLastBooks, smmIncomeLastBefore, smmIncomeLastAfter);
	foreach elem in gemValues {
		extra.pe.need[elem] = smmDCLMuseumNeedNow(elem);
		if (extra.pe.need[elem] > 0) extra.pe.replacement[elem] = smmDCLGemReplacementNow(elem, true);
	}
	// The approved sinks (none until Sacha approves one) are valued as the split
	// values them: Pricegun and the mall, memoised from the run where it made them.
	if (smmDSetting("crimboApprovedSinks") != "") smmDCLSinkMapsNow(gemValues, extra.pe.sinkCap, extra.pe.sinkVal, false);
	foreach task in $strings[garbo.final, diet.finish] extra.splits[task] = smmDCPnlSplitFrom(smmDJournal, epoch, task);
	string [int] lines = smmDCPnlLines(epoch, lab, gemValues, floorValue, garbo, itemValues, itemSaleValues,
		made, listed, extra);
	string gemPxNote = smmDCPnlGemPickaxeNoteFrom(smmDGet(kSmmPXGemMadeKey), smmDGet(kSmmPXSoldKey));
	if (gemPxNote != "") lines[count(lines)] = gemPxNote;
	print("smmDaily: Crimbo P&L (realised: the turns file, garbo's session-log segments, cached prices):", "blue");
	foreach i, line in lines if (i > 0) print("&nbsp;&nbsp;" + line);
	smmDLog("close.report", "NOTE", lines[1] + " | " + lines[2] + (smmDCPnlHasRooms(lab) ? " | " + lines[3] : ""));
}
