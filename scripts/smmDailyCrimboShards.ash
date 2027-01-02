// smmDaily during Crimbo 2026: efficient shard of Helletite (12463) acquisition
// for Museum Top 10 by digging labyrinth crystal walls (0 adventures, works
// overdrunk, consumes 1 Crimbonium pickaxe per dig; #824).
//
// Pickaxe cost waterfall (cheapest first):
//   Tier 0: Owned spare Crimbonium pickaxes (above Museum reserve & resale ladder lots)
//   Tier 1: A Demonic Store ROW1794-1798 (1,000 elemental gems -> 1 pickaxe, cheapest color first)
//   Tier 2: Uncle P's Antiques ROW1761 (-5% discount pants + -10% sale coupon, strictly < Mall price)
//   Tier 3: Player Mall pickaxes (autoSatisfyWithNPCs=false, ONLY on final day / closing notice /
//           explicit opt-in crimboShardBuyMall=true), bought in small batches and dug immediately
//           so jackpots (66/6,666 shards or 11/111 pickaxes) stop further buying immediately.
//
// Safety invariants:
//   - Never visits Abuela's chrysalis or ROW1793 (shard -> 10 Hell diamonds).
//   - Never touches smm.crimbo.pickaxeLots / smm.crimbo.pickaxeHeld resale ladder lots.
//   - Report-only by default (smm.daily.crimboShardDig = report; rule 5.4).
//   - All live game I/O goes through smmDCSHIo() so every branch is tested offline.

import <smmDailyCrimboClose.ash>
import <smmDailyCrimboPickaxe.ash>
import <smmDailyCrimboLabyrinth.ash>

boolean smmDCSHSettings =
	smmDDeclare("crimboShardDig", "report", "Crimbo 2026 shard of Helletite digging (#824): off, report (default, rule 5.4: logs plan without spending or digging) or act")
	&& smmDDeclare("crimboShardBuffer", "15", "crimbo.shards: extra shard of Helletite copies above Museum Top 10 to buffer against last-day competition")
	&& smmDDeclare("crimboShardTarget", "0", "crimbo.shards: optional manual floor for shard of Helletite Display Case count (effective target is max(crimboShardTarget, goal.tenth + crimboShardBuffer))")
	&& smmDDeclare("crimboShardBudget", "50000000", "crimbo.shards: maximum Meat spent in one game day across gems, Uncle P's pickaxes/coupons, and Mall pickaxes")
	&& smmDDeclare("crimboShardBatch", "10", "crimbo.shards: maximum pickaxes bought per Mall batch before digging immediately so jackpots halt further buys")
	&& smmDDeclare("crimboShardBuyMall", "false", "crimbo.shards: opt-in to buy Mall pickaxes before the final day / closing notice (automatically allowed on final day or closing notice)")
	&& smmDDeclare("crimboShardMaxDigs", "250", "crimbo.shards: safety cap on crystal wall digs executed in one game day");

string kSmmDCSHSpentKey = "_smm.crimbo.shardSpent";
string kSmmDCSHDigsKey = "_smm.crimbo.shardDigs";
string kSmmDCSHGemRowsDoneKey = "_smm.crimbo.shardGemRowsDone";
string kSmmDCSHTriedSpotsKey = "_smm.crimbo.shardTriedSpots";
string kSmmDCSHReportKey = "_smm.crimbo.shardReport";
int kSmmDCSHMaxSpotRetries = 25;

record SmmDCSHDigSpot {
	string pos;
	int index;
	int x;
	int y;
	float distance;
	string element;
};

record SmmDCSHGemOption {
	string gem;
	int rowId;
	int spareGems;
	int gemsToBuy;
	int unitCost;
	int cashCost;
};

// ---------------------------------------------------------------------------
// Pure parts, tested offline

string smmDCSHModeFrom(string setting) {
	string mode = setting.to_lower_case();
	return (mode == "off" || mode == "act") ? mode : "report";
}

// Fail-closed URL guard: NEVER allow any chrysalis URL or ROW1793 (shard -> diamonds).
boolean smmDCSHUrlSafeFrom(string url) {
	if (url == "") return false;
	string low = url.to_lower_case();
	if (low.contains_text("chrysalis")) return false;
	if (create_matcher("whichrow=1793(?![0-9])", low).find()) return false;
	return true;
}

int smmDCSHTargetFrom(int tenth, int extraBuffer, int manualTarget) {
	int fromRank = tenth > 0 ? tenth + max(0, extraBuffer) : 0;
	return max(max(0, manualTarget), fromRank);
}

int smmDCSHShardsNeededFrom(int target, int displayed, int depositableInv) {
	return max(0, max(0, target) - max(0, displayed) - max(0, depositableInv));
}

// Owned spare Crimbonium pickaxes available for digging: never consumes Museum
// reserve copies or resale-ladder held lots.
int smmDCSHOwnedSparePickaxesFrom(int haveInv, int museumSpare, int ladderHeld) {
	return max(0, min(max(0, haveInv), max(0, museumSpare)) - max(0, ladderHeld));
}

boolean smmDCSHRowDoneHas(string stored, int rowId) {
	if (stored == "" || rowId <= 0) return false;
	string target = rowId.to_string();
	foreach i, part in split_string(stored, "\\|")
		if (part == target) return true;
	return false;
}

string smmDCSHRowDoneAdd(string stored, int rowId) {
	if (rowId <= 0 || smmDCSHRowDoneHas(stored, rowId)) return stored;
	return stored == "" ? rowId.to_string() : stored + "|" + rowId;
}

boolean smmDCSHSpotTriedHas(string stored, string pos) {
	if (stored == "" || pos == "") return false;
	foreach i, part in split_string(stored, ";")
		if (part == pos) return true;
	return false;
}

string smmDCSHSpotTriedAdd(string stored, string pos) {
	if (pos == "" || smmDCSHSpotTriedHas(stored, pos)) return stored;
	return stored == "" ? pos : stored + ";" + pos;
}

SmmDCSHGemOption [int] smmDCSHGemOptionsFrom(int [string] spareGems, int [string] gemOppCost,
		int [string] gemBuyLimit, string doneRows, int maxUnitPrice) {
	SmmDCSHGemOption [int] opts;
	foreach gemName, rowId in smmPXGemRowMap() {
		if (rowId == 1793 || smmDCSHRowDoneHas(doneRows, rowId)) continue;
		int spare = (spareGems contains gemName) ? max(0, spareGems[gemName]) : 0;
		int opp = (gemOppCost contains gemName) ? max(0, gemOppCost[gemName]) : 0;
		int lim = (gemBuyLimit contains gemName) ? max(0, gemBuyLimit[gemName]) : 0;
		int useSpare = min(1000, spare);
		int buyGems = 1000 - useSpare;
		if (buyGems > 0 && lim <= 0) continue;
		int spareVal = opp > 0 ? opp : lim;
		if (useSpare > 0 && spareVal <= 0) continue;
		int unitCost = smmDCCTopUpCostFrom(useSpare, spareVal) + smmDCCTopUpCostFrom(buyGems, lim);
		int cashCost = smmDCCTopUpCostFrom(buyGems, lim);
		if (unitCost <= 0) continue;
		if (maxUnitPrice > 0 && unitCost >= maxUnitPrice) continue;
		SmmDCSHGemOption opt;
		opt.gem = gemName;
		opt.rowId = rowId;
		opt.spareGems = useSpare;
		opt.gemsToBuy = buyGems;
		opt.unitCost = unitCost;
		opt.cashCost = cashCost;
		opts[count(opts)] = opt;
	}
	sort opts by value.rowId;
	sort opts by value.unitCost;
	return opts;
}

