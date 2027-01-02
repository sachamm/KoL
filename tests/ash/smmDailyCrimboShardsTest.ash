// Offline tests for Crimbo 2026 shard of Helletite digging (crimbo.shards, #824).
// Logged out: all game I/O uses smmDCSHTestIo; zero live requests or pref writes.
import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

// --- Test stand-in state ---
string [int] fxCalls;
int fxShardDisp;
int fxShardInv;
int fxShardTenth;
int fxShardPauseCap;
int fxPickInv;
int fxPickSpare;
int fxPickMall;
int fxPickCap;
int fxMeat;
int fxSharedSpent;
int fxConcurrentSale;
int fxReserve;
boolean fxFenced;
boolean fxDryRun;
boolean fxSpendStarted;
boolean fxStoreOpen;
string fxDemonicShopHtml;
int [string] fxGemSpare;
int [string] fxGemInv;
int [string] fxGemOpp;
int [string] fxGemLim;
boolean [int] fxGemRowLimitNoop;
string fxGemHistoryBlock;
boolean fxRefreshInvOk;
int fxUnclePRung;
int fxUnclePVilla;
boolean fxBlackDay;
int fxCouponPrice;
int fxCouponHave;
string fxDiscountPants;
string fxWornPants;
string fxSessionLog;
boolean fxChoiceOpen;
string fxChoiceId;
string fxChoiceOpts;
int fxDigCallNum;
int fxJackpotOnDig; // 0 = none; >0 = award +66 shards on that dig number
int fxPickJackpotOnDig; // 0 = none; >0 = award +11 pickaxes (0 shards) on that dig number
boolean fxLeaveFails;
boolean [string] fxAlreadyDugPos;

boolean fxCalled(string prefix) {
	foreach i, c in fxCalls if (c.starts_with(prefix)) return true;
	return false;
}
boolean fxNoted(string part) {
	foreach i, n in smmDCSHTestNotes if (n.contains_text(part)) return true;
	return false;
}

string fxUnclePHtml(int rung, int villa) {
	int full = kSmmDCPBase + rung * kSmmDCPStep;
	int price = smmDCPPriceAt(full, villa);
	return "<table><tr><td><b>Crimbonium pickaxe</b></td><td><b>" + price + "</b></td><td><a href='shop.php?whichshop=unclep&action=buyitem&quantity=1&whichrow=1761'>Buy</a></td></tr>"
		+ "<tr><td><b>'Villa' document</b></td><td><b>" + villa + "</b></td></tr></table>";
}

string fxGemShopHtml() {
	return "<table>"
		+ "<tr><td><b>Crimbonium pickaxe</b></td><td><a href='shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=1794'>Buy</a></td><td>descitem(90001) <b>1,000</b> Hell sapphire</td></tr>"
		+ "<tr><td><b>Crimbonium pickaxe</b></td><td><a href='shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=1795'>Buy</a></td><td>descitem(90002) <b>1,000</b> Hell emerald</td></tr>"
		+ "<tr><td><b>Crimbonium pickaxe</b></td><td><a href='shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=1796'>Buy</a></td><td>descitem(90003) <b>1,000</b> Hell ruby</td></tr>"
		+ "<tr><td><b>Crimbonium pickaxe</b></td><td><a href='shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=1797'>Buy</a></td><td>descitem(90004) <b>1,000</b> Hell hematite</td></tr>"
		+ "<tr><td><b>Crimbonium pickaxe</b></td><td><a href='shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=1798'>Buy</a></td><td>descitem(90005) <b>1,000</b> Hell amethyst</td></tr>"
		+ "</table>";
}

string fxGemDescId(string gem) {
	switch (gem) {
		case "Hell sapphire": return "90001";
		case "Hell emerald": return "90002";
		case "Hell ruby": return "90003";
		case "Hell hematite": return "90004";
		case "Hell amethyst": return "90005";
	}
	return "";
}

