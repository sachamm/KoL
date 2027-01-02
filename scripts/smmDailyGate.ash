// smmDaily: the safeguards around today's code. See docs/daily-script.md.
//
//   - Booking: every purchase in today's session log that did not go through
//     smmSpend, diet.ash, or a completed smmDTGarboRun garbo segment (the old
//     daily code, incomplete garbo runs, buying by hand) counts as operating
//     spend against the half-of-net rule. Garbo's matched-segment buys are
//     tracked separately in _smm.spend.garbo (D4). diet.ash has a budget of
//     its own (smm.diet.budget). Every mall purchase, the diet's too, is
//     checked against the average sale price afterwards.
//   - MP: restore to a floor from free daily sources, so a day that starts at
//     0 MP does not stall.
//   - Fence: items closeted while garbo runs.
//
// The parsing and arithmetic are plain functions with no game access, tested
// in tests/ash/.

import <smmDailyCore.ash>
import <smmPurchaseLog.ash>
import <smmSpend.ash>
import <smmDailyPolicy.ash>
import <smmDailyFence.ash>

boolean smmDGateSettings =
	smmDDeclare("priceCheckLookups", "150", "maximum distinct mall items to quote; unknown or unchecked requests leave price compliance unverified")
	&& smmDDeclare("fullRestoreAt", "2000", "License to Chill (a full restore) is used only when this much MP is missing");

// ---------------------------------------------------------------------------
// Purchases in the session log (parser and D4 booking live in smmPurchaseLog.ash)

// Meat diet.ash paid for purchases today. diet.ash keeps the count as it buys.
int smmDDietBought() { return max(0, get_property("_smm.diet.bought").to_int()); }

// The diet's budget for the day. The default is kSmmDietBudget in smmDiet.ash
// (tests/smmdaily-tests.sh checks that the two agree).
int kSmmDDietBudget = 1000000;
int smmDDietBudgetFrom(string setting) {
	return setting.is_integer() ? max(0, setting.to_int()) : kSmmDDietBudget;
}

void smmDDietReport() {
	print("Diet: paid " + max(0, get_property("_smm.diet.spent").to_int()) + " Meat today (" + smmDDietBought() + " of it for purchases), of its own budget of "
		+ smmDDietBudgetFrom(get_property("smm.diet.budget")) + " (smm.diet.budget).", "blue");
}

// Meat paid above the price cap (the average sale price plus
// kSmmPriceCapPercent) for `quantity` copies that cost `paid` together. 0 when
// the average is unknown.
int smmDOverpaid(int quantity, int paid, float average) {
	if (average <= 0 || quantity <= 0) return 0;
	return max(0, paid - smmPriceCap(average) * quantity);
}

string smmDTodaysLog() {
	string [int] logs = smmSpendSessionLogs();
	return count(logs) > 0 ? logs[0] : "";
}

// Books today's non-garbo purchases as operating spend and matched-segment
// garbo purchases into _smm.spend.garbo (D4). When commitOpen is true (outside
// an active garbo segment, e.g. day close or before/after smmDTGarboRun), any
// trailing open BEGIN segment is committed as
// unmatched operating spend. Returns the committed operating total.
int smmDBookPurchases(boolean commitOpen) {
	if (!smmSpendOperatingTestMode && !smmDIsDryRun() && !smmSpendDryRun() && !smmSpendSyncCraft()) abort("Reconcile craft receipts before booking purchases");
	if (!smmSpendOperatingTestMode) smmSpendDayStart();
	string log = smmSpendOperatingTestMode ? (smmSpendOperatingTestHasLog ? smmSpendOperatingTestLog : "") : smmDTodaysLog();
	int loggedSpent = smmSpendLoggedSpentFrom(
		smmSpendOperatingProperty(kSmmSpendSpentKey).to_int(),
		smmSpendOperatingProperty(kSmmSpendLogAdjustmentKey).to_int()
	);
	int dietBought = max(0, smmSpendOperatingProperty("_smm.diet.bought").to_int());
	int alreadyGarbo = max(0, smmSpendOperatingProperty(kSmmSpendGarboKey).to_int());
	int alreadyOperating = max(0, smmSpendOperatingProperty(kSmmSpendOperatingKey).to_int());
	smmSpendPickaxeSeeLog(log); // the pickaxe ladder's purchases are on its own ledger (plan v5 3.1, #473)
	SmmDPurchaseBooking booked = smmDBookPurchaseLog(log, loggedSpent, dietBought, alreadyGarbo, alreadyOperating, commitOpen, smmSpendOperatingProperty(kSmmSpendOpenGarboCommittedKey));
	smmSpendOpenGarbo = booked.openGarbo;
	smmSpendSetOperatingProperty(kSmmSpendGarboKey, booked.garbo);
	smmSpendSetOperatingProperty(kSmmSpendOperatingKey, booked.operating);
	smmSpendSetOperatingProperty(kSmmSpendOpenGarboCommittedKey, booked.openGarboCommitted);
	int spent = max(0, smmSpendOperatingProperty(kSmmSpendSpentKey).to_int());
	print("smmDaily: " + booked.count + " purchases in today's session log on this machine, " + booked.total + " Meat. Booked as operating spend: "
		+ booked.operating + " (smmSpend's own buys: " + spent + "; the diet's, on its own budget: " + dietBought
		+ "; garbo purchases: " + booked.garbo
		+ (booked.openGarbo > 0 ? "; open garbo segment: " + booked.openGarbo : "") + ").", "blue");
	return booked.operating;
}

int smmDBookPurchases() { return smmDBookPurchases(false); }

record SmmDBought {
	string name;
	int quantity;
	int paid;
};

// The day's mall purchases, one entry per item, biggest spend first.
SmmDBought [int] smmDMallBought(SmmDPurchase [int] purchases) {
	int [string] quantity;
	int [string] paid;
	foreach i, p in purchases {
		if (!p.mall) continue;
		quantity[p.name] += p.quantity;
		paid[p.name] += p.quantity * p.price;
	}
	SmmDBought [int] bought;
	foreach name in paid {
		SmmDBought b;
		b.name = name;
		b.quantity = quantity[name];
		b.paid = paid[name];
		bought[count(bought)] = b;
	}
	sort bought by -value.paid;
	return bought;
}