boolean smmDCSHUseCouponForRungFrom(boolean blackDay, boolean couponsOff, int couponPrice, int fullPrice, int villa) {
	if (blackDay || couponsOff || couponPrice <= 0 || fullPrice <= 0) return false;
	if (couponPrice >= kSmmDCPCouponCap || couponPrice * 10 >= fullPrice) return false;
	return villa > kSmmDCPCouponVilla;
}

int smmDCSHUnclePEffectiveCostFrom(int priceShown, int fullPrice, int villa, boolean blackDay, boolean couponsOff, int couponPrice) {
	if (priceShown <= 0 || fullPrice <= 0 || villa <= 0) return 0;
	if (smmDCSHUseCouponForRungFrom(blackDay, couponsOff, couponPrice, fullPrice, villa))
		return smmDCPPriceAt(fullPrice, villa - kSmmDCPCouponVilla) + couponPrice;
	return priceShown;
}

boolean smmDCSHUnclePRungWorthFrom(int priceShown, int fullPrice, int villa, boolean blackDay, boolean couponsOff, int couponPrice, int mallPickaxePrice) {
	if (mallPickaxePrice <= 0) return false;
	int eff = smmDCSHUnclePEffectiveCostFrom(priceShown, fullPrice, villa, blackDay, couponsOff, couponPrice);
	return eff > 0 && eff < mallPickaxePrice;
}

boolean smmDCSHMallAllowedFrom(boolean finalOn, boolean notice, boolean explicitOptIn) {
	return finalOn || notice || explicitOptIn;
}

// Fail-closed choice 1650 dig option selector: requires exactly one option
// containing "dig" and no leave/cancel verb.
int smmDCSHDigChoiceOptFrom(string [int] opts) {
	int found = 0;
	int matches = 0;
	foreach opt, label in opts {
		if (opt <= 0) continue;
		if (!create_matcher("(?i)\\bdig\\b", label).find()) continue;
		if (create_matcher("(?i)\\b(leave|walk away|back away|cancel|never\\s*mind|don't)\\b", label).find()) continue;
		found = opt;
		matches += 1;
	}
	return matches == 1 ? found : 0;
}

// Classify one dig attempt from shard & pickaxe inventory deltas.
// Note: jackpots can award +66/+6,666 shards or +11/+111 pickaxes (with or
// without an accompanying shard), so either shardsAfter > shardsBefore or
// pickAfter > pickBefore confirms a successful dig.
string smmDCSHDigResultFrom(int shardsBefore, int shardsAfter, int pickBefore, int pickAfter) {
	if (shardsAfter > shardsBefore || pickAfter > pickBefore) return "ok";
	if (shardsAfter == shardsBefore && pickAfter == pickBefore) return "already_dug";
	return "unexpected";
}

SmmDCSHDigSpot smmDCSHNextSpotFrom(SmmDCSHDigSpot [int] spots, string triedList) {
	SmmDCSHDigSpot empty;
	foreach i, s in spots {
		if (s.pos == "" || smmDCSHSpotTriedHas(triedList, s.pos)) continue;
		return s;
	}
	return empty;
}

SmmDCSHDigSpot [int] smmDCSHParseDigFile(string text) {
	SmmDCSHDigSpot [int] spots;
	if (text == "") return spots;
	foreach i, rawLine in split_string(text, "\\r?\\n") {
		if (rawLine == "") continue;
		string [int] f = split_string(rawLine, "\t");
		if (count(f) < 6 || !smmDCLPosOk(f[0])) continue;
		SmmDCSHDigSpot s;
		s.pos = f[0];
		s.index = f[1].to_int();
		s.x = f[2].to_int();
		s.y = f[3].to_int();
		s.distance = f[4].to_float();
		s.element = f[5];
		spots[count(spots)] = s;
	}
	return spots;
}

// ---------------------------------------------------------------------------
// Everything that touches the game goes through smmDCSHIo() so offline tests
// exercise the full waterfall and dig loop without touching KoL.

string smmDCSHTestIo;
string [int] smmDCSHTestNotes;
SmmDCSHDigSpot [int] smmDCSHTestSpots;

string smmDCSHDigFile() { return "smm-crimbo26-digs-" + my_id() + ".txt"; }

// Strictly player-Mall buy for Crimbonium pickaxes: disables autoSatisfyWithNPCs
// and autoSatisfyWithCoinmasters inside try/finally so KoLmafia's buy() can
// NEVER buy from Uncle P's rising-price NPC offer (#588, #824).
int smmDCSHBuyMallPickaxesLive(int quantity, int maxPrice, int maxSpend, int reserve) {
	item pickaxe = smmDCPPickaxe();
	if (pickaxe == $item[none] || my_id().to_int() < 1 || quantity < 1 || maxPrice < 1) return 0;
	if (current_round() > 0 || handling_choice()) return 0;
	if (get_property("smm.daily.buyFence") != "" || smmSpendDryRun() || !smmSpendStarted()) return 0;
	// smmSpendBuyBlock(pickaxe) also blocks whenever npc_price(pickaxe) > 0
	// (Uncle P's rising NPC offer, #588); check the two non-NPC buy blocks
	// explicitly here and disable autoSatisfyWithNPCs/Coinmasters below so
	// KoLmafia's buy() only buys from player Mall shops.
	if (smmPXGemPendingBlocksItem(smmDGet(kSmmPXGemPendingKey), "Crimbonium pickaxe")) return 0;
	if (smmMuseumPauseBlocksBuy(smmMuseumPause(pickaxe))) return 0;
	float avg = smmSpendAveragePrice(pickaxe);
	int limit = smmDailyPurchaseLimit(maxPrice, avg);
	if (limit < 1) return 0;
	int allowed = smmSpendClosingBuyQtyFrom(quantity, limit, maxSpend, my_meat(), reserve);
	if (allowed < 1) return 0;
	string savedNpc = get_property("autoSatisfyWithNPCs");
	string savedCoin = get_property("autoSatisfyWithCoinmasters");
	int beforeMeat = my_meat();
	int beforeItem = item_amount(pickaxe);
	string markerId = "s" + now_to_int();
	int bought = 0;
	try {
		set_property("autoSatisfyWithNPCs", "false");
		set_property("autoSatisfyWithCoinmasters", "false");
		logprint("smmDaily spend BEGIN " + markerId);
		bought = buy(allowed, pickaxe, limit);
	} finally {
		logprint("smmDaily spend END " + markerId);
		set_property("autoSatisfyWithNPCs", savedNpc);
		set_property("autoSatisfyWithCoinmasters", savedCoin);
	}
	int observed = max(0, beforeMeat - my_meat());
	int logged = 0;
	if (bought > 0 && observed < bought * limit) {
		string [int] logs = session_logs(1);
		if (count(logs) > 0) logged = smmSpendBuyLoggedBetween(logs[0], markerId, pickaxe);
	}
	SmmSpendBuyCharge charge = smmSpendBuyChargeFrom(bought, limit, observed, logged);
	smmSpendBookShared(charge.charged, charge.logAdjustmentDelta);
	return max(0, item_amount(pickaxe) - beforeItem);
}