string fxGemByRow(int rowId) {
	switch (rowId) {
		case 1794: return "Hell sapphire";
		case 1795: return "Hell emerald";
		case 1796: return "Hell ruby";
		case 1797: return "Hell hematite";
		case 1798: return "Hell amethyst";
	}
	return "";
}

string fxIo(string op, string arg) {
	fxCalls[count(fxCalls)] = op + ":" + arg;
	switch (op) {
		case "today": return "20270102";
		case "epoch": return smmDTestEpoch;
		case "gemhistoryblock": return fxGemHistoryBlock;
		case "refreshinv": return fxRefreshInvOk.to_string();
		case "sharddisplay": return fxShardDisp.to_string();
		case "shardinv": return fxShardInv.to_string();
		case "shardkeep": return "0";
		case "shardtenth": return fxShardTenth.to_string();
		case "shardpausecap": return fxShardPauseCap.to_string();
		case "depositshards": {
			int q = min(fxShardInv, arg.to_int());
			fxShardInv -= q;
			fxShardDisp += q;
			return q.to_string();
		}
		case "pickinv": return fxPickInv.to_string();
		case "pickspare": return fxPickSpare.to_string();
		case "pickmall": return fxPickMall.to_string();
		case "pickcap": return fxPickCap.to_string();
		case "meat": return fxMeat.to_string();
		case "sharedspent": return fxSharedSpent.to_string();
		case "meatreserve": return fxReserve.to_string();
		case "fenced": return fxFenced.to_string();
		case "dryrun": return fxDryRun.to_string();
		case "spendstarted": return fxSpendStarted.to_string();
		case "storeopen": return fxStoreOpen.to_string();
		case "demonicshop": return fxDemonicShopHtml;
		case "gemdescid": return fxGemDescId(arg);
		case "gemspare": return fxGemSpare[arg].to_string();
		case "geminv": return fxGemInv[arg].to_string();
		case "gemopp": return fxGemOpp[arg].to_string();
		case "gemlimit": return fxGemLim[arg].to_string();
		case "buygems": {
			string [int] p = split_string(arg, "\\|");
			string g = p[0]; int qty = p[1].to_int(); int lim = p[2].to_int();
			int cost = qty * lim;
			fxMeat = fxMeat - cost + fxConcurrentSale;
			fxSharedSpent += cost;
			fxGemInv[g] += qty;
			fxGemSpare[g] += qty;
			return qty.to_string();
		}
		case "craftgemrow": {
			int r = arg.to_int();
			string g = fxGemByRow(r);
			if (fxGemRowLimitNoop contains r) return "You already bought that today.";
			if (fxGemInv[g] >= 1000) {
				fxGemInv[g] -= 1000;
				fxGemSpare[g] = max(0, fxGemSpare[g] - 1000);
				fxPickInv += 1;
				fxPickSpare += 1;
				return "You acquire an item: <b>Crimbonium pickaxe</b>";
			}
			return "Not enough gems.";
		}
		case "unclepshop": return fxUnclePHtml(fxUnclePRung, fxUnclePVilla);
		case "unclepbuy": {
			int full = kSmmDCPBase + fxUnclePRung * kSmmDCPStep;
			int price = smmDCPPriceAt(full, fxUnclePVilla);
			fxMeat -= price;
			fxPickInv += 1;
			fxPickSpare += 1;
			fxUnclePRung += 1;
			if (fxBlackDay) {
				fxBlackDay = false;
				fxUnclePVilla = min(kSmmDCPVillaFull, fxUnclePVilla + kSmmDCPCouponVilla);
			}
			return "You spent " + price + " Meat. You acquire an item: <b>Crimbonium pickaxe</b>";
		}
		case "blackday": return fxBlackDay.to_string();
		case "couponprice": return fxCouponPrice.to_string();
		case "couponhave": return fxCouponHave.to_string();
		case "couponbuy": {
			fxMeat -= fxCouponPrice;
			fxCouponHave += 1;
			fxSessionLog += "buy 1 post-holiday sale coupon for " + fxCouponPrice + " each from shop #1 on 20270102\n";
			return "1";
		}
		case "couponuse": {
			if (fxCouponHave > 0) {
				fxCouponHave -= 1;
				fxBlackDay = true;
				fxUnclePVilla -= kSmmDCPCouponVilla;
				return "true";
			}
			return "false";
		}
		case "logmark": {
			fxSessionLog += " > smmDaily pickaxe " + arg + "\n";
			return "true";
		}
		case "sessionlog": return fxSessionLog;
		case "pants": return fxWornPants;
		case "discountpants": return fxDiscountPants;
		case "equippants": {
			if (smmDCPIsDiscountPants(arg) && !smmDCPIsDiscountPants(fxWornPants))
				fxUnclePVilla -= kSmmDCPPantsVilla;
			else if (!smmDCPIsDiscountPants(arg) && smmDCPIsDiscountPants(fxWornPants))
				fxUnclePVilla += kSmmDCPPantsVilla;
			fxWornPants = arg;
			return "true";
		}
		case "buymallpickaxe": {
			string [int] p = split_string(arg, "\\|");
			int qty = p[0].to_int(); int lim = p[1].to_int();
			int price = min(lim, fxPickMall);
			int cost = qty * price;
			fxMeat = fxMeat - cost + fxConcurrentSale;
			fxSharedSpent += cost;
			fxPickInv += qty;
			fxPickSpare += qty;
			return qty.to_string();
		}
		case "refreshmap": return "true";
		case "digspots": return "";
		case "digvisit": {
			if (fxAlreadyDugPos contains arg) {
				fxChoiceOpen = false;
				return "Nothing to dig here.";
			}
			fxChoiceOpen = true;
			fxChoiceId = "1650";
			fxChoiceOpts = "1\tDig through the crystal\n2\tBack away";
			return "choice 1650";
		}
		case "choice": return fxChoiceOpen.to_string();
		case "choiceid": return fxChoiceId;
		case "choiceopts": return fxChoiceOpts;
		case "choose": {
			fxChoiceOpen = false;
			if (fxPickInv > 0) {
				fxDigCallNum += 1;
				fxPickInv -= 1;
				fxPickSpare = max(0, fxPickSpare - 1);
				if (fxPickJackpotOnDig > 0 && fxDigCallNum == fxPickJackpotOnDig) {
					fxPickInv += 11;
					fxPickSpare += 11;
					return "You acquire <b>11 Crimbonium pickaxes</b>";
				}
				int gain = (fxJackpotOnDig > 0 && fxDigCallNum == fxJackpotOnDig) ? 66 : 1;
				fxShardInv += gain;
				return gain > 1 ? ("You acquire <b>" + gain + " shards of Helletite</b>") : "You acquire an item: <b>shard of Helletite</b>";
			}
			return "No pickaxe.";
		}
		case "leave": {
			if (fxLeaveFails) return "false";
			fxChoiceOpen = false;
			return "true";
		}
	}
	abort("fxIo: unexpected " + op);
	return "";
}

