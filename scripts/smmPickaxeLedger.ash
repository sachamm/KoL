// The pickaxe ladder's own ledger (Crimbo 2026 plan v5 3.1, issue #473;
// extended in v6 PR 4a, issue #708): the pure arithmetic shared by
// smmSpend.ash, smmMuseumPolicy.ash, smmDailyCrimbo.ash,
// smmDailyCrimboClose.ash and smmDailyCrimboPickaxe.ash. Zero-import leaf,
// like smmPurchaseLog.ash, so every caller can import it with no cycle.
//
// A Crimbonium pickaxe bought at Uncle P's Antiques to sell again is stock,
// not spending: its cost comes back with the sale. So the ladder's buys are
// kept out of operating spend (smmPurchaseLog.ash) and the day's net is put
// right here: the cost of pickaxes bought today and still held or listed is
// added back, and the cost of pickaxes bought on an earlier day and sold today
// is taken off (only the margin is income). Gem-crafted pickaxes ("g") have
// 0 cash cost and track their incremental forgone opportunity value separately.

string kSmmPXLotsKey = "smm.crimbo.pickaxeLots";              // kept across days: unsold pickaxes, oldest first
string kSmmPXBoughtKey = "_smm.crimbo.pickaxeBought";         // cleared at rollover: paid Uncle P pickaxes bought today, "cost,cost"
string kSmmPXHeldKey = "smm.crimbo.pickaxeHeld";              // kept across days: how many of those lots are in inventory, not yet in the shop
string kSmmPXCarriedSoldKey = "_smm.crimbo.pickaxeCarriedSold"; // cleared at rollover: paid cost of earlier-day pickaxes that left stock today
string kSmmPXUnlistedKey = "smm.crimbo.pickaxeUnlisted";      // kept across days: pickaxes the ladder/gem-crafter owns and may list
string kSmmPXSoldKey = "_smm.crimbo.pickaxeSold";             // cleared at rollover: 9-field sales/departure summary
string kSmmPXSaleSeenKey = "smm.crimbo.pickaxeSaleSeen";      // kept across days: "stamp:count" of newest pickaxe sale counted
string kSmmPXLastSaleKey = "smm.crimbo.pickaxeLastSale";      // kept across days: Meat one pickaxe last sold for in the shop
string kSmmPXGemPendingKey = "smm.crimbo.gemPickaxePending";  // kept across days: 12-field crash-recovery quarantine marker
string kSmmPXGemMadeKey = "_smm.crimbo.gemPickaxeMade";       // cleared at rollover: canonical "total|sapphire:n,emerald:n,ruby:n,hematite:n,amethyst:n"
string kSmmPXGemUsedKey = "smm.crimbo.gemPickaxeUsed";       // player:yyyyMMdd:canonical counts, including confirmed manual uses
string kSmmPXGemStopKey = "_smm.crimbo.gemPickaxeStop";       // cleared at rollover: why gem-pickaxe crafting stopped today
string kSmmPXGemReportKey = "_smm.crimbo.gemPickaxeReport";   // cleared at rollover: last gem-pickaxe run report line
int kSmmPXAssumedCost = 1000000; // a pickaxe found in stock with no record: Uncle P's first price before discounts

// While the ladder is on (report or act) or holds stock, crimbo.store lists no
// pickaxe: a shop has one price for an item, so a drop listed at the store's own
// price would reprice the ladder's whole lot, and come back to the ladder as a
// pickaxe with no record. Drops then wait in inventory (pre-review, #473).
boolean smmPXLadderOwnsListing(string mode, string lots) {
	string m = mode.to_lower_case();
	return m == "report" || m == "act" || lots != "";
}

record SmmPXGemGate {
	boolean canCraft;
	boolean listManaged;
	boolean ownsListing;
	boolean reconcileOnly;
};

SmmPXGemGate smmPXGemGateFrom(string ladderMode, string gemMode, string lots) {
	SmmPXGemGate gate;
	string lm = ladderMode.to_lower_case();
	string gm = gemMode.to_lower_case();
	gate.canCraft = (gm == "act" && lm == "act");
	gate.listManaged = (lm == "act");
	gate.ownsListing = (lm == "report" || lm == "act" || lots != "");
	gate.reconcileOnly = !gate.listManaged && lots != "";
	return gate;
}

// ---------------------------------------------------------------------------
// Elemental gem helpers & ROW1794-1798 map (ROW1793 / Hell diamond excluded)

boolean smmPXValidElem(string elem) {
	return elem == "sapphire" || elem == "emerald" || elem == "ruby" || elem == "hematite" || elem == "amethyst";
}

string smmPXGemElemFrom(string gemName) {
	switch (gemName) {
		case "Hell sapphire": return "sapphire";
		case "Hell emerald": return "emerald";
		case "Hell ruby": return "ruby";
		case "Hell hematite": return "hematite";
		case "Hell amethyst": return "amethyst";
	}
	return "";
}

int [string] smmPXGemRowMap() {
	int [string] rows;
	rows["Hell sapphire"] = 1794;
	rows["Hell emerald"] = 1795;
	rows["Hell ruby"] = 1796;
	rows["Hell hematite"] = 1797;
	rows["Hell amethyst"] = 1798;
	return rows;
}

// ---------------------------------------------------------------------------
// Canonical gem-pickaxe daily counter:
// "total|sapphire:n,emerald:n,ruby:n,hematite:n,amethyst:n"

record SmmPXGemMade {
	boolean valid;
	int total;
	int [string] byElem;
};

SmmPXGemMade smmPXParseGemMadeFrom(string raw) {
	SmmPXGemMade made;
	made.byElem["sapphire"] = 0;
	made.byElem["emerald"] = 0;
	made.byElem["ruby"] = 0;
	made.byElem["hematite"] = 0;
	made.byElem["amethyst"] = 0;
	if (raw == "") {
		made.valid = true;
		return made;
	}
	matcher m = create_matcher("^([0-9]{1,9})\\|sapphire:([0-9]{1,9}),emerald:([0-9]{1,9}),ruby:([0-9]{1,9}),hematite:([0-9]{1,9}),amethyst:([0-9]{1,9})$", raw);
	if (!find(m)) return made;
	int total = group(m, 1).to_int();
	int sap = group(m, 2).to_int();
	int eme = group(m, 3).to_int();
	int rub = group(m, 4).to_int();
	int hem = group(m, 5).to_int();
	int ame = group(m, 6).to_int();
	if (total != sap + eme + rub + hem + ame) return made;
	made.total = total;
	made.byElem["sapphire"] = sap;
	made.byElem["emerald"] = eme;
	made.byElem["ruby"] = rub;
	made.byElem["hematite"] = hem;
	made.byElem["amethyst"] = ame;
	made.valid = true;
	return made;
}

string smmPXFormatGemMade(SmmPXGemMade made) {
	int sap = max(0, made.byElem["sapphire"]);
	int eme = max(0, made.byElem["emerald"]);
	int rub = max(0, made.byElem["ruby"]);
	int hem = max(0, made.byElem["hematite"]);
	int ame = max(0, made.byElem["amethyst"]);
	int total = sap + eme + rub + hem + ame;
	return total + "|sapphire:" + sap + ",emerald:" + eme + ",ruby:" + rub + ",hematite:" + hem + ",amethyst:" + ame;
}

string smmPXGemMadeIncrement(string raw, string elem) {
	if (!smmPXValidElem(elem)) return "";
	SmmPXGemMade made = smmPXParseGemMadeFrom(raw);
	if (!made.valid) return "";
	made.byElem[elem] += 1;
	made.total += 1;
	return smmPXFormatGemMade(made);
}

// The log and the script counter overlap. A trade line alone is written even
// for a refused exchange. Count only an adjacent debit/acquisition pair and
// merge per-color lower bounds, never turning a manual use into a sale lot.
record SmmPXGemHistory {
	SmmPXGemMade used;
	string block;
};

