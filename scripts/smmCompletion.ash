import <smmTrophies.ash>
// smmDaily: the completionism phase. See docs/iotm-completion-audit.md and the
// completionism goal in docs/aftercore-goals.md.
//
// completion.read        reads the state the goal is measured by and prints
//                        the checklist. Spends nothing.
// completion.leprecondo  spends a few paid turns in the zone of a Leprecondo
//                        furniture piece not yet discovered: one piece a day.
// completion.heartstone  spends a few paid turns where monsters carry the
//                        next letter of a Heartstone word still locked.
// completion.locket      spends what is left of the day's completion turns in
//                        the zone with the most monsters the combat lover's
//                        locket still lacks.
// completion.fax         (phase 5, just before garbo) the last resort: faxes
//                        in a monster the locket lacks that the sweep and the
//                        other completion steps cannot reach at a fair cost,
//                        hardest first, after asking clan chat, and fights it
//                        at once: one turn.
//
// All four wear the locket and the Heartstone, so every fight of the phase
// can add a locket monster and a Heartstone letter. They share one daily cap,
// smm.daily.completionTurns.
//
// Progress that resets on ascension (latte ingredients, autumn-aton upgrades
// and the like) is not completion work and is not read here.

import <smmDailyCore.ash>
import <smmDailyPolicy.ash>
import <smmHeartstone.ash>
import <smmTattoos.ash>
import <smmSweepZones.ash>
import <smmFaxWatch.ash>
import <smmMuseumPolicy.ash>
import <smmCodpiece.ash>
import <smmLocketRefusals.ash>
import <smmOwnership.ash>

boolean smmCSettings =
	smmDDeclare("completionTurns", "100", "most paid turns a day the completionism phase spends in all: Leprecondo furniture first, then Heartstone letters, and the rest on the combat lover's locket; 0 turns the phase's fights off")
	&& smmDDeclare("completionLeprecondoTurns", "6", "most of those turns a day that go to Leprecondo furniture (the first piece of a day takes 6 encounters in its zone); 0 turns it off")
	&& smmDDeclare("completionHeartstoneTurns", "8", "most of those turns a day that go to Heartstone letters; 0 turns it off (letters are still taken on the phase's other fights)")
	&& smmDDeclare("completionCupidBow", "true", "true takes a familiar whose own equipment is not owned along on the phase's fights with the toy Cupid bow on: five fights with one familiar give its equipment, once a day each")
	&& smmDDeclare("completionLocketDaily", "2", "most new combat lover's locket monsters a day the completion phase goes after (the locket sweep stops there and completion.fax waits); 0 stops both")
	&& smmDDeclare("completionLocketExclude", smmLRChoirDemonList(), "monsters completion.locket, completion.fax and ask.fax leave alone, separated by | (names or ids); none clears it. The default is the seven Hell's Bell Choir demons, which the locket block fights (smmdaily choir block): leave it until each demon is in the locket, on smm.completion.locketRefused or given its wish or fax by Sacha. Never clear it for all seven at once: four of them need a prepared fight (docs/slot-plans/workshed.md 3.4 and 6.3)")
	&& smmDDeclare("completionLocketFax", "true", "true lets completion.fax offer to change the clan fax to a monster the locket lacks that the sweep and the other completion steps cannot reach at a fair cost, hardest first. Clan rule: it asks in a dialog (cancel after 1 minute), then in clan chat, and changes the fax only if nobody objects within 1 minute")
	&& smmDDeclare("completionNoncombatZones", "false", "true lets the locket sweep use every zone that also holds noncombat adventures. The default keeps to all-combat zones and the checked list in scripts/smmSweepZones.ash; the sweep leaves a choice without an answer and skips that zone from then on")
	&& smmDDeclare("completionSafeMixedZones", "", "more mixed combat/noncombat zones the sweep may enter, besides the checked list in scripts/smmSweepZones.ash, separated by | (allowed even when completionNoncombatZones is false)")
	&& smmDDeclare("completionGrimstoneMask", "true", "true lets the locket sweep use a grimstone mask already held to open Ye Olde Medievale Villagee (Rumpelstiltskin) while missing locket monsters live there, when no open zone is worth a turn: one per opening, never over another tale, never bought, and at most 2 ever (smm.completion.masksUsed). It may use masks the Museum rules reserve")
	&& smmDDeclare("completionDailyBudget", "180000", "daily forgone-Meat budget for Tier 2-3 paid completion turns (overridden by smm.completion.dailyBudget when set; Tier 1 positive-ROI Heartstone unlocks are exempt)")
	&& smmDDeclare("completionUnlockValue", "0", "permanent IoTM unlock value in Meat for Tier 2 admission (overridden by smm.completion.unlockValue when set; 0 derives clamp(0.5 * c*, 50000, 500000))")
	&& smmDDeclare("completionLocketValue", "10000", "per-monster Combat Lover's Locket value in Meat for Tier 3 admission (overridden by smm.completion.locketValue when set; decoupled from raw c*)")
	&& smmDDeclare("completionSkipZones", "Spacegate|FantasyRealm|PirateRealm|Gingerbread City|Shadow Rift|The Drip|Neverending Party|CyberRealm|Speakeasy|Clan Basement|Dreadsylvania|Hobopolis|The Slime Tube|Orchard|Events|Crimbo|Twitch|Removed|Volcano|Nemesis Cave", "zone groups the locket sweep never enters, separated by | (a zone on the checked list in scripts/smmSweepZones.ash stays out only when named itself): daily-limited zones that belong to other tasks, clan dungeons, the filthworm orchard (its chambers use up glands), event zones, and the Nemesis quest zones (the Nemesis' Lair sends KoLmafia to a page it cannot adventure on, 2026-12-01)");

// ---------------------------------------------------------------------------
// Pure parts, tested offline in tests/ash/smmCompletionTest.ash

// Copyable monsters that are not bosses and that the locket does not hold.
// A monster the locket has refused (smm.completion.locketRefused, confirmed)
// is left out for good; a presumed refusal stays missing (smmLocketRefusals.ash).
boolean [monster] smmCMissing(boolean [monster] have, string [monster] refused) {
	boolean [monster] missing;
	foreach foe in $monsters[] {
		if (foe == $monster[none] || !foe.copyable || foe.boss) continue;
		if ((refused contains foe) && refused[foe] == kSmmLRConfirmed) continue;
		if (!(have contains foe)) missing[foe] = true;
	}
	return missing;
}

boolean [monster] smmCMissing(boolean [monster] have) {
	string [monster] none;
	return smmCMissing(have, none);
}

// What the locket sweep and the fax leave alone: the excluded monsters
// (smm.daily.completionLocketExclude) and every refusal, presumed or confirmed.
boolean [monster] smmCLeftAlone(boolean [monster] exclude, string [monster] refused) {
	boolean [monster] out;
	foreach foe in exclude out[foe] = true;
	foreach foe in refused out[foe] = true;
	return out;
}

// The missing monsters the locket sweep and the fax may go after.
boolean [monster] smmCWorkable(boolean [monster] missing, boolean [monster] skip) {
	boolean [monster] out;
	foreach foe in missing
		if (!(skip contains foe)) out[foe] = true;
	return out;
}

// Expected new locket monsters from one adventure in a zone with these
// encounter rates (percent, as appearance_rates() gives them).
float smmCZoneScore(float [monster] rates, boolean [monster] missing) {
	float score = 0.0;
	foreach foe, rate in rates
		if (foe != $monster[none] && rate > 0.0 && (missing contains foe)) score += rate / 100.0;
	return score;
}

// Monsters the locket lacks that no completion step reaches at a fair cost:
// the clan fax is the last resort for these. Hardest to get first (see
// smmCZoneHardness), then the lowest id.
// skip = the monsters left alone (smmCLeftAlone): the exclusion setting and
// the locket's refusals. ask.fax is covered too, through smmCFaxTarget.
monster [int] smmCFaxCandidates(boolean [monster] missing, boolean [monster] reachable, int [monster] hardness, boolean [monster] skip) {
	monster [int] out;
	foreach foe in missing
		if (foe != $monster[none] && !(reachable contains foe) && !(skip contains foe)) out[count(out)] = foe;
	sort out by value.to_int() - hardness[value] * 10000000;
	return out;
}

monster [int] smmCFaxCandidates(boolean [monster] missing, boolean [monster] reachable, int [monster] hardness) {
	boolean [monster] skip;
	return smmCFaxCandidates(missing, reachable, hardness, skip);
}

monster [int] smmCFaxCandidates(boolean [monster] missing, boolean [monster] reachable) {
	int [monster] same;
	return smmCFaxCandidates(missing, reachable, same);
}

// The candidate allowed at the start of the run, while it still is one, so a
// change in the order during the day does not void the answer.
monster smmCFaxAllowedOf(monster [int] candidates, string allowed) {
	foreach i, foe in candidates
		if (foe.to_string().to_lower_case() == allowed.to_lower_case()) return foe;
	return $monster[none];
}

boolean smmCListed(string list, string name) {
	if (name == "") return false;
	foreach i, entry in split_string(list, "\\|")
		if (entry != "" && entry.to_lower_case() == name.to_lower_case()) return true;
	return false;
}

// Zone groups KoLmafia opens by using up an item when their effect is not
// running (a transporter transponder for Spaaace, a devilish folio for the
// Suburbs of Dis, and so on). The sweep only enters them while the effect is
// already active, so it never spends one of these. (The one access item it does
// use is a grimstone mask, smmCMaskOpen.) "" for any other group.
string smmCAccessEffect(string zone) {
	switch (zone) {
		case "Astral": return "Half-Astral";
		case "Shape of Mole": return "Shape of...Mole!";
		case "Rabbit Hole": return "Down the Rabbit Hole";
		case "Suburbs": return "Dis Abled";
		case "Wormwood": return "Absinthe-Minded";
		case "Spaaace": return "Transpondent";
		case "Deep Machine Tunnels": return "Inside The Snowglobe";
	}
	return "";
}

// Why the sweep stays out of a zone, "" when it may go in.
// safeMixedList is an explicit whitelist of mixed combat/noncombat zones
// with verified non-mutating choice defaults (smm.daily.completionSafeMixedZones).
string smmCSkipReason(string name, string zone, string parent, string environment, float combatPercent,
		boolean fishy, boolean noncombatsAllowed, string skipList, string badList, string safeMixedList) {
	if (smmCListed(badList, name)) return "it would not start there earlier today";
	if (smmCListed(skipList, zone) || smmCListed(skipList, parent) || smmCListed(skipList, name)) return "it is on smm.daily.completionSkipZones";
	if (environment == "underwater" && !fishy) return "underwater without Fishy";
	if (!noncombatsAllowed && combatPercent < 100.0 && !smmCListed(safeMixedList, name)) return "it holds noncombat adventures";
	return "";
}

string smmCSkipReason(string name, string zone, string parent, string environment, float combatPercent,
		boolean fishy, boolean noncombatsAllowed, string skipList, string badList) {
	return smmCSkipReason(name, zone, parent, environment, combatPercent, fishy, noncombatsAllowed, skipList, badList, "");
}

// Paid turns the sweep may still spend: its own daily cap, and the adventures
// kept back for garbo and the end of the day.
int smmCTurnsLeft(int cap, int used, int adventures, int keep) {
	return max(0, min(cap - used, adventures - keep));
}

// ---------------------------------------------------------------------------
// Turn accounting, interrupted-attempt reconciliation and garbo opportunity cost

int kSmmCDefaultTurnValue = 4500;
int kSmmCMeasuredBarfTurnValue = 4592; // six-day measured Barf Mountain cash value (docs/resource-ledger.md)

string smmCModeFromTask(string task) {
	if (task == "completion.leprecondo") return "leprecondo";
	if (task == "completion.heartstone") return "heartstone";
	if (task == "completion.locket") return "locket";
	if (task == "completion.fax") return "locket"; // its one fight is a locket turn (#166)
	return "";
}

// Additional turns to charge so currentUsed reflects at least startUsed + (nowTurns - startTurns).
// Prevents both under-reporting on mid-turn aborts/crashes and double-charging turns already booked.
int smmCChargeDelta(int startUsed, int currentUsed, int startTurns, int nowTurns) {
	int elapsed = max(0, nowTurns - startTurns);
	int expected = max(0, startUsed) + elapsed;
	return max(0, expected - max(0, currentUsed));
}

// Same as smmCChargeDelta, bounded by maxTurns (the maximum turns the single
// in-flight adv1() could spend: 1 normally, 2 underwater without Fishy, 0 between fights)
// so manual/garbo turns played after a crash are never charged to completionism.
int smmCBoundedChargeDelta(int startUsed, int currentUsed, int startTurns, int nowTurns, int maxTurns) {
	int elapsed = min(max(0, maxTurns), max(0, nowTurns - startTurns));
	int expected = max(0, startUsed) + elapsed;
	return max(0, expected - max(0, currentUsed));
}

// Bounded Meat budget delta for an in-flight attempt so interrupted Tier-2/3
// turns are reconciled without double-charging or charging Tier-1 exempt turns.
int smmCBoundedBudgetDelta(int startBudget, int currentBudget, int startTurns, int nowTurns, int maxTurns, boolean chargeBudget, int turnValue) {
	if (!chargeBudget || turnValue <= 0) return 0;
	int elapsed = min(max(0, maxTurns), max(0, nowTurns - startTurns));
	int expected = max(0, startBudget) + elapsed * turnValue;
	return max(0, expected - max(0, currentBudget));
}

record SmmCAttempt {
	boolean valid;
	boolean settled;
	string mode;
	int startTurns;
	int phaseUsed;
	int modeUsed;
	int maxTurns;
	int budgetSpent;
	boolean chargeBudget;
	int turnValue;
};

string smmCFormatActive(boolean settled, string mode, int startTurns, int phaseUsed, int modeUsed, int maxTurns,
		int budgetSpent, boolean chargeBudget, int turnValue) {
	if (mode == "") return "";
	return (settled ? "settled" : "active") + "|" + mode + "|" + startTurns + "|" + phaseUsed + "|" + modeUsed
		+ "|" + max(0, maxTurns) + "|" + max(0, budgetSpent) + "|" + (chargeBudget ? "1" : "0") + "|" + max(0, turnValue);
}

string smmCFormatActive(boolean settled, string mode, int startTurns, int phaseUsed, int modeUsed, int maxTurns) {
	return smmCFormatActive(settled, mode, startTurns, phaseUsed, modeUsed, maxTurns, 0, false, 0);
}

SmmCAttempt smmCParseActive(string raw) {
	SmmCAttempt a;
	if (raw == "") return a;
	string [int] parts = split_string(raw, "\\|");
	int n = count(parts);
	if (n != 6 && n != 9) return a;
	if (parts[0] != "active" && parts[0] != "settled") return a;
	if (parts[1] != "leprecondo" && parts[1] != "heartstone" && parts[1] != "locket") return a;
	if (!parts[2].is_integer() || !parts[3].is_integer() || !parts[4].is_integer() || !parts[5].is_integer()) return a;
	if (n == 9) {
		if (!parts[6].is_integer() || (parts[7] != "0" && parts[7] != "1") || !parts[8].is_integer()) return a;
		a.budgetSpent = max(0, parts[6].to_int());
		a.chargeBudget = parts[7] == "1";
		a.turnValue = max(0, parts[8].to_int());
	}
	a.valid = true;
	a.settled = parts[0] == "settled";
	a.mode = parts[1];
	a.startTurns = parts[2].to_int();
	a.phaseUsed = parts[3].to_int();
	a.modeUsed = parts[4].to_int();
	a.maxTurns = max(0, parts[5].to_int());
	return a;
}

int smmCTurnValue(string turnValuePref, string voaPref) {
	if (turnValuePref != "" && turnValuePref.is_integer() && turnValuePref.to_int() > 0) return turnValuePref.to_int();
	if (voaPref != "" && voaPref.is_integer() && voaPref.to_int() > 0) return voaPref.to_int();
	return kSmmCDefaultTurnValue;
}

float smmCSpendFraction(string fractionPref) {
	if (fractionPref == "" || !create_matcher("^\\s*(?:[0-9]+(?:\\.[0-9]+)?|\\.[0-9]+)\\s*$", fractionPref).find()) return 0.5;
	return min(0.5, max(0.0, fractionPref.to_float()));
}

record SmmCOpportunityCost {
	int turns;
	int cap;
	int turnValue;
	int measuredTurnValue;
	int forgoneMeat;
	int measuredForgoneMeat;
	int capForgoneMeat;
	int spendCapImpact;
	int measuredSpendCapImpact;
};

SmmCOpportunityCost smmCOpportunityCost(int turns, int cap, int turnValue, int measuredTurnValue, float spendFraction) {
	SmmCOpportunityCost c;
	c.turns = max(0, turns);
	c.cap = max(0, cap);
	c.turnValue = max(0, turnValue);
	c.measuredTurnValue = max(0, measuredTurnValue);
	float frac = min(0.5, max(0.0, spendFraction));
	c.forgoneMeat = c.turns * c.turnValue;
	c.measuredForgoneMeat = c.turns * c.measuredTurnValue;
	c.capForgoneMeat = c.cap * c.turnValue;
	c.spendCapImpact = round(c.forgoneMeat * frac);
	c.measuredSpendCapImpact = round(c.measuredForgoneMeat * frac);
	return c;
}

string smmCSweepSummaryLine(string mode, int runTurns, int modeTurns, int phaseTurns, int cap, int freeFights,
		int found, int letters, int pieces, int gear, SmmCOpportunityCost cost) {
	return "SMM_COMPLETION_TASK task=completion." + mode
		+ " runTurns=" + runTurns + " modeTurns=" + modeTurns + " phaseTurns=" + phaseTurns + " cap=" + cap
		+ " freeFights=" + freeFights + " locket=" + found + " heartstone=" + letters
		+ " leprecondo=" + pieces + " cupid=" + gear
		+ " turnValue=" + cost.turnValue + " forgoneMeat=" + cost.forgoneMeat
		+ " spendCapImpact=" + cost.spendCapImpact;
}

string smmCPhaseSummaryLine(int lepTurns, int heartTurns, int locketTurns, int phaseTurns, int cap, int freeFights, SmmCOpportunityCost cost) {
	return "SMM_COMPLETION_SUMMARY leprecondo=" + lepTurns + " heartstone=" + heartTurns + " locket=" + locketTurns
		+ " total=" + phaseTurns + " cap=" + cap + " freeFights=" + freeFights
		+ " turnValue=" + cost.turnValue + " forgoneMeat=" + cost.forgoneMeat
		+ " measuredTurnValue=" + cost.measuredTurnValue + " measuredForgoneMeat=" + cost.measuredForgoneMeat
		+ " spendCapImpact=" + cost.spendCapImpact + " capForgoneMeat=" + cost.capForgoneMeat;
}

// Chance that one adventure with these encounter rates meets a monster whose
// middle letter is one of the wanted Heartstone letters.
float smmCHeartScore(float [monster] rates, string wanted) {
	float score = 0.0;
	foreach foe, rate in rates
		if (rate > 0.0 && smmHWantsMonster(foe, wanted)) score += rate / 100.0;
	return score;
}

// ---------------------------------------------------------------------------
// D3 value-driven completionism allocator (docs/maximize-daily-goals-plan.md §3.4)

int kSmmCDefaultDailyBudget = 180000;
int kSmmCDefaultLocketValue = 10000;
int kSmmCMinUnlockValue = 50000;
int kSmmCMaxUnlockValue = 500000;
int kSmmCCupidBowBonus = 1000;
string kSmmCCupidExcludedFights = "fax|locket|spinner|sword";

// 30-day NPV of unlocking a Tier-1 positive-ROI Heartstone word (Meat).
// Tier-2 words (BOOM|STUN|BUDS|BUFF) have no direct Meat NPV here; they use
// unlockValue in smmCHeartLetterValue(). BOOM is one of them: its kill costs its
// turn (#766), so the unlock saves no turnValue a day (#773).
int smmCHeartWordNpv30d(string word, int turnValue) {
	switch (word.to_upper_case()) {
		case "GONE": return 30 * 5000;
		case "LUCK": return 30 * 16000;
	}
	return 0;
}