void fxReset() {
	clear(fxCalls);
	clear(smmDCSHTestNotes);
	clear(smmDTestProps);
	clear(smmDCSHTestSpots);
	clear(fxGemSpare); clear(fxGemInv); clear(fxGemOpp); clear(fxGemLim);
	clear(fxGemRowLimitNoop); clear(fxAlreadyDugPos);
	fxShardDisp = 100; fxShardInv = 0; fxShardTenth = 105; fxShardPauseCap = -1;
	fxPickInv = 0; fxPickSpare = 0; fxPickMall = 1350000; fxPickCap = 1450000;
	fxMeat = 200000000; fxSharedSpent = 0; fxConcurrentSale = 0; fxReserve = 100000000;
	fxFenced = false; fxDryRun = false; fxSpendStarted = true; fxStoreOpen = true;
	fxDemonicShopHtml = fxGemShopHtml();
	fxGemOpp["Hell emerald"] = 200; fxGemLim["Hell emerald"] = 220;
	fxGemOpp["Hell sapphire"] = 210; fxGemLim["Hell sapphire"] = 230;
	fxGemOpp["Hell hematite"] = 410; fxGemLim["Hell hematite"] = 450;
	fxGemOpp["Hell ruby"] = 520; fxGemLim["Hell ruby"] = 570;
	fxGemOpp["Hell amethyst"] = 700; fxGemLim["Hell amethyst"] = 770;
	fxGemHistoryBlock = ""; fxRefreshInvOk = true;
	fxUnclePRung = 0; fxUnclePVilla = 100000000; fxBlackDay = false;
	fxCouponPrice = 40000; fxCouponHave = 0;
	fxDiscountPants = "designer sweatpants"; fxWornPants = "pants";
	fxSessionLog = "";
	fxChoiceOpen = false; fxChoiceId = ""; fxChoiceOpts = "";
	fxDigCallNum = 0; fxJackpotOnDig = 0; fxPickJackpotOnDig = 0; fxLeaveFails = false;
	for i from 0 to 29 {
		int x = 500 + i;
		smmDCSHTestSpots[i] = new SmmDCSHDigSpot(x + ",0", 10000 + i, x, 0, x.to_float(), "hot");
	}
}