SmmPXGemHistory smmPXGemHistoryFrom(string dayKey, string saved, string madeRaw, string log, string player, string rollover) {
	SmmPXGemHistory h;
	h.used = smmPXParseGemMadeFrom(madeRaw);
	if (!h.used.valid) { h.block = "malformed gem craft counter"; return h; }
	if (!create_matcher("^[1-9][0-9]*:[0-9]{8}$", dayKey).find()) {
		h.block = "missing player or game date";
		return h;
	}
	if (saved != "") {
		matcher prior = create_matcher("^([1-9][0-9]*:[0-9]{8}):(.+)$", saved);
		if (!prior.find()) { h.block = "malformed exchange record"; return h; }
		if (prior.group(1) == dayKey) {
			SmmPXGemMade prev = smmPXParseGemMadeFrom(prior.group(2));
			if (!prev.valid) { h.block = "malformed exchange record"; return h; }
			foreach elem, n in prev.byElem h.used.byElem[elem] = max(n, h.used.byElem[elem]);
		}
	}
	// Today's player-specific file must include the start of this game day.
	// A partial file, cached snapshot or visible shop row cannot grant a slot.
	if (player == "" || !create_matcher("^[1-9][0-9]{9}$", rollover).find()
			|| !create_matcher("(?i)^\\s*Initializing session for \\Q" + player + "\\E\\.\\.\\.", log).find()
			|| !create_matcher("(?m)^Preference lastCounterDay changed from [0-9]+ to " + rollover + "\\s*$", log).find())
		h.block = "incomplete game-day session history";
	int [string] logged;
	matcher trades = create_matcher("(?im)^trade\\b[^\\r\\n]*Crimbonium pickaxe[^\\r\\n]*(?:\\r?\\nYou acquire[^\\r\\n]*)?", log);
	while (trades.find()) {
		matcher pair = create_matcher("(?i)^trade (?:1000|1,000) Hell ((?:sapphire|emerald|hematite|amethyst)s?|ruby|rubies) for 1 Crimbonium pickaxe\\r?\\nYou acquire an item: Crimbonium pickaxe\\s*$", trades.group(0));
		if (!pair.find()) { h.block = "unconfirmed gem exchange in session log"; continue; }
		string elem = pair.group(1).to_lower_case();
		if (elem.ends_with("s")) elem = elem == "rubies" ? "ruby" : elem.substring(0, elem.length() - 1);
		logged[elem] += 1;
	}
	h.used.total = 0;
	foreach elem, n in h.used.byElem {
		h.used.byElem[elem] = max(n, logged[elem]);
		h.used.total += h.used.byElem[elem];
	}
	return h;
}

// ---------------------------------------------------------------------------
// Pending quarantine record (12 pipe-separated fields):
// epoch|rowId|gemName|elem|forgone|beforePick|beforeGem|beforeMeat|prevLotsEnc|prevHeld|prevUnlisted|prevMadeEnc
// prevLotsEnc and prevMadeEnc replace '|' with ';' so no delimiter collision occurs.

string smmPXGemPendingFormat(string epoch, int rowId, string gemName, string elem, int forgone, int beforePick, int beforeGem, int beforeMeat, string prevLots, int prevHeld, int prevUnlisted, string prevMade) {
	string cleanEpoch = epoch.replace_string("|", "_");
	string cleanGem = gemName.replace_string("|", "_");
	string cleanElem = elem.replace_string("|", "_");
	string prevLotsEnc = prevLots.replace_string("|", ";");
	string prevMadeEnc = prevMade.replace_string("|", ";");
	return cleanEpoch + "|" + rowId + "|" + cleanGem + "|" + cleanElem + "|" + max(0, forgone)
		+ "|" + max(0, beforePick) + "|" + max(0, beforeGem) + "|" + max(0, beforeMeat)
		+ "|" + prevLotsEnc + "|" + max(0, prevHeld) + "|" + max(0, prevUnlisted) + "|" + prevMadeEnc;
}

string smmPXGemPendingGemFrom(string pending) {
	if (pending == "") return "";
	string [int] parts = split_string(pending + "|_", "\\|");
	return count(parts) >= 4 ? parts[2] : "";
}

boolean smmPXGemPendingBlocksItem(string pending, string itemName) {
	if (pending == "" || itemName == "") return false;
	string lower = itemName.to_lower_case();
	if (lower == "crimbonium pickaxe") return true;
	string pg = smmPXGemPendingGemFrom(pending).to_lower_case();
	return pg != "" && lower == pg;
}

record SmmPXGemPendingReconcile {
	boolean valid;
	boolean sameEpoch;
	string epoch;
	int rowId;
	string gemName;
	string elem;
	int forgone;
	int pickDelta;
	int gemDelta;
	boolean lotsApplied;
	boolean heldApplied;
	boolean unlistedApplied;
	boolean madeApplied;
	boolean updateMade;
	string targetLots;
	int targetHeld;
	int targetUnlisted;
	string targetMade;
	string status;  // "committed", "partial-commit", "craft-succeeded", "no-op", "rollover-unknown", "unexpected-delta", "malformed"
	string summary;
};

int smmPXCountPipeToken(string text, string token) {
	if (text == "" || token == "") return 0;
	int n = 0;
	foreach i, part in split_string(text, "\\|")
		if (part == token) n += 1;
	return n;
}

SmmPXGemPendingReconcile smmPXGemPendingReconcileFrom(string pending, string currentEpoch, string curLots, int curHeld, int curUnlisted, string curMade, int curPickInv, int curGemInv) {
	SmmPXGemPendingReconcile rec;
	if (pending == "") {
		rec.status = "malformed";
		rec.summary = "pending record is empty";
		return rec;
	}
	string [int] parts = split_string(pending + "|_", "\\|");
	if (count(parts) != 13) {
		rec.status = "malformed";
		rec.summary = "pending record does not have 12 fields";
		return rec;
	}
	string epoch = parts[0];
	string rowText = parts[1];
	string gemName = parts[2];
	string elem = parts[3];
	string forgoneText = parts[4];
	string beforePickText = parts[5];
	string beforeGemText = parts[6];
	string beforeMeatText = parts[7];
	string prevLots = parts[8].replace_string(";", "|");
	string prevHeldText = parts[9];
	string prevUnlistedText = parts[10];
	string prevMade = parts[11].replace_string(";", "|");
	if (epoch == "" || gemName == "" || !smmPXValidElem(elem)
		|| !is_integer(rowText) || !is_integer(forgoneText) || !is_integer(beforePickText)
		|| !is_integer(beforeGemText) || !is_integer(beforeMeatText)
		|| !is_integer(prevHeldText) || !is_integer(prevUnlistedText)) {
		rec.status = "malformed";
		rec.summary = "pending record has invalid fields";
		return rec;
	}
	int rowId = rowText.to_int();
	int forgone = forgoneText.to_int();
	int beforePick = beforePickText.to_int();
	int beforeGem = beforeGemText.to_int();
	int prevHeld = prevHeldText.to_int();
	int prevUnlisted = prevUnlistedText.to_int();
	if (rowId < 1794 || rowId > 1798 || forgone < 0 || beforePick < 0 || beforeGem < 0 || prevHeld < 0 || prevUnlisted < 0) {
		rec.status = "malformed";
		rec.summary = "pending record has out-of-range numeric fields";
		return rec;
	}
	matcher dm = create_matcher("^([0-9]{8})", epoch);
	if (!find(dm)) {
		rec.status = "malformed";
		rec.summary = "pending record epoch has no yyyyMMdd prefix";
		return rec;
	}
	int craftDay = group(dm, 1).to_int();

	rec.valid = true;
	rec.sameEpoch = (currentEpoch != "" && epoch == currentEpoch);
	rec.epoch = epoch;
	rec.rowId = rowId;
	rec.gemName = gemName;
	rec.elem = elem;
	rec.forgone = forgone;
	rec.pickDelta = curPickInv - beforePick;
	rec.gemDelta = curGemInv - beforeGem;

	string newLotToken = craftDay + ":0:g:h:" + elem + ":" + forgone;
	int prevTokCount = smmPXCountPipeToken(prevLots, newLotToken);
	int curTokCount = smmPXCountPipeToken(curLots, newLotToken);
	int postHeld = prevHeld + 1;
	int postUnlisted = prevUnlisted + 1;
	string postMade = smmPXGemMadeIncrement(prevMade, elem);

	// Detect lots application relative to curLots (not exact prevLots equality) so
	// listed lots removed by smmPXReconcileListedOnly during pending quarantine
	// are preserved and never resurrected on recovery.
	rec.lotsApplied = (curTokCount > prevTokCount);
	string postLots = rec.lotsApplied ? curLots : (curLots == "" ? newLotToken : curLots + "|" + newLotToken);
	rec.heldApplied = (curHeld == postHeld);
	rec.unlistedApplied = (curUnlisted == postUnlisted);
	rec.madeApplied = rec.sameEpoch && postMade != "" && (curMade == postMade);

	boolean anyApplied = rec.lotsApplied || rec.heldApplied || rec.unlistedApplied || rec.madeApplied;
	if (anyApplied) {
		boolean allApplied = rec.lotsApplied && rec.heldApplied && rec.unlistedApplied && (!rec.sameEpoch || rec.madeApplied);
		rec.status = allApplied ? "committed" : "partial-commit";
		rec.targetLots = postLots;
		rec.targetHeld = postHeld;
		rec.targetUnlisted = postUnlisted;
		rec.updateMade = rec.sameEpoch && postMade != "";
		rec.targetMade = rec.updateMade ? postMade : curMade;
		rec.summary = allApplied
			? "all post-craft preferences were written before interruption; safe to clear pending"
			: "interrupted mid-commit; finish writing remaining post-craft preferences before clearing pending";
		return rec;
	}
	if (rec.sameEpoch && rec.pickDelta == 1 && rec.gemDelta == -1000) {
		rec.status = "craft-succeeded";
		rec.targetLots = postLots;
		rec.targetHeld = postHeld;
		rec.targetUnlisted = postUnlisted;
		rec.updateMade = (postMade != "");
		rec.targetMade = rec.updateMade ? postMade : curMade;
		rec.summary = "craft succeeded (+1 pickaxe, -1000 " + gemName + ") before any preference write; apply post-craft state then clear pending";
		return rec;
	}
	if (rec.sameEpoch && rec.pickDelta == 0 && rec.gemDelta == 0) {
		rec.status = "no-op";
		rec.targetLots = curLots;
		rec.targetHeld = curHeld;
		rec.targetUnlisted = curUnlisted;
		rec.updateMade = true;
		rec.targetMade = prevMade;
		rec.summary = "same-epoch no-op (0 pickaxe, 0 gem delta); keep current lots/held/unlisted and clear pending";
		return rec;
	}
	rec.targetLots = curLots;
	rec.targetHeld = curHeld;
	rec.targetUnlisted = curUnlisted;
	rec.updateMade = false;
	rec.targetMade = curMade; // never overwrite today's counter with yesterday's prevMade
	if (!rec.sameEpoch) {
		rec.status = "rollover-unknown";
		rec.summary = "rollover occurred while pending; verify session log and pickaxe counts before updating lots/held/unlisted (do not restore yesterday's made counter)";
	} else {
		rec.status = "unexpected-delta";
		rec.summary = "unexpected inventory delta (pick " + rec.pickDelta + ", gem " + rec.gemDelta + "); inspect session log before clearing pending";
	}
	return rec;
}