record SmmDPriceAudit {
 int items;
 int quotedItems;
 int unknownItems;
 int uncheckedItems;
 int requests;
 int flaggedRequests;
 int requestMeat;
 int quotedMeat;
 int potentialExcess;
 int garboFlagged;   // garbo's requests over the cap: reported, never a stop
 int garboExcess;
 string evidenceProblem;
};
string smmDPriceAuditPrefixOverride; // logged-out fixture files only

// Check each request independently: a cheap purchase cannot cancel a later
// above-cap request for the same item. These lines are requests, not fills.
SmmDPriceAudit smmDAuditPrices(SmmDPurchase [int] purchases, float [string] quotes) {
 SmmDPriceAudit audit;
 boolean [string] seen;
 foreach i, p in purchases {
  if (!p.mall) continue;
  if (!seen[p.name]) {
   seen[p.name] = true;
   audit.items += 1;
   if (!(quotes contains p.name)) audit.uncheckedItems += 1;
   else if (quotes[p.name] <= 0) audit.unknownItems += 1;
   else audit.quotedItems += 1;
  }
  audit.requests += 1;
  audit.requestMeat += p.quantity * p.price;
  if (!(quotes contains p.name) || quotes[p.name] <= 0) continue;
  audit.quotedMeat += p.quantity * p.price;
  int excess = smmDOverpaid(p.quantity, p.quantity * p.price, quotes[p.name]);
  if (excess <= 0) continue;
  if (p.garbo) { audit.garboFlagged += 1; audit.garboExcess += excess; }
  else { audit.flaggedRequests += 1; audit.potentialExcess += excess; }
 }
 return audit;
}

// Requests over the cap are a warning, not a stop (Sacha, 2026-12-04): the
// day can still finish. Garbo's own requests are left out of it.
boolean smmDPriceAuditIncomplete(SmmDPriceAudit audit) { return audit.unknownItems > 0 || audit.uncheckedItems > 0; }
string smmDPriceAuditIncompleteText(SmmDPriceAudit audit) {
 return "price audit incomplete: " + audit.unknownItems + " unknown averages, " + audit.uncheckedItems + " unchecked items";
}

string smmDPriceAuditWarning(SmmDPriceAudit audit) {
 if (audit.potentialExcess > 0) return "potential above-average purchase requests: " + audit.flaggedRequests + " (" + audit.potentialExcess + " Meat); inspect actual fills and quote timing";
 // plan 1.6 (#391): an incomplete audit with no request over the price cap is a warning; the
 // unquoted requests are listed above it
 if (smmDPriceAuditIncomplete(audit)) return smmDPriceAuditIncompleteText(audit) + "; no quoted request is over the price cap";
 return "";
}

// What keeps the day open: missing evidence or prices it could not check.
string smmDPriceAuditProblem(SmmDPriceAudit audit) {
 if (audit.evidenceProblem != "") return audit.evidenceProblem;
 // incomplete AND a quoted request over the cap: the unquoted ones cannot be cleared (plan 1.6)
 if (smmDPriceAuditIncomplete(audit) && audit.potentialExcess > 0)
  return smmDPriceAuditIncompleteText(audit) + ", and " + audit.flaggedRequests + " quoted requests over the price cap";
 return "";
}

string smmDBudgetProblem(int net, int spent, int operating, int dietPurchases, float fraction) {
 int cap = floor(max(0, net) * min(0.5, max(0.0, fraction)));
 int committed = max(0, spent) + max(0, operating) + max(0, dietPurchases);
 return committed > cap ? "recorded spending exceeds the shared cap by " + (committed - cap) + " Meat, including diet purchases" : "";
}

SmmDPriceAudit smmDPriceCheck() {
 smmDLog("price.audit", "NOTE", "price request audit started");
 int auditSeq = smmDJournalNext() - 1;
 SmmDPurchase [int] purchases = smmDParsePurchases(smmDTodaysLog());
 SmmDBought [int] bought = smmDMallBought(purchases);
 float [string] quotes;
 int lookups = 0;
 foreach i, b in bought {
  item it = b.name.to_item();
  if (it == $item[none]) { quotes[b.name] = 0; continue; }
  if (lookups >= max(0, smmDSettingInt("priceCheckLookups"))) continue;
  if (lookups % 10 == 0) print("smmDaily: quoting mall price audit item " + (lookups + 1) + " of " + count(bought));
  quotes[b.name] = smmDCeilingAverage(it, smmSpendAveragePrice(it)); // the Dinsey ticket's ceiling carries its tolerance
  lookups += 1;
 }
 SmmDPriceAudit audit = smmDAuditPrices(purchases, quotes);
 string [string, string] evidence;
 evidence["meta", "kind"] = "purchase requests, not confirmed fills; quotes from this script's Pricegun cache";
 evidence["meta", "epoch"] = smmDEpoch();
 int details = 0;
 foreach i, p in purchases {
  if (!p.mall) continue;
  string key = i.to_string();
  float average = quotes contains p.name ? quotes[p.name] : 0;
  string coverage = !(quotes contains p.name) ? "unchecked" : average <= 0 ? "unknown" : "quoted";
  int extra = smmDOverpaid(p.quantity, p.quantity * p.price, average);
  evidence[key, "item"] = p.name;
  evidence[key, "quantity"] = p.quantity.to_string();
  evidence[key, "requestedUnitPrice"] = p.price.to_string();
  evidence[key, "average"] = average.to_string();
  evidence[key, "coverage"] = coverage;
  evidence[key, "potentialExcess"] = extra.to_string();
  evidence[key, "garbo"] = p.garbo.to_string();
  if ((extra > 0 || coverage != "quoted") && details < 20) {
   details += 1;
   print("&nbsp;&nbsp;request " + p.quantity + " " + p.name + " at " + p.price + " each: "
    + (extra > 0 ? extra + " potentially above the per-copy price cap " + smmPriceCap(average) : coverage + " average")
    + (p.garbo ? " (garbo's buy: reported, not held)" : ""), "orange");
  }
 }
 string prefix = smmDTestMode && smmDPriceAuditPrefixOverride != "" ? smmDPriceAuditPrefixOverride : "smm-price-audit-" + smmDEpoch().replace_string(":", "-");
 string evidenceFile = prefix + "-" + auditSeq + ".txt";
 if (!map_to_file(evidence, evidenceFile)) {
  audit.evidenceProblem = "could not write the price audit evidence";
  print("smmDaily: " + audit.evidenceProblem, "red");
 }
 string issue = smmDPriceAuditProblem(audit);
 print("smmDaily: mall request audit: " + audit.requests + " requests, " + audit.requestMeat + " Meat; " + audit.quotedItems + "/" + audit.items
  + " items quoted, " + audit.unknownItems + " unknown, " + audit.uncheckedItems + " unchecked; potential excess " + audit.potentialExcess + " Meat"
  + (audit.garboFlagged > 0 ? "; garbo's own requests over the cap (reported, not held): " + audit.garboFlagged + ", " + audit.garboExcess + " Meat" : ""), issue == "" ? "blue" : "orange");
 print("SMM_DAILY_PRICE_AUDIT " + (issue != "" ? "UNVERIFIED" : smmDPriceAuditIncomplete(audit) ? "INCOMPLETE_WARNING" : audit.potentialExcess > 0 ? "OVER_CAP_WARNING" : "VERIFIED_REQUEST_CAPS"));
 smmDLog("price.audit", "NOTE", "evidence " + evidenceFile + "; quoted " + audit.quotedItems + "/" + audit.items
  + "; potential excess " + audit.potentialExcess + (issue != "" ? "; " + issue : ""));
 return audit;
}