string smmDCSHIo(string op, string arg) {
	if (smmDTestMode) {
		if (smmDCSHTestIo == "") abort("smmDCSHIo: a test called '" + op + "' with no stand-in");
		return call string smmDCSHTestIo(op, arg);
	}
	item shard = smmDCItem("shard of Helletite");
	item pickaxe = smmDCPPickaxe();
	item coupon = smmDCPCoupon();
	switch (op) {
		case "today": return smmGameDate();
		case "epoch": return smmDEpoch();
		case "gemhistoryblock": {
			string dayKey = smmDCPGemDayKey(smmDEpoch(), smmGameDate().to_int());
			SmmPXGemHistory h = smmDCPGemHistory(dayKey, arg == "verify");
			if (h.block != "") return h.block;
			return h.used.total >= 1 ? "daily gem-to-pickaxe exchange limit (1/day, #750) already reached" : "";
		}
		case "refreshinv": return cli_execute("refresh inventory").to_string();
		case "sharddisplay": return shard == $item[none] ? "0" : display_amount(shard).to_string();
		case "shardinv": return shard == $item[none] ? "0" : item_amount(shard).to_string();
		case "shardkeep": return shard == $item[none] ? "0" : smmMuseumDepositKeep(shard).to_string();
		case "shardtenth": {
			if (shard == $item[none]) return "0";
			SmmMuseumGoal g = smmMuseumGoal(shard);
			return g.known ? g.tenth.to_string() : "0";
		}
		case "depositshards": {
			int qty = arg.to_int();
			if (shard == $item[none] || qty <= 0) return "0";
			int before = display_amount(shard);
			boolean ok = smmMuseumPut(qty, shard);
			return max(0, display_amount(shard) - before).to_string();
		}
		case "pickinv": return pickaxe == $item[none] ? "0" : item_amount(pickaxe).to_string();
		case "pickspare": return pickaxe == $item[none] ? "0" : smmMuseumSpareCopies(pickaxe).to_string();
		case "pickmall": return smmDCPickaxeMall().to_string();
		case "pickcap": return pickaxe == $item[none] ? "0" : smmPriceCap(smmSpendAveragePrice(pickaxe)).to_string();
		case "meat": return my_meat().to_string();
		case "meatreserve": return max(smmDSettingInt("meatReserve"), smmSpendMeatReserve()).to_string();
		case "fenced": return (get_property("smm.daily.buyFence") != "").to_string();
		case "dryrun": return smmSpendDryRun().to_string();
		case "spendstarted": return smmSpendStarted().to_string();
		case "storeopen": {
			coinmaster store = "A Demonic Store".to_coinmaster();
			return (store != $coinmaster[none] && is_accessible(store)).to_string();
		}
		case "demonicshop": return visit_url(kSmmDCPGemShopUrl);
		case "gemdescid": {
			item g = smmDCItem(arg);
			return g == $item[none] ? "" : g.descid;
		}
		case "gemspare": {
			item g = smmDCItem(arg);
			return g == $item[none] ? "0" : smmDCGemsForMarket(g).to_string();
		}
		case "geminv": {
			item g = smmDCItem(arg);
			return g == $item[none] ? "0" : item_amount(g).to_string();
		}
		case "gemopp": {
			item g = smmDCItem(arg);
			return g == $item[none] ? "0" : max(round(smmDCValue(g)), mall_price(g)).to_string();
		}
		case "gemlimit": {
			item g = smmDCItem(arg);
			if (g == $item[none] || smmSpendBuyBlock(g) != "") return "0";
			return smmPriceCap(smmSpendAveragePrice(g)).to_string();
		}
		case "buygems": {
			string [int] p = split_string(arg, "\\|");
			item g = smmDCItem(p[0]);
			int qty = p[1].to_int();
			int lim = p[2].to_int();
			int maxSp = p[3].to_int();
			int res = p[4].to_int();
			return smmSpendClosingBuy(qty, g, lim, maxSp, res, "crimbo.shards gem-to-pickaxe (#824)").to_string();
		}
		case "craftgemrow": {
			int rowId = arg.to_int();
			string url = kSmmDCPGemBuyUrl + rowId + "&pwd=" + my_hash();
			if (!smmDCSHUrlSafeFrom(url)) abort("smmDCSHIo: blocked unsafe URL " + url);
			return visit_url(url);
		}
		case "unclepshop": return visit_url(kSmmDCPShopUrl);
		case "unclepbuy": {
			string url = kSmmDCPBuyUrl + my_hash();
			if (!smmDCSHUrlSafeFrom(url)) abort("smmDCSHIo: blocked unsafe URL " + url);
			return visit_url(url);
		}
		case "blackday": return smmDCPIo("blackday");
		case "couponprice": return smmDCPIo("couponprice");
		case "couponhave": return smmDCPIo("couponhave");
		case "couponbuy": return smmDCPIo("couponbuy", arg);
		case "couponuse": return smmDCPIo("couponuse");
		case "logmark": return smmDCPIo("logmark", arg);
		case "sessionlog": return smmDCPIo("sessionlog");
		case "pants": return smmDCPIo("pants");
		case "discountpants": return smmDCPIo("discountpants");
		case "equippants": return smmDCPIo("equippants", arg);
		case "buymallpickaxe": {
			string [int] p = split_string(arg, "\\|");
			return smmDCSHBuyMallPickaxesLive(p[0].to_int(), p[1].to_int(), p[2].to_int(), p[3].to_int()).to_string();
		}
		case "refreshmap": return smmDCLRefreshMapOnce().to_string();
		case "digspots": return file_to_buffer(smmDCSHDigFile()).to_string();
		case "digvisit": {
			string url = "crimbo26.php?action=digchoice&pos=" + arg;
			if (!smmDCSHUrlSafeFrom(url)) abort("smmDCSHIo: blocked unsafe URL " + url);
			return visit_url(url, false);
		}
		case "choice": return handling_choice().to_string();
		case "choiceid": return last_choice().to_string();
		case "choiceopts": return smmDGTFormatChoiceOpts(available_choice_options());
		case "choose": return run_choice(arg.to_int(), false);
		case "leave": {
			string url = "crimbo26.php?action=leave";
			if (!smmDCSHUrlSafeFrom(url)) abort("smmDCSHIo: blocked unsafe URL " + url);
			visit_url(url, false);
			return (!handling_choice() && current_round() == 0).to_string();
		}
	}
	abort("smmDCSHIo: unknown operation " + op);
	return "";
}
string smmDCSHIo(string op) { return smmDCSHIo(op, ""); }
int smmDCSHIoInt(string op, string arg) { return smmDCSHIo(op, arg).to_int(); }
int smmDCSHIoInt(string op) { return smmDCSHIo(op, "").to_int(); }