// ---------------------------------------------------------------------------
// Origin- & location-aware lots:
// Legacy: "yyyyMMdd:cost" (loc == "", origin inferred "a" if day==0 else "p")
// Paid/assumed tagged: "yyyyMMdd:cost:p:h", "...:p:l", "...:p:i", "0:1000000:a:l"
// Gem-crafted tagged:  "yyyyMMdd:0:g:h:<elem>:<forgone>" or "...:g:l:<elem>:<forgone>"

record SmmPXLot {
	int day;       // yyyyMMdd; 0 when the cost is assumed
	int cost;      // Meat paid; 0 for gem-crafted lots
	string origin; // "p" (paid Uncle P), "g" (gem-crafted), "a" (assumed)
	string loc;    // "h" (held authorized), "l" (listed in shop), "i" (imported/manual held), "" (legacy untagged)
	string elem;   // sapphire/emerald/ruby/hematite/amethyst for "g", else ""
	int forgone;   // incremental forgone opportunity value in Meat for "g", else 0
};

record SmmPXLotParse {
	boolean valid;
	SmmPXLot lot;
};

SmmPXLotParse smmPXParseLotToken(string part) {
	SmmPXLotParse res;
	if (part == "") return res;
	matcher mLegacy = create_matcher("^([0-9]{1,8}):([0-9]{1,12})$", part);
	if (find(mLegacy)) {
		res.lot.day = group(mLegacy, 1).to_int();
		res.lot.cost = group(mLegacy, 2).to_int();
		res.lot.origin = res.lot.day == 0 ? "a" : "p";
		res.lot.loc = "";
		res.lot.elem = "";
		res.lot.forgone = 0;
		res.valid = true;
		return res;
	}
	matcher mTagged = create_matcher("^([0-9]{1,8}):([0-9]{1,12}):([pa]):([hli])$", part);
	if (find(mTagged)) {
		int day = group(mTagged, 1).to_int();
		int cost = group(mTagged, 2).to_int();
		string origin = group(mTagged, 3);
		string loc = group(mTagged, 4);
		if (origin == "p" && day <= 0) return res;
		if (origin == "a" && day != 0) return res;
		res.lot.day = day;
		res.lot.cost = cost;
		res.lot.origin = origin;
		res.lot.loc = loc;
		res.lot.elem = "";
		res.lot.forgone = 0;
		res.valid = true;
		return res;
	}
	matcher mGem = create_matcher("^([0-9]{1,8}):([0-9]{1,12}):g:([hl]):([a-z]+):([0-9]{1,12})$", part);
	if (find(mGem)) {
		int day = group(mGem, 1).to_int();
		int cost = group(mGem, 2).to_int();
		string loc = group(mGem, 3);
		string elem = group(mGem, 4);
		int forgone = group(mGem, 5).to_int();
		if (day <= 0 || cost != 0 || !smmPXValidElem(elem) || forgone < 0) return res;
		res.lot.day = day;
		res.lot.cost = 0;
		res.lot.origin = "g";
		res.lot.loc = loc;
		res.lot.elem = elem;
		res.lot.forgone = forgone;
		res.valid = true;
		return res;
	}
	return res;
}

boolean smmPXLotsValidFrom(string text) {
	if (text == "") return true;
	string [int] parts = split_string(text + "|_", "\\|");
	int n = count(parts) - 1;
	boolean sawAny = false;
	for (int i = 0; i < n; i += 1) {
		string part = parts[i];
		if (part == "") return false;
		sawAny = true;
		if (!smmPXParseLotToken(part).valid) return false;
	}
	return sawAny;
}

SmmPXLot [int] smmPXParseLots(string text) {
	SmmPXLot [int] lots;
	foreach i, part in split_string(text, "\\|") {
		SmmPXLotParse parsed = smmPXParseLotToken(part);
		if (!parsed.valid) continue;
		lots[count(lots)] = parsed.lot;
	}
	return lots;
}

string smmPXFormatLots(SmmPXLot [int] lots) {
	buffer out;
	foreach i, lot in lots {
		if (length(out) > 0) out.append("|");
		if (lot.loc == "") {
			// Legacy untagged format (including records built field-by-field with origin == "")
			out.append(lot.day + ":" + lot.cost);
		} else if (lot.origin == "g") {
			out.append(lot.day + ":0:g:" + lot.loc + ":" + lot.elem + ":" + max(0, lot.forgone));
		} else {
			string orig = lot.origin != "" ? lot.origin : (lot.day == 0 ? "a" : "p");
			out.append(lot.day + ":" + lot.cost + ":" + orig + ":" + lot.loc);
		}
	}
	return out.to_string();
}

int [int] smmPXParseCosts(string text) {
	int [int] costs;
	foreach i, part in split_string(text, ",")
		if (create_matcher("^[0-9]{1,12}$", part).find()) costs[count(costs)] = part.to_int();
	return costs;
}

string smmPXFormatCosts(int [int] costs) {
	buffer out;
	foreach i, cost in costs {
		if (length(out) > 0) out.append(",");
		out.append(cost.to_string());
	}
	return out.to_string();
}

int smmPXSum(int [int] costs) {
	int total = 0;
	foreach i, cost in costs total += cost;
	return total;
}