// ---------------------------------------------------------------------------
// MP from free daily sources

boolean [string] smmDMpSourceFailed; // this session: a source that restored nothing is not tried again

int smmDMpTarget() { return min(smmDSettingInt("mpFloor"), my_maxmp()); }

// The next free source worth using with `missing` MP short of full, "" when
// none is left. Cheapest to waste first: bat-wing rests have no other use.
// Free rests are not on the list. Each one refills Cinch on the Cincho de
// Mayo, and 60 Cinch (Fiesta Exit) forces a noncombat, which is worth far more
// than the MP.
int [string] smmDMPSourceCosts(string source) {
 int [string] costs;
 if (source=="nuns") costs["mp.nuns"]=1;
 return costs;
}

boolean smmDOscusReady(int missing,int physical,boolean used,int allowed) {
 return missing>=250 && physical>0 && !used && allowed>0;
}

string smmDNextFreeMP(int missing) {
	if (!smmDMpSourceFailed["License to Chill"] && missing >= smmDSettingInt("fullRestoreAt")
		&& item_amount($item[License to Chill]) > 0 && get_property("_licenseToChillUsed") != "true"
  && smmRPAllowedUses(1,smmRPItemCosts($item[License to Chill]))>0)
		return "License to Chill";
	if (!smmDMpSourceFailed["bat wings"] && available_amount($item[bat wings]) > 0 && get_property("_batWingsRestUsed").to_int() < 11
  && smmRPAllowedSkillUses($skill[Rest upside down],1)>0)
		return "bat wings";
 if (!smmDMpSourceFailed["Oscus's neverending soda"] && smmDOscusReady(missing,item_amount($item[Oscus's neverending soda]),get_property("oscusSodaUsed").to_boolean(),smmRPAllowedUses(1,smmRPItemCosts($item[Oscus's neverending soda]))))
  return "Oscus's neverending soda";
	if (!smmDMpSourceFailed["nuns"] && smmRPOwns("nuns","") && get_property("nunsVisits").to_int() < 3
  && smmRPAllowedUses(1,smmDMPSourceCosts("nuns"))>0)
		return "nuns";
	if (!smmDMpSourceFailed["eternal car battery"] && item_amount($item[eternal car battery]) > 0 && get_property("_eternalCarBatteryUsed") != "true"
  && smmRPAllowedUses(1,smmRPItemCosts($item[eternal car battery]))>0)
		return "eternal car battery";
	return "";
}