void main() {
	// --- Pure helpers ---
	check(smmDCSHModeFrom("") == "report" && smmDCSHModeFrom("ACT") == "act" && smmDCSHModeFrom("off") == "off" && smmDCSHModeFrom("bogus") == "report", "mode defaults to report");
	check(smmDCSHUrlSafeFrom("crimbo26.php?action=digchoice&pos=10,20"), "digchoice URL allowed");
	check(smmDCSHUrlSafeFrom("shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=1794"), "ROW1794 allowed");
	check(!smmDCSHUrlSafeFrom("place.php?whichplace=crimbo26&action=crimbo26_chrysalis1"), "chrysalis URL blocked");
	check(!smmDCSHUrlSafeFrom("shop.php?whichshop=crimbo26&action=buyitem&quantity=1&whichrow=1793&pwd=x"), "ROW1793 blocked");
	check(!smmDCSHUrlSafeFrom(""), "empty URL blocked");

	check(smmDCSHTargetFrom(186, 15, 0) == 201, "target = tenth + buffer");
	check(smmDCSHTargetFrom(186, 15, 250) == 250, "manual floor overrides when higher");
	check(smmDCSHTargetFrom(0, 15, 0) == 0, "unknown ranking without manual target returns 0");
	check(smmDCSHShardsNeededFrom(201, 140, 5) == 56 && smmDCSHShardsNeededFrom(201, 205, 0) == 0, "shards needed");
	check(smmDCSHOwnedSparePickaxesFrom(10, 8, 3) == 5 && smmDCSHOwnedSparePickaxesFrom(2, 5, 4) == 0, "owned spare pickaxes respect Museum reserve and ladder held");

	int [string] sGems = { "Hell emerald": 1000, "Hell sapphire": 0 };
	int [string] sOpp = { "Hell emerald": 200, "Hell sapphire": 210 };
	int [string] sLim = { "Hell emerald": 220, "Hell sapphire": 230 };
	SmmDCSHGemOption [int] opts = smmDCSHGemOptionsFrom(sGems, sOpp, sLim, "", 1350000);
	check(count(opts) == 2 && opts[0].gem == "Hell emerald" && opts[0].unitCost == 200000 && opts[0].cashCost == 0
		&& opts[1].gem == "Hell sapphire" && opts[1].unitCost == 230000 && opts[1].cashCost == 230000,
		"gem options sorted cheapest-first and compute spare vs cash cost");
	SmmDCSHGemOption [int] optsDone = smmDCSHGemOptionsFrom(sGems, sOpp, sLim, "1795", 1350000);
	check(count(optsDone) == 1 && optsDone[0].rowId == 1794, "done gem row is skipped");

	// Uncle P rung worth check with -5% pants (villa=95M) and 40k coupon: rung 0 = 850k + 40k = 890k < 1.35M
	check(smmDCSHUnclePEffectiveCostFrom(950000, 1000000, 95000000, false, false, 40000) == 890000, "Uncle P rung 0 effective cost with pants + coupon");
	check(smmDCSHUnclePRungWorthFrom(950000, 1000000, 95000000, false, false, 40000, 1350000), "Uncle P rung 0 < 1.35M Mall");
	check(!smmDCSHUnclePRungWorthFrom(1520000, 1600000, 95000000, false, false, 40000, 1350000), "Uncle P rung 6 (1.40M) > 1.35M Mall -> stops before Mall");
	check(!smmDCSHUnclePRungWorthFrom(950000, 1000000, 95000000, false, false, 40000, 0), "fails closed without Mall price");

	check(!smmDCSHMallAllowedFrom(false, false, false) && smmDCSHMallAllowedFrom(true, false, false)
		&& smmDCSHMallAllowedFrom(false, true, false) && smmDCSHMallAllowedFrom(false, false, true),
		"Mall tier gated by finalOn || notice || explicit opt-in");
	check(smmDCSHDigChoiceOptFrom(string [int] { 1: "Dig through the crystal", 2: "Back away" }) == 1, "unambiguous dig choice");
	check(smmDCSHDigChoiceOptFrom(string [int] { 1: "Dig north", 2: "Dig south" }) == 0, "ambiguous dig options fail closed");
	check(smmDCSHDigResultFrom(10, 11, 5, 4) == "ok", "ordinary dig confirmed ok");
	check(smmDCSHDigResultFrom(10, 76, 5, 15) == "ok", "jackpot (+66 shards and +11 pickaxes) confirmed ok");
	check(smmDCSHDigResultFrom(10, 10, 5, 15) == "ok", "pickaxe-only jackpot (+11 pickaxes, 0 shards) confirmed ok");
	check(smmDCSHDigResultFrom(10, 10, 5, 5) == "already_dug", "no-delta dig classified already_dug");
	check(smmDCSHDigResultFrom(10, 10, 5, 4) == "unexpected", "lost pickaxe without shard classified unexpected");

	SmmDCSHDigSpot [int] parsed = smmDCSHParseDigFile("500,-10\t12345\t500\t-10\t500.1\thot\n");
	check(count(parsed) == 1 && parsed[0].pos == "500,-10" && parsed[0].element == "hot", "dig TSV parses cleanly");

	// --- Task registration ---
	check(smmDTaskIndex contains "crimbo.shards", "crimbo.shards is registered");
	check(smmDTasks[smmDTaskIndex["crimbo.shards"]].phase == 7
		&& smmDTaskIndex["crimbo.shards"] > smmDTaskIndex["free.crafts"]
		&& smmDTaskIndex["crimbo.shards"] < smmDTaskIndex["crimbo.shop.close"],
		"crimbo.shards runs in Phase 7 between free.crafts and crimbo.shop.close");
	check(smmDSettings["crimboShardDig"].fallback == "report", "crimboShardDig defaults to report (rule 5.4)");

	// --- Offline end-to-end runs via smmDCSHTestIo ---
	boolean oldTest = smmDTestMode;
	string oldEpoch = smmDTestEpoch;
	try {
		smmDTestMode = true;
		smmDCSHTestIo = "fxIo";

		// 1. Report mode: logs waterfall without digging or spending
		fxReset();
		smmDTestEpoch = "20270102:231:1";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		fxShardDisp = 100; fxShardTenth = 108; fxPickInv = 2; fxPickSpare = 2;
		smmDCSHRun();
		check(!fxCalled("digvisit") && !fxCalled("craftgemrow") && !fxCalled("unclepbuy") && !fxCalled("buymallpickaxe"),
			"report mode never digs or spends Meat");
		check(fxNoted("report Tier 0: would dig 2") && fxNoted("report Tier 1: would craft 1 pickaxe via ROW1795"),
			"report mode plans Tier 0 and cheapest Tier 1 gem row first");

		// 2. Act mode: Tier 0 -> Tier 1 (max 1/day #750, records shared counters & clears pending) -> Tier 2 (Uncle P with pants & coupon)
		fxReset();
		smmDTestEpoch = "20270102:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		fxShardDisp = 100; fxShardTenth = 104; // need 4 shards
		fxPickInv = 1; fxPickSpare = 1; // Tier 0 gives 1
		fxAlreadyDugPos["500,0"] = true; // first spot already dug -> retries 501,0
		smmDCSHRun();
		check(fxShardDisp == 104 && fxDigCallNum == 4, "act mode reached 104/104 via Tier 0 (1) + Tier 1 emerald (1, capped by #750) + Tier 2 Uncle P (2): disp=" + fxShardDisp + " digs=" + fxDigCallNum);
		int gemRowCalls = 0;
		foreach i, c in fxCalls if (c.starts_with("craftgemrow:")) gemRowCalls += 1;
		check(gemRowCalls == 1 && fxCalled("craftgemrow:1795"), "Tier 1 honors #750 1-exchange/day cap using cheapest emerald row (1795): calls=" + gemRowCalls);
		check(smmDGet(kSmmPXGemPendingKey) == "" && smmDGet(kSmmPXGemMadeKey).starts_with("1|") && smmDGet(kSmmPXGemUsedKey).contains_text("emerald:1"),
			"Tier 1 updates shared gem-exchange counters and clears pending quarantine after verified receipt: " + smmDGet(kSmmPXGemUsedKey));
		check(smmDGet(kSmmPXLotsKey) == "", "Tier 2 Uncle P buys did NOT pollute resale ladder smm.crimbo.pickaxeLots");
		check(fxWornPants == "pants", "Tier 2 restored original pants after Uncle P buys: " + fxWornPants);
		check(fxCalled("digvisit:500,0") && fxCalled("digvisit:501,0"), "already-dug spot skipped cleanly to next frontier spot");
		check(!fxCalled("buymallpickaxe"), "Mall tier NOT touched before final day when cheaper tiers suffice");

		// 2b. Tier 1 skips cleanly when #750 daily exchange limit is already reached (e.g. manual or crimbo.pickaxe)
		fxReset();
		smmDTestEpoch = "20270102:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		fxShardDisp = 100; fxShardTenth = 101;
		fxGemHistoryBlock = "daily gem-to-pickaxe exchange limit (1/day, #750) already reached";
		smmDCSHRun();
		check(!fxCalled("craftgemrow") && fxCalled("unclepbuy") && fxShardDisp == 101,
			"Tier 1 skipped when #750 daily limit already used; falls through cleanly to Tier 2 Uncle P");

		// 2c. Tier 1 confirmed no-op clears pending quarantine without stranding it
		fxReset();
		smmDTestEpoch = "20270102:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		fxShardDisp = 100; fxShardTenth = 101;
		fxGemRowLimitNoop[1795] = true;
		smmDCSHRun();
		check(fxCalled("craftgemrow:1795") && !fxCalled("craftgemrow:1794") && smmDGet(kSmmPXGemPendingKey) == "" && smmDGet(kSmmPXGemStopKey) != "",
			"Tier 1 confirmed no-op stops Tier 1 cleanly, clears pending quarantine, and sets stop key");

		// 3. Act mode on final day: Tier 3 probes with 1 pickaxe first, then buys batch and halts immediately after 66-shard jackpot!
		fxReset();
		smmDTestEpoch = "20270103:231:1"; // final day
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		smmDTestProps["smm.daily.crimboShardBatch"] = "5";
		fxShardDisp = 100; fxShardTenth = 150; // need 50 shards!
		fxStoreOpen = false; // skip Tier 1
		fxUnclePRung = 10; // Uncle P > Mall, so skips Tier 2
		fxJackpotOnDig = 2; // dig #2 hits +66 shards!
		smmDCSHRun();
		check(fxShardDisp >= 150 && fxDigCallNum == 2, "66-shard jackpot on dig #2 halted further Mall buying immediately: disp=" + fxShardDisp + " digs=" + fxDigCallNum);
		int mallBuys = 0;
		foreach i, c in fxCalls if (c.starts_with("buymallpickaxe:")) mallBuys += 1;
		check(mallBuys == 2 && fxCalled("buymallpickaxe:1|"), "probed with 1 pickaxe before buying full batch and halted on jackpot: mallBuys=" + mallBuys);

		// 3b. Act mode on final day where every frontier spot is already dug: stops after 1-pickaxe probe (never drains budget!)
		fxReset();
		smmDTestEpoch = "20270103:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		smmDTestProps["smm.daily.crimboShardBatch"] = "5";
		fxShardDisp = 100; fxShardTenth = 150;
		fxStoreOpen = false;
		fxUnclePRung = 10;
		for i from 0 to 29 fxAlreadyDugPos[(500 + i) + ",0"] = true;
		smmDCSHRun();
		mallBuys = 0;
		foreach i, c in fxCalls if (c.starts_with("buymallpickaxe:")) mallBuys += 1;
		check(mallBuys == 1 && fxCalled("buymallpickaxe:1|") && fxDigCallNum == 0 && fxNoted("Tier 3 dig stopped:"),
			"when all frontier spots are already dug, Tier 3 stops after a single 1-pickaxe probe: mallBuys=" + mallBuys);

		// 3c. When Tier 0 owned spare exhausts all spots, Tiers 1-3 buy nothing
		fxReset();
		smmDTestEpoch = "20270103:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		fxShardDisp = 100; fxShardTenth = 150;
		fxPickInv = 1; fxPickSpare = 1;
		for i from 0 to 29 fxAlreadyDugPos[(500 + i) + ",0"] = true;
		smmDCSHRun();
		check(!fxCalled("craftgemrow") && !fxCalled("unclepbuy") && !fxCalled("buymallpickaxe"),
			"when Tier 0 hits digBlocked, Tiers 1-3 make zero purchases");

		// 3d. Tier 2 +11 pickaxe jackpot (0 shards): consumes all 11 jackpot pickaxes before buying any more Uncle P rungs!
		fxReset();
		smmDTestEpoch = "20270102:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		fxShardDisp = 100; fxShardTenth = 110; // need 10 shards
		fxStoreOpen = false;
		fxPickJackpotOnDig = 1; // dig #1 gives +11 pickaxes, 0 shards
		smmDCSHRun();
		int unclePBuys = 0;
		foreach i, c in fxCalls if (c.starts_with("unclepbuy:")) unclePBuys += 1;
		check(unclePBuys == 1 && fxShardDisp == 110 && fxDigCallNum == 11 && fxPickInv == 1,
			"Tier 2 +11 pickaxe jackpot exhausts jackpot pickaxes with zero extra Uncle P buys: buys=" + unclePBuys + " disp=" + fxShardDisp + " digs=" + fxDigCallNum);

		// 3e. Tier 3 +11 pickaxe jackpot (0 shards): consumes all jackpot pickaxes before buying any more Mall batches!
		fxReset();
		smmDTestEpoch = "20270103:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		smmDTestProps["smm.daily.crimboShardBatch"] = "5";
		fxShardDisp = 100; fxShardTenth = 110; // need 10 shards
		fxStoreOpen = false;
		fxUnclePRung = 10;
		fxPickJackpotOnDig = 1; // probe dig #1 gives +11 pickaxes, 0 shards
		smmDCSHRun();
		mallBuys = 0;
		foreach i, c in fxCalls if (c.starts_with("buymallpickaxe:")) mallBuys += 1;
		check(mallBuys == 1 && fxShardDisp == 110 && fxDigCallNum == 11 && fxPickInv == 1,
			"Tier 3 +11 pickaxe jackpot exhausts jackpot pickaxes with zero extra Mall buys: mallBuys=" + mallBuys + " disp=" + fxShardDisp + " digs=" + fxDigCallNum);

		// 3f. Open combat on non-1650 dig visit halts immediately via leave==false
		fxReset();
		smmDTestEpoch = "20270102:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		fxShardDisp = 100; fxShardTenth = 105;
		fxPickInv = 2; fxPickSpare = 2;
		fxAlreadyDugPos["500,0"] = true;
		fxLeaveFails = true;
		smmDCSHRun();
		check(fxNoted("ALERT: unexpected open choice or combat at dig spot 500,0") && !fxCalled("digvisit:501,0"),
			"open combat on non-1650 dig visit halts immediately without continuing to next spot");

		// 3g. Concurrent store sale during Mall buy still charges full shared-spend cost to crimboShardBudget
		fxReset();
		smmDTestEpoch = "20270103:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "0";
		smmDTestProps["smm.daily.crimboShardBudget"] = "2000000";
		fxShardDisp = 100; fxShardTenth = 105;
		fxStoreOpen = false;
		fxUnclePRung = 10;
		fxConcurrentSale = 1150000; // wallet only drops 200k on a 1.35M buy
		smmDCSHRun();
		check(smmDGet(kSmmDCSHSpentKey).to_int() == 1350000 && fxDigCallNum == 1,
			"concurrent sale during Mall buy still charges full 1.35M shared-spend delta to shard budget: spent=" + smmDGet(kSmmDCSHSpentKey));

		// 3h. Museum pause cap (top10 / all) caps both target and jackpot deposit
		fxReset();
		smmDTestEpoch = "20270103:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps["smm.daily.crimboShardBuffer"] = "15";
		fxShardDisp = 100; fxShardTenth = 105; fxShardPauseCap = 105;
		fxPickInv = 2; fxPickSpare = 2; fxJackpotOnDig = 1;
		smmDCSHRun();
		check(fxShardDisp == 105 && fxShardInv == 61, "top10 pause cap limits jackpot deposit to 105 and leaves 61 shards in inv: disp=" + fxShardDisp + " inv=" + fxShardInv);

		// 4. Pending quarantine blocks shard digging
		fxReset();
		smmDTestEpoch = "20270102:231:1";
		smmDTestProps["smm.daily.crimboShardDig"] = "act";
		smmDTestProps[kSmmPXGemPendingKey] = "pending-marker";
		smmDCSHRun();
		check(!fxCalled("digvisit") && fxNoted("ALERT: pending gem-pickaxe craft quarantine open"), "pending quarantine halts crimbo.shards safely");

		// 5. Decisions lines are read-only
		fxReset();
		smmDTestEpoch = "20270102:231:1";
		string [string] snap;
		foreach k, v in smmDTestProps snap[k] = v;
		string [int] dlines = smmDCSHDecisionLines();
		boolean unchanged = count(snap) == count(smmDTestProps);
		foreach k, v in smmDTestProps if (snap[k] != v) unchanged = false;
		check(unchanged && count(dlines) >= 2 && dlines[0].contains_text("smm.daily.crimboShardDig = report"), "smmDCSHDecisionLines is read-only");
	} finally {
		smmDCSHTestIo = "";
		clear(smmDCSHTestSpots);
		clear(smmDTestProps);
		smmDTestEpoch = oldEpoch;
		smmDTestMode = oldTest;
	}

	if (failures == 0) print("PASS smmDailyCrimboShardsTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboShardsTest: " + failures + " of " + checks);
}