// What each Uncle P pickaxe purchase in a session log really cost, in order.
// KoLmafia's own "buy" line carries the price it expected (on 17 Dec 2026 it
// said "buy 10 ... for 900000 each" for one pickaxe that cost 900,000 and for
// the next that cost 990,000), so the cost is the "You spent" line under it,
// and only a purchase that shows one pickaxe arriving counts.
int [int] smmPXLogCosts(string log) {
	int [int] costs;
	matcher m = create_matcher("(?m-s)^buy [0-9,]+ Crimbonium pickaxes? for [0-9,]+ each from Uncle P's Antiques[ \\t\\r]*\\nYou spent ([0-9,]+) Meat\\.?[ \\t\\r]*\\nYou acquire an item: Crimbonium pickaxe[ \\t\\r]*$", log);
	while (find(m)) {
		int cost = group(m, 1).to_int(); // to_int reads "1,080,000" as 1080000
		if (cost > 0) costs[count(costs)] = cost;
	}
	return costs;
}

// The costs in `found` that `known` does not already hold, each copy counted
// once (two purchases at one price are two costs).
int [int] smmPXNewCosts(int [int] found, int [int] known) {
	int [int] left;
	foreach i, cost in known left[cost] += 1;
	int [int] fresh;
	foreach i, cost in found {
		if (left[cost] > 0) { left[cost] -= 1; continue; }
		fresh[count(fresh)] = cost;
	}
	return fresh;
}

// ---------------------------------------------------------------------------
// Location- & origin-aware FIFO reconciliation and listing authorization

record SmmPXBook {
	SmmPXLot [int] lots;  // unsold, oldest first
	int held;             // how many of them are in inventory (the rest are in the shop)
	int imported;         // purchases taken from the session log (bought by hand or by another script)
	int assumed;          // pickaxes found in stock with no record, added at the assumed cost
	int gone;             // listed lots that left the shop (sold, or moved away)
	int gonePaid;         // paid Uncle P lots among `gone`
	int goneGem;          // gem-crafted lots among `gone`
	int goneAssumed;      // assumed lots among `gone`
	int goneCost;         // total paid/assumed cost of `gone`
	int goneCarriedCost;  // carried paid cost of earlier-day lots that left stock (shop `gone` + `heldLost`)
	int goneGemForgone;   // total forgone opportunity value of `goneGem`
	int heldLost;         // held lots that disappeared from inventory (distinct from shop sales)
	int heldLostCost;     // paid/assumed cost of `heldLost`
	int unsoldPaid;       // remaining paid lots in `book.lots`
	int unsoldGem;        // remaining gem-crafted lots in `book.lots`
	int unsoldAssumed;    // remaining assumed lots in `book.lots`
	int unsoldGemForgone; // total forgone opportunity value of remaining gem lots
	boolean uncertain;    // true when a manual transfer promoted from a mixed-origin held pool
};

string smmPXLotOriginOf(SmmPXLot lot) {
	if (lot.origin != "") return lot.origin;
	return lot.day == 0 ? "a" : "p";
}

SmmPXLot smmPXCopyLot(SmmPXLot lot) {
	SmmPXLot copy;
	copy.day = lot.day;
	copy.cost = lot.cost;
	copy.origin = lot.origin;
	copy.loc = lot.loc;
	copy.elem = lot.elem;
	copy.forgone = lot.forgone;
	return copy;
}

void smmPXCountUnsold(SmmPXBook book) {
	book.unsoldPaid = 0;
	book.unsoldGem = 0;
	book.unsoldAssumed = 0;
	book.unsoldGemForgone = 0;
	foreach i, lot in book.lots {
		string orig = smmPXLotOriginOf(lot);
		if (orig == "g") {
			book.unsoldGem += 1;
			book.unsoldGemForgone += max(0, lot.forgone);
		} else if (orig == "a") {
			book.unsoldAssumed += 1;
		} else {
			book.unsoldPaid += 1;
		}
	}
}

// Brings the ledger in line with the stock (location- and origin-aware FIFO):
// 1. Partition input `lots` ONLY strictly BEFORE appending `newCosts` (R4-B2/A4-N2).
// 2. Append `newCosts` as `"p:i"` (imported held; never auto-listed).
// 3. Consume listed lots ONLY when `inShop < listedCount` (strict FIFO).
// 4. Promote up to `min(inShop - listedCount, heldCount)` held lots to `"l"`
//    BEFORE adding any assumed lot (A5-N1).
// 5. Prepend assumed (`0:1000000:a:l`) for remaining `inShop > listedCount`, and
//    remove oldest held lots into `heldLost` when `have < heldCount`.
SmmPXBook smmPXReconcile(SmmPXLot [int] lots, int inShop, int have, int heldRecorded, int [int] newCosts, int today) {
	SmmPXBook book;
	int existingExplicitHeld = 0;
	int legacyCount = 0;
	foreach i, lot in lots {
		if (lot.loc == "h" || lot.loc == "i") existingExplicitHeld += 1;
		else if (lot.loc == "") legacyCount += 1;
	}
	int legacyHeld = min(legacyCount, max(0, max(0, heldRecorded) - existingExplicitHeld));
	int legacyListed = legacyCount - legacyHeld;

	SmmPXLot [int] all;
	string [int] role; // "l" (listed in memory) or "h" (held in memory)
	boolean [int] dropped;
	int curListed = 0;
	int curHeld = 0;
	int seenLegacy = 0;
	foreach i, lot in lots {
		int idx = count(all);
		all[idx] = smmPXCopyLot(lot);
		if (lot.loc == "l") {
			role[idx] = "l";
			curListed += 1;
		} else if (lot.loc == "h" || lot.loc == "i") {
			role[idx] = "h";
			curHeld += 1;
		} else {
			if (seenLegacy < legacyListed) {
				role[idx] = "l";
				curListed += 1;
			} else {
				role[idx] = "h";
				curHeld += 1;
			}
			seenLegacy += 1;
		}
	}

	// Step 2: append fresh session-log purchases as "p:i" (held, imported).
	foreach i, cost in newCosts {
		SmmPXLot lot;
		lot.day = today;
		lot.cost = cost;
		lot.origin = "p";
		lot.loc = "i";
		int idx = count(all);
		all[idx] = lot;
		role[idx] = "h";
		curHeld += 1;
		book.imported += 1;
	}

	int shopNow = max(0, inShop);
	int haveNow = max(0, have);

	// Step 3: listed-only shop departures (strict chronological FIFO).
	if (shopNow < curListed) {
		int toDrop = curListed - shopNow;
		foreach i, lot in all {
			if (toDrop <= 0) break;
			if (role[i] != "l") continue;
			dropped[i] = true;
			toDrop -= 1;
			curListed -= 1;
			book.gone += 1;
			book.goneCost += lot.cost;
			string orig = smmPXLotOriginOf(lot);
			if (orig == "g") {
				book.goneGem += 1;
				book.goneGemForgone += max(0, lot.forgone);
			} else if (orig == "a") {
				book.goneAssumed += 1;
			} else {
				book.gonePaid += 1;
				if (lot.day < today) book.goneCarriedCost += lot.cost;
			}
		}
	}

	// Step 4: manual transfer detection — promote held lots to listed BEFORE
	// prepending any assumed lot (A5-N1).
	if (shopNow > curListed && curHeld > 0) {
		int promote = min(shopNow - curListed, curHeld);
		if (promote < curHeld) {
			string firstOrig = "";
			foreach i, lot in all {
				if (dropped[i] || role[i] != "h") continue;
				string orig = smmPXLotOriginOf(lot);
				if (firstOrig == "") firstOrig = orig;
				else if (orig != firstOrig) { book.uncertain = true; break; }
			}
		}
		foreach i, lot in all {
			if (promote <= 0) break;
			if (dropped[i] || role[i] != "h") continue;
			role[i] = "l";
			all[i].origin = smmPXLotOriginOf(lot);
			all[i].loc = "l";
			promote -= 1;
			curHeld -= 1;
			curListed += 1;
		}
	}

	// Step 5a: assumed excess in shop (prepended oldest-first).
	while (shopNow > curListed) {
		SmmPXLot lot;
		lot.day = 0;
		lot.cost = kSmmPXAssumedCost;
		lot.origin = "a";
		lot.loc = "l";
		book.lots[count(book.lots)] = lot;
		book.assumed += 1;
		curListed += 1;
	}

	// Step 5b: held inventory loss (distinct from shop sales).
	if (haveNow < curHeld) {
		int lose = curHeld - haveNow;
		foreach i, lot in all {
			if (lose <= 0) break;
			if (dropped[i] || role[i] != "h") continue;
			dropped[i] = true;
			lose -= 1;
			curHeld -= 1;
			book.heldLost += 1;
			book.heldLostCost += lot.cost;
			if (smmPXLotOriginOf(lot) == "p" && lot.day < today) book.goneCarriedCost += lot.cost;
		}
	}

	foreach i, lot in all {
		if (dropped[i]) continue;
		book.lots[count(book.lots)] = lot;
	}
	book.held = curHeld;
	smmPXCountUnsold(book);
	return book;
}