void smmDCSHNote(string text) {
	if (smmDTestMode) { smmDCSHTestNotes[count(smmDCSHTestNotes)] = text; return; }
	smmDLog("crimbo.shards", "NOTE", text);
}

void smmDCSHAlert(string text) {
	print("SMM_DAILY_ALERT crimbo.shards: " + text, "red");
	smmDCSHNote("ALERT: " + text);
}

// ---------------------------------------------------------------------------
// Wall digger (0 adventures, works sober or overdrunk)

record SmmDCSHDigOutcome {
	boolean ok;
	boolean halted;
	int shardsGained;
	string reason;
};

SmmDCSHDigOutcome smmDCSHDigOne(SmmDCSHDigSpot [int] spots) {
	SmmDCSHDigOutcome out;
	int retries = 0;
	while (retries < kSmmDCSHMaxSpotRetries) {
		SmmDCSHDigSpot spot = smmDCSHNextSpotFrom(spots, smmDGet(kSmmDCSHTriedSpotsKey));
		if (spot.pos == "") {
			out.reason = "no untried frontier dig spots left";
			return out;
		}
		int shardsBefore = smmDCSHIoInt("shardinv");
		int pickBefore = smmDCSHIoInt("pickinv");
		if (pickBefore < 1) {
			out.reason = "no Crimbonium pickaxe in inventory";
			return out;
		}
		string page = smmDCSHIo("digvisit", spot.pos);
		if (smmDCSHIo("choice") != "true" || smmDCSHIo("choiceid") != "1650") {
			boolean leftOk = smmDCSHIo("leave") == "true";
			if (!leftOk || smmDCSHIo("choice") == "true") {
				out.halted = true;
				out.reason = "unexpected open choice or combat at dig spot " + spot.pos;
				return out;
			}
			smmDSet(kSmmDCSHTriedSpotsKey, smmDCSHSpotTriedAdd(smmDGet(kSmmDCSHTriedSpotsKey), spot.pos));
			retries += 1;
			continue;
		}
		string [int] opts = smmDGTParseChoiceOpts(smmDCSHIo("choiceopts"));
		int digOpt = smmDCSHDigChoiceOptFrom(opts);
		if (digOpt <= 0) {
			smmDCSHIo("leave");
			out.halted = true;
			out.reason = "ambiguous or missing Dig option in choice 1650 at " + spot.pos;
			return out;
		}
		string resPage = smmDCSHIo("choose", digOpt.to_string());
		boolean leftOk = smmDCSHIo("leave") == "true";
		int shardsAfter = smmDCSHIoInt("shardinv");
		int pickAfter = smmDCSHIoInt("pickinv");
		string verdict = smmDCSHDigResultFrom(shardsBefore, shardsAfter, pickBefore, pickAfter);
		smmDSet(kSmmDCSHTriedSpotsKey, smmDCSHSpotTriedAdd(smmDGet(kSmmDCSHTriedSpotsKey), spot.pos));
		if (!leftOk) {
			out.halted = true;
			out.reason = "choice or combat left open after digging " + spot.pos;
			return out;
		}
		if (verdict == "ok") {
			out.ok = true;
			out.shardsGained = max(0, shardsAfter - shardsBefore);
			smmDSet(kSmmDCSHDigsKey, (smmDGet(kSmmDCSHDigsKey).to_int() + 1).to_string());
			string got = smmDCLAcquiredText(smmDCLAcquired(resPage));
			smmDCSHNote("dug " + spot.pos + " (dist " + round(spot.distance) + ", " + spot.element + "): +" + out.shardsGained + " shard(s)"
				+ (got != "" ? " [" + got + "]" : ""));
			return out;
		}
		if (verdict == "already_dug") {
			retries += 1;
			continue;
		}
		out.halted = true;
		out.reason = "unexpected dig delta at " + spot.pos + " (shards " + shardsBefore + "->" + shardsAfter + ", pickaxes " + pickBefore + "->" + pickAfter + ")";
		return out;
	}
	out.reason = "reached max spot retries (" + kSmmDCSHMaxSpotRetries + ") without an undug wall";
	return out;
}

int smmDCSHDepositHeldShards() {
	int inv = smmDCSHIoInt("shardinv");
	int keep = smmDCSHIoInt("shardkeep");
	int dep = max(0, inv - keep);
	if (dep <= 0) return 0;
	return smmDCSHIoInt("depositshards", dep.to_string());
}

int smmDCSHShardsStillNeeded(int target) {
	int disp = smmDCSHIoInt("sharddisplay");
	int inv = max(0, smmDCSHIoInt("shardinv") - smmDCSHIoInt("shardkeep"));
	return smmDCSHShardsNeededFrom(target, disp, inv);
}

int smmDCSHOwnedSparesNow() {
	int ladderHeld = max(0, smmDGet(kSmmPXHeldKey).to_int());
	return smmDCSHOwnedSparePickaxesFrom(smmDCSHIoInt("pickinv"), smmDCSHIoInt("pickspare"), ladderHeld);
}

// ---------------------------------------------------------------------------
// Task callbacks

string smmDCSHMode() { return smmDCSHModeFrom(smmDSetting("crimboShardDig")); }

string smmDCSHReady() {
	if (smmDCSHMode() == "off") return "smm.daily.crimboShardDig is off";
	if (smmDCEventEnded()) return "Crimbo 2026 has ended";
	if (!smmDTestMode && (smmDCItem("shard of Helletite") == $item[none] || smmDCPPickaxe() == $item[none]))
		return "this KoLmafia does not know shard of Helletite or Crimbonium pickaxe";
	return "";
}