// Marginal value per letter of a Heartstone word given remainingLetters (1..4).
float smmCHeartLetterValue(string word, int remainingLetters, int turnValue, int unlockValue) {
	string upper = word.to_upper_case();
	int npv = smmCHeartWordNpv30d(upper, turnValue);
	if (npv <= 0 && smmHListed(kSmmHTier2Words, upper)) npv = max(0, unlockValue);
	if (npv <= 0) return 0.0;
	return npv / to_float(max(1, remainingLetters));
}

// Minimum per-letter value among the active locked words matching the held prefix.
float smmCHeartMinLetterValue(string letters, string activeLocked, int turnValue, int unlockValue) {
	string held = letters.to_upper_case();
	if (held.length() >= 4) held = "";
	int remaining = max(1, 4 - held.length());
	float minVal = -1.0;
	foreach i, word in split_string(activeLocked, "\\|") {
		string upper = word.to_upper_case();
		if (upper.length() != 4 || !upper.starts_with(held)) continue;
		float v = smmCHeartLetterValue(upper, remaining, turnValue, unlockValue);
		if (minVal < 0.0 || v < minVal) minVal = v;
	}
	return minVal < 0.0 ? 0.0 : minVal;
}

// Permanent IoTM unlock value for Tier 2: explicit override when positive,
// else clamp(0.5 * c*, 50000, 500000).
int smmCUnlockValue(int explicitUnlockValue, int placePrice) {
	if (explicitUnlockValue > 0) return explicitUnlockValue;
	return min(kSmmCMaxUnlockValue, max(kSmmCMinUnlockValue, max(0, placePrice) / 2));
}

// Tier 1 (Heartstone GONE|LUCK): exempt from dailyBudget; admitted
// whenever expected letter value for the turn covers turnValue.
boolean smmCTier1Admit(float heartScore, float minLetterValue, int turnValue) {
	if (heartScore <= 0.0 || minLetterValue <= 0.0) return false;
	return heartScore * minLetterValue >= max(0, turnValue);
}

// Tier 2 (Heartstone BOOM|STUN|BUDS|BUFF): charges dailyBudget.
boolean smmCTier2HeartAdmit(float heartScore, float minLetterValue, int turnValue, int remainingBudget) {
	int tv = max(0, turnValue);
	if (remainingBudget < tv) return false;
	if (heartScore <= 0.0 || minLetterValue <= 0.0) return false;
	return heartScore * minLetterValue >= tv;
}

// Tier 2 (Leprecondo): 1st piece/day only (never chases 2nd piece at 36 encounters).
// Admitted when dailyBudget covers the turn and expected unlock progress >= turnValue.
boolean smmCLeprecondoAdmit(int encountersLeft, int piecesFoundToday, int unlockValue, int turnValue, int remainingBudget) {
	int tv = max(0, turnValue);
	if (piecesFoundToday > 0 || unlockValue <= 0 || remainingBudget < tv) return false;
	return (to_float(unlockValue) / max(1, encountersLeft)) >= tv;
}

// Tier 3 (Combat Lover's Locket): realizable Heartstone ride-along letters
// only when Heartstone is equipped and stealing is not explicitly disabled.
string smmCLocketRideWanted(string wanted, boolean heartstoneEquipped, string stealFlag) {
	if (wanted == "" || !heartstoneEquipped || !smmHStealEnabled(stealFlag)) return "";
	return wanted;
}

// Tier 3 (Combat Lover's Locket): expected turn value from locket + Heartstone
// ride-along + Toy Cupid Bow bonus.
float smmCLocketTurnEv(float locketScore, int locketValue, float heartScore, float letterValue, int cupidBonus) {
	return max(0.0, locketScore) * max(0, locketValue)
		+ max(0.0, heartScore) * max(0.0, letterValue)
		+ max(0, cupidBonus);
}

boolean smmCLocketAdmit(float locketScore, int locketValue, float heartScore, float letterValue, int cupidBonus, int turnValue, int remainingBudget) {
	int tv = max(0, turnValue);
	if (remainingBudget < tv) return false;
	return smmCLocketTurnEv(locketScore, locketValue, heartScore, letterValue, cupidBonus) >= tv;
}

record SmmCMaskPlan {
	int monsters;  // new locket monsters to expect today
	int turns;     // turns set aside for them
	float net;     // their value less the turns and the mask, in Meat
};

// What opening the Villagee with a mask is worth today: monsters are worth
// locketValue each, a turn costs turnValue, and each monster must fit in the
// turns and the Meat left after paying for the mask. The Peridot of Peril gets
// the first one in a turn. Later days are not counted, so this errs low.
SmmCMaskPlan smmCMaskPlan(float [monster] rates, boolean [monster] missing, boolean peridot, int room, int turnsLeft,
		int budgetLeft, int locketValue, int turnValue, int price) {
	SmmCMaskPlan plan;
	plan.net = -price;
	int left = 0;
	foreach foe, rate in rates if (foe != $monster[none] && rate > 0.0 && (missing contains foe)) left += 1;
	if (left == 0) return plan;
	float each = smmCZoneScore(rates, missing) / left;
	while (plan.monsters < room && left > 0) {
		float chance = peridot && plan.monsters == 0 ? 1.0 : min(1.0, each * left);
		if (chance <= 0.0 || chance * locketValue < turnValue) break;
		int need = ceil(1.0 / chance);
		if (plan.turns + need > turnsLeft || (plan.turns + need) * turnValue > budgetLeft - price) break;
		plan.turns += need;
		plan.monsters += 1;
		plan.net += locketValue - turnValue / chance;
		left -= 1;
	}
	return plan;
}

// Tier-0 Toy Cupid Bow guard: never displace familiars on high-drop fights
// (fax, locket, spinner, sword) or underwater unless the familiar can breathe.
boolean smmCCupidBowAllowed(string fightKind, boolean underwater, boolean familiarBreathesUnderwater) {
	string kind = fightKind.to_lower_case();
	if (smmCListed(kSmmCCupidExcludedFights, kind)) return false;
	if (kind.contains_text("fax") || kind.contains_text("locket") || kind.contains_text("spinner") || kind.contains_text("sword")) return false;
	if (underwater && !familiarBreathesUnderwater) return false;
	return true;
}

// Underwater Leprecondo (#7 An Octopus's Garden, #15 The Marinara Trench) readiness
// for pre-fishing sea sweeps: requires a missing underwater piece, Fishy, and water breathing.
boolean smmCUnderwaterLeprecondoReady(boolean missingUnderwaterPiece, boolean fishy, boolean hasWaterBreathing) {
	return missingUnderwaterPiece && fishy && hasWaterBreathing;
}

// Leprecondo furniture found only in one zone, by KoLmafia's furniture number
// (LeprecondoManager). Pieces 1 to 6 turn up in any of these zones.
string [int] kSmmCFurnitureZone = {
	7: "An Octopus's Garden", 8: "Infernal Rackets Backstage", 9: "Madness Bakery", 10: "The Orcish Frat House",
	11: "The Degrassi Knoll Garage", 12: "The Hidden Office Building", 13: "The Haunted Kitchen", 14: "Cobb's Knob Kitchens",
	15: "The Marinara Trench", 16: "Wartime Hippy Camp (Frat Disguise)", 17: "A Barroom Brawl", 18: "The Orcish Frat House",
	19: "The Orcish Frat House (Bombed Back to the Stone Age)", 20: "The Hidden Apartment Building",
	21: "The Castle in the Clouds in the Sky (Ground Floor)", 22: "The Degrassi Knoll Gym", 23: "The Haunted Library",
	24: "Megalo-City", 25: "Cobb's Knob Laboratory", 26: "The Purple Light District", 27: "Dreadsylvanian Castle"
};
string [int] kSmmCFurnitureName = {
	1: "buckets of concrete", 2: "thrift store oil painting", 3: "boxes of old comic books", 4: "second-hand hot plate",
	5: "beer cooler", 6: "free mattress", 7: "gigantic chess set", 8: "UltraDance karaoke machine", 9: "cupcake treadmill",
	10: "beer pong table", 11: "padded weight bench", 12: "internet-connected laptop", 13: "sous vide laboratory",
	14: "programmable blender", 15: "sensory deprivation tank", 16: "fruit-smashing robot", 17: "ManCave sports bar set",
	18: "couch and flatscreen", 19: "kegerator", 20: "fine upholstered dining table set", 21: "whiskeybed",
	22: "high-end home workout system", 23: "complete classics library", 24: "ultimate retro game console", 25: "Omnipot",
	26: "fully-stocked wet bar", 27: "four-poster bed"
};
int kSmmCFurnitureCount = 27;
// Encounters in its zone the first piece of a day takes, and the turns after
// which a piece that still has not turned up is left for a look by hand.
int kSmmCFurnitureEncounters = 6;
int kSmmCFurnitureGiveUp = 18;

// Encounters still needed to find a piece, from the encounters already had.
int smmCFurnitureEncountersLeft(int encountersHad) {
	return max(1, kSmmCFurnitureEncounters - encountersHad);
}

// The furniture numbers missing from KoLmafia's leprecondoDiscovered list.
boolean [int] smmCFurnitureMissing(string discovered) {
	boolean [int] found;
	foreach i, entry in split_string(discovered, ",")
		if (entry.is_integer()) found[entry.to_int()] = true;
	boolean [int] missing;
	for id from 1 to kSmmCFurnitureCount
		if (!(found contains id)) missing[id] = true;
	return missing;
}

boolean smmCUnderwaterLeprecondoMissing(string discovered) {
	boolean [int] missing = smmCFurnitureMissing(discovered);
	return (missing contains 7) || (missing contains 15);
}

// Which missing piece to look for: the one with the most turns already spent
// in its zone (the game keeps that progress from day to day), then the lowest
// number. blocked maps a piece to why its zone is out of reach; a piece past
// the give-up line is skipped too. 0 when there is none.
int smmCFurniturePick(boolean [int] missing, string [int] blocked, int [int] tried) {
	int best = 0;
	foreach id in missing {
		if (!(kSmmCFurnitureZone contains id) || (blocked contains id) || tried[id] >= kSmmCFurnitureGiveUp) continue;
		if (best == 0 || tried[id] > tried[best]) best = id;
	}
	return best;
}

// Like smmCFurniturePick, but excludes candidates that fail Tier-2 EV,
// remaining dailyBudget, or remaining turn-count admission (e.g. an underwater
// piece costing 2 turns without Fishy when a 1-turn land piece is affordable).
// tried counts paid turns (an underwater search without Fishy pays 2 a
// visit) and drives the give-up line; encounters counts visits and drives the
// encounters still needed for the Tier-2 EV.
int smmCFurniturePickAdmitted(boolean [int] missing, string [int] blocked, int [int] tried, int [int] encounters,
		boolean fishy, int turnsLeft, int piecesFoundToday, int unlockValue, int turnValue, int remainingBudget) {
	string [int] filtered;
	foreach id, reason in blocked filtered[id] = reason;
	foreach id in missing {
		if (!(kSmmCFurnitureZone contains id) || (filtered contains id) || tried[id] >= kSmmCFurnitureGiveUp) continue;
		location place = to_location(kSmmCFurnitureZone[id]);
		boolean underwater = place != $location[none] && place.environment == "underwater";
		int expectedTurns = (underwater && !fishy) ? 2 : 1;
		int turnCost = turnValue * expectedTurns;
		int encountersLeft = smmCFurnitureEncountersLeft(encounters[id]);
		if (expectedTurns > turnsLeft || !smmCLeprecondoAdmit(encountersLeft, piecesFoundToday, unlockValue, turnCost, remainingBudget))
			filtered[id] = "failed admission";
	}
	return smmCFurniturePick(missing, filtered, tried);
}
int smmCFurniturePickAdmitted(boolean [int] missing, string [int] blocked, int [int] tried,
		boolean fishy, int turnsLeft, int piecesFoundToday, int unlockValue, int turnValue, int remainingBudget) {
	return smmCFurniturePickAdmitted(missing, blocked, tried, tried, fishy, turnsLeft, piecesFoundToday, unlockValue, turnValue, remainingBudget);
}

// ---------------------------------------------------------------------------
// Game state

// IoTM tattoo kits and the sigil image each unlocks (from the KoL wiki's use
// text, 2026-12-04). Where a kit comes from is KoLmafia's coinmaster data;
// kits it has no coinmaster row for name their source here.
record SmmCTattooKit {
	string sigil;    // otherimages/sigils/<sigil>.gif on account_tattoos.php
	string source;   // only when KoLmafia's coinmaster data does not say
};
SmmCTattooKit [item] kSmmCTattooKits = {
	$item[Dinsey tattoo kit]: new SmmCTattooKit("dinseytat", ""),
	$item[8485]: new SmmCTattooKit("debbietat", ""),
	$item[Wal-Mart tattoo kit]: new SmmCTattooKit("walmarttat", ""),
	$item[LT&T tattoo kit]: new SmmCTattooKit("ltttat", ""),
	$item[airplane tattoo]: new SmmCTattooKit("planetat", ""),
	$item[detective tattoo]: new SmmCTattooKit("detbadge", ""),
	$item[Spacegate Initiative tattoo unit]: new SmmCTattooKit("sgtat", ""),
	$item[FantasyRealm tattoo kit]: new SmmCTattooKit("frtat", ""),
	$item[Bastille Battalion tattoo kit]: new SmmCTattooKit("bbatttat", "top five on the Bastille Battalion leaderboard"),
	$item[Red Roger tattoo kit]: new SmmCTattooKit("redrogertat", ""),
	$item[Guzzlr tattoo kit]: new SmmCTattooKit("guzzlrtat2", ""),
	$item[jolly roger tattoo kit]: new SmmCTattooKit("tstat", "TakerSpace: 6 rum, 1 anchor, 1 mast, 6 gold"),
	$item[virtual cybertattoo]: new SmmCTattooKit("cybertat", "the Dedigitizer: 512 ones, 128 zeroes and its schematic"),
	$item[bear tattoo]: new SmmCTattooKit("beartat", ""),
};

// The kits whose sigil is not unlocked. Empty when nothing was read.
boolean [item] smmCMissingTattoos(boolean [string] unlocked) {
	boolean [item] missing;
	if (count(unlocked) == 0) return missing;
	foreach kit, entry in kSmmCTattooKits if (!(unlocked contains entry.sigil)) missing[kit] = true;
	return missing;
}

// Where a missing kit comes from and what it costs, cheapest route first:
// one already held, the mall (historical price, no request), then each shop.
string smmCTattooCost(item kit, int held, int mallPrice, string [int] shops) {
	string [int] ways;
	if (held > 0) ways[count(ways)] = "one held: use it";
	if (mallPrice > 0) ways[count(ways)] = "mall about " + to_string(mallPrice, "%,d") + " Meat";
	foreach i, shop in shops ways[count(ways)] = shop;
	string text;
	foreach i, way in ways text += (text == "" ? "" : "; ") + way;
	return text == "" ? "no known source" : text;
}

string [int] smmCTattooShops(item kit) {
	string [int] shops;
	foreach cm in $coinmasters[] {
		int price = sell_price(cm, kit);
		if (price <= 0 || cm.item == $item[none]) continue;
		shops[count(shops)] = cm + " for " + to_string(price, "%,d") + " " + cm.item + " (have " + to_string(available_amount(cm.item), "%,d") + ")";
	}
	string seed = kSmmCTattooKits[kit].source;
	if (seed != "") shops[count(shops)] = seed;
	return shops;
}

string kSmmCTurnsKey = "_smm.completion.turnsUsed";
string kSmmCLocketTurnsKey = "_smm.completion.locketTurns";
string kSmmCFreeFightsKey = "_smm.completion.freeFights";
string kSmmCActiveKey = "_smm.completion.activeAttempt";
string kSmmCBadZonesKey = "_smm.completion.badZones";
string kSmmCNewKey = "_smm.completion.newMonsters";
string kSmmCFaxKey = "_smm.completion.fax";
string kSmmCDailyBudgetKey = "smm.completion.dailyBudget";
string kSmmCUnlockValueKey = "smm.completion.unlockValue";
string kSmmCLocketValueKey = "smm.completion.locketValue";
string kSmmCBudgetSpentKey = "_smm.completion.budgetSpent";
string kSmmCMaskTriedKey = "_smm.completion.maskTried"; // a grimstone mask was tried today
string kSmmCMasksUsedKey = "smm.completion.masksUsed";  // kept: masks the sweep has used, at most kSmmCMaskLifetime
string kSmmCMaskPageKey = "smm.completion.maskPage";    // kept: the mask's page was not the one expected

string kSmmCPackages = "stocking full of bones|seal-clubbing club loot box|meat shield toddler";