// Listed-only reconciliation for close.spend while kSmmPXGemPendingKey != "":
// reconciles independently verified listed shop sales without touching any
// inventory/held lots or pending pickaxes.
SmmPXBook smmPXReconcileListedOnly(SmmPXLot [int] lots, int inShop, int heldRecorded, int today) {
	SmmPXBook book;
	int existingExplicitHeld = 0;
	int legacyCount = 0;
	foreach i, lot in lots {
		if (lot.loc == "h" || lot.loc == "i") existingExplicitHeld += 1;
		else if (lot.loc == "") legacyCount += 1;
	}
	int legacyHeld = min(legacyCount, max(0, max(0, heldRecorded) - existingExplicitHeld));
	int legacyListed = legacyCount - legacyHeld;

	string [int] role;
	boolean [int] dropped;
	int curListed = 0;
	int curHeld = 0;
	int seenLegacy = 0;
	foreach i, lot in lots {
		if (lot.loc == "l") {
			role[i] = "l";
			curListed += 1;
		} else if (lot.loc == "h" || lot.loc == "i") {
			role[i] = "h";
			curHeld += 1;
		} else {
			if (seenLegacy < legacyListed) {
				role[i] = "l";
				curListed += 1;
			} else {
				role[i] = "h";
				curHeld += 1;
			}
			seenLegacy += 1;
		}
	}

	int shopNow = max(0, inShop);
	if (shopNow < curListed) {
		int toDrop = curListed - shopNow;
		foreach i, lot in lots {
			if (toDrop <= 0) break;
			if (role[i] != "l") continue;
			dropped[i] = true;
			toDrop -= 1;
			curListed -= 1;
			book.gone += 1;
			book.goneCost += lot.cost;
			string orig = smmPXLotOriginOf(lot);
			if (orig == "g") {
				book.goneGem += 1;
				book.goneGemForgone += max(0, lot.forgone);
			} else if (orig == "a") {
				book.goneAssumed += 1;
			} else {
				book.gonePaid += 1;
				if (lot.day < today) book.goneCarriedCost += lot.cost;
			}
		}
	}

	foreach i, lot in lots {
		if (dropped[i]) continue;
		book.lots[count(book.lots)] = smmPXCopyLot(lot);
	}
	book.held = curHeld;
	smmPXCountUnsold(book);
	return book;
}

// How many held lots are authorized to be listed by the ladder/gem-crafter (E4-B3):
// explicit "h" lots are authorized; "i" imports are never authorized; legacy
// loc == "" held lots are authorized ONLY up to min(legacyHeld, max(0, unlistedRecorded - explicitH)).
int smmPXAuthorizedHeldCount(SmmPXLot [int] lots, int heldRecorded, int unlistedRecorded) {
	int explicitH = 0;
	int explicitI = 0;
	int legacyCount = 0;
	foreach i, lot in lots {
		if (lot.loc == "h") explicitH += 1;
		else if (lot.loc == "i") explicitI += 1;
		else if (lot.loc == "") legacyCount += 1;
	}
	int legacyHeld = min(legacyCount, max(0, max(0, heldRecorded) - (explicitH + explicitI)));
	int authorizedLegacy = min(legacyHeld, max(0, max(0, unlistedRecorded) - explicitH));
	return explicitH + authorizedLegacy;
}

// Transitions the oldest `countToList` authorized held lots to loc = "l".
// Authorized lots are all "h" lots plus ONLY the newest `authorizedLegacy`
// legacy-held lots ("i" imports and unauthorized legacy lots are never marked "l").
SmmPXLot [int] smmPXMarkListed(SmmPXLot [int] lots, int countToList, int heldRecorded, int unlistedRecorded) {
	int explicitH = 0;
	int explicitI = 0;
	int legacyCount = 0;
	foreach i, lot in lots {
		if (lot.loc == "h") explicitH += 1;
		else if (lot.loc == "i") explicitI += 1;
		else if (lot.loc == "") legacyCount += 1;
	}
	int legacyHeld = min(legacyCount, max(0, max(0, heldRecorded) - (explicitH + explicitI)));
	int authorizedLegacy = min(legacyHeld, max(0, max(0, unlistedRecorded) - explicitH));
	int authLegacyStart = legacyCount - authorizedLegacy;

	int remaining = max(0, countToList);
	int seenLegacy = 0;
	SmmPXLot [int] out;
	foreach i, lot in lots {
		SmmPXLot copy = smmPXCopyLot(lot);
		boolean auth = false;
		if (lot.loc == "h") {
			auth = true;
		} else if (lot.loc == "") {
			if (seenLegacy >= authLegacyStart) auth = true;
			seenLegacy += 1;
		}
		if (remaining > 0 && auth) {
			copy.origin = smmPXLotOriginOf(lot);
			copy.loc = "l";
			remaining -= 1;
		}
		out[count(out)] = copy;
	}
	return out;
}

// ---------------------------------------------------------------------------
// Cost, float, cash-net, close and 9-field sold fold helpers

int smmPXCostOn(SmmPXLot [int] lots, int today) {
	int total = 0;
	foreach i, lot in lots if (lot.day == today && today > 0) total += lot.cost;
	return total;
}

int smmPXCostBefore(SmmPXLot [int] lots, int today) {
	int total = 0;
	foreach i, lot in lots if (lot.day != today) total += lot.cost;
	return total;
}

// Verified paid float from earlier days (excludes assumed day-0 and gem lots).
int smmPXPaidCostBefore(SmmPXLot [int] lots, int today) {
	int total = 0;
	foreach i, lot in lots
		if (smmPXLotOriginOf(lot) == "p" && lot.day > 0 && lot.day != today) total += lot.cost;
	return total;
}

// Assumed day-0 exposure (kept separate from verified paid float).
int smmPXAssumedCostBefore(SmmPXLot [int] lots) {
	int total = 0;
	foreach i, lot in lots
		if (smmPXLotOriginOf(lot) == "a" || lot.day == 0) total += lot.cost;
	return total;
}

int smmPXCountOn(SmmPXLot [int] lots, int today) {
	int n = 0;
	foreach i, lot in lots if (lot.day == today && today > 0) n += 1;
	return n;
}

// "a:b:c:..." counters kept in one preference; missing trailing fields default to 0.
int smmPXField(string text, int index) {
	string [int] fields = split_string(text, ":");
	return (fields contains index) && is_integer(fields[index]) ? fields[index].to_int() : 0;
}

// Unified 9-field kSmmPXSoldKey fold:
// "sales:meat:gone:goneCost:goneAssumed:goneGem:goneGemForgone:heldLost:uncertain"
string smmPXSoldFoldFrom(string sold, int salesUnits, int salesMeat, SmmPXBook book, boolean shopLogUncertain) {
	int f0 = smmPXField(sold, 0) + max(0, salesUnits);
	int f1 = smmPXField(sold, 1) + max(0, salesMeat);
	int f2 = smmPXField(sold, 2) + book.gone;
	int f3 = smmPXField(sold, 3) + book.goneCost;
	int f4 = smmPXField(sold, 4) + book.goneAssumed;
	int f5 = smmPXField(sold, 5) + book.goneGem;
	int f6 = smmPXField(sold, 6) + book.goneGemForgone;
	int f7 = smmPXField(sold, 7) + book.heldLost;
	int f8 = (smmPXField(sold, 8) != 0 || book.uncertain || shopLogUncertain) ? 1 : 0;
	return f0 + ":" + f1 + ":" + f2 + ":" + f3 + ":" + f4 + ":" + f5 + ":" + f6 + ":" + f7 + ":" + f8;
}

