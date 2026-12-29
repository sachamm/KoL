// Offline tests for nobarf daily resource reclamation (#729):
// Pill Keeper, Apriling Band (#728 coordination), Voting Booth free fights,
// and Clan Photo Booth Assert Your Authority (#727 coordination) + 3rd effect.

import <smmDailyTasks.ash>

int checks;
int failures;

void check(boolean ok, string why) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + why);
	}
}

void main() {
	if (my_id() > 0) abort("smmDailyNoBarfTest must run logged out.");
	smmDTestMode = true;

	// -----------------------------------------------------------------------
	// 1. nobarf day detection (pure + smmDailyTasks hook)
	check(!smmDNBIsNoBarfDay(false, false, false, false), "normal Barf day is not nobarf");
	check(smmDNBNoBarfReason(false, false, false, false) == "", "normal Barf day has empty nobarf reason");
	check(smmDNBIsNoBarfDay(true, false, false, false), "Crimbo labyrinth day is nobarf");
	check(smmDNBNoBarfReason(true, false, false, false) == "Crimbo labyrinth day", "labyrinth reason matches");
	check(smmDNBIsNoBarfDay(false, true, false, false), "Crimbo map hold is nobarf");
	check(smmDNBIsNoBarfDay(false, false, true, false), "explicit nobarf in garboArgs is nobarf");
	check(smmDNBIsNoBarfDay(false, false, false, true), "Halloween-first day is nobarf");

	// Hook integration via smmDTNoBarfWhy
	smmDTTestYachtzeeLabyrinthDay = false;
	smmDTTestYachtzeeMapHold = false;
	string origGarboArgs = smmDGet("smm.daily.garboArgs");
	smmDSet("smm.daily.garboArgs", "");
	check(!smmDNBIsNoBarfNow(), "hook reports non-nobarf on normal Barf day");
	smmDTTestYachtzeeLabyrinthDay = true;
	check(smmDNBIsNoBarfNow(), "hook reports nobarf on Crimbo labyrinth day");
	smmDTestEpoch = "20261228:231:1";
	smmDMarkLabyrinthDay();
	smmDTTestYachtzeeLabyrinthDay = false;
	check(smmDNBNoBarfWhyNow() == "Crimbo labyrinth day", "nightcap and garbo.final keep nobarf after the labyrinth task finishes");
	smmDTestEpoch = "20261229:231:1";
	check(!smmDNBIsNoBarfNow(), "yesterday's labyrinth does not make today nobarf");
	smmDSet(kSmmDLabyrinthDayKey, "");
	smmDTestEpoch = "";
	smmDTTestYachtzeeMapHold = true;
	check(smmDNBIsNoBarfNow(), "hook reports nobarf on Crimbo map hold");
	smmDTTestYachtzeeMapHold = false;
	smmDSet("smm.daily.garboArgs", "nobarf");
	check(smmDNBIsNoBarfNow(), "hook reports nobarf when smm.daily.garboArgs includes nobarf");
	smmDSet("smm.daily.garboArgs", origGarboArgs);

	// -----------------------------------------------------------------------
	// 2. Eight Days a Week Pill Keeper (_freePillKeeperUsed)
	check(smmDNBRetryLucky(0, 0, 1, false, false, false), "retry after Delicious Sprouts leaves Lucky! active");
	check(smmDNBRetryLucky(2, 0, 1, false, false, false) && !smmDNBRetryLucky(3, 0, 1, false, false, false),
		"at most three retries after free interruptions");
	check(!smmDNBRetryLucky(0, 1, 1, false, false, false), "never retry after a spent turn");
	check(!smmDNBRetryLucky(0, 0, 0, false, false, false), "do not retry a spent Lucky!");
	check(!smmDNBRetryLucky(0, 0, 1, true, false, false), "stop in combat");
	check(!smmDNBRetryLucky(0, 0, 1, false, true, false), "stop at an open choice");
	check(!smmDNBRetryLucky(0, 0, 1, false, false, true), "stop when Beaten Up");
	check(smmDNBPillKeeperChoice(false, true, false, true, 15000.0, false, true, 8000.0, false, true) == "",
		"Pill Keeper does not double-claim on normal Barf days");
	check(smmDNBPillKeeperChoice(true, true, true, true, 15000.0, false, true, 8000.0, false, true) == "",
		"Pill Keeper skips when _freePillKeeperUsed is already true");
	check(smmDNBPillKeeperChoice(true, true, false, true, 15000.0, false, true, 8000.0, false, false) == "",
		"Pill Keeper respects planner gate");
	check(smmDNBPillKeeperChoice(true, true, false, true, 15000.0, false, true, 8000.0, false, true) == "noncombat",
		"Pill Keeper picks Sneakisol (noncombat) when forced NC beats Lucky! net value");
	check(smmDNBPillKeeperChoice(true, true, false, true, 15000.0, false, true, 22000.0, false, true) == "semirare",
		"Pill Keeper picks Surprise Me (semirare) when Lucky! net value beats forced NC");
	check(smmDNBPillKeeperChoice(true, true, false, true, 15000.0, false, true, 22000.0, true, true) == "",
		"Pill Keeper refuses to claim semirare or noncombat while a noncombat forcer is pending");
	check(smmDNBPillKeeperChoice(true, true, false, true, 15000.0, true, true, 22000.0, false, true) == "",
		"Pill Keeper defers both noncombat and semirare while Lucky! effect is active");
	check(smmDNBPillKeeperChoice(true, true, false, false, 15000.0, false, false, 22000.0, false, true) == "",
		"Pill Keeper skips when adventures/eligibility are exhausted for both Rift and Lucky!");

	// Extra forced noncombat count gating
	check(smmDNBExtraForcedNoncombatsLeft(false, true, true, 0, true, false) == 0,
		"extra forced NC count is 0 on normal Barf days");
	check(smmDNBExtraForcedNoncombatsLeft(true, false, true, 0, true, false) == 0,
		"extra forced NC count is 0 without closed-circuit pay phone");
	check(smmDNBExtraForcedNoncombatsLeft(true, true, true, 0, true, false) == 4,
		"extra forced NC count includes 3 tuba + 1 free Pill Keeper on nobarf days");
	check(smmDNBExtraForcedNoncombatsLeft(true, true, true, 2, true, true) == 1,
		"extra forced NC count reflects remaining tuba uses once Pill Keeper is spent");

	// Rufus boss-quest forecasting with usable nobarf Rift forces (#729 review)
	check(smmDNBUsableRiftForces(false, true, false, true, 15000.0, true, 0, "noncombat") == 0,
		"normal Barf day adds 0 extra Rift forces to Rufus forecasting");
	check(smmDNBUsableRiftForces(true, true, false, true, 0.0, true, 0, "noncombat") == 0,
		"non-positive Rift value adds 0 extra Rift forces");
	check(smmDNBUsableRiftForces(true, true, true, true, 15000.0, true, 0, "noncombat") == 0,
		"active Lucky! defers extra Rift forces in Rufus forecasting");
	check(smmDNBUsableRiftForces(true, true, false, true, 15000.0, true, 2, "noncombat") == 2,
		"nobarf forecasting counts 1 remaining tuba + 1 free Pill Keeper Sneakisol");
	check(smmDNBUsableRiftForces(true, true, false, true, 15000.0, true, 2, "semirare") == 1,
		"nobarf forecasting excludes Pill Keeper when Surprise Me (semirare) is chosen");
	check(forcedNcRiftForceComing(10, 0, 0, 0, 0, false, false, 0, 0, 1),
		"forcedNcRiftForceComing returns true while a nobarf tuba/Pill Keeper Rift force remains");
	check(!forcedNcRiftForceComing(10, 0, 0, 0, 0, false, false, 0, 0, 0),
		"forcedNcRiftForceComing returns false after the last nobarf Rift force so Rufus switches to artifact quest");
	check(!forcedNcRiftForceComing(0, 0, 0, 0, 0, false, false, 0, 0, 2),
		"forcedNcRiftForceComing returns false with 0 adventures even with extra Rift forces");

	// Apriling instrument inventory readiness before aprilplay (#729 review)
	check(smmDNBAprilingPlayNeedsUnequip(0, 1),
		"equipped Apriling instrument with 0 in inventory must be unequipped before aprilplay");
	check(!smmDNBAprilingPlayNeedsUnequip(1, 0),
		"Apriling instrument already in inventory does not need unequip");
	check(!smmDNBAprilingPlayNeedsUnequip(0, 0),
		"unowned Apriling instrument does not report unequip needed");

	// -----------------------------------------------------------------------
	// 3. Apriling Band instrument choice (_aprilBandInstruments + #728 Yeti piccolo)
	// Normal Barf day preserves existing order (sax, piccolo if Yeti wants, drum).
	string [int] barfNoYeti = smmDNBAprilingPicks(false, true, 0, false, false, false, false, false, 0.0, true, 15000.0, 18000.0, false, 0.0);
	check(count(barfNoYeti) == 2 && barfNoYeti[0] == "sax" && barfNoYeti[1] == "drum",
		"normal Barf day without Yeti piccolo preserves sax + drum order");
	string [int] barfWithYeti = smmDNBAprilingPicks(false, true, 0, false, false, false, false, true, 40500.0, true, 15000.0, 18000.0, false, 0.0);
	check(count(barfWithYeti) == 2 && barfWithYeti[0] == "sax" && barfWithYeti[1] == "piccolo",
		"normal Barf day with Yeti piccolo preserves sax + piccolo order");

	// nobarf day + #728 Yeti wants piccolo -> tuba (45k) + piccolo (40.5k), skipping unused sax
	string [int] nbYeti = smmDNBAprilingPicks(true, true, 0, false, false, false, false, true, 40500.0, true, 15000.0, 18000.0, false, 0.0);
	check(count(nbYeti) == 2 && nbYeti[0] == "tuba" && nbYeti[1] == "piccolo",
		"nobarf day with Yeti piccolo picks tuba + piccolo over unused sax");

	// nobarf day without Yeti piccolo -> tuba (45k) + drum (18k), skipping unused sax
	string [int] nbNoYeti = smmDNBAprilingPicks(true, true, 0, false, false, false, false, false, 0.0, true, 15000.0, 18000.0, false, 0.0);
	check(count(nbNoYeti) == 2 && nbNoYeti[0] == "tuba" && nbNoYeti[1] == "drum",
		"nobarf day without Yeti piccolo picks tuba + drum over unused sax");

	// nobarf day when Lucky! is spendable and beats tuba/drum -> sax + tuba
	string [int] nbHighLucky = smmDNBAprilingPicks(true, true, 0, false, false, false, false, false, 0.0, true, 15000.0, 18000.0, true, 20000.0);
	check(count(nbHighLucky) == 2 && nbHighLucky[0] == "sax" && nbHighLucky[1] == "tuba",
		"nobarf day picks sax when 3x spendable Lucky! net value beats tuba and drum");

	// Respects remaining slot count and already-owned instruments
	string [int] nbOneSlot = smmDNBAprilingPicks(true, true, 1, false, false, true, false, true, 40500.0, true, 15000.0, 18000.0, false, 0.0);
	check(count(nbOneSlot) == 1 && nbOneSlot[0] == "piccolo",
		"nobarf Apriling respects 1 remaining slot and skips already-owned tuba");
	string [int] nbFull = smmDNBAprilingPicks(true, true, 2, false, false, false, false, true, 40500.0, true, 15000.0, 18000.0, false, 0.0);
	check(count(nbFull) == 0, "nobarf Apriling returns no picks when 2 instruments already claimed");

	// -----------------------------------------------------------------------
	// 4. Voting Booth free fights (_voteFreeFights, 3/day)
	smmDSet(kDressupMaxStringKey, "equip broken champagne bottle");
	string voteSpec = smmDNBVoteOutfit(2);
	check(wanderingMonstersBad(smmDGet(kDressupMaxStringKey)) && !wanderingMonstersBad(voteSpec)
		&& wantsToEquip(voteSpec, $item[&quot;I Voted!&quot; sticker])
		&& wantsToNotEquip(voteSpec, $item[broken champagne bottle]) && wantsToNotEquip(voteSpec, $item[June cleaver])
		&& wantsToNotEquip(voteSpec, $item[cursed magnifying glass]) && wantsToNotEquip(voteSpec, $item[Kramco Sausage-o-Matic&trade;]),
		"dedicated vote outfit ignores stale dressup and excludes competing encounters");
	check(smmDNBVoteOutfit(3) == "", "no dedicated outfit for paid vote fights");
	smmDSet(kDressupMaxStringKey, "");
	check(!smmDNBShouldClaimVoteFreeFight(false, true, 0, 50, false, false, false, false, false, false),
		"Voting Booth reclaim does not double-claim on normal Barf days");
	check(smmDNBShouldClaimVoteFreeFight(true, true, 0, 50, false, false, false, false, false, false),
		"Voting Booth reclaim triggers on nobarf day when voteDue and 0/3 used");
	check(smmDNBShouldClaimVoteFreeFight(true, true, 2, 50, false, false, false, false, false, false),
		"Voting Booth reclaim triggers on nobarf day for 3rd free fight (2/3 used)");
	check(!smmDNBShouldClaimVoteFreeFight(true, true, 3, 50, false, false, false, false, false, false),
		"Voting Booth reclaim stops once 3/3 free fights are claimed");
	check(!smmDNBShouldClaimVoteFreeFight(true, true, 0, 50, true, false, false, false, false, false),
		"Voting Booth reclaim skips when overdrunk");
	check(!smmDNBShouldClaimVoteFreeFight(true, true, 0, 50, false, false, false, false, true, false),
		"Voting Booth reclaim skips while a forced noncombat is pending");
	check(!smmDNBShouldClaimVoteFreeFight(true, true, 0, 50, false, false, false, false, false, true),
		"Voting Booth reclaim skips while Lucky! is active");

	// -----------------------------------------------------------------------
	// 5. Clan Photo Booth: Assert Your Authority (#727 coordination) + 3rd effect
	check(smmDNBAssertRemaining(true, true, true, 0) == 3, "Assert Your Authority has 3 uses with all 3 Sheriff props");
	check(smmDNBAssertRemaining(true, true, false, 0) == 0, "Assert Your Authority requires all 3 Sheriff props");
	check(smmDNBAssertRemaining(true, true, true, 3) == 0, "Assert Your Authority has 0 uses once 3 casts spent");
	check(smmDNBAssertReady(true, true, true, 2, true), "Assert Your Authority ready when all 3 props worn and skill known");
	check(!smmDNBAssertReady(true, false, true, 2, true), "Assert Your Authority not ready when badge is not worn");

	// Sheriff prop acquisition gating
	item [int] propsBarf = smmDNBNeededSheriffProps(false, true, 0, 0, false, false, false);
	check(count(propsBarf) == 0, "Sheriff props are not pre-claimed on normal Barf days");
	item [int] propsFull = smmDNBNeededSheriffProps(true, true, 0, 0, false, false, false);
	check(count(propsFull) == 3, "nobarf day requests all 3 missing Sheriff props when 3 slots remain");
	item [int] propsPartialFit = smmDNBNeededSheriffProps(true, true, 2, 0, true, true, false);
	check(count(propsPartialFit) == 1 && propsPartialFit[0] == $item[Sheriff moustache],
		"nobarf day requests last missing Sheriff prop when 1 slot remains");
	item [int] propsNoFit = smmDNBNeededSheriffProps(true, true, 2, 0, true, false, false);
	check(count(propsNoFit) == 0, "nobarf day does not waste a prop slot when remaining slots cannot complete Sheriff set");

	// #727 free-kill coordination in smmConsult.ash and smmDailyCrimboLabyrinth.ash
	boolean boomLabel;
	foreach i, pool in smmDTPools if (pool.starts_with("Heartstone: BOOM (insta-kill)|_heartstoneKillUsed|5|")) boomLabel = true;
	check(boomLabel, "audit identifies BOOM as an insta-kill");
	PrioritySkillRecord boomRec = smmHeartstoneBoomRecord(true, 0, 1, false, false, true);
	PrioritySkillRecord assertUnworn = smmAssertAuthorityRecord(true, true, true, 0, false, false);
	check(assertUnworn.theSkill == $skill[Assert Your Authority] && assertUnworn.usesAvailable == 3 && !assertUnworn.isAvailableNow,
		"smmAssertAuthorityRecord stays unavailable to single-item callers when Sheriff props are not all worn");
	PrioritySkillRecord assertNoSkill = smmAssertAuthorityRecord(true, true, true, 0, true, false);
	check(!assertNoSkill.isAvailableNow,
		"smmAssertAuthorityRecord requires have_skill(Assert Your Authority)");
	PrioritySkillRecord assertWorn = smmAssertAuthorityRecord(true, true, true, 0, true, true);
	check(assertWorn.theSkill == $skill[Assert Your Authority] && assertWorn.usesAvailable == 3 && assertWorn.isAvailableNow,
		"smmAssertAuthorityRecord exposes 3 available free kills when all 3 Sheriff props are worn and skill is active");
	check(assertWorn.priority > boomRec.priority,
		"Assert Your Authority (3 gear slots) ranks after Heartstone: BOOM (1 slot) in priority");

	boolean [string] skipped;
	check(smmDCLAssertAuthorityOk(skipped, true, true, true, 0),
		"smmDCLAssertAuthorityOk admits Assert Your Authority when unskipped and available");
	skipped["Assert Your Authority"] = true;
	check(!smmDCLAssertAuthorityOk(skipped, true, true, true, 0),
		"smmDCLAssertAuthorityOk respects skipped free-kill set");

	string maxSpec = smmDCLCombatMaxSpec("physical", true, true, "Assert Your Authority",
		false, false, false, false, false, false, false, false, false, false, false, false, false);
	check(maxSpec.contains_text("+equip Sheriff pistol") && maxSpec.contains_text("+equip Sheriff badge")
		&& maxSpec.contains_text("+equip Sheriff moustache") && maxSpec.contains_text("+equip combat lover's locket"),
		"Crimbo free-kill maximizer equips all 3 Sheriff props alongside locket");

	// 3rd Photo Booth effect reclaim
	check(smmDNBPhotoEffectChoice(false, true, 2, 50, true, "", "", 50, 0, 0) == "",
		"Photo Booth effect reclaim does not run on normal Barf days");
	check(smmDNBPhotoEffectChoice(true, true, 3, 50, true, "", "", 50, 0, 0) == "",
		"Photo Booth effect reclaim stops at 3/3");
	check(smmDNBPhotoEffectChoice(true, true, 2, 50, false, "", "", 50, 0, 0) == "",
		"Photo Booth effect reclaim respects planner gate");
	check(smmDNBPhotoEffectChoice(true, true, 2, 50, true, "", "", 50, 0, 0) == "space",
		"Photo Booth 3rd effect picks non-conflicting space when Wild and Westy! is active");
	check(smmDNBPhotoEffectChoice(true, true, 2, 50, true, "wild", "", 0, 50, 0) == "",
		"Photo Booth never counteracts Towering Muscles with Wild and Westy!");
	check(smmDNBPhotoEffectChoice(true, true, 2, 50, true, "tower", "", 50, 0, 0) == "",
		"Photo Booth never counteracts Wild and Westy! with Towering Muscles");
	check(smmDNBPhotoEffectChoice(true, true, 2, 120, true, "", "", 50, 0, 50) == "space",
		"Photo Booth extends active space buff when remaining adventures exceed current duration");
	check(smmDNBPhotoEffectChoice(true, true, 2, 120, true, "", "", 0, 0, 50) == "space",
		"Photo Booth neutral mood extends Spaced Out before picking Wild and Westy!");
	check(smmDNBPhotoEffectChoice(true, true, 2, 50, true, "", "", 0, 0, 50) == "wild",
		"Photo Booth neutral mood falls back to Wild and Westy! once Spaced Out covers remaining adventures");
	check(smmDNBPhotoEffectChoice(true, true, 2, 100, true, "", "+combat", 10, 0, 100) == "",
		"Photo Booth auto-selection never extends Wild and Westy! during a +combat mood");
	check(smmDNBPhotoEffectChoice(true, true, 2, 100, true, "", "-combat", 0, 10, 100) == "",
		"Photo Booth auto-selection never extends Towering Muscles during a -combat mood");

	if (failures == 0) print("PASS smmDailyNoBarfTest: " + checks + " checks");
	else print("FAILED smmDailyNoBarfTest: " + failures + " of " + checks);
}