void smmDCSHRun() {
	string mode = smmDCSHMode();
	if (mode == "off" || smmDCEventEnded()) return;
	boolean act = mode == "act";

	if (smmDGet(kSmmPXGemPendingKey) != "") {
		string msg = "pending gem-pickaxe craft quarantine open; shard digging paused until reconciled";
		smmDSet(kSmmDCSHReportKey, "crimbo.shards [" + mode + "]: " + msg);
		smmDCSHAlert(msg);
		return;
	}

	int tenth = smmDCSHIoInt("shardtenth");
	int target = smmDCSHTargetFrom(tenth, smmDSettingInt("crimboShardBuffer"), smmDSettingInt("crimboShardTarget"));
	if (target <= 0) {
		string msg = "no Museum Top-10 ranking or crimboShardTarget set; skipped";
		smmDSet(kSmmDCSHReportKey, "crimbo.shards [" + mode + "]: " + msg);
		smmDCSHNote(msg);
		return;
	}

	int depositedStart = act ? smmDCSHDepositHeldShards() : 0;
	int needed = smmDCSHShardsStillNeeded(target);
	if (needed <= 0) {
		string msg = "shard of Helletite already at target (" + smmDCSHIoInt("sharddisplay") + "/" + target + ")"
			+ (depositedStart > 0 ? " after depositing " + depositedStart : "");
		smmDSet(kSmmDCSHReportKey, "crimbo.shards [" + mode + "]: " + msg);
		smmDCSHNote(msg);
		return;
	}

	int maxDigs = max(0, smmDSettingInt("crimboShardMaxDigs"));
	int digsDone = max(0, smmDGet(kSmmDCSHDigsKey).to_int());
	int digsLeft = max(0, maxDigs - digsDone);
	int budget = max(0, smmDSettingInt("crimboShardBudget"));
	int spentToday = max(0, smmDGet(kSmmDCSHSpentKey).to_int());
	int budgetLeft = max(0, budget - spentToday);
	int reserve = smmDCSHIoInt("meatreserve");
	int batchSize = max(1, smmDSettingInt("crimboShardBatch"));
	SmmDCCPhase phase = smmDCCPhaseNow();
	boolean mallAllowed = smmDCSHMallAllowedFrom(phase.finalOn, phase.notice, smmDSettingBool("crimboShardBuyMall"));

	// Load frontier dig spots (refreshing the map once if empty/exhausted).
	SmmDCSHDigSpot [int] spots = smmDTestMode && count(smmDCSHTestSpots) > 0
		? smmDCSHTestSpots : smmDCSHParseDigFile(smmDCSHIo("digspots"));
	if (smmDCSHNextSpotFrom(spots, smmDGet(kSmmDCSHTriedSpotsKey)).pos == "") {
		if (smmDCSHIo("refreshmap") == "true") {
			spots = smmDTestMode && count(smmDCSHTestSpots) > 0
				? smmDCSHTestSpots : smmDCSHParseDigFile(smmDCSHIo("digspots"));
		}
	}
	if (smmDCSHNextSpotFrom(spots, smmDGet(kSmmDCSHTriedSpotsKey)).pos == "") {
		string msg = "no undug frontier spots found on today's map (need " + needed + " shards for target " + target + ")";
		smmDSet(kSmmDCSHReportKey, "crimbo.shards [" + mode + "]: " + msg);
		smmDCSHNote(msg);
		return;
	}

	int ownedSpares = smmDCSHOwnedSparesNow();
	int mallPrice = smmDCSHIoInt("pickmall");
	int mallCap = smmDCSHIoInt("pickcap");
	int digCountRun = 0;
	int gainedRun = 0;
	int spentRun = 0;
	boolean halted = false;
	boolean digBlocked = false;
	string haltWhy = "";

	// --- Tier 0: Owned spare pickaxes ---
	int tier0Use = min(needed, min(ownedSpares, digsLeft));
	if (tier0Use > 0) {
		if (!act) {
			smmDCSHNote("report Tier 0: would dig " + tier0Use + " owned spare pickaxe(s)");
			needed = max(0, needed - tier0Use);
			digsLeft = max(0, digsLeft - tier0Use);
		} else {
			while (!halted && !digBlocked && needed > 0 && digsLeft > 0 && smmDCSHOwnedSparesNow() > 0) {
				SmmDCSHDigOutcome res = smmDCSHDigOne(spots);
				if (res.halted) { halted = true; digBlocked = true; haltWhy = res.reason; break; }
				if (!res.ok) { digBlocked = true; smmDCSHNote("Tier 0 dig stopped: " + res.reason); break; }
				digCountRun += 1; digsLeft -= 1; gainedRun += res.shardsGained;
				smmDCSHDepositHeldShards();
				needed = smmDCSHShardsStillNeeded(target);
			}
		}
	}

	// Read common purchase guards for Tiers 1-3.
	boolean fenced = smmDCSHIo("fenced") == "true";
	boolean dryRun = smmDCSHIo("dryrun") == "true";
	boolean started = smmDCSHIo("spendstarted") == "true";
	boolean canSpend = !fenced && !dryRun && started;

	// --- Tier 1: A Demonic Store ROW1794-1798 (1,000 elemental gems -> 1 pickaxe) ---
	// Enforces the unconditional 1-gem-exchange-per-day ceiling across all tasks
	// and manual uses (#750), writes kSmmPXGemPendingKey quarantine before the
	// request, verifies inventory refresh, and updates shared gem-exchange counters.
	if (!halted && !digBlocked && needed > 0 && digsLeft > 0
			&& smmDCSHNextSpotFrom(spots, smmDGet(kSmmDCSHTriedSpotsKey)).pos != ""
			&& smmDCSHIo("storeopen") == "true") {
		string gemHistBlock = smmDGet(kSmmPXGemStopKey) != ""
			? ("gem-pickaxe crafting stopped today: " + smmDGet(kSmmPXGemStopKey))
			: smmDCSHIo("gemhistoryblock", act ? "verify" : "");
		if (gemHistBlock != "") {
			smmDCSHNote("Tier 1 skipped: " + gemHistBlock);
		} else {
			int [string] spareGems;
			int [string] gemOpp;
			int [string] gemLim;
			foreach gemName, rowId in smmPXGemRowMap() {
				spareGems[gemName] = smmDCSHIoInt("gemspare", gemName);
				gemOpp[gemName] = smmDCSHIoInt("gemopp", gemName);
				gemLim[gemName] = smmDCSHIoInt("gemlimit", gemName);
			}
			SmmDCSHGemOption [int] gemOpts = smmDCSHGemOptionsFrom(spareGems, gemOpp, gemLim,
				smmDGet(kSmmDCSHGemRowsDoneKey), mallPrice);
			string shopHtml = count(gemOpts) > 0 ? smmDCSHIo("demonicshop") : "";
			foreach i, opt in gemOpts {
				if (halted || needed <= 0 || digsLeft <= 0) break;
				string descId = smmDCSHIo("gemdescid", opt.gem);
				if (!smmPXGemRowOkFrom(shopHtml, opt.rowId, opt.gem, descId)) continue;
				if (opt.cashCost > budgetLeft) continue;
				if (opt.gemsToBuy > 0 && (!canSpend || smmDCSHIoInt("meat") - opt.cashCost < reserve)) continue;
				if (!act) {
					smmDCSHNote("report Tier 1: would craft 1 pickaxe via ROW" + opt.rowId + " (" + opt.gem
						+ ", spare " + opt.spareGems + ", buy " + opt.gemsToBuy + ", est cost " + opt.unitCost + ", cash " + opt.cashCost + "; max 1/day #750) and dig");
					needed = max(0, needed - 1);
					digsLeft = max(0, digsLeft - 1);
					budgetLeft = max(0, budgetLeft - opt.cashCost);
					break; // unconditional 1/day ceiling (#750)
				}
				int meatBefore = smmDCSHIoInt("meat");
				boolean gemReady = true;
				if (opt.gemsToBuy > 0) {
					int gotG = smmDCSHIoInt("buygems", opt.gem + "|" + opt.gemsToBuy + "|" + gemLim[opt.gem] + "|" + budgetLeft + "|" + reserve);
					int paidG = max(0, meatBefore - smmDCSHIoInt("meat"));
					spentRun += paidG;
					budgetLeft = max(0, budgetLeft - paidG);
					smmDSet(kSmmDCSHSpentKey, (smmDGet(kSmmDCSHSpentKey).to_int() + paidG).to_string());
					if (gotG < opt.gemsToBuy) gemReady = false;
				}
				if (!gemReady || smmDCSHIoInt("geminv", opt.gem) < 1000) break;
				string epochNow = smmDCSHIo("epoch");
				int todayInt = smmDCSHIoInt("today");
				string dayKey = smmDCPGemDayKey(epochNow, todayInt);
				string elem = smmPXGemElemFrom(opt.gem);
				int pickBefore = smmDCSHIoInt("pickinv");
				int gemBefore = smmDCSHIoInt("geminv", opt.gem);
				int meatTxBefore = smmDCSHIoInt("meat");
				string prevMadeRaw = smmDGet(kSmmPXGemMadeKey);
				string pendingRec = smmPXGemPendingFormat(epochNow, opt.rowId, opt.gem, elem, opt.unitCost,
					pickBefore, gemBefore, meatTxBefore, smmDGet(kSmmPXLotsKey), max(0, smmDGet(kSmmPXHeldKey).to_int()),
					max(0, smmDGet(kSmmDCPUnlistedKey).to_int()), prevMadeRaw);
				smmDSet(kSmmPXGemPendingKey, pendingRec);
				if (smmDGet(kSmmPXGemPendingKey) != pendingRec) {
					halted = true;
					haltWhy = "Tier 1 pending quarantine record not verified; no exchange sent";
					break;
				}
				string resp = smmDCSHIo("craftgemrow", opt.rowId.to_string());
				if (smmDCSHIo("refreshinv") != "true") {
					smmDSet(kSmmPXGemStopKey, "inventory refresh incomplete after crimbo.shards ROW" + opt.rowId);
					halted = true;
					haltWhy = "Tier 1 inventory refresh incomplete after ROW" + opt.rowId + "; reconcile smm.crimbo.gemPickaxePending";
					break;
				}
				int pickAfter = smmDCSHIoInt("pickinv");
				int gemAfter = smmDCSHIoInt("geminv", opt.gem);
				int meatTxAfter = smmDCSHIoInt("meat");
				if (pickAfter == pickBefore + 1 && gemAfter == gemBefore - 1000 && meatTxAfter == meatTxBefore) {
					string postMade = smmPXGemMadeIncrement(prevMadeRaw, elem);
					smmDSet(kSmmPXGemMadeKey, postMade);
					if (dayKey != "") smmDSet(kSmmPXGemUsedKey, dayKey + ":" + postMade);
					smmDSet(kSmmDCSHGemRowsDoneKey, smmDCSHRowDoneAdd(smmDGet(kSmmDCSHGemRowsDoneKey), opt.rowId));
					smmDSet(kSmmPXGemPendingKey, "");
					smmDCSHNote("Tier 1: crafted 1 pickaxe via ROW" + opt.rowId + " (" + opt.gem + ")");
					SmmDCSHDigOutcome res = smmDCSHDigOne(spots);
					if (res.halted) { halted = true; digBlocked = true; haltWhy = res.reason; break; }
					if (!res.ok) { digBlocked = true; smmDCSHNote("Tier 1 dig stopped: " + res.reason); break; }
					digCountRun += 1; digsLeft -= 1; gainedRun += res.shardsGained;
					smmDCSHDepositHeldShards();
					needed = smmDCSHShardsStillNeeded(target);
					while (!halted && !digBlocked && needed > 0 && digsLeft > 0 && smmDCSHOwnedSparesNow() > 0) {
						SmmDCSHDigOutcome jRes = smmDCSHDigOne(spots);
						if (jRes.halted) { halted = true; digBlocked = true; haltWhy = jRes.reason; break; }
						if (!jRes.ok) { digBlocked = true; smmDCSHNote("Tier 1 jackpot dig stopped: " + jRes.reason); break; }
						digCountRun += 1; digsLeft -= 1; gainedRun += jRes.shardsGained;
						smmDCSHDepositHeldShards();
						needed = smmDCSHShardsStillNeeded(target);
					}
					break; // unconditional 1/day ceiling (#750)
				} else if (pickAfter == pickBefore && gemAfter == gemBefore && meatTxAfter == meatTxBefore
						&& !create_matcher("(?i)You acquire", resp).find()) {
					smmDSet(kSmmDCSHGemRowsDoneKey, smmDCSHRowDoneAdd(smmDGet(kSmmDCSHGemRowsDoneKey), opt.rowId));
					smmDSet(kSmmPXGemStopKey, "ROW" + opt.rowId + " returned no pickaxe (confirmed daily limit no-op)");
					smmDSet(kSmmPXGemPendingKey, "");
					smmDCSHNote("Tier 1: ROW" + opt.rowId + " (" + opt.gem + ") returned no pickaxe (confirmed daily limit no-op); stopping Tier 1");
					break;
				} else {
					smmDSet(kSmmPXGemStopKey, "unexpected Tier 1 delta on ROW" + opt.rowId);
					halted = true;
					haltWhy = "unexpected Tier 1 delta on ROW" + opt.rowId + " (pick " + pickBefore + "->" + pickAfter + ", gem " + gemBefore + "->" + gemAfter + "); reconcile smm.crimbo.gemPickaxePending";
					break;
				}
			}
		}
	}

	// --- Tier 2: Uncle P's Antiques ROW1761 (-5% discount pants + -10% coupon, strictly < Mall price) ---
	if (!halted && !digBlocked && needed > 0 && digsLeft > 0 && budgetLeft > 0 && mallPrice > 0
			&& smmDCSHNextSpotFrom(spots, smmDGet(kSmmDCSHTriedSpotsKey)).pos != "" && (canSpend || !act)) {
		string discountPants = smmDCSHIo("discountpants");
		string prevPants = "";
		boolean swappedPants = false;
		if (discountPants != "" && act) {
			prevPants = smmDCSHIo("pants");
			if (smmDCSHIo("equippants", discountPants) == "true") {
				swappedPants = true;
				smmDCSHNote("Tier 2: equipped " + discountPants + " for -5% Uncle P discount");
			}
		}
		try {
			SmmDCPPage page = smmDCPParsePage(smmDCSHIo("unclepshop"));
			if (page.ok) {
				if (!act && discountPants != "" && page.villa > kSmmDCPPantsVilla) {
					page.villa -= kSmmDCPPantsVilla;
					page.price = smmDCPPriceAt(page.full, page.villa);
				}
				boolean blackDay = smmDCSHIo("blackday") == "true";
				boolean couponsOff = smmDGet(kSmmDCPCouponsOffKey) != "";
				int couponPrice = couponsOff ? 0 : smmDCSHIoInt("couponprice");
				int plainVilla = blackDay ? min(kSmmDCPVillaFull, page.villa + kSmmDCPCouponVilla) : page.villa;
				int reportMeat = smmDCSHIoInt("meat");
				int tries = 0;
				while (!halted && !digBlocked && needed > 0 && digsLeft > 0 && tries < kSmmDCPMaxRungs
						&& smmDCSHNextSpotFrom(spots, smmDGet(kSmmDCSHTriedSpotsKey)).pos != "") {
					if (act && smmDCSHOwnedSparesNow() > 0) {
						while (!halted && !digBlocked && needed > 0 && digsLeft > 0 && smmDCSHOwnedSparesNow() > 0) {
							SmmDCSHDigOutcome jRes = smmDCSHDigOne(spots);
							if (jRes.halted) { halted = true; digBlocked = true; haltWhy = jRes.reason; break; }
							if (!jRes.ok) { digBlocked = true; smmDCSHNote("Tier 2 spare/jackpot dig stopped: " + jRes.reason); break; }
							digCountRun += 1; digsLeft -= 1; gainedRun += jRes.shardsGained;
							smmDCSHDepositHeldShards();
							needed = smmDCSHShardsStillNeeded(target);
						}
						continue;
					}
					tries += 1;
					if (!smmDCSHUnclePRungWorthFrom(page.price, page.full, page.villa, blackDay, couponsOff, couponPrice, mallPrice)) break;
					boolean wantCoupon = smmDCSHUseCouponForRungFrom(blackDay, couponsOff, couponPrice, page.full, page.villa);
					int couponLim = wantCoupon ? smmDCPCouponLimit(page.full) : 0;
					int estPickPrice = wantCoupon ? smmDCPPriceAt(page.full, page.villa - kSmmDCPCouponVilla) : page.price;
					int worstTotal = estPickPrice + couponLim;
					if (worstTotal > budgetLeft) break;
					if ((act ? smmDCSHIoInt("meat") : reportMeat) - worstTotal < reserve) break;
					if (!act) {
						int eff = smmDCSHUnclePEffectiveCostFrom(page.price, page.full, page.villa, blackDay, couponsOff, couponPrice);
						smmDCSHNote("report Tier 2: would buy Uncle P rung " + page.rung + " for ~" + eff + " (mall " + mallPrice + ")"
							+ (wantCoupon ? " with coupon" : "") + " and dig");
						reportMeat -= eff;
						budgetLeft = max(0, budgetLeft - eff);
						needed = max(0, needed - 1);
						digsLeft = max(0, digsLeft - 1);
						blackDay = false;
						page.full += kSmmDCPStep;
						page.rung += 1;
						page.villa = plainVilla;
						page.price = smmDCPPriceAt(page.full, page.villa);
						continue;
					}
					if (wantCoupon) {
						int cMeatBefore = smmDCSHIoInt("meat");
						int cHadBefore = smmDCSHIoInt("couponhave");
						string seg = smmDCSHIo("today") + "-sh-" + tries;
						smmDCSHIo("logmark", "BEGIN " + seg);
						smmDCSHIo("couponbuy", couponLim.to_string());
						smmDCSHIo("logmark", "END " + seg);
						int cLogged = smmDCPCouponLogCost(smmDCSHIo("sessionlog"), seg);
						int cMeatAfter = smmDCSHIoInt("meat");
						SmmDCPCouponCheck chk = smmDCPCouponCheckFrom(couponLim, cMeatBefore, cMeatAfter, cLogged, cHadBefore, smmDCSHIoInt("couponhave"));
						if (!chk.ok) {
							couponsOff = true;
							smmDCSHNote("Tier 2 coupon skipped: " + chk.reason);
							if (chk.stop) { halted = true; haltWhy = "Uncle P coupon check failed: " + chk.reason; break; }
							continue;
						}
						spentRun += chk.paid;
						budgetLeft = max(0, budgetLeft - chk.paid);
						smmDSet(kSmmDCSHSpentKey, (smmDGet(kSmmDCSHSpentKey).to_int() + chk.paid).to_string());
						smmDCSHIo("couponuse");
						page = smmDCPParsePage(smmDCSHIo("unclepshop"));
						blackDay = smmDCSHIo("blackday") == "true";
						if (!page.ok) { halted = true; haltWhy = "Uncle P page invalid after coupon: " + page.problem; break; }
					}
					if (page.buyDisabled || page.price >= mallPrice || page.price > budgetLeft || smmDCSHIoInt("meat") - page.price < reserve) break;
					int mBefore = smmDCSHIoInt("meat");
					int pBefore = smmDCSHIoInt("pickinv");
					string buyHtml = smmDCSHIo("unclepbuy");
					int mAfter = smmDCSHIoInt("meat");
					int pAfter = smmDCSHIoInt("pickinv");
					int spentMsg = smmDCPSpentFrom(buyHtml);
					int paid = smmDCPPaidFrom(mBefore, mAfter, spentMsg);
					if (paid > 0) {
						spentRun += paid;
						budgetLeft = max(0, budgetLeft - paid);
						smmDSet(kSmmDCSHSpentKey, (smmDGet(kSmmDCSHSpentKey).to_int() + paid).to_string());
					}
					SmmDCPPage after = smmDCPParsePage(smmDCSHIo("unclepshop"));
					blackDay = smmDCSHIo("blackday") == "true";
					string prob = smmDCPAfterBuyProblem(page.price, mBefore, mAfter, spentMsg, pBefore, pAfter, page.full, after);
					if (prob != "") { halted = true; haltWhy = "Uncle P pickaxe purchase check failed: " + prob; break; }
					smmDCSHNote("Tier 2: bought 1 Uncle P pickaxe for " + paid + " (mall " + mallPrice + ")");
					page = after;
					SmmDCSHDigOutcome res = smmDCSHDigOne(spots);
					if (res.halted) { halted = true; digBlocked = true; haltWhy = res.reason; break; }
					if (!res.ok) { digBlocked = true; smmDCSHNote("Tier 2 dig stopped: " + res.reason); break; }
					digCountRun += 1; digsLeft -= 1; gainedRun += res.shardsGained;
					smmDCSHDepositHeldShards();
					needed = smmDCSHShardsStillNeeded(target);
				}
			}
		} finally {
			if (swappedPants) {
				if (smmDCSHIo("equippants", prevPants) != "true")
					smmDCSHAlert("could not restore pants to " + (prevPants == "" ? "none" : prevPants));
			}
		}
	}

	// --- Tier 3: Mall pickaxes in small batches (ONLY on final day / notice / explicit opt-in) ---
	if (!halted && !digBlocked && needed > 0 && digsLeft > 0 && budgetLeft > 0 && mallAllowed && mallCap > 0 && (canSpend || !act)) {
		int reportMeat = smmDCSHIoInt("meat");
		while (!halted && !digBlocked && needed > 0 && digsLeft > 0
				&& smmDCSHNextSpotFrom(spots, smmDGet(kSmmDCSHTriedSpotsKey)).pos != "") {
			if (act && smmDCSHOwnedSparesNow() > 0) {
				while (!halted && !digBlocked && needed > 0 && digsLeft > 0 && smmDCSHOwnedSparesNow() > 0) {
					SmmDCSHDigOutcome jRes = smmDCSHDigOne(spots);
					if (jRes.halted) { halted = true; digBlocked = true; haltWhy = jRes.reason; break; }
					if (!jRes.ok) { digBlocked = true; smmDCSHNote("Tier 3 spare/jackpot dig stopped: " + jRes.reason); break; }
					digCountRun += 1; digsLeft -= 1; gainedRun += jRes.shardsGained;
					smmDCSHDepositHeldShards();
					needed = smmDCSHShardsStillNeeded(target);
				}
				continue;
			}
			if (budgetLeft < mallCap) break;
			// Before any dig has succeeded today, probe with 1 pickaxe so stale frontier spots never waste a full batch.
			int effectiveBatch = (act && digsDone + digCountRun == 0) ? 1 : batchSize;
			int wantBatch = min(effectiveBatch, min(needed, digsLeft));
			int cashBatch = max(0, (act ? smmDCSHIoInt("meat") : reportMeat) - reserve) / mallCap;
			int budBatch = budgetLeft / mallCap;
			int buyNow = min(wantBatch, min(cashBatch, budBatch));
			if (buyNow < 1) break;
			if (!act) {
				int estBatch = buyNow * (mallPrice > 0 ? min(mallPrice, mallCap) : mallCap);
				smmDCSHNote("report Tier 3: would buy batch of " + buyNow + " Mall pickaxe(s) at up to " + mallCap + " each (~" + estBatch + ") and dig immediately");
				reportMeat -= estBatch;
				budgetLeft = max(0, budgetLeft - estBatch);
				needed = max(0, needed - buyNow);
				digsLeft = max(0, digsLeft - buyNow);
				continue;
			}
			int mBefore = smmDCSHIoInt("meat");
			int got = smmDCSHIoInt("buymallpickaxe", buyNow + "|" + mallCap + "|" + budgetLeft + "|" + reserve);
			int paid = max(0, mBefore - smmDCSHIoInt("meat"));
			spentRun += paid;
			budgetLeft = max(0, budgetLeft - paid);
			smmDSet(kSmmDCSHSpentKey, (smmDGet(kSmmDCSHSpentKey).to_int() + paid).to_string());
			if (got < 1) {
				smmDCSHNote("Tier 3: bought 0 of " + buyNow + " Mall pickaxes at up to " + mallCap + "; stopping Mall buys");
				break;
			}
			smmDCSHNote("Tier 3: bought " + got + " Mall pickaxe(s) for " + paid + "; digging immediately");
			int d = 0;
			while ((d < got || smmDCSHOwnedSparesNow() > 0) && needed > 0 && digsLeft > 0) {
				SmmDCSHDigOutcome res = smmDCSHDigOne(spots);
				if (res.halted) { halted = true; digBlocked = true; haltWhy = res.reason; break; }
				if (!res.ok) { digBlocked = true; smmDCSHNote("Tier 3 dig stopped: " + res.reason); break; }
				digCountRun += 1; digsLeft -= 1; gainedRun += res.shardsGained; d += 1;
				smmDCSHDepositHeldShards();
				needed = smmDCSHShardsStillNeeded(target);
			}
		}
	}

	if (halted) smmDCSHAlert(haltWhy);
	int finalDisp = smmDCSHIoInt("sharddisplay");
	string summary = "crimbo.shards [" + mode + "]: case " + finalDisp + "/" + target
		+ " (top10 " + tenth + " + buffer " + smmDSettingInt("crimboShardBuffer") + ")"
		+ (act ? "; dug " + digCountRun + ", gained " + gainedRun + " shard(s), spent " + spentRun : "; remaining gap " + needed + (mallAllowed ? " (Mall tier allowed)" : " (Mall tier waits for final day/notice)"))
		+ (halted ? "; HALTED: " + haltWhy : "");
	smmDSet(kSmmDCSHReportKey, summary);
	smmDCSHNote(summary);
	if (!smmDTestMode) print("smmDaily: " + summary, halted ? "red" : "blue");
}