// What the ladder changes in the day's net: plus the cost of today's
// pickaxes still held or listed, less the cost of earlier days' pickaxes that
// left the stock today (already recorded, and seen now).
int smmPXNetAdjustFrom(string lots, string boughtToday, int [int] logCosts, int inShop, int have, int heldRecorded, int today, int carriedSoldRecorded) {
	SmmPXBook book = smmPXReconcile(smmPXParseLots(lots), inShop, have, heldRecorded, smmPXNewCosts(logCosts, smmPXParseCosts(boughtToday)), today);
	return smmPXCostOn(book.lots, today) - max(0, carriedSoldRecorded) - book.goneCarriedCost;
}

// What close.spend writes back when it records the Meat the next day opens
// from (Codex review, #473): the ledger brought in line with the stock, as the
// ladder's own run does.
record SmmPXClose {
	boolean write;   // false: nothing to write
	string lots;
	int held;
	string bought;
	int carriedSold; // today's carried-sold total, with what left the stock since the last look
	SmmPXBook book;  // reconciled book for 9-field sold fold & unlisted clamping
};

SmmPXClose smmPXCloseFrom(string mode, string lots, string boughtToday, int [int] logCosts, int inShop, int have, int heldRecorded, int today, int carriedSoldRecorded) {
	SmmPXClose close;
	if (mode.to_lower_case() != "act" && lots == "") return close;
	int [int] bought = smmPXParseCosts(boughtToday);
	int [int] fresh = smmPXNewCosts(logCosts, bought);
	SmmPXBook book = smmPXReconcile(smmPXParseLots(lots), inShop, have, heldRecorded, fresh, today);
	foreach i, cost in fresh bought[count(bought)] = cost;
	close.write = true;
	close.lots = smmPXFormatLots(book.lots);
	close.held = book.held;
	close.bought = smmPXFormatCosts(bought);
	close.carriedSold = max(0, carriedSoldRecorded) + book.goneCarriedCost;
	close.book = book;
	return close;
}

// ---------------------------------------------------------------------------
// Pure completed-day market & trend helpers (zero-import civil date math)

int smmPXDaysInMonth(int y, int m) {
	switch (m) {
		case 1: case 3: case 5: case 7: case 8: case 10: case 12: return 31;
		case 4: case 6: case 9: case 11: return 30;
		case 2: return ((y % 4 == 0 && y % 100 != 0) || (y % 400 == 0)) ? 29 : 28;
	}
	return 0;
}

int smmPXPrevDay(int yyyymmdd) {
	if (yyyymmdd < 10000101 || yyyymmdd > 99991231) return 0;
	int y = yyyymmdd / 10000;
	int m = (yyyymmdd / 100) % 100;
	int d = yyyymmdd % 100;
	int dim = smmPXDaysInMonth(y, m);
	if (dim <= 0 || d < 1 || d > dim) return 0;
	if (d > 1) return y * 10000 + m * 100 + (d - 1);
	if (m > 1) {
		int pm = m - 1;
		return y * 10000 + pm * 100 + smmPXDaysInMonth(y, pm);
	}
	return (y - 1) * 10000 + 1231;
}

// Exact date-matched completed-day Pricegun average: returns price ONLY for
// the history bucket whose date == targetDay AND volume > 0 && price > 0, else 0.
int smmPXDayAvgFrom(string pricegunJson, int targetDay) {
	if (targetDay <= 0 || pricegunJson == "") return 0;
	matcher history = create_matcher("\"history\"\\s*:\\s*\\[([^\\]]*)\\]", pricegunJson);
	if (!find(history)) return 0;
	matcher obj = create_matcher("\\{(?:[^{}]|\\{[^{}]*\\})*\\}", group(history, 1));
	while (find(obj)) {
		string entry = group(obj, 0);
		matcher dm = create_matcher("\"date\"\\s*:\\s*\"([0-9]{4})-([0-9]{2})-([0-9]{2})", entry);
		if (!find(dm)) continue;
		int d = (group(dm, 1) + group(dm, 2) + group(dm, 3)).to_int();
		if (d != targetDay) continue;
		matcher vm = create_matcher("\"volume\"\\s*:\\s*([0-9]+)", entry);
		if (!find(vm) || group(vm, 1).to_int() <= 0) return 0;
		matcher pm = create_matcher("\"price\"\\s*:\\s*\\{\\s*\"__decimal__\"\\s*:\\s*\"([0-9]+(?:\\.[0-9]+)?)\"", entry);
		if (!find(pm)) return 0;
		float price = group(pm, 1).to_float();
		return price > 0.0 ? price.to_int() : 0;
	}
	return 0;
}

int smmPXReference(int mall, int dayAverage, int lastSale) {
	if (mall <= 0 || dayAverage <= 0) return 0;
	int low = min(mall, dayAverage);
	return lastSale > 0 ? min(low, lastSale) : low;
}

int smmPXAsk(int mall, int yesterdayAverage, boolean steady) {
	if (mall <= 1) return 0;
	return steady ? max(mall - 1, yesterdayAverage) : mall - 1;
}

record SmmPXTrend {
	int yesterday;      // exact completed-day average for smmPXPrevDay(today), 0 when missing/zero-volume
	int prevDay;        // exact completed-day average for smmPXPrevDay(smmPXPrevDay(today)), 0 when missing/zero-volume
	boolean hasTwoDays; // yesterday > 0 && prevDay > 0
	float decline;      // hasTwoDays ? max(0.0, 1.0 - yesterday / prevDay) : 0.0
	boolean known;      // four positive-volume days of averages before today
	float meanChange;   // mean of the three daily changes between them
	boolean steady;     // known and meanChange > -0.05
};

SmmPXTrend smmPXTrendFrom(string text, int today) {
	SmmPXTrend trend;
	int yday = smmPXPrevDay(today);
	int pday = smmPXPrevDay(yday);
	trend.yesterday = smmPXDayAvgFrom(text, yday);
	trend.prevDay = smmPXDayAvgFrom(text, pday);
	trend.hasTwoDays = (trend.yesterday > 0 && trend.prevDay > 0);
	trend.decline = trend.hasTwoDays ? max(0.0, 1.0 - trend.yesterday.to_float() / trend.prevDay.to_float()) : 0.0;

	float [int] byDay;
	matcher history = create_matcher("\"history\"\\s*:\\s*\\[([^\\]]*)\\]", text);
	if (find(history)) {
		matcher obj = create_matcher("\\{(?:[^{}]|\\{[^{}]*\\})*\\}", group(history, 1));
		while (find(obj)) {
			string entry = group(obj, 0);
			matcher dm = create_matcher("\"date\"\\s*:\\s*\"([0-9]{4})-([0-9]{2})-([0-9]{2})", entry);
			matcher vm = create_matcher("\"volume\"\\s*:\\s*([0-9]+)", entry);
			matcher pm = create_matcher("\"price\"\\s*:\\s*\\{\\s*\"__decimal__\"\\s*:\\s*\"([0-9]+(?:\\.[0-9]+)?)\"", entry);
			if (!find(dm) || !find(vm) || !find(pm)) continue;
			int d = (group(dm, 1) + group(dm, 2) + group(dm, 3)).to_int();
			int vol = group(vm, 1).to_int();
			float price = group(pm, 1).to_float();
			if (d < today && vol > 0 && price > 0.0) byDay[d] = price;
		}
	}
	int [int] days;
	foreach d in byDay days[count(days)] = d;
	sort days by -value;
	float [int] newest;
	foreach i, d in days if (i < 4) newest[i] = byDay[d];
	if (count(newest) < 4) return trend;
	trend.known = true;
	trend.meanChange = ((newest[0] / newest[1] - 1.0) + (newest[1] / newest[2] - 1.0) + (newest[2] / newest[3] - 1.0)) / 3.0;
	trend.steady = trend.meanChange > -0.05;
	return trend;
}