boolean smmCHasLocket() { return available_amount($item[combat lover's locket]) > 0; }

// The locket's refusal list (smm.completion.locketRefused, written by the
// Choir worker of #646) and the exclusion setting, as read now.
string [monster] smmCRefusedNow() { return smmLRParse(smmDGet(kSmmLRKey)); }
boolean [monster] smmCExcludedNow() { return smmLRMonsters(smmDSetting("completionLocketExclude")); }
boolean [monster] smmCLeftAloneNow() { return smmCLeftAlone(smmCExcludedNow(), smmCRefusedNow()); }
boolean [monster] smmCMissingNow(boolean [monster] have) { return smmCMissing(have, smmCRefusedNow()); }

// KoLmafia only knows the locket's collection after the reminisce page has
// been seen, so look at it (no charge is used) and step back out. An empty
// answer means it could not be read, never that the locket is empty.
boolean [monster] smmCLocket() {
	visit_url("inventory.php?reminisce=1");
	if (handling_choice() && last_choice() == 1463) run_choice(2);
	return get_locket_monsters();
}

// Completionism counts permanent progress only. An item flagged "Quest Item"
// is taken away on ascension, so owning one is never a completion target.
// (Items that vanish at rollover carry no flag KoLmafia exposes; no row may
// name one.) See "What counts" in docs/iotm-completion-audit.md.
boolean smmCItemCounts(item it) {
	return it != $item[none] && !it.quest;
}

// sweep = the locket sweep asks: it alone sets the checked zones' answers and
// has the way out of an unanswered choice, so it alone may enter them.
// later = whether it could on a coming turn, whatever effect is on now.
string smmCZoneSkip(location place, boolean sweep, boolean later) {
	string access = smmCAccessEffect(place.zone);
	if (access != "" && have_effect(to_effect(access)) <= 0) return "it would use up an access item (" + access + " is not active)";
	string name = place.to_string();
	string closed = smmCClosedWhy(smmDGet(kSmmCClosedZonesKey), name, today_to_string());
	if (closed != "") return closed;
	string skipList = smmDSetting("completionSkipZones");
	string safe = smmDSetting("completionSafeMixedZones");
	if (sweep) {
		if (place.zone == "Pirate" && item_amount($item[pirate fledges]) + equipped_amount($item[pirate fledges]) < 1) return "no pirate fledges to wear there";
		if (smmCHasEntry(smmDGet(kSmmCChoiceZonesKey), name)) return "a choice there had no answer (" + kSmmCChoiceZonesKey + ")";
		if (smmCCheckedZone(name)) {
			if (!later && have_effect($effect[Lucky!]) > 0) return "Lucky! is active and would be spent there";
			skipList = smmCCheckedSkipList(name, skipList);
			safe = smmCWithEntry(safe, name);
		}
	}
	return smmCSkipReason(name, place.zone, place.parent, place.environment, place.combat_percent,
		have_effect($effect[Fishy]) > 0, smmDSettingBool("completionNoncombatZones"),
		skipList, smmDGet(kSmmCBadZonesKey), safe);
}

string smmCZoneSkip(location place, boolean sweep) { return smmCZoneSkip(place, sweep, false); }
string smmCZoneSkip(location place) { return smmCZoneSkip(place, false, false); }

// Whether the Heartstone still has a word to spell, so that it stays on.
boolean smmCHeartstoneNeeded() { return smmWearableAmount($item[Heartstone]) > 0 && smmHLocked() != ""; }

// Whether the Peridot of Peril can pick a monster in a zone at all.
boolean smmCPeridotZone(location place) {
	item peridot = $item[Peridot of Peril];
	if (item_amount(peridot) + smmWornAmount(peridot) < 1 || !can_equip(peridot)) return false;
	// The F'c'le also needs the pirate fledges: with the locket and a Heartstone
	// that still has a word to spell, that is one accessory too many.
	if (place.zone == "Pirate" && smmCHeartstoneNeeded()) return false;
	return place.wanderers && place.combat_percent > 0 && place.environment != "underwater"
		&& !place.zone.starts_with("Crimbo") && !place.parent.starts_with("Crimbo");
}

// Dresses for one turn of the locket sweep: the Peridot of Peril only when it
// has a monster to pick (worn without one it would walk off and waste the
// visit), and the pirate fledges in the F'c'le (KoLmafia would put them on
// accessory 1, whatever is there). The sweep puts the old accessories back.
boolean smmCDressTurn(boolean peridot, boolean fledges) {
	boolean [item] needed = smmCTurnAccessories(peridot, fledges, smmCHeartstoneNeeded());
	foreach acc in $slots[acc1, acc2, acc3]
		if (!peridot && equipped_item(acc) == $item[Peridot of Peril] && !equip(acc, $item[none])) return false;
	foreach it in $items[Peridot of Peril, pirate fledges] {
		if (!(needed contains it) || have_equipped(it)) continue;
		item [slot] worn;
		foreach acc in $slots[acc1, acc2, acc3] worn[acc] = equipped_item(acc);
		slot where = smmCSpareSlot(worn, needed);
		if (where == $slot[none] || !equip(where, it)) return false;
	}
	return true;
}

// And whether it still can today, with nothing else about to take the turn.
boolean smmCPeridotReady(location place) {
	return smmCPeridotZone(place) && have_effect($effect[Lucky!]) <= 0 && get_property("noncombatForcers") == ""
		&& get_property("_seadentWaveZone") != place.to_string()
		&& !smmCPeridotUsed(place.to_int(), get_property("_perilLocations"))
		&& !smmCHasEntry(smmDGet(kSmmCPeridotTriedKey), place.to_string());
}

// The zone's encounter rates for this character.
float [monster] smmCSweepRates(location place) {
	return smmCOfferedRates(appearance_rates(place), place.to_int(), smmDGet(kSmmCNotOfferedKey));
}

// New locket monsters one turn in the zone gives on average. With the Peridot
// that is one, on the share of turns that are fights.
float smmCSweepScore(float [monster] rates, boolean [monster] missing, boolean peridot, float combatPercent) {
	float score = smmCZoneScore(rates, missing);
	if (peridot && smmCPeridotPick(rates, missing) != $monster[none]) score = max(score, min(100.0, combatPercent) / 100.0);
	return score;
}

// KoLmafia learns whether the Time-Twitching Tower is open from the main map.
void smmCSeeTower() {
	if (my_id().to_int() > 0 && current_round() == 0 && !handling_choice()) visit_url("main.php");
}

// The choice hook, on only while the locket sweep adventures. A crash can
// leave it behind, so an interrupted task and the next sweep turn it off too.
void smmCHookOff() {
	if (smmDGet("choiceAdventureScript") == kSmmCHookScript) smmDSet("choiceAdventureScript", smmDGet(kSmmCScriptWasKey));
	smmDSet(kSmmCScriptWasKey, "");
	smmDSet(kSmmCSweepZoneKey, "");
	smmDSet(kSmmCPeridotWantKey, "");
	smmDSet(kSmmCPeridotPeaceKey, "");
}

void smmCHookOn(location place, monster want) {
	if (smmDGet("choiceAdventureScript") != kSmmCHookScript) {
		smmDSet(kSmmCScriptWasKey, smmDGet("choiceAdventureScript"));
		smmDSet("choiceAdventureScript", kSmmCHookScript);
	}
	smmDSet(kSmmCSweepZoneKey, place.to_string());
	smmDSet(kSmmCPeridotWantKey, want == $monster[none] ? "" : want.to_int().to_string());
	smmDSet(kSmmCPeridotPeaceKey, "");
}

// The reachable zone where one adventure is most likely to meet a monster the
// locket lacks; $location[none] when there is none.
location smmCBestZone(boolean [monster] missing) {
	location best = $location[none];
	float bestScore = 0.0;
	foreach place in $locations[] {
		if (place == $location[none] || smmCZoneSkip(place, true) != "" || !can_adventure(place)) continue;
		float score = smmCSweepScore(smmCSweepRates(place), missing, smmCPeridotReady(place), place.combat_percent);
		if (score > bestScore) {
			bestScore = score;
			best = place;
		}
	}
	return best;
}

// Reachable zone maximizing combined Tier-3 EV (locket + Heartstone ride-along +
// Toy Cupid Bow bonus) among zones that have at least one missing locket monster.
location smmCBestLocketZone(boolean [monster] missing, string wanted, float heartLetterValue, int locketValue, int cupidBonus, boolean riderUnderwater) {
	location best = $location[none];
	float bestEv = 0.0;
	foreach place in $locations[] {
		if (place == $location[none] || smmCZoneSkip(place, true) != "" || !can_adventure(place)) continue;
		float [monster] rates = smmCSweepRates(place);
		float lScore = smmCSweepScore(rates, missing, smmCPeridotReady(place), place.combat_percent);
		if (lScore <= 0.0) continue;
		float hScore = wanted != "" ? smmCHeartScore(rates, wanted) : 0.0;
		int bowBonus = smmCCupidBowAllowed("completion", place.environment == "underwater", riderUnderwater) ? cupidBonus : 0;
		float ev = smmCLocketTurnEv(lScore, locketValue, hScore, heartLetterValue, bowBonus);
		if (ev > bestEv) {
			bestEv = ev;
			best = place;
		}
	}
	return best;
}

location smmCBestLocketZone(boolean [monster] missing, string wanted, float heartLetterValue, int locketValue, int cupidBonus) {
	return smmCBestLocketZone(missing, wanted, heartLetterValue, locketValue, cupidBonus, false);
}

// New locket monsters the phase may still go after today.
int smmCLocketDailyLeft() {
	return max(0, smmDSettingInt("completionLocketDaily") - smmDGet(kSmmCNewKey).to_int());
}

// smmDTaskPending("sword.seed") excludes off, dry, completed and failed tasks.
// Keep a turn for phase 5 when routing is enabled and the basic Sword and
// locket checks pass. The route solver checks the actual upgrade later.
// The completion phase never reminisces with the locket (it fights monsters in
// their zones wearing it), so the seed's locket fight is never at risk here;
// only its 1 adventure is, which smmCKeepAdventures() keeps.
boolean smmCSwordSeedDue(boolean wanted, boolean hasSword, boolean hasLocket, int changed, int kills, int locketUsed, boolean overdrunk) {
	return wanted && hasSword && hasLocket && changed < 3 && kills < 100 && locketUsed < 3 && !overdrunk;
}
boolean smmCSwordSeedDue() {
	int used = count(cllMonstersFought(false));
	return smmCSwordSeedDue(smmDTaskPending("sword.seed") && smmDGet("smm.IR.enabled") != "false", have_familiar($familiar[Sword of S Words]),
		available_amount($item[combat lover's locket]) > 0, get_property("_swordOfSWordsMonsterChanged").to_int(),
		get_property("_swordOfSWordsKills").to_int(), used, my_inebriety() > inebriety_limit());
}

int smmCKeepAdventures() {
	return max(0, smmDSettingInt("garboLeaveTurns")) + (smmDGarboPending() ? max(0, smmDSettingInt("garboReserveTurns")) : 0)
		+ (smmCSwordSeedDue() ? 1 : 0); // the Sword seed's locket fight runs after this phase
}

int smmCSweepTurnsLeft() {
	return smmCTurnsLeft(smmDSettingInt("completionTurns"), smmDGet(kSmmCTurnsKey).to_int(), my_adventures(), smmCKeepAdventures());
}

// ---------------------------------------------------------------------------
// The grimstone mask (#166)

int smmCTurnValueNow();
int smmCLocketValueNow();
int smmCDailyBudgetNow();
int smmCBudgetRemainingNow();
int smmCBudgetSpentNow();

int smmCMaskOwned() {
	item mask = $item[grimstone mask];
	return item_amount(mask) + closet_amount(mask) + storage_amount(mask);
}

// Turns used of the tale KoLmafia has on record; 30 when it is over.
int smmCTaleTurns(string tale) {
	switch (tale) {
		case "gnome": return get_property("rumpelstiltskinTurnsUsed").to_int();
		case "hare": return get_property("hareTurnsUsed").to_int();
		case "wolf": return get_property("wolfTurnsUsed").to_int();
		case "witch": return get_property("candyWitchTurnsUsed").to_int();
		case "stepmother": return get_property("cinderellaMinutesToMidnight").to_int() > 0 ? 0 : kSmmCMaskTurns;
	}
	return 0; // a tale this script does not know counts as in progress
}

// Missing locket monsters that live in the Villagee.
int smmCMaskWanted(boolean [monster] missing) {
	int wanted = 0;
	foreach foe, rate in smmCSweepRates(kSmmCMaskZone.to_location())
		if (rate > 0.0 && (missing contains foe)) wanted += 1;
	return wanted;
}

// Why the sweep may not use a mask, "" when it may. today = with what is left
// of today's room; false asks for a fresh day (is the zone within reach?).
//
// The Museum's reserve is deliberately not checked here. Every mask held is
// reserved for the Display Case (101 held, 371 for tenth place, 2026-12-24), so
// smmMuseumMaySpend would never allow one. Sacha said yes to the sweep using a
// mask by itself (#166, 2026-12-24). The exemption is this function's alone:
// only for monsters still missing in the Villagee, at most kSmmCMaskLifetime
// masks ever, and the normal operating copies (smmMuseumKeep) stay.
string smmCMaskBlock(boolean [monster] missing, boolean today) {
	item mask = $item[grimstone mask];
	location place = kSmmCMaskZone.to_location();
	if (!smmDSettingBool("completionGrimstoneMask")) return "smm.daily.completionGrimstoneMask is false";
	if (smmCMaskWanted(missing) < 1) return "no monster there is missing";
	int used = smmDGet(kSmmCMasksUsedKey).to_int();
	if (used >= kSmmCMaskLifetime) return "the sweep has used " + used + " masks, its limit for good (" + kSmmCMasksUsedKey + ")";
	if (smmDGet(kSmmCMaskPageKey) != "") return "the mask's page was not recognised (" + kSmmCMaskPageKey + ": " + smmDGet(kSmmCMaskPageKey) + ")";
	if (today && smmDGet(kSmmCMaskTriedKey) != "") return "one was tried today";
	if (my_id().to_int() < 1 || !can_interact() || my_class().to_int() < 1 || my_class().to_int() > 6) return "it needs aftercore and one of the six standard classes";
	string skip = smmCZoneSkip(place, true, !today);
	if (skip != "") return skip;
	int keep = smmMuseumKeep(mask);
	if (smmCMaskOwned() - keep < 1) return smmCMaskOwned() + " held, of which " + keep + " stay as operating copies";
	int price = mall_price(mask);
	if (price < 1) return "the mall has no price for one";
	SmmCMaskPlan plan = smmCMaskPlan(smmCSweepRates(place), missing, today ? smmCPeridotReady(place) : smmCPeridotZone(place),
		today ? smmCLocketDailyLeft() : smmDSettingInt("completionLocketDaily"),
		today ? smmCSweepTurnsLeft() : smmDSettingInt("completionTurns"),
		today ? smmCBudgetRemainingNow() : smmCDailyBudgetNow(), smmCLocketValueNow(), smmCTurnValueNow(), price);
	if (plan.monsters < 1 || plan.net < 0.0)
		return "with the turns, Meat and new monsters left it would not pay for the mask (" + price + " Meat)";
	string tale = get_property("grimstoneMaskPath");
	int materials = 0;
	foreach it in $items[straw, leather, clay, filling, parchment, glass] materials += item_amount(it);
	string held = smmCMaskPathBlock(tale, smmCTaleTurns(tale), materials);
	if (held != "") return held;
	if (current_round() > 0 || handling_choice()) return "a fight or a choice is open";
	return smmCMaskWoodsBlock(visit_url("place.php?whichplace=woods"), tale);
}

void smmCMaskSay(string line, string colour) {
	print("smmDaily: completion.locket: " + line, colour);
	smmDLog("completion.locket", "NOTE", line);
}

// Uses one held mask for Rumpelstiltskin's zone when that is worth it. True
// only when the zone is open afterwards. Tried once a day at most.
boolean smmCMaskOpen(boolean [monster] missing) {
	item mask = $item[grimstone mask];
	location place = kSmmCMaskZone.to_location();
	int wanted = smmCMaskWanted(missing);
	if (wanted < 1 || can_adventure(place)) return false;
	string why = smmCMaskBlock(missing, true);
	if (why != "") {
		print("smmDaily: completion.locket uses no grimstone mask for " + place + " (" + wanted + " missing): " + why + ".", "gray");
		return false;
	}
	smmDSet(kSmmCMaskTriedKey, "true");
	boolean reserved = smmMuseumReservedCopies(mask, false) > 0; // the stored ranking only: a lookup would let smmSpend buy masks
	int price = mall_price(mask);
	if (item_amount(mask) < 1) {
		boolean closeted = closet_amount(mask) > 0;
		boolean took = closeted ? take_closet(1, mask) : take_storage(1, mask);
		if (!took || item_amount(mask) < 1) {
			smmCMaskSay("could not take a grimstone mask out of " + (closeted ? "the closet" : "storage") + "; nothing was used.", "orange");
			return false;
		}
	}
	int before = item_amount(mask);
	// By URL, so that the page is read before anything is chosen: use() would
	// hand it to choiceAdventure829 or to whatever choice script is set.
	visit_url("inv_use.php?pwd&which=3&whichitem=" + mask.to_int());
	if (!handling_choice()) {
		smmCMaskSay("the grimstone mask did not ask which tale to enter; " + max(0, before - item_amount(mask)) + " used.", "orange");
		return false;
	}
	int choice = last_choice();
	string [int] options = available_choice_options();
	int option = smmCMaskOption(choice, options);
	if (option == 0) {
		string seen = "choice " + choice;
		foreach n, text in options seen += "; " + n + " " + text;
		smmDSet(kSmmCMaskPageKey, seen); // before leaving, so an abort cannot lose it
		int leave = smmCMaskLeave(choice, options);
		smmCMaskSay("the grimstone mask's page is not the one expected (" + seen + "); " + (leave > 0 ? "leaving by option " + leave : "no sure way out, so the run stops here")
			+ ". The sweep uses no mask until " + kSmmCMaskPageKey + " is cleared.", "orange");
		if (leave > 0) run_choice(leave, false);
		return false;
	}
	// Counted before the choice, so an abort cannot lose it.
	int used = smmDGet(kSmmCMasksUsedKey).to_int();
	smmDSet(kSmmCMasksUsedKey, (used + 1).to_string());
	// false: a plain request. The option redirects to the tale's map, and only a
	// plain request follows it; without that KoLmafia misses the used mask and
	// the tale (ChoiceManager.CHOICE_HANDLER does not follow redirects).
	run_choice(option, false);
	if (item_amount(mask) >= before) cli_execute("refresh inventory"); // KoLmafia may have missed it
	if (item_amount(mask) >= before) {
		smmDSet(kSmmCMasksUsedKey, used.to_string());
		smmCMaskSay("option " + option + " used no grimstone mask; " + place + " stays closed.", "orange");
		return false;
	}
	smmDSet(kSmmCBudgetSpentKey, (smmCBudgetSpentNow() + price).to_string());
	boolean open = !handling_choice() && can_adventure(place);
	smmCMaskSay("used a " + (reserved ? "Museum-reserved " : "") + "grimstone mask (" + price + " Meat; " + smmCMaskOwned() + " left, " + (used + 1) + " of " + kSmmCMaskLifetime
		+ " the sweep may ever use) for " + wanted + " missing monster" + (wanted == 1 ? "" : "s") + " in " + place + (open ? "." : ", but KoLmafia does not see the zone as open; look at the Distant Woods by hand."), open ? "blue" : "orange");
	return open;
}

// ---------------------------------------------------------------------------
// Heartstone and Leprecondo state

string kSmmCHeartTurnsKey = "_smm.completion.heartstoneTurns";
string kSmmCHeartMissKey = "_smm.completion.heartstoneMisses";
string kSmmCFurnitureTurnsKey = "_smm.completion.leprecondoTurns";
string kSmmCFurnitureTriedPrefix = "smm.completion.leprecondoTried."; // kept from day to day, as the game keeps the progress
// Visits (encounters) per piece, apart from the paid turns above; falls back
// to the turn count for progress recorded before this counter existed.
string kSmmCFurnitureSeenPrefix = "smm.completion.leprecondoSeen.";
int smmCFurnitureEncountersHad(int id) {
	string seen = get_property(kSmmCFurnitureSeenPrefix + id);
	return seen != "" ? seen.to_int() : get_property(kSmmCFurnitureTriedPrefix + id).to_int();
}

boolean smmCHasHeartstone() { return smmWearableAmount($item[Heartstone]) > 0; }
boolean smmCHasLeprecondo() { return item_amount($item[Leprecondo]) > 0; }

// The reachable zone where one adventure is most likely to meet a monster
// carrying a wanted letter; a missing locket monster breaks ties.
location smmCBestHeartZone(string wanted, boolean [monster] missing) {
	location best = $location[none];
	float bestScore = 0.0;
	if (wanted == "") return best;
	foreach place in $locations[] {
		if (place == $location[none] || smmCZoneSkip(place) != "" || !can_adventure(place)) continue;
		float [monster] rates = appearance_rates(place);
		float score = smmCHeartScore(rates, wanted);
		if (score <= 0.0) continue;
		score += 0.01 * smmCZoneScore(rates, missing);
		if (score > bestScore) {
			bestScore = score;
			best = place;
		}
	}
	return best;
}

// A furniture zone may be underwater without Fishy. Fishy only halves the cost
// (an underwater adventure takes 2 turns without it), and a piece is a one-time
// find: 6 encounters, 12 turns at most (sensory deprivation tank, Marinara
// Trench; Sacha, 2026-12-10). The character still has to breathe there: an
// effect, or gear the sweep can put on.
string smmCFurnitureUnderwaterBlock(boolean underwater, int breathingEffectTurns, boolean ownsBreathingGear) {
	if (!underwater) return "";
	if (breathingEffectTurns >= 2 || ownsBreathingGear) return ""; // an encounter costs 2 turns without Fishy
	return "underwater with no way to breathe there";
}

// The wet bar's zone, The Purple Light District, is in Hobopolis, a clan
// dungeon the sweep otherwise skips. Adventuring there is normal member play
// and needs no clan ask (Sacha, 2026-12-10), so this piece alone may enter it.
// Its noncombats are answered with fights (smmCPldChoices), so it may also
// enter a zone that holds noncombats.
boolean smmCFurnitureClanZone(string zoneName) { return zoneName == "The Purple Light District"; }

// The skip list without one zone group (any letter case).
string smmCSkipListWithout(string list, string group) {
	string kept = "";
	foreach i, entry in list.split_string("\\|") {
		if (entry == "" || entry.to_lower_case() == group.to_lower_case()) continue;
		kept += (kept == "" ? "" : "|") + entry;
	}
	return kept;
}

// The Purple Light District's choices, by KoLmafia choice number: fight a
// sleaze hobo whenever one is offered, try the club door (it leads to another
// sleaze hobo), and walk away from Chester's van, the zone boss that only a
// clan raid should fight. None of these spends clan Meat or moves trash.
int [int] kSmmCPldChoices = { 205: 2, 219: 1, 223: 1, 224: 1 };
string kSmmCPldVan = "Van, Damn|This Van's a' Rockin'"; // the zone is cleared of hobos

// Why the Purple Light District cannot be searched now, "" when it can.
string smmCPldBlock(boolean lucky) {
	if (lucky) return "Lucky! is active and would be spent on a hobo noncombat";
	return "";
}

// Why a furniture piece's zone cannot be searched now, "" when it can.
string smmCFurnitureBlock(int id) {
	if (!(kSmmCFurnitureZone contains id)) return "it turns up in any furniture zone";
	location place = to_location(kSmmCFurnitureZone[id]);
	if (place == $location[none]) return "KoLmafia does not know " + kSmmCFurnitureZone[id];
	string access = smmCAccessEffect(place.zone);
	if (access != "" && have_effect(to_effect(access)) <= 0) return "it would use up an access item (" + access + " is not active)";
	string closed = smmCClosedWhy(smmDGet(kSmmCClosedZonesKey), place.to_string(), today_to_string());
	if (closed != "") return closed;
	boolean underwater = place.environment == "underwater";
	boolean clan = smmCFurnitureClanZone(place.to_string());
	string skipList = smmDSetting("completionSkipZones");
	if (clan) skipList = smmCSkipListWithout(smmCSkipListWithout(skipList, place.zone), place.parent); // Hobopolis, in the Clan Basement
	string skip = smmCSkipReason(place.to_string(), place.zone, place.parent, place.environment, place.combat_percent,
		underwater || have_effect($effect[Fishy]) > 0, clan || smmDSettingBool("completionNoncombatZones"),
		skipList, smmDGet(kSmmCBadZonesKey), smmDSetting("completionSafeMixedZones"));
	if (skip != "") return skip;
	if (clan) skip = smmCPldBlock(have_effect($effect[Lucky!]) > 0);
	if (skip != "") return skip;
	skip = smmCFurnitureUnderwaterBlock(underwater, breatheWaterEffectTurns(), smmSeaBreathingGear("") != $item[none]);
	if (skip != "") return skip;
	if (!can_adventure(place)) return "the zone is not open";
	return "";
}

// Before an underwater furniture turn: breathing gear on (unless an effect
// already lets the character breathe), and a familiar that can breathe or none.
// Returns the slot changed and what it held, so the sweep can put it back.
boolean smmCDressUnderwater(location place, item [slot] changed) {
	if (place.environment != "underwater") return true;
	if (breatheWaterEffectTurns() < 2) { // an encounter costs 2 turns without Fishy
		item gear = smmSeaBreathingGear("");
		if (gear == $item[none]) return false;
		slot where = to_slot(gear);
		if (!have_equipped(gear)) { // an accessory may already be on in acc2 or acc3
			if (!(changed contains where)) changed[where] = equipped_item(where);
			if (!equip(where, gear)) return false;
		}
	}
	if (my_familiar() != $familiar[none] && !canMyFamiliarBreatheWater()) use_familiar($familiar[none]);
	return true;
}

int smmCFurnitureNext() {
	boolean [int] missing = smmCFurnitureMissing(get_property("leprecondoDiscovered"));
	string [int] blocked;
	int [int] tried;
	foreach id in missing {
		string why = smmCFurnitureBlock(id);
		if (why != "") blocked[id] = why;
		tried[id] = get_property(kSmmCFurnitureTriedPrefix + id).to_int();
	}
	return smmCFurniturePick(missing, blocked, tried);
}

int smmCFurnitureNextAdmitted(int turnsLeft, int piecesFoundToday, int unlockValue, int turnValue, int remainingBudget) {
	boolean [int] missing = smmCFurnitureMissing(get_property("leprecondoDiscovered"));
	string [int] blocked;
	int [int] tried;
	int [int] encounters;
	foreach id in missing {
		string why = smmCFurnitureBlock(id);
		if (why != "") blocked[id] = why;
		tried[id] = get_property(kSmmCFurnitureTriedPrefix + id).to_int();
		encounters[id] = smmCFurnitureEncountersHad(id);
	}
	return smmCFurniturePickAdmitted(missing, blocked, tried, encounters, have_effect($effect[Fishy]) > 0,
		turnsLeft, piecesFoundToday, unlockValue, turnValue, remainingBudget);
}

// ---------------------------------------------------------------------------
// completion.read

string smmCLiveFile() { return "smm-completion-live-" + my_id() + ".txt"; }

void smmCRow(string name, string state, string next) {
	print("&nbsp;&nbsp;" + name + ": " + state + (next == "" ? "" : " - " + next), next == "" ? "gray" : "black");
}

string smmCTattooCurrencyRecipe(item kit) {
 string cost;
 if (kit.seller!=$coinmaster[none])
  foreach currency, amount in sell_cost(kit.seller,kit) cost+=(cost=="" ? "" : ", ")+amount+" "+currency;
 if (kit==$item[super-heated leaf]) cost="11111 inflammable leaves";
 if (kit==$item[jolly roger tattoo kit]) cost="6 rum, 1 anchor, 1 mast, 6 gold (TakerSpace)";
 return cost;
}

void smmCReadTattoos() {
	string page=visit_url("account_tattoos.php");
	if (!smmCTattooPageValid(page)) {
		smmCRow("tattoos","could not read the unlocked tattoo list","no missing tattoos inferred; open account_tattoos.php and retry completion.read");
		return;
	}
	boolean [string] tattoos=smmCTattoos(page);
	string names;
	foreach image in tattoos names+=(names=="" ? "" : ", ")+image;
	smmCRow("tattoos",count(tattoos)+" unlocked tattoo images",names);
	foreach kit, image in smmTattooKits() {
		string cost=smmCTattooCurrencyRecipe(kit);
		smmCRow("tattoo "+image,tattoos[image] ? "unlocked" : "missing: "+kit,
			tattoos[image] ? "" : available_amount(kit)+" kits held"+(cost=="" ? "; no priced currency recipe" : "; currency recipe: "+cost)+"; route acquisition uses the funded collection-loss budget");
	}
	string [string] outfits=smmTattooOutfits();
	if (smmTattooOutfitsProblem(outfits)!="") smmCRow("outfit tattoos","could not be read",smmTattooOutfitsProblem(outfits));
	foreach name, image in outfits if (!tattoos[image])
		smmCRow("outfit tattoo "+image,name,smmTattooOutfitOwned(name) ? "owned wearable outfit: route can claim after artist quest is finished" : "pieces not all in inventory/equipped and wearable");
	foreach kit in smmCMissingTattoos(tattoos) if (!(smmTattooKits() contains kit))
		smmCRow("tattoo missing", kit.to_string(), smmCTattooCost(kit, available_amount(kit), kit.tradeable ? historical_price(kit) : 0, smmCTattooShops(kit)));
}

// The lines for the locket: the count held and the missing monsters, with the
// zones KoLmafia lists for each. A presumed refusal (smm.completion.locketRefused)
// is still counted as missing but goes on a line of its own, with what a test
// needs; a confirmed refusal, already left out of missing, is listed as such.
buffer smmCLocketReport(boolean [monster] have, boolean [monster] missing, string [monster] refused) {
	string [monster] zones;
	foreach place in $locations[] {
		foreach index, foe in get_monsters(place) {
			if (foe == $monster[none] || !(missing contains foe)) continue;
			zones[foe] = (zones contains foe) ? zones[foe] + " | " + place : place.to_string();
		}
	}
	buffer report;
	report.append("locket.total\t" + count(have) + "\n");
	report.append("copyable.missing\t" + count(missing) + "\n");
	foreach foe in missing
		if (!(refused contains foe))
			report.append("missing\t" + foe.id + "\t" + foe + "\t" + ((zones contains foe) ? zones[foe] : "") + "\n");
	foreach foe in missing
		if ((refused contains foe) && refused[foe] != kSmmLRConfirmed)
			report.append("presumed.refused\t" + foe.id + "\t" + foe + "\t" + kSmmLRPresumedText + "\n");
	foreach foe, state in refused
		if (state == kSmmLRConfirmed && !(have contains foe))
			report.append("refused\t" + foe.id + "\t" + foe + "\tthe locket refused it: not copyable for the goal\n");
	return report;
}

buffer smmCLocketReport(boolean [monster] have, boolean [monster] missing) {
	string [monster] none;
	return smmCLocketReport(have, missing, none);
}

// One line for each checked zone that still has a missing monster.
void smmCReadCheckedZones(boolean [monster] missing) {
	foreach name in kSmmCCheckedZones {
		location place = name.to_location();
		if (place == $location[none]) continue;
		int wanted = 0;
		foreach foe, rate in smmCSweepRates(place) if (rate > 0.0 && (missing contains foe)) wanted += 1;
		if (wanted == 0) continue;
		string why = smmCZoneSkip(place, true);
		if (why == "" && !can_adventure(place)) {
			why = "the zone is not open";
			if (name == kSmmCMaskZone) {
				string mask = smmCMaskBlock(missing, false);
				why += mask == "" ? "; the sweep may open it with a grimstone mask" : "; no grimstone mask: " + mask;
			}
		}
		smmCRow("checked zone " + name, wanted + " missing monster" + (wanted == 1 ? "" : "s"), why == "" ? "open to the sweep" : why);
	}
}

// ---------------------------------------------------------------------------
// Skills (#574). Report only: nothing here reads a book, buys or casts.

// Skills KoLmafia still marks permable that can no longer be obtained: the
// table under "No tradeable source" in docs/missing-skills.md. Keep the two in
// step. A copy already held can still teach one, so it then counts as missing.
string [skill] kSmmCSkillGone = {
	$skill[Unaccompanied Miner]: "Ellsbury's journal, a 2010 item from Former Uncle P's Antiques that can't be traded"
};

// "2 (closet 1, storage 1)", or "" when no copy is held.
string smmCSkillCopies(int inventory, int closet, int storage, int display) {
	string where;
	int [string] places = { "inventory": inventory, "closet": closet, "storage": storage, "display": display };
	foreach place in $strings[inventory, closet, storage, display]
		if (places[place] > 0) where += (where == "" ? "" : ", ") + place + " " + places[place];
	return where == "" ? "" : (inventory + closet + storage + display) + " (" + where + ")";
}

// Every item KoLmafia says teaches a permable skill, by skill. The "(used)"
// copy some books leave is its own item and teaches the skill again.
boolean [skill, item] smmCSkillTeachers() {
	boolean [skill, item] teachers;
	foreach it in $items[] {
		skill taught = it.skill;
		if (taught != $skill[none] && taught.permable) teachers[taught, it] = true;
	}
	return teachers;
}

record SmmCSkills {
	boolean [skill] known; // permable and known, or permanent
	boolean [skill] permanent; // true = hardcore, false = softcore only
	boolean [skill] missing; // permable, not known and still obtainable
	boolean [skill] gone; // permable, not known and no longer obtainable
	boolean [skill] temporary; // permable and known, but not permanent
};

// Sorts every permable skill. "have" is what the character knows, "permed" is
// get_permed_skills() (true = hardcore), "copies" is what is held of each book.
SmmCSkills smmCSortSkills(boolean [skill] have, boolean [skill] permed, boolean [skill, item] teachers, string [item] copies) {
	SmmCSkills sorted;
	foreach s in $skills[] {
		if (!s.permable) continue;
		if (permed contains s) sorted.permanent[s] = permed[s];
		if ((have contains s) || (permed contains s)) {
			sorted.known[s] = true;
			if (!(permed contains s)) sorted.temporary[s] = true;
			continue;
		}
		boolean held = false;
		foreach it in teachers[s] if (copies[it] != "") held = true;
		if ((kSmmCSkillGone contains s) && !held) sorted.gone[s] = true;
		else sorted.missing[s] = true;
	}
	return sorted;
}

int smmCSoftcoreOnly(SmmCSkills sorted) {
	int n = 0;
	foreach s, hardcore in sorted.permanent if (!hardcore) n += 1;
	return n;
}

// The lines for the skills. Names come from the .name fields, so two skills or
// items that share a name are told apart by the id alone.
buffer smmCSkillReport(SmmCSkills sorted, boolean [skill, item] teachers, string [item] copies) {
	buffer report;
	report.append("skills.known\t" + count(sorted.known) + "\n");
	report.append("skills.permanent\t" + count(sorted.permanent) + "\tsoftcore only " + smmCSoftcoreOnly(sorted) + "\n");
	report.append("skills.missing\t" + count(sorted.missing) + "\n");
	report.append("skills.unobtainable\t" + count(sorted.gone) + "\n");
	report.append("skills.notpermanent\t" + count(sorted.temporary) + "\n");
	foreach s in sorted.missing {
		string books;
		foreach it in teachers[s]
			books += (books == "" ? "" : " | ") + it.name + ": " + (copies[it] == "" ? "0" : copies[it]);
		report.append("skill.missing\t" + s.to_int() + "\t" + s.name + "\t" + books + "\n");
	}
	foreach s in sorted.gone
		report.append("skill.unobtainable\t" + s.to_int() + "\t" + s.name + "\t" + kSmmCSkillGone[s] + "\n");
	foreach s in sorted.temporary
		report.append("skill.notpermanent\t" + s.to_int() + "\t" + s.name + "\n");
	return report;
}

// Reads the skills KoLmafia already has for this character and prints the row.
buffer smmCReadSkills() {
	buffer report;
	boolean [skill] have;
	foreach s in $skills[] if (s.permable && have_skill(s)) have[s] = true;
	boolean [skill] permed = get_permed_skills();
	// An unread character sheet looks the same as a character with no skills.
	if (count(have) == 0 && count(permed) == 0) {
		smmCRow("skills", "KoLmafia lists none for this character", "no missing skills inferred; log in or refresh, then run completion.read again");
		report.append("skills.unread\n");
		return report;
	}
	boolean [skill, item] teachers = smmCSkillTeachers();
	string [item] copies;
	foreach s, it in teachers {
		string held = smmCSkillCopies(item_amount(it), closet_amount(it), storage_amount(it), display_amount(it));
		if (held != "") copies[it] = held;
	}
	SmmCSkills sorted = smmCSortSkills(have, permed, teachers, copies);
	smmCRow("skills", count(sorted.known) + " permable skills known, " + count(sorted.permanent) + " of them permanent (" + smmCSoftcoreOnly(sorted) + " in softcore only); "
		+ count(sorted.missing) + " missing, " + count(sorted.gone) + " no longer obtainable (data/" + smmCLiveFile() + ")",
		count(sorted.missing) == 0 ? "" : "report only: docs/missing-skills.md ranks the cheapest ways to learn them");
	return smmCSkillReport(sorted, teachers, copies);
}

// ---------------------------------------------------------------------------
// Ownership (#641). Report only: where each item Sacha's 2026-12-24 statement
// covers is, and which ones the account does not show (scripts/smmOwnership.ash).

string smmCReadOwnership() {
	SmmOwnReport r = smmOwnReportFrom(smmOwnHoldingsNow());
	string state = r.found + " of " + r.covered + " covered Items of the Month and of the Year found, " + r.unconfirmed + " unconfirmed"
		+ (r.unread > 0 ? ", " + r.unread + " unread" : "") + " (data/" + smmCLiveFile() + ")";
	string next = "";
	if (r.found == 0 && r.unconfirmed == 0) next = "KoLmafia holds nothing for this character; log in or refresh, then run completion.read again";
	else if (r.unconfirmed > 0) {
		string names;
		foreach i, name in r.unconfirmedNames if (i < 10) names += (names == "" ? "" : ", ") + name;
		next = "found nowhere: " + names + (r.unconfirmed > 10 ? " and " + (r.unconfirmed - 10) + " more" : "")
			+ ". Report only; the statement is in docs/iotm-completion-audit.md, Ownership";
	}
	else if (r.unread > 0) next = "the correspondents need the Options page; run completion.read again";
	smmCRow("ownership", state, next);
	foreach box, where in r.notOwnedFound smmCRow(box.name, "listed as not owned, but found: " + where, smmOwnNotOwnedNext(box));
	// The Eternity Codpiece's gems (#642); the ownership lines say where it is.
	item codpiece = $item[The Eternity Codpiece];
	string [int] cod = smmCodpieceReadRow(smmCodpieceGems(), available_amount(codpiece) + closet_amount(codpiece) + storage_amount(codpiece) + display_amount(codpiece));
	smmCRow("Eternity Codpiece", cod[0], cod[1]);
	return r.lines + "codpiece\t" + cod[0] + "\n";
}

// ---------------------------------------------------------------------------
// New-You Club (#581). VIP points are kept for good; KoLmafia does not store
// them. The correspondent task (#578) records the total a New-You message
// states in this preference.

string kSmmCNewYouPointsKey = "smm.eudora.newYouPoints";
int kSmmCNewYouDone = 30; // later levels only repeat the custom title

int [int] kSmmCNewYouLevels = { 1: 1, 2: 7, 3: 14, 4: 21, 5: 30 };
string [int] kSmmCNewYouRewards = {
	1: "an Affirmation Cookie after each finished quest",
	2: "a free cookie on each ascension",
	3: "the New-You tattoo",
	4: "the Incredible Self-Esteem skill",
	5: "a custom title"
};

record SmmCNewYou {
	string state;
	string next;
};

// "recorded" is the total last read from a message, blank until one is read.
SmmCNewYou smmCNewYouRow(string recorded, boolean knowsSkill) {
	SmmCNewYou row;
	boolean read = create_matcher("^[0-9]{1,6}$", recorded).find();
	int points = read ? recorded.to_int() : 0;
	if (read && points < kSmmCNewYouDone) {
		int level = 0;
		foreach n, needed in kSmmCNewYouLevels if (points >= needed) level = n;
		row.state = points + " VIP points, level " + level + " of 5";
		row.next = "level " + (level + 1) + " at " + kSmmCNewYouLevels[level + 1] + " points: " + kSmmCNewYouRewards[level + 1]
			+ "; done at " + kSmmCNewYouDone + ". The old session logs show more than " + kSmmCNewYouDone + ", so check the message, then reopen #580";
		return row;
	}
	row.state = read ? points + " VIP points, all 5 levels reached"
		: "done: the 2017 to 2019 session logs show more than " + kSmmCNewYouDone + " VIP points; no message total recorded yet";
	if (!knowsSkill) row.next = "Incredible Self-Esteem is not known this ascension: it comes back with the next New-You message";
	return row;
}

void smmCReadNewYou() {
	SmmCNewYou row = smmCNewYouRow(get_property(kSmmCNewYouPointsKey), have_skill($skill[Incredible Self-Esteem]));
	smmCRow("New-You Club", row.state, row.next);
}

// skillz.php as the game shows it with the Heartstone worn, which is the only
// time it lists the Heartstone's skills. Costs no turn; the accessory comes
// back. "" when the Heartstone could not be worn.
string smmCHeartstonePage() {
	item stone = $item[Heartstone];
	if (smmDTestMode || my_id().to_int() < 1 || current_round() > 0 || handling_choice()) return "";
	if (have_equipped(stone)) return visit_url("skillz.php");
	if (item_amount(stone) < 1) return "";
	slot where = $slot[acc3];
	foreach acc in $slots[acc1, acc2, acc3]
		if (equipped_item(acc) == $item[none]) where = acc;
	item was = equipped_item(where);
	string page = "";
	try {
		if (equip(where, stone)) page = visit_url("skillz.php");
	}
	finally {
		if (equipped_item(where) != was && !equip(where, was))
			print("smmDaily: completion.read could not put " + was + " back on " + where + ".", "orange");
	}
	return page;
}

// What the skill page said about the unconfirmed words: [0] state, [1] next step.
string [int] smmCHeartstonePageRow(string unconfirmed, string unlocked, string page) {
	if (!smmHPageTrusted(page, unlocked)) return {0: "could not be read with the Heartstone worn", 1: "nothing changed; " + unconfirmed + " stays unconfirmed until completion.read runs again"};
	string refuted = smmHLockedIn(unconfirmed, smmHPageWords(page), "");
	return {0: "lists " + smmHPageWords(page) + "; the spelled record and KoLmafia's settings now agree with it",
		1: refuted == "" ? "" : "not listed, so taken off the spelled record: " + refuted};
}

// Settles spelled words whose skill KoLmafia has not seen (#649). Only then is
// the page read, so once both records agree this does nothing.
void smmCSettleHeartstone() {
	string unconfirmed = smmHUnconfirmed();
	if (unconfirmed == "") return;
	string page = smmCHeartstonePage();
	SmmHRecord now = smmHRecordNow(); // KoLmafia read the page too
	string [int] row = smmCHeartstonePageRow(unconfirmed, now.unlocked, page);
	smmHSave(smmHSettled(now, page));
	smmCRow("Heartstone skill page", row[0], row[1]);
}

// One row per word whose skill is missing: what it gives and the letters.
void smmCHeartstoneMissingRows(string allLocked) {
	foreach i, word in split_string(allLocked, "\\|") {
		if (word == "") continue;
		string letters = "";
		for at from 0 to word.length() - 1 letters += (letters == "" ? "" : ", ") + word.char_at(at);
		smmCRow("Heartstone " + word, "missing (" + smmHSkillText(word) + ")", "needs the letters " + letters + " in a row, each the middle letter of a monster's name");
	}
}

// "3 of 6 skills unlocked", with the words spelled but not confirmed.
string smmCHeartstoneState(string allLocked, string unconfirmed, string letters) {
	int locked = allLocked == "" ? 0 : count(split_string(allLocked, "\\|"));
	int unsure = unconfirmed == "" ? 0 : count(split_string(unconfirmed, "\\|"));
	return (6 - locked - unsure) + " of 6 skills unlocked, "
		+ (unsure == 0 ? "" : unconfirmed + " spelled but not confirmed, ") + "letters held: '" + letters + "'";
}

void smmCReadHeartstone(boolean [monster] missing) {
	smmCSettleHeartstone();
	string allLocked = smmHAllLocked();
	string activeLocked = smmHLocked();
	string letters = get_property("heartstoneLetters");
	string next = "";
	if (activeLocked != "") {
		string wanted = smmHWanted(letters, activeLocked);
		if (wanted == "") next = "the letters held begin none of the active locked words (" + activeLocked + "): nothing is stolen until they are used up by hand or lost on ascension";
		else {
			location place = smmCBestHeartZone(wanted, missing);
			next = "active words " + activeLocked + " (all left " + allLocked + "), next letter one of '" + wanted + "'; "
				+ (place == $location[none] ? "no reachable zone has a monster with it under the current settings" : "completion.heartstone steals in " + place + " next");
		}
	}
	smmCRow("Heartstone", smmCHeartstoneState(allLocked, smmHUnconfirmed(), letters), next);
	smmCHeartstoneMissingRows(allLocked);
}

void smmCReadLeprecondo() {
	boolean [int] missing = smmCFurnitureMissing(get_property("leprecondoDiscovered"));
	string next = "";
	if (count(missing) > 0) {
		int pick = smmCFurnitureNext();
		string held = "";
		foreach id in missing {
			if (id == pick) continue;
			string why = smmCFurnitureBlock(id);
			if (why == "" && get_property(kSmmCFurnitureTriedPrefix + id).to_int() >= kSmmCFurnitureGiveUp)
				why = "not found in " + kSmmCFurnitureGiveUp + " turns there; look by hand, then set " + kSmmCFurnitureTriedPrefix + id + " = 0";
			if (why != "") held += (held == "" ? "" : "; ") + kSmmCFurnitureName[id] + " (" + why + ")";
		}
		if (pick != 0) next = "completion.leprecondo looks for the " + kSmmCFurnitureName[pick] + " in " + kSmmCFurnitureZone[pick] + " next";
		if (held != "") next += (next == "" ? "" : ". ") + "Out of reach: " + held;
	}
	smmCRow("Leprecondo", (kSmmCFurnitureCount - count(missing)) + " of " + kSmmCFurnitureCount + " furniture pieces discovered", next);
}

// ---------------------------------------------------------------------------
// Toy Cupid bow. Five fights with the bow on one familiar give that familiar's
// own equipment, once a day for each familiar. KoLmafia counts the fights in
// cupidBowFights for cupidBowLastFamiliar and lists the familiars done today in
// _cupidBowFamiliars. The phase's fights are otherwise empty of familiar work,
// so a familiar whose equipment is owned nowhere rides along.

int kSmmCBowFights = 5;

// Familiar ids listed in _cupidBowFamiliars, whatever separates them.
boolean [int] smmCBowDone(string list) {
	boolean [int] done;
	matcher m = create_matcher("\\d+", list);
	while (m.find()) done[m.group(0).to_int()] = true;
	return done;
}

// The familiar to take: the one already under way if it still lacks its
// equipment, else the lacking one with the lowest id not done today. 0 = none.
int smmCBowPick(boolean [int] lacking, boolean [int] done, int last, int fights) {
	if (last > 0 && fights > 0 && fights < kSmmCBowFights && (lacking contains last) && !(done contains last)) return last;
	int pick = 0;
	foreach id in lacking
		if (!(done contains id) && (pick == 0 || id < pick)) pick = id;
	return pick;
}

int smmCOwnedAnywhere(item it) {
	int n = item_amount(it) + closet_amount(it) + storage_amount(it) + display_amount(it);
	foreach f in $familiars[]
		if (have_familiar(f) && familiar_equipped_equipment(f) == it) n += 1;
	return n;
}

// Owned familiars whose own equipment is owned nowhere, by familiar id.
boolean [int] smmCBowLacking() {
	boolean [int] lacking;
	foreach f in $familiars[] {
		if (!have_familiar(f)) continue;
		item gear = familiar_equipment(f);
		if (gear == $item[none] || gear == $item[toy Cupid bow]) continue;
		if (smmCOwnedAnywhere(gear) < 1) lacking[f.to_int()] = true;
	}
	return lacking;
}

boolean smmCHasBow() { return smmCOwnedAnywhere($item[toy Cupid bow]) - storage_amount($item[toy Cupid bow]) - display_amount($item[toy Cupid bow]) > 0; }

familiar smmCBowNext() {
	if (!smmDSettingBool("completionCupidBow") || !smmCHasBow()) return $familiar[none];
	int id = smmCBowPick(smmCBowLacking(), smmCBowDone(get_property("_cupidBowFamiliars")),
		get_property("cupidBowLastFamiliar").to_int(), get_property("cupidBowFights").to_int());
	return id == 0 ? $familiar[none] : to_familiar(id);
}

void smmCReadBow() {
	boolean [int] lacking = smmCBowLacking();
	string names = "";
	int shown = 0;
	foreach id in lacking {
		if (shown < 8) names += (names == "" ? "" : ", ") + to_familiar(id);
		shown += 1;
	}
	if (shown > 8) names += " and " + (shown - 8) + " more";
	familiar next = smmCBowNext();
	smmCRow("toy Cupid bow", count(lacking) == 0 ? "every owned familiar's own equipment is owned" : count(lacking) + " owned familiars lack their own equipment: " + names,
		count(lacking) == 0 ? "" : (next == $familiar[none] ? "none can ride today (each familiar once a day; smm.daily.completionCupidBow)" : next + " rides on the phase's fights next, " + kSmmCBowFights + " fights for each"));
}

// Takes the next familiar out with the bow on. False = nothing changed.
boolean smmCBowRide() {
	familiar rider = smmCBowNext();
	if (rider == $familiar[none]) return false;
	if (my_familiar() != rider && !use_familiar(rider)) return false;
	if (equipped_item($slot[familiar]) != $item[toy Cupid bow] && !equip($slot[familiar], $item[toy Cupid bow])) return false;
	return true;
}

// ---------------------------------------------------------------------------
// Sea maps. Big Brother sells the maps that open four sea zones for sand
// dollars (KoL wiki, Big Brother). A bought map is kept through ascension, and
// the Marinara Trench is also where the Leprecondo's sensory deprivation tank
// waits. Best first: the Trench, then the zones the sea grind can use.
string kSmmCSeaMaps = "map to the Marinara Trench:mapToTheMarinaraTrenchPurchased|map to the Dive Bar:mapToTheDiveBarPurchased|map to Madness Reef:mapToMadnessReefPurchased|map to Anemone Mine:mapToAnemoneMinePurchased|map to the Skate Park:mapToTheSkateParkPurchased";

string smmCSeaMapFlag(item map) {
	foreach i, pair in split_string(kSmmCSeaMaps,"\\|") {
		string [int] parts=split_string(pair,":");
		if (map==to_item(parts[0])) return parts[1];
	}
	return "";
}

boolean smmCSeaMapConfirmed(boolean unlocked,int price,int before,int after) {
	return unlocked && price>0 && before>=price && after>=0 && after==before-price;
}

// The first map not yet bought that the sand dollars cover. Maps Big Brother
// will not sell (price 0 or less: KoLmafia lists none, or the class gets the
// zone from Little Brother) are passed over.
item smmCNextSeaMap(boolean [string] bought, int [item] price, int sandDollars) {
	foreach i, pair in split_string(kSmmCSeaMaps, "\\|") {
		string [int] parts = split_string(pair, ":");
		item map = to_item(parts[0]);
		if (map == $item[none] || bought[parts[1]] || price[map] <= 0) continue;
		if (price[map] <= sandDollars) return map;
	}
	return $item[none];
}

boolean [string] smmCSeaMapsBought() {
	boolean [string] bought;
	foreach i, pair in split_string(kSmmCSeaMaps, "\\|") {
		string key = split_string(pair, ":")[1];
		if (get_property(key) == "true") bought[key] = true;
	}
	return bought;
}

int [item] smmCSeaMapPrices() {
	int [item] price;
	foreach i, pair in split_string(kSmmCSeaMaps, "\\|") {
		item map = to_item(split_string(pair, ":")[0]);
		if (map != $item[none]) price[map] = sell_price($coinmaster[Big Brother], map);
	}
	return price;
}

string smmDCompletionSeaMapsReady() {
	if (!is_accessible($coinmaster[Big Brother])) return "Big Brother's shop is not open (the Sea Monkees quest)";
	boolean [string] bought = smmCSeaMapsBought();
	if (count(bought) >= 5) return "all five sea maps are bought";
	int dollars = item_amount($item[sand dollar]);
	if (smmCNextSeaMap(bought, smmCSeaMapPrices(), dollars) == $item[none])
		return dollars + " sand dollars do not cover the next sea map";
	return "";
}

boolean smmCSeaMapBuy(item map) {
	string flag=smmCSeaMapFlag(map);
	if (my_id()<1 || current_round()>0 || handling_choice() || flag=="" || get_property(flag).to_boolean()
		|| !is_accessible($coinmaster[Big Brother])) return false;
	int price=sell_price($coinmaster[Big Brother],map);
	int before=item_amount($item[sand dollar]);
	if (price<1 || before<price) return false;
	// Native buy() tests physical inventory gain. Sea maps are virtual:
	// BigBrotherRequest confirms them through their permanent unlock flags.
	boolean ignored = buy($coinmaster[Big Brother], 1, map);
	boolean unlocked=get_property(flag).to_boolean();
	int spent=before-item_amount($item[sand dollar]);
	if (!smmCSeaMapConfirmed(unlocked,price,before,item_amount($item[sand dollar]))) {
		if (spent!=0) abort("completion.seamaps: unconfirmed unlock/currency result for "+map+" (unlock="+unlocked+", spent="+spent+", expected="+price+"); inspect before retrying");
		print("completion.seamaps: no confirmed purchase of " + map + "; leaving the rest for a look by hand", "orange");
		return false;
	}
	print("completion.seamaps: bought " + map + " for " + (before - item_amount($item[sand dollar])) + " sand dollars", "blue");
	return true;
}

void smmDCompletionSeaMaps() {
	if (my_id()<1 || current_round()>0 || handling_choice() || !is_accessible($coinmaster[Big Brother])) return;
	for i from 1 to 5 {
		item map = smmCNextSeaMap(smmCSeaMapsBought(), smmCSeaMapPrices(), item_amount($item[sand dollar]));
		if (map == $item[none] || !smmCSeaMapBuy(map)) return;
	}
}

void smmDCompletionRead() {
	print("Completionism checklist (docs/iotm-completion-audit.md)", "blue");
	smmCReadTattoos();
	if (my_id()>0) {
		SmmTrophySnapshot trophies=smmTrophyParse(visit_url("trophies.php"),visit_url("trophy.php"));
		smmCRow("trophies",trophies.ownedValid ? count(trophies.owned)+" owned entries read" : "owned list unreadable","owned and claimable state are separate; no eligibility guessed from statistics");
		foreach id, name in trophies.owned smmCRow("trophy #"+id,name,"");
		if (!trophies.hutValid) smmCRow("Trophy Hut","unreadable","no available trophies inferred");
		foreach id in trophies.available smmCRow("claimable trophy #"+id,"offered by Trophy Hut","10000 Meat installation; report only, no purchase");
	}
	foreach i, name in split_string(kSmmCPackages, "\\|") {
		item box = to_item(name);
		if (box != $item[none] && item_amount(box) > 0) smmCRow(name, "still packaged", "use it by hand; the run never opens a package");
	}
	buffer report;
	report.append("captured\t" + smmGameDate() + "\tturn " + total_turns_played() + "\n");
	boolean [monster] missing;
	if (smmCHasLocket()) {
		boolean [monster] have = smmCLocket();
		if (count(have) == 0) {
			smmCRow("combat lover's locket", "could not be read", "no monsters written; open the locket's reminisce page and run completion.read again");
			report.append("locket.unread\n");
		}
		else {
			string [monster] refused = smmCRefusedNow();
			missing = smmCMissing(have, refused);
			report.append(smmCLocketReport(have, missing, refused));
			smmCSeeTower();
			// The zones as completion.locket sees them: without the monsters it leaves alone.
			boolean [monster] excludedNow = smmCExcludedNow();
			boolean [monster] workable = smmCWorkable(missing, smmCLeftAlone(excludedNow, refused));
			location next = smmCBestZone(workable);
			smmCRow("combat lover's locket", count(have) + " held, " + count(missing) + " copyable monsters missing (data/" + smmCLiveFile() + ")",
				next == $location[none] ? "no reachable zone under the current settings" : "completion.locket sweeps " + next + " next");
			foreach foe in missing
				if ((refused contains foe) && refused[foe] != kSmmLRConfirmed) smmCRow("locket " + foe, "presumed refused", kSmmLRPresumedText);
			int excluded = 0;
			boolean choir = false;
			foreach foe in excludedNow
				if ((missing contains foe) && !(refused contains foe)) {
					excluded += 1;
					if (kSmmChoirDemons contains foe) choir = true;
				}
			if (excluded > 0)
				smmCRow("locket exclusion", excluded + " missing monster" + (excluded == 1 ? "" : "s") + " left alone by the sweep and the fax (smm.daily.completionLocketExclude)",
					choir ? "the Choir demons wait for the locket block (smmdaily choir block); leave the setting until each is in the locket or on smm.completion.locketRefused" : "set the setting to none to go after them (left empty it falls back to the seven Choir demons)");
			smmCReadCheckedZones(workable);
		}
	}
	report.append(smmCReadSkills());
	report.append(smmCReadOwnership());
	smmCReadNewYou();
	if (!buffer_to_file(report, smmCLiveFile())) print("smmDaily: could not write data/" + smmCLiveFile(), "orange");
	if (smmCHasHeartstone()) smmCReadHeartstone(missing);
	if (available_amount($item[Leprecondo]) > 0) smmCReadLeprecondo();
	if (smmCHasBow()) smmCReadBow();
	if (is_accessible($coinmaster[Big Brother]) && count(smmCSeaMapsBought()) < 5) {
		item next = smmCNextSeaMap(smmCSeaMapsBought(), smmCSeaMapPrices(), 1000000);
		smmCRow("sea maps", count(smmCSeaMapsBought()) + " of 5 bought, " + item_amount($item[sand dollar]) + " sand dollars",
			next == $item[none] ? "Big Brother sells none of the rest" : "completion.seamaps buys " + next + " (" + sell_price($coinmaster[Big Brother], next) + " sand dollars) once they cover it");
	}
	if (get_property("gingerbreadCityAvailable") == "true") {
		// KoLmafia records these only when it watches the choice being made, so
		// "false" and 0 can also mean "done before KoLmafia was looking". More
		// than 20 turns in the city in one day proves the extra adventures.
		boolean extra = get_property("gingerExtraAdventures") == "true" || get_property("_gingerbreadCityTurns").to_int() > 20;
		int studies = get_property("gingerTrainScheduleStudies").to_int();
		smmCRow("Gingerbread City", "extra adventures " + (extra ? "bought" : "not on KoLmafia's record") + ", train schedule studies " + studies + " of 10 on KoLmafia's record",
			(!extra || studies < 10) ? "unconfirmed: KoLmafia only records what it sees. If already done, type: set gingerExtraAdventures=true; set gingerTrainScheduleStudies=10" : "");
	}
}

// ---------------------------------------------------------------------------
// The three sweeps. One loop: wear the locket and the Heartstone, pick a zone
// for the sweep's own target, adventure once, count the turn, look again.

string smmCSweepName(string mode) { return "completion." + mode; }

// A zone that did not start: no fight, no choice and no turn. It is left alone
// for the day; a clan dungeon zone, which KoLmafia cannot check, for a week.
void smmCRefused(string mode, location place) {
	smmDSet(kSmmCBadZonesKey, smmCWithEntry(smmDGet(kSmmCBadZonesKey), place.to_string()));
	string why = "KoLmafia's own window has the reason; it skips the zone today";
	if (place == $location[A Maze of Sewer Tunnels] && my_adventures() < 10) {
		why = "KoL asks for 10 adventures there and " + my_adventures() + " are left; it skips the zone today";
	} else if (smmCClanDungeon(place.zone)) {
		string basement = visit_url("clan_basement.php?fromabove=1");
		string hobopolis;
		string raidLog;
		if (place.zone == "Hobopolis") {
			hobopolis = visit_url("clan_hobopolis.php");
			raidLog = visit_url("clan_raidlogs.php");
			smmDSet(kSmmCRaidCheckedKey, "true");
		}
		// Past the sewers, Town Square shows how far the clan's raid is.
		if (hobopolis.contains_text("deeper.gif") && place.to_string() != "A Maze of Sewer Tunnels") {
			string square = visit_url("clan_hobopolis.php?place=2");
			hobopolis = square + hobopolis;
		}
		why = smmCClosedCause(place.to_string(), place.zone, basement, hobopolis, raidLog);
		smmDSet(kSmmCClosedZonesKey, smmCWithClosed(smmDGet(kSmmCClosedZonesKey), place.to_string(), today_to_string(), why));
		string again = "; it is tried again " + smmCClosedUntil(why) + " (" + kSmmCClosedZonesKey + ")";
		if (why.contains_text(kSmmCNoCause)) {
			// Kept on this computer only: the pages hold other players' names.
			string file = "smm-completion-refused-" + place.to_int() + ".txt";
			buffer pages;
			pages.append(place + "\t" + today_to_string() + "\n== clan_basement.php\n" + basement + "\n== clan_hobopolis.php\n" + hobopolis + "\n== clan_raidlogs.php\n" + raidLog + "\n");
			again += buffer_to_file(pages, file) ? "; the pages are in data/" + file : "; the pages could not be saved";
		}
		why += again;
	}
	print("smmDaily: " + smmCSweepName(mode) + " was not let into " + place + ", no turn spent: " + why + ".", "orange");
}

// Once a day, before the closed zones matter: has the clan begun a new raid?
void smmCRaidLook() {
	string list = smmDGet(kSmmCClosedZonesKey);
	if (!list.contains_text(kSmmCRaidOver) || smmDGet(kSmmCRaidCheckedKey) != "") return;
	if (my_id().to_int() < 1 || current_round() > 0 || handling_choice()) return;
	smmDSet(kSmmCRaidCheckedKey, "true");
	string looked = smmCRaidLooked(list, today_to_string(), visit_url("clan_raidlogs.php"));
	if (looked == list) return;
	smmDSet(kSmmCClosedZonesKey, looked);
	if (!looked.contains_text(kSmmCRaidOver)) print("smmDaily: the clan has a new Hobopolis raid; its zones may be tried again.", "gray");
}

string smmCModeTurnsKey(string mode) {
	if (mode == "leprecondo") return kSmmCFurnitureTurnsKey;
	if (mode == "heartstone") return kSmmCHeartTurnsKey;
	if (mode == "locket") return kSmmCLocketTurnsKey;
	return "";
}

int smmCTurnValueNow() {
	return smmCTurnValue(smmDGet("smm.TurnValue"), smmDGet("valueOfAdventure"));
}

int smmCIntPref(string prefName, string dailySettingName, int fallback) {
	string raw = smmDGet(prefName);
	if (raw != "" && is_integer(raw) && length(raw) < 19) return max(0, raw.to_int());
	if (dailySettingName != "") return max(0, smmDSettingInt(dailySettingName));
	return max(0, fallback);
}

int smmCDailyBudgetNow() {
	return smmCIntPref(kSmmCDailyBudgetKey, "completionDailyBudget", kSmmCDefaultDailyBudget);
}

int smmCPlacePriceNow() {
	string primary = smmDGet("smm.museum.placePrice");
	if (primary != "" && is_integer(primary) && primary.to_int() > 0) return primary.to_int();
	string est = smmDGet("smm.museum.placePriceEstimate");
	if (est != "" && is_integer(est) && est.to_int() > 0) return est.to_int();
	return 0;
}

int smmCUnlockValueNow() {
	return smmCUnlockValue(smmCIntPref(kSmmCUnlockValueKey, "completionUnlockValue", 0), smmCPlacePriceNow());
}

int smmCLocketValueNow() {
	return smmCIntPref(kSmmCLocketValueKey, "completionLocketValue", kSmmCDefaultLocketValue);
}

int smmCBudgetSpentNow() {
	return max(0, smmDGet(kSmmCBudgetSpentKey).to_int());
}

int smmCBudgetRemainingNow() {
	return max(0, smmCDailyBudgetNow() - smmCBudgetSpentNow());
}

float smmCSpendFractionNow() {
	return smmCSpendFraction(smmDGet("smm.spend.fraction"));
}

// Reconciles uncharged turns from an interrupted completionism sweep (crash or
// hard abort where finally did not flush). Returns additional turns charged to
// the phase cap. When task is a non-completion task (e.g. garbo), returns 0
// without touching completion counters. When task is "" (sweep pre-check),
// reconciles any stale active marker against its own recorded mode.
int smmCReconcileInterrupted(string task, int beginTurns, int nowTurns) {
	string taskMode = smmCModeFromTask(task);
	if (task != "" && taskMode == "") return 0;
	SmmCAttempt active = smmCParseActive(smmDGet(kSmmCActiveKey));
	if (active.valid) {
		if (active.settled) {
			// finally already settled this attempt before the abort unwound past END.
			if (task == "" || active.mode == taskMode) smmDSet(kSmmCActiveKey, "");
			return 0;
		}
		string modeKey = smmCModeTurnsKey(active.mode);
		int curPhase = smmDGet(kSmmCTurnsKey).to_int();
		int curMode = modeKey != "" ? smmDGet(modeKey).to_int() : 0;
		int curBudget = smmCBudgetSpentNow();
		int phaseAdd = smmCBoundedChargeDelta(active.phaseUsed, curPhase, active.startTurns, nowTurns, active.maxTurns);
		int modeAdd = smmCBoundedChargeDelta(active.modeUsed, curMode, active.startTurns, nowTurns, active.maxTurns);
		int budgetAdd = smmCBoundedBudgetDelta(active.budgetSpent, curBudget, active.startTurns, nowTurns, active.maxTurns, active.chargeBudget, active.turnValue);
		if (phaseAdd > 0) smmDSet(kSmmCTurnsKey, (curPhase + phaseAdd).to_string());
		if (modeAdd > 0 && modeKey != "") smmDSet(modeKey, (curMode + modeAdd).to_string());
		if (budgetAdd > 0) smmDSet(kSmmCBudgetSpentKey, (curBudget + budgetAdd).to_string());
		smmDSet(kSmmCActiveKey, "");
		return phaseAdd;
	}
	// No valid marker on disk: the marker is written before any adv1() and
	// settled in finally, so a missing marker means either no adventure started
	// or an earlier reconciliation already accounted for it. Charge 0 rather
	// than double-charging or charging unrelated turns played since BEGIN.
	if (smmDGet(kSmmCActiveKey) != "") smmDSet(kSmmCActiveKey, "");
	return 0;
}

// chatbotScript is completion.fax's hook only while it waits for the clan's
// answer (scripts/smmFaxWatch.ash).
void smmCChatWatchOff() {
	if (smmDGet("chatbotScript") == kSmmCChatHook) smmDSet("chatbotScript", smmDGet(kSmmCChatWasKey));
	smmDSet(kSmmCChatWasKey, "");
	smmDSet(kSmmCHeardKey, "");
}

void smmCChatWatchOn() {
	if (smmDGet("chatbotScript") != kSmmCChatHook) {
		smmDSet(kSmmCChatWasKey, smmDGet("chatbotScript"));
		smmDSet("chatbotScript", kSmmCChatHook);
	}
	smmDSet(kSmmCHeardKey, "on");
}

void smmCOnInterrupted(string task, int beginTurns, int nowTurns) {
	if (smmDGet(kSmmCSweepZoneKey) != "" || smmDGet("choiceAdventureScript") == kSmmCHookScript) smmCHookOff();
	if (smmDGet("chatbotScript") == kSmmCChatHook) smmCChatWatchOff();
	int added = smmCReconcileInterrupted(task, beginTurns, nowTurns);
	if (added > 0) {
		string msg = "smmDaily: reconciled " + added + " uncharged completion turns from interrupted " + task + " (" + smmDGet(kSmmCTurnsKey).to_int() + " of " + smmDSettingInt("completionTurns") + " today).";
		print(msg, "orange");
		if (!smmDTestMode) logprint(msg);
	}
}

void smmCPrintPhaseCostReport() {
	int lep = smmDGet(kSmmCFurnitureTurnsKey).to_int();
	int heart = smmDGet(kSmmCHeartTurnsKey).to_int();
	int locket = smmDGet(kSmmCLocketTurnsKey).to_int();
	int total = smmDGet(kSmmCTurnsKey).to_int();
	int cap = smmDSettingInt("completionTurns");
	int freeFights = smmDGet(kSmmCFreeFightsKey).to_int();
	if (total == 0 && freeFights == 0) return;
	SmmCOpportunityCost cost = smmCOpportunityCost(total, cap, smmCTurnValueNow(), kSmmCMeasuredBarfTurnValue, smmCSpendFractionNow());
	print("Completionism turns: " + total + " of " + cap + " paid turns (leprecondo " + lep + ", heartstone " + heart + ", locket " + locket
		+ "; " + freeFights + " zero-turn encounters excluded). Garbo opportunity cost: " + to_string(cost.forgoneMeat, "%,d")
		+ " Meat at " + to_string(cost.turnValue, "%,d") + "/turn (" + to_string(cost.measuredForgoneMeat, "%,d")
		+ " Meat at measured " + to_string(cost.measuredTurnValue, "%,d") + "/turn); daily spending cap impact -"
		+ to_string(cost.spendCapImpact, "%,d") + " Meat (full " + cap + "-turn cap: " + to_string(cost.capForgoneMeat, "%,d") + " Meat).", "blue");
	string structured = smmCPhaseSummaryLine(lep, heart, locket, total, cap, freeFights, cost);
	print(structured, "gray");
	if (!smmDTestMode) logprint(structured);
	smmDLog("close.report", "NOTE", structured);
}

// Turns this sweep may still spend today: its own share, inside the phase's cap.
int smmCModeTurnsLeft(string mode) {
	int left = smmCSweepTurnsLeft();
	if (mode == "heartstone") left = min(left, smmDSettingInt("completionHeartstoneTurns") - smmDGet(kSmmCHeartTurnsKey).to_int());
	if (mode == "leprecondo") left = min(left, smmDSettingInt("completionLeprecondoTurns") - smmDGet(kSmmCFurnitureTurnsKey).to_int());
	return max(0, left);
}

string smmCSharedReady() {
	if (smmDSettingInt("completionTurns") < 1) return "smm.daily.completionTurns is 0";
	if (smmDGet(kSmmCTurnsKey).to_int() >= smmDSettingInt("completionTurns"))
		return "today's " + smmDSettingInt("completionTurns") + " completion turns are spent";
	if (smmCSweepTurnsLeft() < 1)
		return my_adventures() + " adventures left, and " + smmCKeepAdventures() + " are kept for garbo and the end of the day";
	return "";
}

string smmDCompletionLocketReady() {
	if (!smmCHasLocket()) return "no combat lover's locket";
	if (smmCLocketDailyLeft() < 1) return "today's " + smmDSettingInt("completionLocketDaily") + " new locket monsters are in (smm.daily.completionLocketDaily)";
	string shared = smmCSharedReady();
	if (shared != "") return shared;
	if (smmCBudgetRemainingNow() < smmCTurnValueNow()) return "today's completion dailyBudget (" + smmCDailyBudgetNow() + " Meat) is spent";
	return "";
}

string smmDCompletionHeartstoneReady() {
	if (!smmCHasHeartstone()) return "no Heartstone";
	string activeLocked = smmHLocked();
	if (activeLocked == "") {
		string unconfirmed = smmHUnconfirmed();
		return unconfirmed == "" ? "all six Heartstone skills are unlocked" : "every word is spelled; " + unconfirmed + " waits for completion.read to confirm the skill";
	}
	if (smmHWantedNow() == "") return "the letters held ('" + get_property("heartstoneLetters") + "') begin none of the locked words";
	if (smmDSettingInt("completionHeartstoneTurns") < 1) return "smm.daily.completionHeartstoneTurns is 0";
	if (smmDGet(kSmmCHeartMissKey).to_int() >= 2) return "the steal did not register twice today; look at a fight by hand";
	string shared = smmCSharedReady();
	if (shared != "") return shared;
	if (smmCModeTurnsLeft("heartstone") < 1) return "today's " + smmDSettingInt("completionHeartstoneTurns") + " Heartstone turns are spent";
	if (!smmHHasLockedTier1(activeLocked) && smmCBudgetRemainingNow() < smmCTurnValueNow())
		return "today's completion dailyBudget (" + smmCDailyBudgetNow() + " Meat) is spent";
	return "";
}

string smmDCompletionLeprecondoReady() {
	if (!smmCHasLeprecondo()) return "no Leprecondo in inventory";
	if (count(smmCFurnitureMissing(get_property("leprecondoDiscovered"))) == 0) return "all " + kSmmCFurnitureCount + " furniture pieces are discovered";
	if (get_property("_leprecondoFurniture").to_int() > 0) return "a piece was found today; the next one would take 36 encounters";
	if (smmDSettingInt("completionLeprecondoTurns") < 1) return "smm.daily.completionLeprecondoTurns is 0";
	string shared = smmCSharedReady();
	if (shared != "") return shared;
	if (smmCModeTurnsLeft("leprecondo") < 1) return "today's " + smmDSettingInt("completionLeprecondoTurns") + " Leprecondo turns are spent";
	if (smmCBudgetRemainingNow() < smmCTurnValueNow()) return "today's completion dailyBudget (" + smmCDailyBudgetNow() + " Meat) is spent";
	if (smmCFurnitureNext() == 0) return "no missing piece's zone can be searched now (see completion.read)";
	if (smmCFurnitureNextAdmitted(smmCModeTurnsLeft("leprecondo"), get_property("_leprecondoFurniture").to_int(),
			smmCUnlockValueNow(), smmCTurnValueNow(), smmCBudgetRemainingNow()) == 0)
		return "no reachable missing piece passes Tier-2 EV, dailyBudget, or remaining Leprecondo turns";
	return "";
}

// Puts the locket and the Heartstone on spare accessory slots. Returns false
// when the sweep's own item could not be worn.
boolean smmCWear(string mode) {
	item locket = $item[combat lover's locket];
	item stone = $item[Heartstone];
	if (smmCHasLocket() && equipped_amount(locket) < 1 && !equip($slot[acc3], locket) && mode == "locket") return false;
	if (smmCHasHeartstone() && smmHLocked() != "" && equipped_amount(stone) < 1) {
		slot where = equipped_item($slot[acc2]) == locket ? $slot[acc1] : $slot[acc2];
		if (!equip(where, stone) && mode == "heartstone") return false;
	}
	return true;
}

// Settles any uncharged in-flight turn in finally and marks the attempt
// settled. When the game day (epoch) has changed (e.g. rollover), skips all
// accounting writes so yesterday's baselines never overwrite today's reset
// counters. Returns turns added to the phase counter.
int smmCSettleSweep(string mode, string sweepEpoch, int stepStartTurns, int stepStartPhase, int stepStartMode, int stepMaxTurns,
		int stepStartBudget, boolean stepChargeBudget, int stepTurnValue, int nowTurns) {
	if (sweepEpoch != "" && sweepEpoch != smmDEpoch()) return 0;
	string modeKey = smmCModeTurnsKey(mode);
	int phaseAdd = smmCBoundedChargeDelta(stepStartPhase, smmDGet(kSmmCTurnsKey).to_int(), stepStartTurns, nowTurns, stepMaxTurns);
	int modeAdd = modeKey != "" ? smmCBoundedChargeDelta(stepStartMode, smmDGet(modeKey).to_int(), stepStartTurns, nowTurns, stepMaxTurns) : 0;
	int curBudget = smmCBudgetSpentNow();
	int budgetAdd = smmCBoundedBudgetDelta(stepStartBudget, curBudget, stepStartTurns, nowTurns, stepMaxTurns, stepChargeBudget, stepTurnValue);
	if (phaseAdd > 0) smmDSet(kSmmCTurnsKey, (smmDGet(kSmmCTurnsKey).to_int() + phaseAdd).to_string());
	if (modeAdd > 0 && modeKey != "") smmDSet(modeKey, (smmDGet(modeKey).to_int() + modeAdd).to_string());
	if (budgetAdd > 0) smmDSet(kSmmCBudgetSpentKey, (curBudget + budgetAdd).to_string());
	int settledPhase = smmDGet(kSmmCTurnsKey).to_int();
	int settledMode = modeKey != "" ? smmDGet(modeKey).to_int() : 0;
	int settledBudget = smmCBudgetSpentNow();
	smmDSet(kSmmCActiveKey, smmCFormatActive(true, mode, nowTurns, settledPhase, settledMode, 0, settledBudget, false, 0));
	return phaseAdd;
}

int smmCSettleSweep(string mode, string sweepEpoch, int stepStartTurns, int stepStartPhase, int stepStartMode, int stepMaxTurns, int nowTurns) {
	return smmCSettleSweep(mode, sweepEpoch, stepStartTurns, stepStartPhase, stepStartMode, stepMaxTurns, 0, false, 0, nowTurns);
}

void smmCSweep(string mode) {
	// If an earlier standalone run crashed mid-sweep without smmDCloseInterrupted,
	// reconcile its uncharged turns against its own recorded mode before checking budget.
	if (smmDGet(kSmmCActiveKey) != "") smmCReconcileInterrupted("", total_turns_played(), total_turns_played());
	if (smmDGet("choiceAdventureScript") == kSmmCHookScript) smmCHookOff(); // left by a crash
	if (mode == "locket") smmCSeeTower();
	if (mode != "heartstone") smmCRaidLook();
	string sweepEpoch = smmDEpoch();
	item [slot] worn;
	foreach acc in $slots[acc1, acc2, acc3] worn[acc] = equipped_item(acc);
	familiar wasOut = my_familiar();
	item wasOn = equipped_item($slot[familiar]);
	boolean rode = false;
	familiar bowHome = $familiar[none]; // the familiar the bow was on
	foreach f in $familiars[]
		if (have_familiar(f) && familiar_equipped_equipment(f) == $item[toy Cupid bow]) bowHome = f;
	int gear = 0;       // familiar equipment from the toy Cupid bow
	int found = 0;       // new locket monsters
	int letters = 0;     // Heartstone letters taken
	int pieces = 0;      // furniture found
	int turns = 0;
	int freeFights = 0;
	string modeKey = smmCModeTurnsKey(mode);
	int stepStartTurns = total_turns_played();
	int stepStartPhase = smmDGet(kSmmCTurnsKey).to_int();
	int stepStartMode = modeKey != "" ? smmDGet(modeKey).to_int() : 0;
	int stepMaxTurns = 0;
	int stepStartBudget = smmCBudgetSpentNow();
	boolean stepChargeBudget = false;
	int stepTurnValue = 0;
	item [slot] dressed; // slots smmCDressUnderwater changed, with what they held
	string [int] choicesWere; // choiceAdventure preferences set for the Purple Light District or a checked zone
	string stealWas = smmDGet(kSmmHStealKey);
	smmDSet(kSmmCActiveKey, smmCFormatActive(false, mode, stepStartTurns, stepStartPhase, stepStartMode, 0, stepStartBudget, false, 0));
	if (smmHStealEnabled(stealWas)) smmDSet(kSmmHStealKey, "true");
	try {
		if (!smmCWear(mode)) {
			print("smmDaily: " + smmCSweepName(mode) + " could not put on what it needs.", "orange");
			return;
		}
		int refused = 0;
		// Headroom (+20) allows zero-turn free fights / wanderers without cutting a full sweep short.
		for attempt from 1 to smmDSettingInt("completionTurns") + 20 {
			if (smmCModeTurnsLeft(mode) < 1 || refused >= 3) break;
			if (!smmDailyHpHealthy(my_hp(), my_maxhp()) || have_effect($effect[Beaten Up]) > 0) {
				print("smmDaily: " + smmCSweepName(mode) + " stops: HP is low or Beaten Up.", "orange");
				break;
			}
			boolean [monster] have;
			if (smmCHasLocket()) {
				have = smmCLocket();
				if (handling_choice()) break;
			}
			if (mode == "locket" && smmCLocketDailyLeft() < 1) {
				print("smmDaily: completion.locket has today's " + smmDSettingInt("completionLocketDaily") + " new locket monsters (smm.daily.completionLocketDaily).", "gray");
				break;
			}
			if (mode == "locket" && count(have) == 0) {
				print("smmDaily: completion.locket could not read the locket, so it spends nothing.", "orange");
				break;
			}
			boolean [monster] missing;
			// Without the excluded monsters and the refusals. KoLmafia's zone
			// data has no Choir demon, so the sweep never counts one as reachable.
			if (count(have) > 0) missing = smmCWorkable(smmCMissingNow(have), smmCLeftAloneNow());
			string activeLocked = smmCHasHeartstone() ? smmHLocked() : "";
			string wanted = activeLocked != "" ? smmHWantedNow() : "";
			string lettersBefore = get_property("heartstoneLetters");
			int furnitureBefore = get_property("_leprecondoFurniture").to_int();
			int turnValue = smmCTurnValueNow();
			int unlockValue = smmCUnlockValueNow();
			int locketValue = smmCLocketValueNow();
			int remainingBudget = smmCBudgetRemainingNow();
			float heartLetterVal = activeLocked != "" ? smmCHeartMinLetterValue(lettersBefore, activeLocked, turnValue, unlockValue) : 0.0;
			boolean heartTier1 = smmHHasLockedTier1(activeLocked);
			string stealFlag = smmDGet(kSmmHStealKey);
			string rideWanted = smmCLocketRideWanted(wanted, have_equipped($item[Heartstone]), stealFlag);
			familiar rider = smmCBowNext();
			int piece = 0;
			location place = $location[none];
			if (mode == "locket") {
				int rideCupid = rider != $familiar[none] ? kSmmCCupidBowBonus : 0;
				place = smmCBestLocketZone(missing, rideWanted, heartLetterVal, locketValue, rideCupid, rider != $familiar[none] && rider.underwater);
			} else if (mode == "heartstone") {
				if (wanted == "" || !smmHStealEnabled(stealFlag) || smmDGet(kSmmCHeartMissKey).to_int() >= 2) break;
				place = smmCBestHeartZone(wanted, missing);
			} else {
				if (furnitureBefore > 0) break; // one piece a day: the next takes 36 encounters
				piece = smmCFurnitureNextAdmitted(smmCModeTurnsLeft(mode), furnitureBefore, unlockValue, turnValue, remainingBudget);
				if (piece != 0) place = to_location(kSmmCFurnitureZone[piece]);
				else if (smmCFurnitureNext() != 0) {
					print("smmDaily: completion.leprecondo stops: no reachable furniture piece passes Tier-2 EV, remaining dailyBudget (" + remainingBudget + "), or remaining turns (" + smmCModeTurnsLeft(mode) + ").", "gray");
					break;
				}
			}
			if (place == $location[none]) {
				if (mode == "locket" && smmCMaskOpen(missing)) continue; // the next round enters the zone it opened
				print("smmDaily: " + smmCSweepName(mode) + " has no reachable zone for its next target (completion.read lists the checked zones and why each is closed).", "gray");
				break;
			}
			string bowBefore = get_property("_cupidBowFamiliars");
			// Without Fishy an underwater encounter costs 2 turns (KoLmafia AdventureRequest).
			boolean underwater = place.environment == "underwater";
			int expectedTurns = (underwater && have_effect($effect[Fishy]) <= 0) ? 2 : 1;
			if (expectedTurns > smmCModeTurnsLeft(mode)) {
				print("smmDaily: " + smmCSweepName(mode) + " has 1 turn left; " + place + " costs 2 without Fishy.", "gray");
				break;
			}
			int turnCost = turnValue * expectedTurns;
			boolean chargeBudget = true;
			monster pick = $monster[none]; // what the Peridot of Peril should pick there
			if (mode == "heartstone") {
				float hScore = smmCHeartScore(appearance_rates(place), wanted);
				if (heartTier1) {
					chargeBudget = false;
					if (!smmCTier1Admit(hScore, heartLetterVal, turnCost)) {
						print("smmDaily: completion.heartstone stops: " + place + " Tier-1 EV (" + round(hScore * heartLetterVal) + " Meat) is below turn cost " + turnCost + ".", "gray");
						break;
					}
				} else if (!smmCTier2HeartAdmit(hScore, heartLetterVal, turnCost, remainingBudget)) {
					print("smmDaily: completion.heartstone stops: " + place + " Tier-2 EV (" + round(hScore * heartLetterVal) + " Meat) or remaining dailyBudget (" + remainingBudget + ") is below turn cost " + turnCost + ".", "gray");
					break;
				}
			} else if (mode == "leprecondo") {
				int encountersLeft = smmCFurnitureEncountersLeft(smmCFurnitureEncountersHad(piece));
				if (!smmCLeprecondoAdmit(encountersLeft, furnitureBefore, unlockValue, turnCost, remainingBudget)) {
					print("smmDaily: completion.leprecondo stops: " + place + " Tier-2 EV (" + round(to_float(unlockValue) / encountersLeft) + " Meat) or remaining dailyBudget (" + remainingBudget + ") is below turn cost " + turnCost + ".", "gray");
					break;
				}
			} else {
				float [monster] rates = smmCSweepRates(place);
				boolean peridot = smmCPeridotReady(place);
				float lScore = smmCSweepScore(rates, missing, peridot, place.combat_percent);
				if (peridot) pick = smmCPeridotPick(rates, missing);
				float hScore = rideWanted != "" ? smmCHeartScore(rates, rideWanted) : 0.0;
				boolean bowOk = rider != $familiar[none] && smmCCupidBowAllowed("completion", underwater, rider.underwater);
				int cupidBonus = bowOk ? kSmmCCupidBowBonus : 0;
				if (!smmCLocketAdmit(lScore, locketValue, hScore, heartLetterVal, cupidBonus, turnCost, remainingBudget)) {
					if (smmCMaskOpen(missing)) continue;
					print("smmDaily: completion.locket stops: " + place + " Tier-3 EV (" + round(smmCLocketTurnEv(lScore, locketValue, hScore, heartLetterVal, cupidBonus)) + " Meat) or remaining dailyBudget (" + remainingBudget + ") is below turn cost " + turnCost + ".", "gray");
					break;
				}
			}
			if (mode == "leprecondo" && !smmCDressUnderwater(place, dressed)) {
				print("smmDaily: completion.leprecondo could not dress to breathe in " + place + "; it skips the zone today.", "orange");
				smmDSet(kSmmCBadZonesKey, smmDGet(kSmmCBadZonesKey) + (smmDGet(kSmmCBadZonesKey) == "" ? "" : "|") + place);
				break;
			}
			if (mode == "leprecondo" && smmCFurnitureClanZone(place.to_string()))
				foreach choice, option in kSmmCPldChoices {
					if (!(choicesWere contains choice)) choicesWere[choice] = get_property("choiceAdventure" + choice);
					set_property("choiceAdventure" + choice, option.to_string());
				}
			if (mode == "locket") {
				// Tried once a zone each day, whatever comes of it: a failure to
				// dress would only repeat, and an abort must not try again.
				if (pick != $monster[none]) smmDSet(kSmmCPeridotTriedKey, smmCWithEntry(smmDGet(kSmmCPeridotTriedKey), place.to_string()));
				if (!smmCDressTurn(pick != $monster[none], place.zone == "Pirate")) {
					print("smmDaily: completion.locket could not dress for " + place + "; it chooses again.", "orange");
					if (pick == $monster[none]) smmDSet(kSmmCBadZonesKey, smmCWithEntry(smmDGet(kSmmCBadZonesKey), place.to_string()));
					continue;
				}
				int [int] answers = smmCCheckedAnswers(place.to_string());
				foreach choice, option in answers {
					if (!(choicesWere contains choice)) choicesWere[choice] = get_property("choiceAdventure" + choice);
					set_property("choiceAdventure" + choice, option.to_string());
				}
				if (!(choicesWere contains 1557)) choicesWere[1557] = get_property("choiceAdventure1557");
				set_property("choiceAdventure1557", pick == $monster[none] ? "2" : "1&bandersnatch=" + pick.to_int());
				smmCHookOn(place, pick);
				print("smmDaily: completion.locket goes to " + place + (pick == $monster[none] ? "" : " for " + pick + " (Peridot of Peril)") + ".", "gray");
			}
			// The bow rides on a familiar; underwater only water-breathing familiars may ride.
			if (rider != $familiar[none] && smmCCupidBowAllowed("completion", underwater, rider.underwater) && smmCBowRide()) rode = true;
			int before = total_turns_played();
			int held = count(have);
			stepStartTurns = before;
			stepStartPhase = smmDGet(kSmmCTurnsKey).to_int();
			stepStartMode = modeKey != "" ? smmDGet(modeKey).to_int() : 0;
			stepMaxTurns = expectedTurns;
			stepStartBudget = smmCBudgetSpentNow();
			stepChargeBudget = chargeBudget;
			stepTurnValue = turnValue;
			smmDSet(kSmmCActiveKey, smmCFormatActive(false, mode, stepStartTurns, stepStartPhase, stepStartMode, stepMaxTurns, stepStartBudget, stepChargeBudget, stepTurnValue));
			int choiceWas = last_choice(); // reading the locket above left its own number here
			boolean went = adv1(place, -1, "");
			int spent = max(0, total_turns_played() - before);
			// The Peridot did not offer the pick and walked off: no fight, no turn.
			boolean peace = mode == "locket" && smmDGet(kSmmCPeridotPeaceKey) == "true";
			if (went && spent == 0 && !peace) {
				freeFights += 1;
				smmDSet(kSmmCFreeFightsKey, (smmDGet(kSmmCFreeFightsKey).to_int() + 1).to_string());
			}
			if (spent > 0) {
				turns += spent;
				smmDSet(kSmmCTurnsKey, (smmDGet(kSmmCTurnsKey).to_int() + spent).to_string());
				if (modeKey != "") smmDSet(modeKey, (smmDGet(modeKey).to_int() + spent).to_string());
				if (chargeBudget) smmDSet(kSmmCBudgetSpentKey, (smmCBudgetSpentNow() + spent * turnValue).to_string());
			}
			// Adventure booked: narrow the in-flight window to 0 until the next adv1().
			stepStartTurns = total_turns_played();
			stepStartPhase = smmDGet(kSmmCTurnsKey).to_int();
			stepStartMode = modeKey != "" ? smmDGet(modeKey).to_int() : 0;
			stepMaxTurns = 0;
			stepStartBudget = smmCBudgetSpentNow();
			stepChargeBudget = false;
			stepTurnValue = 0;
			smmDSet(kSmmCActiveKey, smmCFormatActive(false, mode, stepStartTurns, stepStartPhase, stepStartMode, 0, stepStartBudget, false, 0));
			if (mode == "leprecondo") {
				string triedKey = kSmmCFurnitureTriedPrefix + piece;
				string seenKey = kSmmCFurnitureSeenPrefix + piece;
				if (get_property("_leprecondoFurniture").to_int() > furnitureBefore) {
					pieces += 1;
					set_property(triedKey, "0");
					set_property(seenKey, "0");
				} else if (went) {
					set_property(seenKey, (smmCFurnitureEncountersHad(piece) + 1).to_string());
					set_property(triedKey, (get_property(triedKey).to_int() + max(1, spent)).to_string());
				}
			}
			if (mode == "locket" && place.to_string() == kSmmCMaskZone && spent == 0 && last_choice() == kSmmCPortalChoice && choiceWas != kSmmCPortalChoice) {
				// Not known until it happens: the portal may bar the way every six turns.
				// Its way back is a redirect KoLmafia does not follow, so look at a page
				// to end the choice; if it is not over, the check below stops the run.
				if (handling_choice()) visit_url("place.php?whichplace=woods");
				smmCMaskSay("the portal to the parents came up instead of a fight in " + place + "; no turn there again today. Go through it by hand to go on.", "orange");
				smmDSet(kSmmCBadZonesKey, smmCWithEntry(smmDGet(kSmmCBadZonesKey), place.to_string()));
				if (!handling_choice()) continue;
			}
			if (current_round() > 0 || handling_choice()) break; // the engine stops the run and says why
			if (mode == "leprecondo" && smmCFurnitureClanZone(place.to_string()) && smmCListed(kSmmCPldVan, get_property("lastEncounter"))) {
				// Only Chester is left: every visit is his van until the clan's raid ends.
				print("smmDaily: completion.leprecondo stops: " + place + " holds only Chester's van now.", "gray");
				smmDSet(kSmmCBadZonesKey, smmDGet(kSmmCBadZonesKey) + (smmDGet(kSmmCBadZonesKey) == "" ? "" : "|") + place);
				break;
			}
			if (get_property("_cupidBowFamiliars") != bowBefore) gear += 1;
			// A wanted monster was met and the letters did not move: the steal is
			// not registering. Twice in a day stops the Heartstone sweep.
			if (get_property("heartstoneLetters") != lettersBefore) letters += 1;
			else if (went && spent > 0 && smmHStealEnabled(stealFlag) && have_equipped($item[Heartstone]) && smmHWantsMonster(last_monster(), wanted))
				smmDSet(kSmmCHeartMissKey, (smmDGet(kSmmCHeartMissKey).to_int() + 1).to_string());
			smmHLocked(); // remembers a word that now stands complete
			if (smmCHasLocket() && held > 0) {
				int gained = max(0, count(smmCLocket()) - held);
				if (gained > 0) {
					found += gained;
					smmDSet(kSmmCNewKey, (smmDGet(kSmmCNewKey).to_int() + gained).to_string());
				}
				if (handling_choice()) break;
			}
			if (!went && spent == 0 && !peace) {
				refused += 1;
				smmCRefused(mode, place);
			}
		}
	} finally {
		// Charge any turns spent during an aborted adv1() (bounded by that adventure's
		// max cost) and write a settled marker so next-run smmDCloseInterrupted does not
		// double-charge or charge post-abort manual/garbo turns. Skips accounting writes
		// if the game day rolled over while keeping gear/choice cleanup intact.
		int settledAdd = smmCSettleSweep(mode, sweepEpoch, stepStartTurns, stepStartPhase, stepStartMode, stepMaxTurns,
			stepStartBudget, stepChargeBudget, stepTurnValue, total_turns_played());
		turns += settledAdd;
		smmDSet(kSmmHStealKey, stealWas);
		if (mode == "locket") smmCHookOff();
		foreach choice, was in choicesWere set_property("choiceAdventure" + choice, was);
		if (rode && current_round() == 0 && !handling_choice()) {
			// The bow goes back to the familiar it came from, and the first
			// familiar gets back what it wore, an empty slot included.
			item bow = $item[toy Cupid bow];
			if (bowHome != $familiar[none] && bowHome != wasOut && familiar_equipped_equipment(bowHome) != bow) {
				if (!use_familiar(bowHome) || !equip($slot[familiar], bow)) print("smmDaily: " + smmCSweepName(mode) + " could not put the toy Cupid bow back on " + bowHome + ".", "orange");
			}
			if (my_familiar() != wasOut && !use_familiar(wasOut))
				print("smmDaily: " + smmCSweepName(mode) + " could not take " + wasOut + " back out.", "orange");
			if (equipped_item($slot[familiar]) != wasOn && !equip($slot[familiar], wasOn))
				print("smmDaily: " + smmCSweepName(mode) + " could not put " + (wasOn == $item[none] ? "the empty slot" : wasOn.to_string()) + " back on " + wasOut + ".", "orange");
		}
		if (current_round() == 0 && !handling_choice()) {
			foreach where, it in dressed
				if (equipped_item(where) != it && !equip(where, it))
					print("smmDaily: " + smmCSweepName(mode) + " could not put " + it + " back on " + where + ".", "orange");
			if (my_familiar() != wasOut && !use_familiar(wasOut))
				print("smmDaily: " + smmCSweepName(mode) + " could not take " + wasOut + " back out.", "orange");
		}
		if (current_round() == 0 && !handling_choice())
			foreach acc in $slots[acc1, acc2, acc3]
				if (equipped_item(acc) != worn[acc] && !equip(acc, worn[acc]))
					print("smmDaily: " + smmCSweepName(mode) + " could not put " + worn[acc] + " back on " + acc + ".", "orange");
	}
	int phaseTurns = smmDGet(kSmmCTurnsKey).to_int();
	int modeTurns = modeKey != "" ? smmDGet(modeKey).to_int() : turns;
	int cap = smmDSettingInt("completionTurns");
	SmmCOpportunityCost runCost = smmCOpportunityCost(turns, cap, smmCTurnValueNow(), kSmmCMeasuredBarfTurnValue, smmCSpendFractionNow());
	print("smmDaily: " + smmCSweepName(mode) + " spent " + turns + " turns (" + phaseTurns + " of " + cap
		+ " completion turns today; " + freeFights + " free fights excluded; est. garbo cost " + to_string(runCost.forgoneMeat, "%,d")
		+ " Meat at " + to_string(runCost.turnValue, "%,d") + "/turn, spend cap -" + to_string(runCost.spendCapImpact, "%,d") + " Meat): "
		+ found + " new locket monsters, " + letters + " Heartstone letters (now '" + get_property("heartstoneLetters") + "'), "
		+ pieces + " Leprecondo pieces, " + gear + " familiar equipment from the toy Cupid bow.", "blue");
	string structured = smmCSweepSummaryLine(mode, turns, modeTurns, phaseTurns, cap, freeFights, found, letters, pieces, gear, runCost);
	print(structured, "gray");
	if (!smmDTestMode) logprint(structured);
	smmDLog(smmCSweepName(mode), "NOTE", structured);
}

void smmDCompletionLocket() { smmCSweep("locket"); }
void smmDCompletionHeartstone() { smmCSweep("heartstone"); }
void smmDCompletionLeprecondo() { smmCSweep("leprecondo"); }

// ---------------------------------------------------------------------------
// completion.fax: the last resort, for a monster no other step reaches. The clan
// fax machine is shared, and the clan's rule is to ask in clan chat before
// changing it. So a dialog first asks whether to ask (no answer in a minute is
// "no", which is every unattended run), then the question goes to clan chat,
// and the fax changes only if nobody objects within a minute. The photocopy
// is then fought at once, wearing the locket: one paid completion turn.
// It sits in phase 5, just before garbo (#166). Garbo fetches its own copy
// target from a faxbot every day ("Discard Fax", then "Faxbot copytarget":
// it sends back any photocopy held first), so in phase 6, after garbo, the
// fax was already used (garbo took it on 11 of the 12 days Dec 12-23, 2026,
// see docs/daily-script.md), and a photocopy merely held before
// garbo would be sent back. Fought here, _photocopyUsed is set and garbo
// leaves the fax alone.

record SmmCCrimboMapRow {
	int index;
	int x;
	int y;
	float distance;
	string element;
	string letters;
	string name;
	string poiKey;
	string poiTitle;
	boolean spent;
	boolean towerOpen;
	boolean towerUsed;
};

boolean [string] smmCCrimboMapLetters(SmmCCrimboMapRow [string] rows, string allowedElements, string invalidRaw, string epoch) {
	boolean [string] allowed;
	foreach i, elem in split_string(allowedElements.to_lower_case(), "\\|")
		if (elem != "") allowed[elem] = true;
	boolean [string] invalid;
	string prefix = epoch + "|";
	if (epoch != "" && invalidRaw.starts_with(prefix)) {
		foreach i, pos in split_string(invalidRaw.substring(length(prefix)), "\\|")
			if (pos != "") invalid[pos] = true;
	}
	boolean [string] letters;
	foreach pos, row in rows {
		if (invalid contains pos) continue;
		if (row.poiKey != "" || row.poiTitle != "") continue;
		if (!create_matcher("^-?[0-9]+,-?[0-9]+$", pos).find()) continue;
		if (!(allowed contains row.element.to_lower_case())) continue;
		if (!row.name.starts_with("The ") || count(split_string(row.name.substring(4), " ")) != 3) continue;
		string low = row.letters.to_lower_case();
		if (length(low) != 3) continue;
		for i from 0 to 2 letters[low.char_at(i)] = true;
	}
	return letters;
}
boolean [string] smmCCrimboMapLetters(SmmCCrimboMapRow [string] rows, string allowedElements) {
	return smmCCrimboMapLetters(rows, allowedElements, smmDGet("_smm.crimbo.mapInvalid"), smmDEpoch());
}

// Multi-day invariant: crimbo.freekills runs before completion.fax (both in
// phase 5, before garbo) every day and sets _smm.daily.crimboFreeKillsDone on normal
// completion. Intentionally does NOT check Done, so completion.fax never wastes
// the daily clan fax on live Crimbo monsters that tomorrow's 0-turn free-kill
// sweep will collect for free; only disabling the task, a stop/failure, or an
// unhealthy map re-enables the fax fallback (#370).
boolean smmCCrimboSweepActive() {
	if (!(smmDTaskIndex contains "crimbo.freekills")) return false;
	string fkMode = smmDConfiguredMode(smmDTasks[smmDTaskIndex["crimbo.freekills"]]);
	if (fkMode != "on" && fkMode != "legacy") return false;
	if (!smmDSettingBool("crimboFreeKills")) return false;
	if (smmDGet("_smm.daily.crimboFreeKillsStop") != "" || smmDGet("_smm.daily.failed.crimbo.freekills") == smmDEpoch()) return false;
	return smmDGet("_smm.crimbo.mapEpoch") == smmDEpoch() && smmDGet("_smm.crimbo.mapStatus") == "ok";
}

string smmCCrimboAllowedElements() {
	string allowedElems = smmDSetting("crimboElementalRooms");
	if (allowedElems == "") allowedElems = "physical|hot";
	if (smmDGet("_smm.crimbo.noElementalEpoch") == smmDEpoch()) {
		foreach i, e in split_string(allowedElems.to_lower_case(), "\\|")
			if (e == "physical") return "physical";
		return "";
	}
	return allowedElems;
}

// Missing monsters the other completion steps get at a fair cost: the sweep in
// a zone where a turn passes its own value test (alone, or by a Peridot pick on
// one of the coming days, or once a grimstone mask it may use has opened it),
// and the Leprecondo search, which wears the locket for up to 6 turns in its
// zone. A monster in a zone the sweep would never pay for is not reached. Live Crimbo 2026 monsters
// whose letters appear in executable sweep rooms are also marked reachable so
// completion.fax never wastes a clan fax on a monster crimbo.freekills can
// sweep, while leaving excluded-element/POI-only letters faxable (#370).
boolean [monster] smmCReachable(boolean [monster] missing) {
	boolean [monster] seen;
	familiar rider = smmCBowNext();
	boolean masked = smmCMaskWanted(missing) > 0 && !can_adventure(kSmmCMaskZone.to_location()) && smmCMaskBlock(missing, false) == "";
	foreach place in $locations[] {
		if (place == $location[none] || smmCZoneSkip(place, true, true) != "" || (!can_adventure(place) && !(masked && place.to_string() == kSmmCMaskZone))) continue;
		float [monster] rates = smmCSweepRates(place);
		float score = smmCSweepScore(rates, missing, smmCPeridotZone(place), place.combat_percent);
		int bonus = rider != $familiar[none] && smmCCupidBowAllowed("completion", place.environment == "underwater", rider.underwater) ? kSmmCCupidBowBonus : 0;
		if (score <= 0.0 || !smmCLocketAdmit(score, smmCLocketValueNow(), 0.0, 0.0, bonus, smmCTurnValueNow(), smmCDailyBudgetNow())) continue;
		foreach foe, rate in rates
			if (rate > 0.0) seen[foe] = true;
	}
	int piece = smmCHasLeprecondo() ? smmCFurnitureNext() : 0;
	if (piece != 0)
		foreach foe, rate in appearance_rates(to_location(kSmmCFurnitureZone[piece]))
			if (rate * kSmmCFurnitureEncounters >= 100.0) seen[foe] = true;
	location crimboLab = "Endless Hell Labyrinth".to_location();
	if (smmCCrimboSweepActive() && my_id().to_int() > 0 && crimboLab != $location[none] && crimboLab.to_string() == "Endless Hell Labyrinth") {
		SmmCCrimboMapRow [string] mapRows;
		file_to_map("smm-crimbo26-map-" + my_id() + ".txt", mapRows);
		boolean [string] sweepLetters = smmCCrimboMapLetters(mapRows, smmCCrimboAllowedElements());
		foreach i, foe in get_monsters(crimboLab) {
			matcher m = create_matcher("^hellmob([a-z])\\.gif$", foe.image);
			if (m.find() && (sweepLetters contains m.group(1))) seen[foe] = true;
		}
	}
	return seen;
}

// How hard each missing monster is to get without the fax: its easiest zone.
int [monster] smmCHardness(boolean [monster] missing) {
	int [monster] hardness;
	foreach foe in missing hardness[foe] = 3; // KoLmafia lists no zone for it
	int [monster] zoned;
	foreach place in $locations[] {
		if (place == $location[none]) continue;
		int hard = 0;
		foreach i, foe in get_monsters(place) {
			if (!(missing contains foe)) continue;
			if (hard == 0) hard = smmCClosedWhy(smmDGet(kSmmCClosedZonesKey), place.to_string(), today_to_string()) != "" ? 2
				: smmCZoneHardness(place.to_string(), place.zone, place.parent, can_adventure(place));
			zoned[foe] = (zoned contains foe) ? min(zoned[foe], hard) : hard;
		}
	}
	foreach foe, hard in zoned hardness[foe] = hard;
	return hardness;
}

// allowed = the monster ask.fax was answered yes for, "" when nothing was.
// garden.open photographs these for free, so the fax is not their last resort.
boolean [monster] smmCGardenFoes(boolean routeOn, boolean rose) {
	boolean [monster] out;
	if (routeOn && rose) foreach foe in kSmmRoseFoes out[foe] = true;
	return out;
}
boolean [monster] smmCGardenFoesNow() {
	return smmCGardenFoes(get_property("smm.IR.enabled") != "false",
		my_garden_type() == "black_rose" || available_amount($item[black garden rose]) > 0);
}

monster smmCFaxTarget(boolean [monster] missing, string allowed) {
	// Reach and hardness are judged on the monsters the sweep goes after, so a
	// monster left alone cannot make a zone look worth the sweep's turn.
	boolean [monster] skip = smmCLeftAloneNow();
	boolean [monster] workable = smmCWorkable(missing, skip);
	foreach foe in smmCGardenFoesNow() skip[foe] = true;
	monster [int] candidates = smmCFaxCandidates(missing, smmCReachable(workable), smmCHardness(workable), skip);
	monster kept = smmCFaxAllowedOf(candidates, allowed);
	if (kept != $monster[none] && can_faxbot(kept)) return kept;
	foreach i, foe in candidates
		if (can_faxbot(foe)) return foe;
	return $monster[none];
}

// What ask.fax (phase 0) and completion.fax share. The turn the fight takes is
// checked by completion.fax alone: at the start of the run the diet has not
// yet given the day's adventures.
string smmCFaxBaseReady() {
	if (!smmCHasLocket()) return "no combat lover's locket";
	if (!smmDSettingBool("completionLocketFax")) return "smm.daily.completionLocketFax is false";
	if (smmCLocketDailyLeft() < 1) return "today's " + smmDSettingInt("completionLocketDaily") + " new locket monsters are in (smm.daily.completionLocketDaily)";
	if (get_property("_photocopyUsed").to_boolean()) return "the fax is used today";
	if (smmDGet(kSmmCFaxKey) != "") return "already done today: " + smmDGet(kSmmCFaxKey);
	// A headless KoLmafia reads the answer from the console and ignores the
	// timeout (UserPrompt.ask), which would hold the day. Not ready, rather
	// than done, so a later GUI run the same day can still ask.
	if (is_headless()) return "this KoLmafia has no window to ask in; run smmdaily run completion.fax from the GUI";
	if (!(get_clan_lounge() contains $item[deluxe fax machine])) return "no clan fax machine";
	return "";
}

// The fight's turn, its HP and the completion budget, from the values given.
// "" when completion.fax may fight now.
string smmCFaxTurnBlock(string shared, int budgetLeft, int turnValue, int hp, int maxHp, boolean beatenUp) {
	if (shared != "") return shared;
	if (budgetLeft < turnValue) return "the completion dailyBudget left (" + budgetLeft + " Meat) is below the fight's turn (" + turnValue + ")";
	if (!smmDailyHpHealthy(hp, maxHp) || beatenUp) return "HP is low or Beaten Up, so the photocopy would not be fought";
	return "";
}

string smmDCompletionFaxReady() {
	string base = smmCFaxBaseReady();
	if (base != "") return base;
	return smmCFaxTurnBlock(smmCSharedReady(), smmCBudgetRemainingNow(), smmCTurnValueNow(), my_hp(), my_maxhp(), have_effect($effect[Beaten Up]) > 0);
}

// What KoL and KoLmafia said when clan chat was checked: counts and kinds only,
// so the next failure explains itself without anybody's words or name.
void smmCChatNote(string stage, string outcome, int listed, boolean me) {
	string line = "SMM_FAX_CHAT stage=" + stage + " listed=" + listed + " me=" + me
		+ " heard=" + smmDGet(kSmmCHeardKey) + " outcome=" + (outcome == "" ? "ok" : outcome);
	print(line, "gray");
	if (!smmDTestMode) logprint(line);
	smmDLog("completion.fax", "NOTE", line);
}

// True once smmCChatReady opened KoLmafia's chat, so smmCChatDone closes it.
boolean smmCChatOpened = false;

boolean smmCInClanChat(boolean [string] there) {
	foreach name in there
		if (smmCChatName(name) == smmCChatName(my_name())) return true;
	return false;
}

// Makes sure clan chat can be read before anything is said in it. "chat" opens
// KoLmafia's chat, which is what hands messages to the hook; it does nothing
// when that is open. KoL's list of who is in clan chat then shows that we are.
// Returns "" when chat can be read, otherwise why not.
string smmCChatReady() {
	if (smmDGet("chatbotScript") == kSmmCChatHook) smmCChatWatchOff(); // left by a crash
	boolean [string] earlier = who_clan();
	cli_execute("chat");
	smmCChatWatchOn();
	chat_notify(kSmmCChatTest, "gray"); // local: shown in KoLmafia's chat window, sent to nobody
	boolean hooked = smmCHasEntry(smmDGet(kSmmCHeardKey), "test");
	boolean [string] there = who_clan();
	for i from 1 to 5 {
		if (!hooked || smmCInClanChat(there)) break;
		wait(3);
		there = who_clan();
	}
	boolean me = smmCInClanChat(there);
	// An empty first list may only be a failed request, so it closes nothing.
	smmCChatOpened = me && count(earlier) > 0 && !smmCInClanChat(earlier);
	string block = smmCChatBlock(hooked, count(there), me);
	smmCChatNote("before asking", block, count(there), me);
	return block;
}

// Puts chat back: the script set before, and closed again if this opened it.
// "/exit" is taken by KoLmafia itself and closes its chat; nobody sees it.
void smmCChatDone() {
	smmCChatWatchOff();
	if (smmCChatOpened) chat_clan("/exit");
	smmCChatOpened = false;
}

// Asks, and listens for a minute. Returns "" when the fax may change, otherwise
// why not. A script cannot see whether KoLmafia's chat is open, so "chat" is
// repeated every 5 seconds: closed by hand, it is open again within one step
// and polls on from the last message it had (ChatPoller.serverLastSeen survives
// closing). The last wait is one more poll; they are at most 10 seconds apart.
string smmCAskClan(string question) {
	string block = smmCChatReady();
	if (block != "") return block;
	smmDSet(kSmmCHeardKey, "on"); // what was said before the question is no answer
	chat_clan(question);
	for i from 1 to 12 {
		wait(5);
		// KoL's reply to our own line shows it at once. Without it, stop here.
		if (smmCFaxVerdict(smmDGet(kSmmCHeardKey)) != "") break;
		cli_execute("chat");
	}
	boolean [string] there;
	boolean me = false;
	string verdict = smmCFaxVerdict(smmDGet(kSmmCHeardKey));
	if (verdict == "") {
		wait(12);
		there = who_clan();
		me = smmCInClanChat(there);
		verdict = smmCChatBlock(smmDGet("chatbotScript") == kSmmCChatHook, count(there), me);
		if (verdict == "") verdict = smmCFaxVerdict(smmDGet(kSmmCHeardKey));
	}
	smmCChatNote("after asking", verdict, count(there), me);
	smmCChatWatchOff();
	return verdict;
}

// Sacha, 2026-12-11: smmdaily asks every question at the start of the run, so
// the rest runs unattended. The fax question is asked by ask.fax in phase 0 and
// its answer kept here: the monster allowed, "no", or "none" (no target then). completion.fax (phase 6)
// asks clan chat only for that monster.
string kSmmCFaxAllowedKey = "_smm.completion.faxAllowed";

// Why completion.fax may not ask clan chat for this target, "" when it may.
string smmCFaxRefusal(string allowed, monster target) {
	if (allowed == "" || allowed == "no") return "not allowed at the start of the run (cancelled, or no answer within a minute).";
	if (allowed == "none") return "the start of the run had no fax target, so nothing was asked.";
	if (allowed.to_lower_case() != target.to_string().to_lower_case()) return "the start of the run allowed " + allowed + ", but the target is now " + target + ".";
	return "";
}

// The dialog. No answer within a minute is "no".
void smmCFaxAsk(monster target) {
	boolean [monster] one;
	one[target] = true;
	string prompt = "smmdaily: the combat lover's locket lacks " + target + ". The fax is the last resort for it: the locket sweep and the other completion steps cannot get it at a fair cost ("
		+ smmCHardnessText(smmCHardness(one)[target]) + "). "
		+ "Clan rule: a fax change is asked in clan chat first. May I ask in clan chat and, if nobody objects within a minute, change the clan fax to "
		+ target + "? (No answer within a minute cancels.)";
	boolean yes = user_confirm(prompt, 60000, false);
	smmDSet(kSmmCFaxAllowedKey, yes ? target.to_string() : "no");
	print("smmDaily: the clan fax question for " + target + ": " + (yes ? "yes, completion.fax may ask clan chat later in the run" : "no (cancelled, or no answer within a minute)") + ".", yes ? "blue" : "gray");
}

// The target completion.fax would ask for, or none. Says why when there is none.
monster smmCFaxTargetNow(boolean report) {
	boolean [monster] have = smmCLocket();
	if (count(have) == 0) { if (report) print("smmDaily: completion.fax could not read the locket.", "orange"); return $monster[none]; }
	boolean [monster] missing = smmCMissingNow(have);
	monster held = item_amount($item[photocopied monster]) > 0 ? get_property("photocopyMonster").to_monster() : $monster[none];
	// A held copy the locket lacks is fought, and one of a monster left alone
	// is not replaced (smmDCompletionFax), so neither needs a question.
	if (held != $monster[none] && ((missing contains held) || (smmCLeftAloneNow() contains held))) return $monster[none];
	smmCSeeTower();
	smmCRaidLook();
	return smmCFaxTarget(missing, "");
}

string smmDAskFaxReady() {
	if (smmDGet(kSmmCFaxAllowedKey) != "") return "already asked today: " + smmDGet(kSmmCFaxAllowedKey);
	return smmCFaxBaseReady();
}

void smmDAskFax() {
	// smmDCompletionFaxReady already says not ready when headless; kept here too,
	// because a headless console prompt ignores the timeout and would hold the run.
	if (is_headless()) return;
	monster target = smmCFaxTargetNow(true);
	if (target == $monster[none]) {
		print("smmDaily: ask.fax: no fax target now (a wanted photocopy is held, or no faxbot has a missing monster that only the fax can get); nothing to ask.", "gray");
		smmDSet(kSmmCFaxAllowedKey, "none");
		return;
	}
	smmCFaxAsk(target);
}

// Fights the photocopy held now, wearing the locket, as one paid completion
// turn (the locket sweep's turn, Meat budget and in-flight marker, so an
// aborted fight is reconciled like a sweep turn). Returns the new locket
// monsters it added. The accessories go back afterwards.
int smmCFaxFight(monster foe, int held) {
	string epoch = smmDEpoch();
	item [slot] worn;
	foreach acc in $slots[acc1, acc2, acc3] worn[acc] = equipped_item(acc);
	int turnValue = smmCTurnValueNow();
	int startTurns = total_turns_played();
	int startPhase = smmDGet(kSmmCTurnsKey).to_int();
	int startMode = smmDGet(kSmmCLocketTurnsKey).to_int();
	int startBudget = smmCBudgetSpentNow();
	boolean fought = false;
	smmDSet(kSmmCActiveKey, smmCFormatActive(false, "locket", startTurns, startPhase, startMode, 1, startBudget, true, turnValue));
	try {
		if (!smmCWear("locket")) print("smmDaily: completion.fax could not put the combat lover's locket on, so " + foe + " was not fought.", "orange");
		else if (get_property("_photocopyUsed").to_boolean()) print("smmDaily: completion.fax: the fax is already used today, so " + foe + " was not fought.", "orange");
		else {
			use(1, $item[photocopied monster]);
			if (current_round() > 0) run_combat();
			fought = get_property("_photocopyUsed").to_boolean();
		}
	} finally {
		// Charges the fight's turn (at most 1) and settles the marker.
		smmCSettleSweep("locket", epoch, startTurns, startPhase, startMode, 1, startBudget, true, turnValue, total_turns_played());
		if (current_round() == 0 && !handling_choice())
			foreach acc in $slots[acc1, acc2, acc3]
				if (equipped_item(acc) != worn[acc] && !equip(acc, worn[acc]))
					print("smmDaily: completion.fax could not put " + worn[acc] + " back on " + acc + ".", "orange");
	}
	if (fought && total_turns_played() == startTurns) smmDSet(kSmmCFreeFightsKey, (smmDGet(kSmmCFreeFightsKey).to_int() + 1).to_string());
	int gained = held > 0 ? max(0, count(smmCLocket()) - held) : 0;
	if (gained > 0) smmDSet(kSmmCNewKey, (smmDGet(kSmmCNewKey).to_int() + gained).to_string());
	print("smmDaily: completion.fax " + (fought ? "fought " + foe + " (" + (total_turns_played() - startTurns) + " turn)" : "did not fight " + foe)
		+ ": " + gained + " new locket monster" + (gained == 1 ? "" : "s") + ".", gained > 0 ? "blue" : "orange");
	smmDLog("completion.fax", "NOTE", "fax fight " + foe + " fought=" + fought + " turns=" + (total_turns_played() - startTurns) + " locket=" + gained);
	return gained;
}

// Asks the clan, and with no objection changes the fax and fights it. held =
// the locket monsters now.
void smmCFaxChange(monster target, int held) {
	string verdict = smmCAskClan("Hi all, may I change the clan fax to " + target + " for my combat lover's locket? I'll wait a minute; any reply other than ok holds it.");
	if (verdict != "") {
		print("smmDaily: completion.fax: the fax stays as it is: " + verdict, "orange");
		smmDSet(kSmmCFaxKey, "held back");
		return;
	}
	// faxbot() needs empty hands, so the copy held goes into the machine. It is
	// usually one left from an earlier day, but that is not checked, so a
	// failure below says what the machine now holds.
	monster putBack = $monster[none];
	if (item_amount($item[photocopied monster]) > 0) {
		putBack = get_property("photocopyMonster").to_monster();
		if (!cli_execute("fax put") || item_amount($item[photocopied monster]) > 0) {
			print("smmDaily: completion.fax: could not put the held photocopy (" + putBack + ") back, so the faxbot was not asked.", "orange");
			chat_clan("Never mind, I could not clear my fax slot, so the fax is unchanged.");
			smmDSet(kSmmCFaxKey, "fax put failed");
			return;
		}
	}
	boolean got = faxbot(target);
	if (!got || item_amount($item[photocopied monster]) < 1 || get_property("photocopyMonster").to_monster() != target) {
		print("smmDaily: completion.fax: the faxbot did not deliver " + target + ".", "orange");
		chat_clan("The faxbot did not come through. " + (putBack == $monster[none] ? "I did not touch the fax." : "I put back " + putBack + ", the copy I had, before asking the faxbot."));
		smmDSet(kSmmCFaxKey, "faxbot failed");
		return;
	}
	chat_clan("Thanks, the fax is now " + target + ".");
	print("smmDaily: completion.fax: the clan fax is now " + target + "; fighting it now with the locket on.", "blue");
	smmDSet(kSmmCFaxKey, "faxed " + target);
	smmCFaxFight(target, held);
}

void smmDCompletionFax() {
	if (smmDGet("chatbotScript") == kSmmCChatHook) smmCChatWatchOff(); // left by a crash
	boolean [monster] have = smmCLocket();
	if (count(have) == 0) { print("smmDaily: completion.fax could not read the locket.", "orange"); return; }
	boolean [monster] missing = smmCMissingNow(have);
	monster held = item_amount($item[photocopied monster]) > 0 ? get_property("photocopyMonster").to_monster() : $monster[none];
	// A held copy of a monster left alone (smmCLeftAlone) may be one Sacha
	// fetched by hand: neither fought nor put back for another fax.
	if (held != $monster[none] && (smmCLeftAloneNow() contains held)) {
		print("smmDaily: completion.fax: the photocopy held (" + held + ") is a monster it leaves alone (smm.daily.completionLocketExclude or smm.completion.locketRefused), so it neither fights it nor changes the fax.", "gray");
		smmDSet(kSmmCFaxKey, "held " + held + ", left alone");
		return;
	}
	if (held != $monster[none] && (missing contains held)) {
		// Garbo would send it back for its own copy target, so it is fought now.
		print("smmDaily: completion.fax: the photocopy held (" + held + ") is one the locket lacks; fighting it now, before garbo.", "blue");
		smmDSet(kSmmCFaxKey, "held " + held);
		smmCFaxFight(held, count(have));
		return;
	}
	smmCSeeTower();
	monster target = smmCFaxTarget(missing, smmDGet(kSmmCFaxAllowedKey));
	if (target == $monster[none]) {
		print("smmDaily: completion.fax: no faxbot has a missing monster that only the fax can get; the clan fax stays as it is.", "gray");
		smmDSet(kSmmCFaxKey, "none");
		return;
	}
	if (is_headless()) {
		print("smmDaily: completion.fax: " + target + " could come by fax; run smmdaily run completion.fax from the GUI to be asked.", "gray");
		return;
	}
	if (smmDGet(kSmmCFaxAllowedKey) == "") smmCFaxAsk(target); // the start-of-run question did not run (a run of this task alone)
	string refusal = smmCFaxRefusal(smmDGet(kSmmCFaxAllowedKey), target);
	if (refusal != "") {
		print("smmDaily: completion.fax: " + refusal + " The fax stays as it is. To be asked again today, clear _smm.completion.faxAllowed and run smmdaily run completion.fax from the GUI.", "gray");
		smmDSet(kSmmCFaxKey, "not asked");
		return;
	}
	try {
		smmCFaxChange(target, count(have));
	} finally {
		smmCChatDone();
	}
}