// Every return value is captured: an uncaptured failure would abort the day.
void smmDUseFreeMP(string source) {
	smmDRequireActiveDay();
	boolean ok = true;
	switch (source) {
	case "License to Chill":
		ok = museumSafeUse(1, $item[License to Chill]);
		break;
	case "bat wings":
		item back = equipped_item($slot[back]);
  try {
   if (back != $item[bat wings]) ok = equip($slot[back], $item[bat wings]);
   smmDRequireActiveDay();
   if (ok) ok = smmRPUseSkill(1, $skill[Rest upside down]);
  } finally {
   if (back != $item[bat wings] && !equip($slot[back],back))
    abort("smmDaily: could not restore " + back + " after resting upside down; equipment needs reconciliation.");
  }
		break;
 case "Oscus's neverending soda":
  ok=museumSafeUse(1,$item[Oscus's neverending soda]);
  break;
	case "nuns":
		ok = smmRPAllowedUses(1,smmDMPSourceCosts("nuns"))>0 && cli_execute("nuns");
		break;
	case "eternal car battery":
		ok = museumSafeUse(1, $item[eternal car battery]);
		break;
	}
	if (!ok) print("smmDaily: " + source + " did not work.", "orange");
}

// Restores MP toward target from free sources only. Never buys a restorer.
// Returns the MP afterwards.
// A free restore is worth most on a large MP pool (they restore anywhere from
// 45 MP, an eternal car battery, to a full pool). With a maximum under the low
// line it would be spent for next to nothing, and again before every task: something
// is holding maximum MP down, and no restore fixes that.
boolean smmDMpWorthRestoring(int maxMp) { return maxMp >= smmDSettingInt("mpLow"); }

int smmDFreeMP(int target) {
	if (!smmDMpWorthRestoring(my_maxmp())) return my_mp();
	int guard = 0;
	while (my_mp() < target && guard < 30) {
		guard += 1;
		string source = smmDNextFreeMP(my_maxmp() - my_mp());
		if (source == "") break;
		int before = my_mp();
		smmDUseFreeMP(source);
		if (my_mp() <= before) smmDMpSourceFailed[source] = true;
	}
	return my_mp();
}

// MP from restorers already owned, never bought. Sacha (2026-12-03): MP
// restorers are bulk-bought with vendor discounts such as sleaze jelly, so a
// fight must not buy them one at a time from the store (the 2026-12-03
// nightcap bought 18 Doc Galaktik tonics at 51 Meat for about 10 MP each).
// KoLmafia's own recovery runs with every kind of buying turned off.
// KoLmafia's resting entries in mpAutoRecoveryItems: "free rest" and the
// "rest at ..." / "rest in ..." places (campground, Chateau, Campaway).
boolean smmDIsRestEntry(string entry) {
 string e = entry.to_lower_case();
 return e == "free rest" || e.starts_with("rest ") || e.contains_text("campground")
  || e.contains_text("chateau") || e.contains_text("campaway");
}

int smmDOwnedMP(int target) {
 target = min(my_maxmp(), target);
 if (smmDTestMode || my_mp() >= target) return my_mp();
 if (!smmRestoreOwnedMP(target))
  print("smmDaily: owned MP restorers reached " + my_mp() + " of " + target + " MP", "orange");
 return my_mp();
}

// MP for a pre-fight heal, from owned restorers only (never bought), sober or
// overdrunk. Until 2026-12-19 only overdrunk fights topped up here, so a
// sober fight after deeds had spent the MP pool found MP 1 of 64,827 and
// ended the day on the heal check (science 12-16, nep, dailyDungeon and
// forced.nc 12-19; issue #378). MP that burnMP holds for others is added,
// since smmDHealToTarget only spends what is above it.
int smmDHealMPTarget(int need, int held, int maxMp) { return min(maxMp, max(0, need) + max(0, held)); }
void smmDHealMP(int need) {
 int target = smmDHealMPTarget(need, burnMPHeldForOthers(), my_maxmp());
 if (my_mp() >= target) return;
 smmDRequireActiveDay();
 smmDOwnedMP(target);
}

// A heal that still falls short ends the run (the preAdventure hook can only
// abort). The mark lets the next run close that task as failed for today, so
// a rerun goes on to the rest of the day instead of hitting the same check.
void smmDMarkHealShort(location loc, int target) {
 smmDSet(kSmmDHealShortKey, total_turns_played() + "|" + loc + "|" + target + "|" + my_hp() + "|" + my_mp());
}

// The old nightcap can reach 12 MP after free restores are exhausted.
// Overdrunk fights top up from owned restorers only.
void smmDOverdrunkMP(int target) {
 if (!isOverdrunk() || my_mp() >= target) return;
 smmDRequireActiveDay();
 smmDOwnedMP(target);
}

record SmmDHealingState {
 int hp;
 int mp;
 boolean cocoon;
 boolean walrus;
 boolean bandages;
 int bandagesCost;
 int cocoonCost;
 int walrusCost;
};
SmmDHealingState smmDTestHealingState;
string smmDTestHealAction; // only used by the engine's offline test mode

SmmDHealingState smmDReadHealingState() {
 if (smmDTestMode) return smmDTestHealingState;
 SmmDHealingState state;
 state.hp = my_hp(); state.mp = max(0,my_mp()-burnMPHeldForOthers());
 state.bandages = have_skill($skill[Lasagna Bandages]); state.bandagesCost = mp_cost($skill[Lasagna Bandages]);
 state.cocoon = have_skill($skill[Cannelloni Cocoon]); state.cocoonCost = mp_cost($skill[Cannelloni Cocoon]);
 state.walrus = have_skill($skill[Tongue of the Walrus]); state.walrusCost = mp_cost($skill[Tongue of the Walrus]);
 return state;
}

boolean smmDHealToTarget(int target) {
 // Every successful iteration strictly increases HP toward a fixed target.
 // Affordability is rechecked before each cast; this never buys MP or rests.
 while (true) {
  SmmDHealingState state = smmDReadHealingState();
  if (state.hp >= target) return true;
  skill healer = $skill[none];
  if (state.cocoon && state.cocoonCost >= 0 && state.mp >= state.cocoonCost) healer = $skill[Cannelloni Cocoon];
  else if (state.walrus && state.walrusCost >= 0 && state.mp >= state.walrusCost) healer = $skill[Tongue of the Walrus];
  if (state.bandages && state.bandagesCost >= 0 && state.mp >= state.bandagesCost
      && target - state.hp <= 10 && (healer == $skill[none] || state.bandagesCost <= (healer == $skill[Cannelloni Cocoon] ? state.cocoonCost : state.walrusCost)))
   healer = $skill[Lasagna Bandages];
  if (healer == $skill[none]) return false;
  int before = state.hp; // snapshot scalar: ASH record assignment aliases
  smmDRequireActiveDay();
  boolean healed;
  if (smmDTestMode) {
   if (smmDTestHealAction == "") abort("healing test callback is required");
   healed = call boolean smmDTestHealAction(healer);
  } else healed = smmRPUseSkill(1, healer);
  smmDRequireActiveDay();
  if (!healed || smmDReadHealingState().hp <= before) return false;
 }
 return false;
}

// A deliberate Beaten Up is not a lost fight. The June cleaver's Poetic
// Justice (choice 1467, option 3) trades it for 5 adventures; left standing it
// halves the next fight's stats and stops any task that reads Beaten Up as a
// defeat (forced.nc did, 2026-11-28). Tongue of the Walrus removes it for MP
// already on hand. PirateRealm's own Beaten Up is wanted and is never cured
// here: this only acts straight after the choice that gave it.
int smmDTestBeatenUp = -1; // offline tests only; -1 reads have_effect($effect[Beaten Up])
string smmDTestCureBeatenUpAction; // offline tests only; optional callback for Tongue of the Walrus
string smmDLastCureBeatenUpReason;

int smmDBeatenUpTurns() {
	if (smmDTestMode && smmDTestBeatenUp >= 0) return smmDTestBeatenUp;
	return have_effect($effect[Beaten Up]);
}

boolean smmDDeliberateBeatenUp(int beatenUp, string lastEncounter) {
	return beatenUp > 0 && lastEncounter == "Poetic Justice";
}

string smmDCureBeatenUpReason() {
	return smmDLastCureBeatenUpReason;
}

// True when no Beaten Up is left. Strictly MP-only: casts Tongue of the Walrus
// from MP already on hand; never buys MP, rests, or spends a hot tub soak.
boolean smmDCureBeatenUp() {
	smmDLastCureBeatenUpReason = "";
	if (smmDBeatenUpTurns() <= 0) return true;
	if (!smmDTestMode && (current_round() > 0 || handling_choice())) {
		smmDLastCureBeatenUpReason = "in combat or choice";
		return false;
	}
	skill walrus = $skill[Tongue of the Walrus];
	boolean hasWalrus = smmDTestMode ? smmDReadHealingState().walrus : have_skill(walrus);
	int cost = smmDTestMode ? smmDReadHealingState().walrusCost : mp_cost(walrus);
	int mp = smmDTestMode ? smmDReadHealingState().mp : my_mp();
	if (!hasWalrus) {
		smmDLastCureBeatenUpReason = "Tongue of the Walrus not owned";
		return false;
	}
	if (cost < 0) {
		smmDLastCureBeatenUpReason = "invalid MP cost (" + cost + ")";
		return false;
	}
	if (mp < cost) {
		smmDLastCureBeatenUpReason = "insufficient MP: have " + mp + ", need " + cost;
		return false;
	}
	boolean ok;
	if (smmDTestMode) {
		if (smmDTestCureBeatenUpAction != "") ok = call boolean smmDTestCureBeatenUpAction();
	} else ok = smmRPUseSkill(1, walrus);
	if (smmDBeatenUpTurns() <= 0) return true;
	smmDLastCureBeatenUpReason = ok ? "cast did not clear Beaten Up" : "Tongue of the Walrus cast failed";
	return false;
}

// What the coming fight in a zone can cost: the worst expected_damage() of
// the monsters the zone can show (appearance rate above 0), read in the
// outfit worn now, so after the last outfit change. KoLmafia works out a
// scaling monster's attack from today's stats, so this holds after an
// ascension too. -1 when the fight is not known.
// A wandering monster a redirect is taking to a weaker zone (the sausage
// goblin, a vote monster, the void monsters) is not on that zone's list:
// realAdvLocation names it here, and it counts like the zone's own.
boolean [monster] smmDRedirectMonsters;
int smmDTestZoneDamage = -2; // offline tests only; -2 reads the game
int smmDTestZoneScaling = -1; // offline tests only; -1 reads the game
// A FantasyRealm boss chamber enters its listed boss through a choice. Other
// zero-rate bosses (e.g. Mother Slime) need an explicit upcoming-monster signal.
boolean smmDZoneCanRoll(location loc, monster foe, float rate) {
	return rate > 0 || (loc.combat_percent < 0 && !foe.boss)
		|| (loc.zone == "FantasyRealm" && loc.combat_percent == 0 && foe.boss);
}
boolean smmDZoneHasScalingMonster(location loc) {
	if (smmDTestZoneScaling >= 0) return smmDTestZoneScaling > 0;
	foreach m in smmDRedirectMonsters
		if (smmDailyMonsterScales(m)) return true;
	if (loc != $location[none]) {
		float [monster] rates = appearance_rates(loc);
		foreach i, m in get_monsters(loc)
			if (smmDZoneCanRoll(loc, m, rates[m]) && smmDailyMonsterScales(m)) return true;
	}
	return false;
}
// For unrestricted.ccs (whose sections and class templates all pair
// hppercentbelow with && hpbelow <= kSmmDailyCcsHpAbortCap, including all six
// Shadow Rift bosses), cap the percentage abort line at kSmmDailyCcsHpAbortCap
// so targets clear the CCS abort line without healing to tens of thousands of
// HP. Custom macros pass macroAbortCap explicitly (-1 when uncapped); external
// CCSes keep their uncapped line (-1).
int smmDZoneAbortCapFrom(string ccs, int macroAbortPercent, int macroAbortCap) {
	if (macroAbortPercent > 0) return macroAbortCap;
	string name = ccs.to_lower_case();
	if (name.ends_with(".ccs")) name = name.substring(0, length(name) - 4);
	return name == "unrestricted" ? kSmmDailyCcsHpAbortCap : -1;
}
// loc is retained for call-site compatibility; unrestricted.ccs caps every
// section uniformly.
int smmDZoneAbortCap(location loc, int macroAbortPercent, int macroAbortCap) {
	return smmDZoneAbortCapFrom(get_property("customCombatScript"), macroAbortPercent, macroAbortCap);
}
int smmDZoneAbortCap(location loc, int macroAbortPercent) {
	return smmDZoneAbortCap(loc, macroAbortPercent, -1);
}
int smmDZoneDamagePerRound(location loc) {
	if (smmDTestZoneDamage > -2) return smmDTestZoneDamage;
	int worst = -1;
	if (loc != $location[none]) {
		float [monster] rates = appearance_rates(loc);
		foreach i, m in get_monsters(loc)
			if (smmDZoneCanRoll(loc, m, rates[m])) worst = max(worst, smmDailyMonsterExpectedDamage(m, expected_damage(m), my_maxhp()));
	}
	foreach m in smmDRedirectMonsters worst = max(worst, smmDailyMonsterExpectedDamage(m, expected_damage(m), my_maxhp()));
	return worst;
}
int smmDZoneHpAbortPercent(location loc) {
	string ccs = get_property("customCombatScript");
	int worst = smmDailyCcsHpAbortPercent(ccs, "", my_class());
	if (loc != $location[none]) {
		float [monster] rates = appearance_rates(loc);
		foreach i, m in get_monsters(loc)
			if (smmDZoneCanRoll(loc, m, rates[m])) worst = max(worst, smmDailyCcsHpAbortPercent(ccs, m.to_string(), my_class()));
	}
	foreach m in smmDRedirectMonsters worst = max(worst, smmDailyCcsHpAbortPercent(ccs, m.to_string(), my_class()));
	return worst;
}

int expectedCoatedInSlimeDmg(int coatedTurns) {
	int effective_turns = max(0, 11 - coatedTurns);
	float res_percent = 100.0 - elemental_resistance($element[slime]);
	return expression_eval("ceil(" + effective_turns + "^2.727*" + res_percent + "*" + my_maxhp() + "/10000)");
}

int expectedCoatedInSlimeDmg() {
	int coatedTurns = have_effect($effect[Coated in Slime]);
	if (coatedTurns == 0)
		coatedTurns = max(1, 11 - ceil(monster_level_adjustment() / 100.0));
	return expectedCoatedInSlimeDmg(coatedTurns);
}

int safeExpectedCoatedInSlimeDmg() {
	return expectedCoatedInSlimeDmg() * kExpectedDamageSafetyFactor;
}

// A caller that knows its next visit to a zone is a noncombat (the waiter
// disguise's Copperhead Club choice, 2026-12-16) marks it here; the
// preAdventure hook is a separate script, so a variable would not reach it.
// finally clears the mark; one left by a crash lapses once a turn is spent.
string kSmmDNoncombatVisitKey = "_smm.nativeNoncombatVisit";
void smmDBeginNoncombatVisit(location loc) { set_property(kSmmDNoncombatVisitKey, smmDailyNoncombatVisitMark(total_turns_played(), loc.to_string())); }
void smmDEndNoncombatVisit() { set_property(kSmmDNoncombatVisitKey, ""); }
boolean smmDNoncombatVisit(location loc) {
	return loc != $location[none] && smmDailyNoncombatVisitMatches(get_property(kSmmDNoncombatVisitKey), total_turns_played(), loc.to_string());
}
boolean smmDNoCombatEntry(location loc) {
	return loc != $location[none] && loc.combat_percent == 0 && !loc.wanderers && count(get_monsters(loc)) == 0 && count(smmDRedirectMonsters) == 0;
}
int kSmmDScytheHpFloor = 1000;
boolean smmDScythePossible(location loc) {
	return loc.to_string().contains_text("Shadow Rift") && smmDRedirectMonsters contains $monster[shadow scythe];
}
// Bounded round-0 safety floor for a due shadow scythe. Live logs across 32
// consecutive days (2026-12-01..2027-01-01, 72 shadow scythe fights) showed
// Tquilla winning initiative 72/72 times and 1-shotting it on Round 1 with
// Saucegeyser for 0 HP lost (the 2026-12-02 aborts were uncapped
// hppercentbelow 50 / missing shard of double-ice, not a >50% hit). Because
// shadow scythe has Init: 10000 and Atk 300+5*_shadowRiftCombats (non-scaling),
// lower-stat characters still get full damage-based targets via
// smmDailyCombatHpTarget while high-stat aftercore outfits keep a 1,000-HP
// floor (0 Cocoons when HP >= 1,000; at most 1 Cocoon from 1 HP) instead of
// healing to 100% of a ~190k-HP outfit.
int smmDScytheHpFloor(int maxHp) {
	return maxHp <= 0 ? 0 : min(maxHp, kSmmDScytheHpFloor);
}
// Pure core of smmDFightHpTarget so offline tests exercise the full wiring
// (CCS abort cap, noncombat-visit branch, and bounded shadow scythe floor)
// without mutating KoLmafia's customCombatScript preference.
int smmDFightHpTargetFrom(location loc, int maxHp, string ccs, int zoneAbortPercent, int zoneDamage, int healRounds, int openingDamage, boolean scaling, boolean noncombatVisit, int redirects, int atLeast, int macroAbortPercent, int macroAbortCap) {
	if (smmDNoCombatEntry(loc))
		return min(maxHp, max(0, atLeast));
	int abortCap = smmDZoneAbortCapFrom(ccs, macroAbortPercent, macroAbortCap);
	int target;
	if (noncombatVisit) {
		target = smmDailyNoncombatVisitHpTarget(maxHp, max(macroAbortPercent, zoneAbortPercent),
			redirects, redirects > 0 ? zoneDamage : 0, healRounds, atLeast,
			redirects > 0 && scaling, abortCap);
	} else {
		target = smmDailyCombatHpTarget(maxHp, max(macroAbortPercent, zoneAbortPercent),
			zoneDamage, healRounds, openingDamage, scaling, abortCap);
	}
	if (smmDScythePossible(loc))
		target = max(target, smmDScytheHpFloor(maxHp));
	return min(maxHp, max(target, atLeast));
}
// HP to hold before a fight in loc (smmDailyCombatHpTarget), at least atLeast.
// Always reads actual zone/redirect damage so consult abort floors match
// smmConsult.setupAborts(). All six Shadow Rift boss sections in
// ccs/unrestricted.ccs cap hppercentbelow at kSmmDailyCcsHpAbortCap, so due
// bosses never heal to 50%-66% of max HP; a due shadow scythe keeps the
// bounded kSmmDScytheHpFloor round-0 floor instead of full my_maxhp().
int smmDFightHpTarget(location loc, int atLeast, int macroAbortPercent, int macroAbortCap) {
	if (smmDNoCombatEntry(loc))
		return min(my_maxhp(), max(0, atLeast));
	boolean noncombatVisit = smmDNoncombatVisit(loc);
	location probe = noncombatVisit ? $location[none] : loc;
	int redirects = count(smmDRedirectMonsters);
	int openingDamage = !noncombatVisit && loc == $location[The Slime Tube] ? safeExpectedCoatedInSlimeDmg() : 0;
	boolean scaling = (!noncombatVisit || redirects > 0) && smmDZoneHasScalingMonster(probe);
	int zoneDamage = noncombatVisit && redirects <= 0 ? 0 : smmDZoneDamagePerRound(probe);
	return smmDFightHpTargetFrom(loc, my_maxhp(), get_property("customCombatScript"),
		smmDZoneHpAbortPercent(probe), zoneDamage, smmDSettingInt("healRounds"),
		openingDamage, scaling, noncombatVisit, redirects, atLeast, macroAbortPercent, macroAbortCap);
}

int smmDFightHpTarget(location loc, int atLeast, int macroAbortPercent) { return smmDFightHpTarget(loc, atLeast, macroAbortPercent, -1); }
int smmDFightHpTarget(location loc, int atLeast) { return smmDFightHpTarget(loc, atLeast, 0, -1); }

// Text-mangling effects (Alters Page Text, e.g. Just the Best Anapests) break
// KoLmafia's combat regex parsing everywhere. Clear them before combat:
// shruggable effects come off for free via charsheet; non-shruggable removable
// ones prefer an owned spare SGEEA and otherwise use smmSpendGuardedBuy (#817).
boolean smmDTestAnapestsMode; // offline tests only; opt-in with smmDTestMode
int [effect] smmDTestAnapestsTurns;
boolean [effect] smmDTestAnapestsShruggable;
boolean [effect] smmDTestAnapestsHasShruggable;
boolean smmDTestAnapestsEncounter;
boolean smmDTestAnapestsDryRun;
int smmDTestAnapestsInv;
int smmDTestAnapestsSpare;
boolean smmDTestAnapestsProtectedCureAll;
boolean smmDTestAnapestsFenced;
boolean smmDTestAnapestsCanInteract;
boolean smmDTestAnapestsBuyFail;
boolean smmDTestAnapestsUneffectFail;
int smmDTestAnapestsUneffectCalls;
int smmDTestAnapestsBuyCalls;
string smmDLastClearTextManglingReason;

boolean smmDAltersPageText(effect eff) {
	return eff != $effect[none] && boolean_modifier(eff, "Alters Page Text");
}

string smmDTextManglingClearAction(int activeTurns, boolean inEncounter, boolean dryRun,
		boolean removable, boolean shruggable, int invSgeea, int spareSgeea,
		boolean protectedCureAll, boolean fenced, boolean canInteract) {
	if (activeTurns <= 0) return "none";
	if (inEncounter) return "encounter";
	if (dryRun) return "dry_run";
	if (!removable || activeTurns >= 2147483647) return "unremovable";
	if (shruggable) return "shrug";
	if (protectedCureAll) return "cure_all_protected";
	if (invSgeea > 0 && spareSgeea > 0) return "owned";
	if (fenced) return "fenced";
	if (!canInteract) return "cannot_buy";
	return "buy";
}

string smmDUneffectCommand(effect eff) {
	return eff == $effect[none] ? "" : "uneffect [" + to_int(eff) + "]";
}

boolean smmDUneffectFenced(effect eff) {
	string cmd = smmDUneffectCommand(eff);
	if (cmd == "") return false;
	if (smmDTestMode && smmDTestAnapestsMode) {
		smmDTestAnapestsUneffectCalls += 1;
		if (smmDTestAnapestsUneffectFail) return false;
		boolean sh = (smmDTestAnapestsHasShruggable contains eff) ? smmDTestAnapestsShruggable[eff] : is_shruggable(eff);
		if (!sh) {
			if (smmDTestAnapestsInv <= 0) return false;
			smmDTestAnapestsInv -= 1;
			smmDTestAnapestsSpare = max(0, smmDTestAnapestsSpare - 1);
		}
		smmDTestAnapestsTurns[eff] = 0;
		return true;
	}
	string [string] saved;
	foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|autoSatisfyWithStash|autoSatisfyWithStorage|autoSatisfyWithCloset|autoSatisfyWithShop|buyScript|autoBuyPriceLimit", "\\|")
		saved[prop] = get_property(prop);
	try {
		set_property("autoSatisfyWithMall", "false");
		set_property("autoSatisfyWithNPCs", "false");
		set_property("autoSatisfyWithCoinmasters", "false");
		set_property("autoSatisfyWithStash", "false");
		set_property("autoSatisfyWithStorage", "false");
		set_property("autoSatisfyWithCloset", "false");
		set_property("autoSatisfyWithShop", "false");
		set_property("buyScript", "");
		set_property("autoBuyPriceLimit", "-1");
		return cli_execute(cmd);
	} finally {
		foreach prop, value in saved set_property(prop, value);
	}
}

boolean smmDClearTextManglingEffect(effect eff) {
	smmDLastClearTextManglingReason = "";
	if (eff == $effect[none]) return true;
	boolean test = smmDTestMode && smmDTestAnapestsMode;
	int activeTurns = test ? (smmDTestAnapestsTurns contains eff ? smmDTestAnapestsTurns[eff] : 0) : have_effect(eff);
	if (activeTurns <= 0) return true;
	item sgeea = $item[soft green echo eyedrop antidote];
	boolean inEncounter = test ? smmDTestAnapestsEncounter : (current_round() > 0 || handling_choice());
	boolean dryRun = test ? smmDTestAnapestsDryRun : (smmDIsDryRun() || smmSpendDryRun());
	boolean removable = is_removable(eff);
	boolean shruggable = (test && (smmDTestAnapestsHasShruggable contains eff)) ? smmDTestAnapestsShruggable[eff] : is_shruggable(eff);
	int invSgeea = test ? smmDTestAnapestsInv : item_amount(sgeea);
	int spareSgeea = test ? smmDTestAnapestsSpare : smmMuseumSpareCopies(sgeea);
	boolean protectedCureAll = test ? smmDTestAnapestsProtectedCureAll : (item_amount($item[ancient cure-all]) > 0 && smmMuseumSpareCopies($item[ancient cure-all]) <= 0);
	boolean fenced = test ? smmDTestAnapestsFenced : (get_property("smm.daily.buyFence") != "");
	boolean canInteract = test ? smmDTestAnapestsCanInteract : can_interact();
	string action = smmDTextManglingClearAction(activeTurns, inEncounter, dryRun, removable, shruggable,
		invSgeea, spareSgeea, protectedCureAll, fenced, canInteract);
	string reason = action;
	if (action == "shrug" || action == "owned") {
		boolean ok = smmDUneffectFenced(eff);
		reason = ok ? "" : "uneffect_failed";
	} else if (action == "buy") {
		int bought;
		if (test) {
			smmDTestAnapestsBuyCalls += 1;
			if (!smmDTestAnapestsBuyFail) {
				bought = 1;
				smmDTestAnapestsInv += 1;
				smmDTestAnapestsSpare += 1;
			}
		} else {
			bought = smmSpendGuardedBuy(1, sgeea, 0, "clear " + eff);
		}
		boolean hasCopy = test ? (bought > 0 && smmDTestAnapestsInv > 0) : (bought > 0 && item_amount(sgeea) > 0);
		if (hasCopy) {
			boolean ok = smmDUneffectFenced(eff);
			reason = ok ? "" : "uneffect_failed";
		} else {
			reason = "buy_failed";
		}
	}
	int afterTurns = test ? (smmDTestAnapestsTurns contains eff ? smmDTestAnapestsTurns[eff] : 0) : have_effect(eff);
	if (afterTurns > 0) {
		if (reason == "") reason = "still_active";
		smmDLastClearTextManglingReason = reason;
		print("smmDaily: " + eff + " is still active (" + reason + "); combat text parsing may fail.", "orange");
		return false;
	}
	return true;
}

void smmDClearTextMangling() {
	boolean [effect] targets;
	if (smmDTestMode && smmDTestAnapestsMode) {
		foreach eff, turns in smmDTestAnapestsTurns
			if (turns > 0 && smmDAltersPageText(eff)) targets[eff] = true;
	} else {
		if (have_effect($effect[Just the Best Anapests]) > 0) targets[$effect[Just the Best Anapests]] = true;
		foreach eff, turns in my_effects()
			if (turns > 0 && smmDAltersPageText(eff)) targets[eff] = true;
	}
	foreach eff in targets {
		boolean unused = smmDClearTextManglingEffect(eff);
	}
}

// Only a caller that previously requested debuff removal can acquire a cure.
// Defer it to entry because curing Beaten Up can itself restore HP.
boolean smmDCleanupRequested;
void smmDRequestDebuffCleanup() {
	smmDCleanupRequested = isBeatenUp() || isPoisoned() || have_effect($effect[Teleportitis]) > 0;
}
void smmDPrepareDebuffs(location loc) {
	boolean requested = smmDCleanupRequested || get_property("smm.nativeAdventurePrep") == "cleanup";
	smmDCleanupRequested = false;
	if (get_property("smm.nativeAdventurePrep") == "cleanup") set_property("smm.nativeAdventurePrep", "prepare");
	if (requested && loc.zone != "PirateRealm" && loc.zone != "FantasyRealm") {
		ensureNotDebuffed();
	}
	else if (smmDDeliberateBeatenUp(smmDBeatenUpTurns(), smmDGet("lastEncounter"))) smmDCureBeatenUp();
	smmDClearTextMangling();
}

void smmDCombatPrepare(location loc, int atLeast, int macroAbortPercent, int macroAbortCap) {
	smmDRequireActiveDay();
	if (current_round() > 0 || handling_choice()) return;
	if (get_property("smm.daily.active") == "") {
		smmDPrepareDebuffs(loc);
		int target = smmDFightHpTarget(loc, atLeast, macroAbortPercent, macroAbortCap);
		if (my_hp() < target) haveAtLeastHPWithMPRestore(target);
		return;
	}
	string grind = get_property("_smm.grind.active");
 if (grind != "" && smmDailyFundedTurnsLeft(total_turns_played(), get_property("_smm.grind.startTurns").to_int(), get_property("_smm.grind.turnLimit").to_int()) == 0)
  abort("smmDaily: funded paid-turn limit reached for " + grind + "; collection work is held for another day");
 smmDFreeMP(min(my_maxmp(), max(100, smmDSettingInt("mpLow"))));
 smmDOverdrunkMP(min(my_maxmp(), 100));
	smmDPrepareDebuffs(loc);
	int target = smmDFightHpTarget(loc, atLeast, macroAbortPercent, macroAbortCap);
 // Enough MP for the Cocoons the heal needs (1,000 HP each), plus 100 for the fight.
 int missing = max(0, target - my_hp());
 if (missing > 0 && have_skill($skill[Cannelloni Cocoon])) {
  int cost = ceil(missing / 1000.0) * mp_cost($skill[Cannelloni Cocoon]);
  if (missing <= 10 && have_skill($skill[Lasagna Bandages])) cost = min(cost, mp_cost($skill[Lasagna Bandages]));
  smmDHealMP(100 + cost);
 }
 boolean healingReady = smmDHealToTarget(target);
 // Preserve the pre-existing Rufus scythe boss recovery exception after free MP is spent.
 if (!healingReady && smmDScythePossible(loc) && !isOverdrunk()) {
  haveAtLeastHPWithMPRestore(target);
  healingReady = my_hp() >= target;
 }
 smmDOverdrunkMP(min(my_maxmp(), 100));
	if (!healingReady || my_hp() < target) {
		smmDMarkHealShort(loc, target);
		abort("smmDaily: combat preparation needs " + target + " HP after dressing (have " + my_hp() + "); further affordable healing was not confirmed");
	}
}
void smmDCombatPrepare(location loc, int atLeast, int macroAbortPercent) { smmDCombatPrepare(loc, atLeast, macroAbortPercent, -1); }
void smmDCombatPrepare(location loc, int atLeast) { smmDCombatPrepare(loc, atLeast, 0, -1); }
void smmDRequireFightMP(int needed) {
	if (my_mp() >= needed) return;
	if (isOverdrunk()) smmDOwnedMP(needed);
	else smmRestoreMP(needed);
	assert(my_mp() >= needed, "Encounter needs " + needed + " MP after healing (have " + my_mp() + ")");
}
void smmDRequireZoneFightMP(location loc) {
	if (current_round() > 0 || handling_choice()) return;
	if (loc == $location[The Slime Tube]) smmDRequireFightMP(6 * mp_cost($skill[Saucestorm]));
	if (loc == $location[Through the Spacegate]) smmDRequireFightMP(3 * mp_cost($skill[Weapon of the Pastalord]));
}
void smmDCombatPrepare(location loc) {
	smmDCombatPrepare(loc, 0);
	smmDRequireZoneFightMP(loc);
}
void smmDCombatPrepare() { smmDCombatPrepare($location[none]); }
void smmDPrepareMonster(monster foe, int fightMP) {
	clear(smmDRedirectMonsters);
	if (foe != $monster[none]) smmDRedirectMonsters[foe] = true;
	try {
		smmDCombatPrepare($location[none]);
		smmDRequireFightMP(fightMP);
	}
	finally { clear(smmDRedirectMonsters); }
}

void smmDPrepareMonster(monster foe) { smmDPrepareMonster(foe, 0); }

// Before each task: no task starts nearly out of MP while a free restore is
// left. The line is low on purpose. Today's burnMP spends MP down to about
// base Mysticality after most tasks, and topping up to the breakfast floor
// each time would only feed the free restores to it. When the free sources
// are spent this warns and carries on: the old code decides what it can cast.
void smmDMpHook(string task) {
	// opening and closing the day casts nothing, so it restores nothing
	if (smmDTaskIndex contains task) {
		int phase = smmDTasks[smmDTaskIndex[task]].phase;
		if (phase == 0 || phase == count(smmDPhaseNames) - 1) return;
	}
	if (!smmDMpWorthRestoring(my_maxmp())) return;
	int low = smmDSettingInt("mpLow");
	if (my_mp() >= low) return;
	int before = my_mp();
	int after = smmDFreeMP(low);
	if (after < low)
		smmDLog(task, "NOTE", "MP " + after + " is under " + low + " and the free restores are used up");
	else
		smmDLog(task, "NOTE", "MP restored from " + before + " to " + after + " from free sources");
}

// ---------------------------------------------------------------------------
// Fence: items moved to the closet while garbo runs. garbo does not take from
// the closet while autoSatisfyWithCloset is false. The record is a plain
// preference (no leading underscore) so it survives rollover with the items.

boolean smmDGateHooks() {
	smmDHookBeforeTask = "smmDMpHook";
	return true;
}
boolean smmDGateHooked = smmDGateHooks();