// ---------------------------------------------------------------------------
// ShopRow.java-verified Demonic Store row parser (ROW1794-1798 ONLY)

boolean smmPXGemRowOkFrom(string html, int rowId, string gemName, string gemDescId) {
	if (html == "" || rowId < 1794 || rowId > 1798 || gemName == "") return false;
	int [string] rowMap = smmPXGemRowMap();
	if (!(rowMap contains gemName) || rowMap[gemName] != rowId) return false;

	// Match innermost <tr>...</tr> rows containing whichshop=crimbo26, action=buyitem, and exact whichrow=<rowId>.
	string matchedRow = "";
	int matches = 0;
	matcher tr = create_matcher("(?is)<tr(?:\\s[^>]*)?>(?:(?!<tr\\b).)*?</tr>", html);
	while (find(tr)) {
		string row = group(tr, 0);
		if (!create_matcher("(?i)whichshop=crimbo26(?![a-z0-9_])", row).find()) continue;
		if (!create_matcher("(?i)action=buyitem(?![a-z0-9_])", row).find()) continue;
		if (!create_matcher("(?i)whichrow=" + rowId + "(?![0-9])", row).find()) continue;
		matchedRow = row;
		matches += 1;
	}
	if (matches != 1) return false;

	// Must not be disabled, must name Crimbonium pickaxe, and must have a Buy action.
	if (create_matcher("(?i)\\bdisabled\\b", matchedRow).find()) return false;
	if (!create_matcher("(?i)<b>\\s*Crimbonium pickaxe\\s*</b>", matchedRow).find()) return false;
	if (!create_matcher("(?i)\\bBuy\\b", matchedRow).find()) return false;

	// Exact 1 bold numeric cost in the row, equal to 1,000 (or 1000).
	matcher costM = create_matcher("(?i)<b>\\s*([0-9][0-9,]*)\\s*</b>", matchedRow);
	int costCount = 0;
	string costText = "";
	while (find(costM)) {
		costCount += 1;
		costText = group(costM, 1);
	}
	if (costCount != 1 || (costText != "1,000" && costText != "1000")) return false;

	// At most 2 distinct descitem(...) IDs total (output pickaxe + single currency gem;
	// KoL's ShopRow HTML repeats the output item's descitem on both <img> and <a>).
	boolean [string] distinctDesc;
	matcher allDesc = create_matcher("(?i)descitem\\(\\s*['\"]?([^)'\"\\s]+)['\"]?\\s*\\)", matchedRow);
	while (find(allDesc)) distinctDesc[group(allDesc, 1)] = true;
	if (count(distinctDesc) > 2) return false;

	// Reject if any other Hell currency name appears in the row.
	string [int] otherNames = {0: "Hell sapphire", 1: "Hell emerald", 2: "Hell ruby", 3: "Hell hematite", 4: "Hell amethyst", 5: "Hell diamond", 6: "shard of Helletite"};
	foreach i, other in otherNames {
		if (other == gemName) continue;
		if (matchedRow.to_lower_case().contains_text(other.to_lower_case())) return false;
	}

	// Verify exact 1 currency reference matching gemDescId (when provided) or alt/title gemName.
	if (gemDescId != "") {
		if (!create_matcher("^[0-9]+$", gemDescId).find()) return false;
		int gemDescMatches = 0;
		matcher gd = create_matcher("(?i)descitem\\(\\s*['\"]?" + gemDescId + "['\"]?\\s*\\)", matchedRow);
		while (find(gd)) gemDescMatches += 1;
		if (gemDescMatches != 1) return false;
	} else {
		int attrMatches = 0;
		matcher am = create_matcher("(?i)(?:alt|title)\\s*=\\s*['\"]?\\Q" + gemName + "\\E['\"]?", matchedRow);
		while (find(am)) attrMatches += 1;
		if (attrMatches < 1) return false;
	}
	return true;
}

// ---------------------------------------------------------------------------
// v5 3.2 profitability & exact bounded joint allocator

record SmmPXGemProfit {
	boolean ok;
	int reference;
	int ask;
	int proceedsP;
	int netProceeds; // floor(0.95 * P)
	float ratio;     // (0.95 * P) / (1000.0 * gemAsk)
	float adjRatio;  // ratio * (1.0 - trend.decline)
	string reason;
};

SmmPXGemProfit smmPXGemProfitFrom(int gemAsk, int gemYesterdayAvg, int pickaxeMallExclOwn, int pickaxeYesterdayAvg, int lastSale, SmmPXTrend trend) {
	SmmPXGemProfit p;
	if (gemAsk <= 0) { p.reason = "gem ask unavailable"; return p; }
	if (gemYesterdayAvg <= 0) { p.reason = "gem yesterday average unavailable"; return p; }
	if (pickaxeMallExclOwn <= 1) { p.reason = "pickaxe mall price unavailable"; return p; }
	if (pickaxeYesterdayAvg <= 0) { p.reason = "pickaxe yesterday average unavailable"; return p; }
	if (!trend.hasTwoDays) { p.reason = "pickaxe two-day completed trend unavailable"; return p; }
	int r = smmPXReference(pickaxeMallExclOwn, pickaxeYesterdayAvg, lastSale);
	int a = smmPXAsk(pickaxeMallExclOwn, trend.yesterday, trend.steady);
	int proceedsP = min(a, min(pickaxeMallExclOwn - 1, r));
	p.reference = r;
	p.ask = a;
	p.proceedsP = proceedsP;
	if (proceedsP <= 0) { p.reason = "non-positive pickaxe proceeds P"; return p; }
	p.netProceeds = (95 * proceedsP) / 100;
	p.ratio = (0.95 * proceedsP.to_float()) / (1000.0 * gemAsk.to_float());
	p.adjRatio = p.ratio * (1.0 - trend.decline);
	if (p.ratio < 1.25) {
		p.reason = "ratio " + (round(p.ratio * 1000.0) / 1000.0) + "x is below 1.25x";
		return p;
	}
	if (p.adjRatio < 1.10) {
		p.reason = "decline-adjusted ratio " + (round(p.adjRatio * 1000.0) / 1000.0) + "x is below 1.10x";
		return p;
	}
	p.ok = true;
	return p;
}

record SmmPXCompeteRow {
	string name;
	string gem;
	int gemCost;     // 1, 10, or 100
	int netProceeds; // net Meat per copy
	int maxCopies;   // bounded cap from all existing gates
};

record SmmPXGemStep {
	string gem;
	string elem;
	int rowId;
	int forgone; // F_e(q) - F_e(q - 1000)
};

record SmmPXGemPlan {
	SmmPXGemStep [int] steps;
	int [string] pickaxes;     // gemName -> planned pickaxe crafts
	int [string] rowCopies;    // competing row.name -> optimal copies on remaining gems
	int [string] rawRemainder; // gemName -> remaining raw gems
	int totalPickaxes;
};

record SmmPXElemOpt {
	int value;
	int c100;
	int c10;
	int c1;
	int raw;
};

// Exact bounded optimum F_e(q) over 100-gem, 10-gem, 1-gem competing rows and raw sale.
// For any fixed c100, g(c10) is piecewise linear with one breakpoint at
// (rem100 - max1) / 10, so checking the 4 boundary/breakpoint candidates is
// mathematically identical to enumerating every c10 in 0..lim10.
SmmPXElemOpt smmPXBestElemUse(int q, int gemAsk, int max100, int net100, int max10, int net10, int max1, int net1) {
	SmmPXElemOpt best;
	best.value = -1;
	int avail = max(0, q);
	int ask = max(0, gemAsk);
	int m100 = (net100 > 0) ? max(0, max100) : 0;
	int m10 = (net10 > 0) ? max(0, max10) : 0;
	int m1 = (net1 > ask) ? max(0, max1) : 0;
	int lim100 = min(m100, avail / 100);
	for (int c100 = 0; c100 <= lim100; c100 += 1) {
		int rem100 = avail - 100 * c100;
		int lim10 = min(m10, rem100 / 10);
		int [int] cands;
		cands[0] = 0;
		cands[1] = lim10;
		if (m1 > 0 && rem100 > m1) {
			int bp = (rem100 - m1) / 10;
			cands[2] = min(lim10, max(0, bp));
			cands[3] = min(lim10, max(0, bp + 1));
		}
		foreach idx, c10 in cands {
			int rem = rem100 - 10 * c10;
			int c1 = m1 > 0 ? min(m1, rem) : 0;
			int raw = rem - c1;
			int val = c100 * net100 + c10 * net10 + c1 * net1 + raw * ask;
			if (val > best.value) {
				best.value = val;
				best.c100 = c100;
				best.c10 = c10;
				best.c1 = c1;
				best.raw = raw;
			}
		}
	}
	if (best.value < 0) {
		best.value = avail * ask;
		best.raw = avail;
	}
	return best;
}