// ---------------------------------------------------------------------------
// smmdaily decisions: read-only, stored state only (no request, no write)

string [int] smmDCSHDecisionLines() {
	string [int] lines;
	string mode = smmDCSHMode();
	SmmDCCPhase phase = smmDCCPhaseNow();
	boolean mallAllowed = smmDCSHMallAllowedFrom(phase.finalOn, phase.notice, smmDSettingBool("crimboShardBuyMall"));
	lines[count(lines)] = "smm.daily.crimboShardDig = " + mode
		+ "; buffer " + smmDSettingInt("crimboShardBuffer")
		+ ", manualTarget " + smmDSettingInt("crimboShardTarget")
		+ ", budget " + smmDSettingInt("crimboShardBudget") + " (spent today " + max(0, smmDGet(kSmmDCSHSpentKey).to_int()) + ")"
		+ ", batch " + smmDSettingInt("crimboShardBatch")
		+ ", maxDigs " + smmDSettingInt("crimboShardMaxDigs") + " (dug today " + max(0, smmDGet(kSmmDCSHDigsKey).to_int()) + ")"
		+ ", Mall tier " + (mallAllowed ? "allowed" : "waits for final day/notice");
	item shard = smmDCItem("shard of Helletite");
	if (shard != $item[none]) {
		boolean prevCache = smmMuseumSetCacheOnly(true);
		SmmMuseumGoal g = smmMuseumGoal(shard);
		smmMuseumSetCacheOnly(prevCache);
		int tenth = g.known ? g.tenth : 0;
		int target = smmDCSHTargetFrom(tenth, smmDSettingInt("crimboShardBuffer"), smmDSettingInt("crimboShardTarget"));
		lines[count(lines)] = "shard of Helletite: case " + display_amount(shard) + ", inv " + item_amount(shard)
			+ (tenth > 0 ? ", cached top10 " + tenth + ", target " + target : ", ranking uncached");
	}
	string report = smmDGet(kSmmDCSHReportKey);
	lines[count(lines)] = "last crimbo.shards run today: " + (report == "" ? "none" : report);
	return lines;
}