SmmPXGemPlan smmPXAllocateGemPlan(
	int [string] availGems,
	int [string] gemAsks,
	SmmPXGemProfit [string] profits,
	boolean [string] rowVerified,
	SmmPXCompeteRow [int] competeRows,
	SmmPXGemMade used,
	int dailyCap,
	int currentUnsold,
	int maxStock
) {
	SmmPXGemPlan plan;
	string [int] order = {0: "Hell amethyst", 1: "Hell emerald", 2: "Hell hematite", 3: "Hell sapphire", 4: "Hell ruby"};
	int [string] rowMap = smmPXGemRowMap();

	// Index the best competing row per (gem, cost tier 100/10/1).
	string [string] name100; int [string] max100; int [string] net100;
	string [string] name10;  int [string] max10;  int [string] net10;
	string [string] name1;   int [string] max1;   int [string] net1;
	foreach i, r in competeRows {
		if (r.maxCopies <= 0 || r.netProceeds <= 0) continue;
		if (r.gemCost == 100 && r.netProceeds > net100[r.gem]) {
			name100[r.gem] = r.name; max100[r.gem] = r.maxCopies; net100[r.gem] = r.netProceeds;
		} else if (r.gemCost == 10 && r.netProceeds > net10[r.gem]) {
			name10[r.gem] = r.name; max10[r.gem] = r.maxCopies; net10[r.gem] = r.netProceeds;
		} else if (r.gemCost == 1 && r.netProceeds > net1[r.gem]) {
			name1[r.gem] = r.name; max1[r.gem] = r.maxCopies; net1[r.gem] = r.netProceeds;
		}
	}

	int [string] q;
	foreach i, gem in order q[gem] = max(0, availGems[gem]);

	// One independent marginal per color. Pick the largest positive deltas
	// within the shared cap. Only the hypothetical report may set it above 1.
	int capLeft = used.valid ? max(0, dailyCap - used.total) : 0;
	int stockCap = max(0, maxStock);
	while (plan.totalPickaxes < capLeft && currentUnsold + plan.totalPickaxes < stockCap) {
		string bestGem = "";
		int bestDelta = 0;
		int bestForgone = 0;
		foreach i, gem in order {
			string elem = smmPXGemElemFrom(gem);
			if (used.byElem[elem] > 0 || plan.pickaxes[gem] > 0) continue;
			boolean verified = rowVerified[gem] || rowVerified[elem];
			if (!verified || !profits[gem].ok || q[gem] < 1000) continue;
			SmmPXElemOpt before = smmPXBestElemUse(q[gem], gemAsks[gem], max100[gem], net100[gem], max10[gem], net10[gem], max1[gem], net1[gem]);
			SmmPXElemOpt after = smmPXBestElemUse(q[gem] - 1000, gemAsks[gem], max100[gem], net100[gem], max10[gem], net10[gem], max1[gem], net1[gem]);
			int forgone = before.value - after.value;
			int delta = profits[gem].netProceeds - forgone;
			if (delta > bestDelta) {
				bestDelta = delta;
				bestGem = gem;
				bestForgone = forgone;
			}
		}
		if (bestGem == "") break;
		SmmPXGemStep step;
		step.gem = bestGem;
		step.elem = smmPXGemElemFrom(bestGem);
		step.rowId = rowMap[bestGem];
		step.forgone = bestForgone;
		plan.steps[count(plan.steps)] = step;
		plan.pickaxes[bestGem] += 1;
		plan.totalPickaxes += 1;
		q[bestGem] -= 1000;
	}

	foreach i, gem in order {
		SmmPXElemOpt rem = smmPXBestElemUse(q[gem], gemAsks[gem], max100[gem], net100[gem], max10[gem], net10[gem], max1[gem], net1[gem]);
		if (rem.c100 > 0 && name100[gem] != "") plan.rowCopies[name100[gem]] = rem.c100;
		if (rem.c10 > 0 && name10[gem] != "") plan.rowCopies[name10[gem]] = rem.c10;
		if (rem.c1 > 0 && name1[gem] != "") plan.rowCopies[name1[gem]] = rem.c1;
		plan.rawRemainder[gem] = rem.raw;
	}
	return plan;
}

// ---------------------------------------------------------------------------
// Daily volume cap & single eligibility predicate

int smmPXGemEffectiveDailyCapFrom(int maxPerDay, int weekDailyVolume) {
	if (weekDailyVolume <= 0 || maxPerDay <= 0) return 0;
	return min(maxPerDay, weekDailyVolume / 4);
}

record SmmPXGemEligInput {
	string shopWhy;
	string ladderMode;
	string gemMode;
	boolean reportPreview;
	boolean externalBuyFence;
	boolean dryRun;
	string pending;
	string stopWhy;
	boolean lotsValid;
	boolean madeValid;
	boolean eventEnded;
	boolean validEventEnd;
	int daysLeft;
	boolean closeOn;
	boolean closingNotice;
	int carried;
	boolean shopRefreshed;
	boolean rowVerified;
	boolean marketOk;
	int effectiveDailyCap;
	int madeTotal;
	int currentUnsold;
	int maxStock;
};

// Returns "" when gem-pickaxe crafting (or report preview) may proceed, else
// the exact block reason. Fails closed on missing row verification, malformed
// lots/counter, pending quarantine, or parked/blocked market inputs (E4-B4).
string smmPXGemEligibleFrom(SmmPXGemEligInput inp) {
	if (inp.shopWhy != "") return "crimbo store unavailable: " + inp.shopWhy;
	string lm = inp.ladderMode.to_lower_case();
	string gm = inp.gemMode.to_lower_case();
	if (!inp.reportPreview) {
		if (gm != "act") return "smm.daily.crimboGemPickaxe is not act (" + gm + ")";
		if (lm != "act") return "smm.daily.crimboPickaxeResale must be act for gem-pickaxe crafting (" + lm + ")";
	} else {
		if (gm != "report" && gm != "act") return "smm.daily.crimboGemPickaxe is off";
	}
	if (inp.externalBuyFence) return "external buy fence is active";
	if (!inp.reportPreview && inp.dryRun) return "dry run is active";
	if (inp.pending != "") return "pending gem-pickaxe craft must be reconciled first";
	if (inp.stopWhy != "") return "stopped for the day: " + inp.stopWhy;
	if (!inp.lotsValid) return "smm.crimbo.pickaxeLots contains malformed entries";
	if (!inp.madeValid) return "_smm.crimbo.gemPickaxeMade is malformed";
	if (inp.eventEnded) return "Crimbo event has ended";
	if (!inp.validEventEnd) return "smm.daily.crimboEventEnd is not a valid yyyyMMdd date";
	if (inp.daysLeft <= 1) return "last game day or later by smm.daily.crimboEventEnd";
	if (inp.closeOn) return "Crimbo closing phase is active";
	if (inp.closingNotice && inp.carried > 0) return "after the closing notice with " + inp.carried + " unsold pickaxe(s) carried over";
	if (!inp.shopRefreshed) return "shop did not refresh";
	if (!inp.rowVerified) return "Demonic Store pickaxe row not verified";
	if (!inp.marketOk) return "market inputs are unavailable, parked, or blocked";
	if (inp.effectiveDailyCap <= inp.madeTotal) return "daily gem-pickaxe cap reached (" + inp.madeTotal + "/" + inp.effectiveDailyCap + ")";
	if (inp.currentUnsold >= inp.maxStock) return "unsold pickaxe stock at or above max stock (" + inp.currentUnsold + "/" + inp.maxStock + ")";
	return "";
}
