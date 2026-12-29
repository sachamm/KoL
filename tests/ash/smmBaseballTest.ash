// Offline tests for Baseball Diamond 9-monster lineup builder (#726):
// recruitment, Curveball/Scorcher slot ordering (final 3-4 slots),
// Eternity Codpiece safety, off-hand displacement guards (#767), and all 3 daily
// innings executing through the existing IoTM route worker.
import <smmIotmRoute.ash>

int checks;
int failures;
void check(boolean ok, string why) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + why, "red");
	}
}

// Simulate a scheduled combat sequence through smmBaseballShouldRecruitSlot,
// returning the recruited lineup (each entry is "F" for filler or "P" for priority).
string [int] simulateLineup(string [int] sequence) {
	string [int] lineup;
	int total = count(sequence);
	for i from 0 to total - 1 {
		boolean isP = sequence[i] == "P";
		int prioRem = 0;
		for j from i to total - 1
			if (sequence[j] == "P") prioRem += 1;
		int otherRem = (total - 1) - i;
		if (smmBaseballShouldRecruitSlot(count(lineup), isP, prioRem, otherRem))
			lineup[count(lineup)] = sequence[i];
	}
	return lineup;
}

// A stand-in off-hand for the swap and restore checks. Like KoL's own swap, a
// refused item can leave the off-hand empty.
item fakeOffhand;
boolean [item] fakeRefuses;
int fakeEquips;
boolean fakeEquipOffhand(item it) {
	fakeEquips += 1;
	if (fakeRefuses[it]) { fakeOffhand = $item[none]; return false; }
	fakeOffhand = it;
	return true;
}

void main() {
	// --- 1. Team parsing & empty-string handling ------------------------------
	check(smmBaseballTeamCount("") == 0, "empty baseballTeam parses as 0 monsters, not 1");
	check(smmBaseballTeamCount(" , , 0 , -5 , bad ") == 0, "malformed tokens are ignored");
	monster bunny = $monster[fluffy bunny];
	monster goat = $monster[dairy goat];
	check(smmBaseballTeamCount("fluffy bunny, dairy goat") == 2, "monster names parse cleanly alongside numeric IDs");
	check(smmBaseballTeamCount(bunny.to_int() + ", dairy goat") == 2, "mixed numeric IDs and monster names parse cleanly");
	string partial5 = bunny.to_int() + "," + bunny.to_int() + "," + bunny.to_int() + "," + goat.to_int() + "," + goat.to_int();
	check(smmBaseballTeamCount(partial5) == 5, "five valid monster IDs parse as 5: " + smmBaseballTeamCount(partial5));
	string full9 = partial5 + "," + goat.to_int() + "," + goat.to_int() + "," + goat.to_int() + "," + goat.to_int();
	check(smmBaseballTeamCount(full9) == 9, "nine valid monster IDs parse as 9");
	check(smmBaseballNeedsRecruit("", 0, 1, true), "empty lineup with 0/3 innings and wearable Diamond needs recruitment");
	check(!smmBaseballNeedsRecruit(full9, 0, 1, true), "full 9-monster lineup stops recruiting");
	check(!smmBaseballNeedsRecruit("", 3, 1, true), "3/3 innings played stops recruiting");
	check(!smmBaseballNeedsRecruit("", 0, 0, true), "unwearable Diamond (e.g. in Eternity Codpiece) refuses recruitment");
	check(!smmBaseballNeedsRecruit("", 0, 1, false), "unequippable Diamond refuses recruitment");

	// --- 2. Curveball / Scorcher slot ordering (last 3-4 slots) ---------------
	// 6 fillers + 4 priority Curveball/Scorcher targets -> fillers in #1-#5, all 4 priority targets in #6-#9.
	string [int] seq4 = {"F", "F", "F", "F", "F", "F", "P", "P", "P", "P"};
	string [int] lineup4 = simulateLineup(seq4);
	check(count(lineup4) == 9, "6 fillers + 4 priority targets reaches a full 9-monster lineup");
	check(lineup4[0] == "F" && lineup4[4] == "F" && lineup4[5] == "P" && lineup4[6] == "P" && lineup4[7] == "P" && lineup4[8] == "P",
		"all 4 Curveball/Scorcher priority targets land in the final 4 slots (#6-#9)");

	// 6 fillers + 3 priority targets -> fillers in #1-#6, all 3 priority targets in #7-#9.
	string [int] seq3 = {"F", "F", "F", "F", "F", "F", "P", "P", "P"};
	string [int] lineup3 = simulateLineup(seq3);
	check(count(lineup3) == 9, "6 fillers + 3 priority targets reaches 9 monsters");
	check(lineup3[5] == "F" && lineup3[6] == "P" && lineup3[7] == "P" && lineup3[8] == "P",
		"all 3 priority targets land in the final 3 slots (#7-#9)");

	// Interleaved priority target early when plenty of other fights remain (even with < 4 priority targets):
	// early priority target is skipped so fillers fill #1-#7 and priority targets land in #8-#9 without wasted displacement.
	string [int] seqFewP = {"P", "F", "F", "F", "F", "F", "F", "F", "P", "P"};
	string [int] lineupFewP = simulateLineup(seqFewP);
	check(count(lineupFewP) == 9 && lineupFewP[0] == "F" && lineupFewP[6] == "F" && lineupFewP[7] == "P" && lineupFewP[8] == "P",
		"early priority fight is skipped even with fewer than 4 priority targets when 9 subsequent fights remain");

	// Interleaved priority target early with 4 remaining priority targets:
	string [int] seqInter = {"P", "F", "F", "F", "F", "F", "F", "P", "P", "P", "P"};
	string [int] lineupInter = simulateLineup(seqInter);
	check(count(lineupInter) == 9 && lineupInter[0] == "F" && lineupInter[5] == "P" && lineupInter[8] == "P",
		"an early priority fight is skipped when enough fillers and late priority targets remain");

	// Tight schedule (only 9 fights total, with a priority target early): never stalls at 8/9.
	string [int] seqTight = {"P", "F", "F", "F", "F", "F", "P", "P", "P"};
	string [int] lineupTight = simulateLineup(seqTight);
	check(count(lineupTight) == 9, "tight 9-fight schedule still fills all 9 slots without stalling");

	// All fillers, 0 priority targets: still fills all 9 slots rather than stalling.
	string [int] seqFill = {"F", "F", "F", "F", "F", "F", "F", "F", "F"};
	string [int] lineupFill = simulateLineup(seqFill);
	check(count(lineupFill) == 9, "zero priority targets still completes the 9-monster lineup");

	// Curveball eligibility rejects bosses and uncopyable monsters.
	check(smmBaseballIsCurveballEligible(goat), "ordinary copyable non-boss monster is Curveball-eligible");
	check(!smmBaseballIsCurveballEligible($monster[Embering Hulk]), "uncopyable Embering Hulk is not Curveball-eligible");
	check(!smmBaseballIsCurveballEligible($monster[none]), "none is not Curveball-eligible");

	// --- 3. Off-hand displacement guard -----------------------------------------
	float budget0 = smmBaseballSlotBudget(0, 0, 2000);
	float budget8 = smmBaseballSlotBudget(8, 0, 2000);
	check(budget0 > 600 && budget0 < 700, "amortized budget for 9 slots across 3 innings is ~667 Meat: " + budget0);
	check(budget8 == 6000.0, "final slot with 3 innings remaining has full 6000 Meat budget: " + budget8);
	check(smmBaseballSlotBudget(9, 0, 2000) == 0.0 && smmBaseballSlotBudget(0, 3, 2000) == 0.0,
		"zero budget when lineup is full or all 3 innings are spent");

	check(to_slot($item[Baseball Diamond]) == $slot[off-hand], "KoLmafia puts Baseball Diamond in the off-hand");
	slot offhand = $slot[off-hand];
	item [slot] worn;
	worn[$slot[weapon]] = $item[June cleaver];
	check(smmBaseballBestSlot(worn, 0, 667, $item[none]) == offhand, "an empty off-hand beside a one-handed weapon is chosen");
	worn[$slot[weapon]] = $item[none];
	check(smmBaseballBestSlot(worn, 0, 667, $item[none]) == offhand, "bare hands leave the off-hand free");
	worn[$slot[weapon]] = $item[25-meat staff];
	check(smmBaseballBestSlot(worn, 0, 667, $item[none]) == $slot[none], "a two-handed weapon leaves no off-hand for the Diamond");
	worn[$slot[weapon]] = $item[June cleaver];
	check(smmBaseballBestSlot(worn, 0, 0, $item[none]) == $slot[none], "no budget means no recruitment");

	// Accessories no longer matter: three protected ones do not block the off-hand.
	worn[$slot[acc1]] = $item[mafia thumb ring];
	worn[$slot[acc2]] = $item[The Eternity Codpiece];
	worn[$slot[acc3]] = $item[lucky gold ring];
	check(smmBaseballBestSlot(worn, 0, 667, $item[none]) == offhand, "full accessory slots do not block an off-hand");

	worn[offhand] = $item[Baseball Diamond];
	check(smmBaseballBestSlot(worn, 0, 667, $item[none]) == offhand, "already-worn Baseball Diamond reuses its slot");
	worn[$slot[weapon]] = $item[legendary acorndion];
	check(smmBaseballBestSlot(worn, 0, 667, $item[none]) == $slot[none], "a two-handed weapon the work will equip rules out even a worn Diamond");
	worn[$slot[weapon]] = $item[June cleaver];
	check(smmBaseballWornSlot(worn) == offhand, "smmBaseballWornSlot locates an already-equipped Baseball Diamond");
	check(smmBaseballShouldUnequipForSkip(5, 0, true, false), "already-worn Diamond is unequipped on a declined filler so reserved slots stay protected");
	check(smmBaseballShouldUnequipForSkip(9, 0, true, false), "already-worn Diamond is unequipped once lineup is full with unplayed innings");
	check(!smmBaseballShouldUnequipForSkip(5, 0, true, true), "already-worn Diamond stays equipped when recruitment is accepted");
	check(!smmBaseballShouldUnequipForSkip(5, 3, true, false), "no unequip needed after all 3 innings are already played");
	check(!smmBaseballShouldUnequipForSkip(5, 0, false, false), "no unequip needed when Diamond is not worn");

	foreach it in $items[Kramco Sausage-o-Matic&trade;, cursed magnifying glass, latte lovers member's mug, aerogel attache case, shrunken head] {
		worn[offhand] = it;
		check(to_slot(it) == offhand && smmBaseballBestSlot(worn, 0, 667, $item[none]) == $slot[none], it + " is never displaced");
	}
	check(smmBaseballWornSlot(worn) == $slot[none], "smmBaseballWornSlot returns none when Diamond is not worn");

	item plainOffhand = $item[none];
	foreach it in $items[] if (plainOffhand == $item[none] && to_slot(it) == offhand && it != $item[Baseball Diamond]
		&& !smmBaseballProtectedOffhand(it)) plainOffhand = it;
	worn[offhand] = plainOffhand;
	check(plainOffhand != $item[none] && smmBaseballBestSlot(worn, 1200, 667, $item[none]) == $slot[none], "displacement loss >= budget blocks recruitment");
	check(smmBaseballBestSlot(worn, 667, 667, $item[none]) == $slot[none], "displacement loss equal to the budget blocks recruitment");
	check(smmBaseballBestSlot(worn, 200, 667, $item[none]) == offhand, "non-protected off-hand losing less than budget is allowed");
	check(smmBaseballBestSlot(worn, 200, 667, plainOffhand) == $slot[none], "a required off-hand is never displaced");

	// Swapping the Diamond in, and putting the prior off-hand back (#767).
	fakeOffhand = plainOffhand;
	check(smmIRBaseballWear(plainOffhand, "fakeEquipOffhand") && fakeOffhand == $item[Baseball Diamond], "recruitment swaps the Diamond into the off-hand");
	check(smmIRBaseballRestoreOffhand(plainOffhand, fakeOffhand, "fakeEquipOffhand") && fakeOffhand == plainOffhand, "the prior off-hand is back after the fight");
	fakeEquips = 0;
	check(smmIRBaseballRestoreOffhand(plainOffhand, fakeOffhand, "fakeEquipOffhand") && fakeEquips == 0, "an off-hand that never left is not equipped again");
	fakeRefuses[$item[Baseball Diamond]] = true;
	check(!smmIRBaseballWear(plainOffhand, "fakeEquipOffhand") && fakeOffhand == plainOffhand, "a refused Diamond leaves the prior off-hand on, not an empty hand");
	fakeOffhand = $item[none];
	check(!smmIRBaseballWear($item[none], "fakeEquipOffhand") && fakeOffhand == $item[none], "a refused Diamond over an empty off-hand leaves it empty");
	fakeRefuses[plainOffhand] = true;
	check(!smmIRBaseballRestoreOffhand(plainOffhand, $item[Baseball Diamond], "fakeEquipOffhand"), "a refused restore is reported");
	clear(fakeRefuses);
	fakeOffhand = $item[Baseball Diamond];
	check(smmIRBaseballRestoreOffhand($item[none], fakeOffhand, "fakeEquipOffhand") && fakeOffhand == $item[none], "an off-hand that was empty is emptied again");
	item [slot] savedGear = smmIRBaseballSaveAcc();
	check((savedGear contains offhand) && (savedGear contains $slot[weapon]) && savedGear[offhand] == equipped_item(offhand), "the saved gear covers the off-hand and the weapon");

	// Dressup exclusion guard (smmAutomation.ash)
	check(smmBaseballShouldExcludeInDressup(5, 0, false, 1, false),
		"wearable Diamond is excluded in dressup when protecting late slots (#6-#9)");
	check(smmBaseballShouldExcludeInDressup(9, 0, false, 1, false),
		"wearable Diamond is excluded in dressup when 9-monster lineup is ready");
	check(smmBaseballShouldExcludeInDressup(2, 0, true, 1, false),
		"already-worn Diamond is excluded in dressup on any declined fight");
	check(!smmBaseballShouldExcludeInDressup(2, 0, false, 1, false),
		"unworn Diamond in early slots does not need explicit exclusion");
	check(!smmBaseballShouldExcludeInDressup(5, 3, true, 1, false),
		"no dressup exclusion after all 3 innings are played");

	// Dressup guard (smmAutomation.ash)
	check(smmBaseballDressupAllowed("fight", "fight", $location[The Oasis], 0, 0, 1, true, false),
		"compatible fight dressup allows early-slot recruitment");
	check(!smmBaseballDressupAllowed("meat", "meat", $location[Barf Mountain], 0, 0, 1, true, true),
		"meat-farming dressup refuses off-hand displacement");
	check(!smmBaseballDressupAllowed("item", "item", $location[The Oasis], 0, 0, 1, true, true),
		"item-farming dressup refuses off-hand displacement");
	check(!smmBaseballDressupAllowed("-combat", "-combat", $location[The Oasis], 0, 0, 1, true, true),
		"noncombat dressup refuses recruitment");
	check(!smmBaseballDressupAllowed("fight", "fight, -equip Baseball Diamond", $location[The Oasis], 0, 0, 1, true, true),
		"explicit -equip Baseball Diamond is respected");
	check(!smmBaseballDressupAllowed("fight", "fight", $location[The Oasis], 0, 0, 0, true, true),
		"codpiece-held (wearable=0) Baseball Diamond is refused in dressup");
	check(!smmBaseballDressupAllowed("fight", "fight", $location[The Oasis], 5, 0, 1, true, false),
		"final 4 slots refuse non-priority zones in dressup");
	check(smmBaseballDressupAllowed("fight", "fight", $location[The Oasis], 5, 0, 1, true, true),
		"final 4 slots allow Curveball-eligible zones in dressup");
	// Shared priority value threshold: low-value zone falls below a high threshold.
	check(!smmBaseballZoneHasPriorityTarget($location[Noob Cave], 0, 0, 500),
		"Noob Cave falls below the default 500-Meat priority threshold for late slots");
	check(!smmBaseballZoneHasPriorityTarget($location[The Dire Warren], 0, 0, 500),
		"The Dire Warren (fluffy bunny) falls below the 500-Meat priority threshold");
	check(smmBaseballZoneHasPriorityTarget($location[The Dire Warren], 0, 0, 1),
		"The Dire Warren qualifies when threshold is lowered to 1 Meat");

	// --- 4. Codpiece safety ---------------------------------------------------
	item [slot] gems;
	int [item] wearable;
	gems[$slot[codpiece1]] = $item[Baseball Diamond];
	check(smmCodpieceHeldIn($item[Baseball Diamond], gems) == 1, "Baseball Diamond held in codpiece is detected");
	check(smmCodpieceExcludeHeldFrom("fight", gems, wearable).contains_text("-equip Baseball Diamond"),
		"smmCodpieceExcludeHeldFrom keeps a codpiece-held Baseball Diamond out of outfits");

	// --- 5. Route carrier, pitch selection, and 3 daily innings execution -----
	SmmIRWork locket; locket.kind = "locket"; locket.foe = goat;
	SmmIRWork buff; buff.kind = "buff"; buff.product = $item[Heartstone];
	SmmIRWork farm; farm.kind = "farm"; farm.zone = $location[The Oasis]; farm.allowed_turns = 1;
	check(smmIRBaseballCarrier(locket) && smmIRBaseballCarrier(farm), "scheduled locket and combat farm works are valid carriers");
	check(!smmIRBaseballCarrier(buff), "non-combat buff work is not a recruitment carrier");
	check(!smmIRBaseballPrepare(locket), "logged-out Baseball prepare refuses without touching game state");

	// Pitch priority: Scorcher and Non-Euclidean Curveball ahead of minor pitches; no banish (Iceball) or tracking (Cheddar).
	string [int] pitchOpts;
	pitchOpts[1] = "Throw a Snowball";
	pitchOpts[2] = "Throw a Non-Euclidean Curveball";
	pitchOpts[3] = "Throw an Iceball";
	check(smmIRPitch(pitchOpts) == 2, "smmIRPitch selects Non-Euclidean Curveball over minor pitches and banishes");
	pitchOpts[4] = "Throw a Schenectady Scorcher";
	check(smmIRPitch(pitchOpts) == 4, "smmIRPitch selects Schenectady Scorcher first");
	string [int] banishOnly;
	banishOnly[1] = "Throw an Iceball";
	banishOnly[2] = "Throw Some Cheddar";
	check(smmIRPitch(banishOnly) == 0, "smmIRPitch refuses banish/tracking-only options rather than guessing");
	banishOnly[6] = "Finish the inning";
	check(smmIRPitch(banishOnly) == 6, "smmIRPitch takes option 6 to finish the inning");

	// Route generator + solver: all 3 daily innings scheduled when lineup == 9 and Diamond is wearable.
	string invFixture = "<tr id=\"ic" + $item[Baseball Diamond].to_int() + "\"><a href=\"inv_use.php?whichitem="
		+ $item[Baseball Diamond].to_int() + "\">play ball</a></tr>";
	clear(smmIRActions); clear(smmIRWorkers); clear(smmIRBlocked);
	smmIRGenerateBaseballFor(1, 0, partial5, invFixture);
	check(!(smmIRActions contains "2026-04.baseball"), "partial lineup (< 9) schedules 0 innings");
	smmIRGenerateBaseballFor(0, 0, full9, invFixture);
	check(!(smmIRActions contains "2026-04.baseball"), "codpiece-held Diamond (wearable=0) schedules 0 innings");
	smmIRGenerateBaseballFor(1, 3, full9, invFixture);
	check(!(smmIRActions contains "2026-04.baseball"), "3/3 innings already played schedules 0 innings");

	smmIRGenerateBaseballFor(1, 0, full9, invFixture);
	check((smmIRActions contains "2026-04.baseball") && smmIRActions["2026-04.baseball"].limit == 3,
		"full 9-monster lineup generates baseball action with limit 3");
	SmmRPResource [string] pools;
	pools["baseball.innings"] = new SmmRPResource("Baseball innings", 3, true, "");
	SmmRPReservation [int] noHolds;
	SmmRPContext ctx = new SmmRPContext(smmIROwner, 4500, true, 0, 10000);
	SmmRPPlan plan3 = smmRPSolve(smmIRActions, pools, noHolds, ctx);
	check(plan3.valid && plan3.quantity["2026-04.baseball"] == 3,
		"solver schedules all 3 daily innings when lineup is ready: got " + plan3.quantity["2026-04.baseball"]);

	// Respects remaining innings (e.g. 1 played -> 2 left) and planner reservations.
	clear(smmIRActions); clear(smmIRWorkers);
	smmIRGenerateBaseballFor(1, 1, full9, invFixture);
	pools["baseball.innings"] = new SmmRPResource("Baseball innings", 2, true, "");
	SmmRPPlan plan2 = smmRPSolve(smmIRActions, pools, noHolds, ctx);
	check(plan2.valid && plan2.quantity["2026-04.baseball"] == 2,
		"solver schedules remaining 2 innings when 1 is already played");

	SmmRPReservation [int] holds;
	holds[0] = new SmmRPReservation("baseball.innings", "other.owner", 1);
	SmmRPPlan planReserved = smmRPSolve(smmIRActions, pools, holds, ctx);
	check(planReserved.valid && planReserved.quantity["2026-04.baseball"] == 1,
		"solver respects external baseball.innings reservations");

	// Baseball dispatch refuses safely when Diamond is not wearable (codpiece-held or absent).
	SmmIRWork bWork; bWork.kind = "baseball"; bWork.product = $item[Baseball Diamond]; bWork.counter = "_baseballInnings";
	check(!smmIRDispatch(bWork), "logged-out / unwearable baseball dispatch refuses safely");

	// Queue planning leaves out priority fights the Diamond cannot join, so an
	// affordable filler at 8/9 is not skipped for one of them.
	clear(smmIRWorkers);
	SmmIRWork fillerWork; fillerWork.kind = "locket"; fillerWork.foe = bunny; fillerWork.allowed_turns = 1;
	SmmIRWork prioPeridot; prioPeridot.kind = "peridot.target"; prioPeridot.zone = $location[The Goatlet]; prioPeridot.foe = goat; prioPeridot.allowed_turns = 1;
	smmIRWorkers["filler"] = fillerWork;
	smmIRWorkers["prio"] = prioPeridot;
	SmmIRWork acornPlan; acornPlan.kind = "acorn.block"; acornPlan.zone = $location[The Goatlet]; acornPlan.allowed_turns = 5;
	smmIRWorkers["acorn"] = acornPlan;
	int [string] q; q["filler"] = 1; q["prio"] = 1;
	item [slot] qWorn;
	qWorn[$slot[weapon]] = $item[June cleaver];
	smmIRBaseballPlanQueueFor(q, qWorn, 8, 0);
	check(smmIRBaseballQueuePriority + smmIRBaseballQueueOther == 2, "with a free off-hand both the filler and the Peridot fight can recruit");
	qWorn[offhand] = $item[cursed magnifying glass];
	smmIRBaseballPlanQueueFor(q, qWorn, 8, 0);
	check(smmIRBaseballQueuePriority == 0 && smmIRBaseballQueueOther == 0, "a protected off-hand keeps every fight out of the recruitment queue");
	qWorn[offhand] = $item[none];
	qWorn[$slot[weapon]] = $item[25-meat staff];
	smmIRBaseballPlanQueueFor(q, qWorn, 8, 0);
	check(smmIRBaseballQueuePriority == 0 && smmIRBaseballQueueOther == 0, "a two-handed weapon keeps every fight out of the recruitment queue");
	qWorn[$slot[weapon]] = $item[June cleaver];
	int [string] acornQueue; acornQueue["acorn"] = 5; acornQueue["filler"] = 1;
	smmIRBaseballPlanQueueFor(acornQueue, qWorn, 8, 0);
	check(smmIRBaseballQueuePriority + smmIRBaseballQueueOther == 1, "acorn.block fights with the two-handed acorndion, so only the filler counts");
	qWorn[offhand] = $item[Baseball Diamond];
	smmIRBaseballPlanQueueFor(acornQueue, qWorn, 8, 0);
	check(smmIRBaseballQueuePriority + smmIRBaseballQueueOther == 1, "nor does acorn.block count when the Diamond is already worn");
	qWorn[offhand] = $item[none];
	check(smmBaseballShouldRecruitSlot(8, false, smmIRBaseballQueuePriority, 0),
		"affordable filler at 8/9 recruits to complete the 9-monster lineup instead of stalling");
	check(!smmIRBaseballHeadClaims(fillerWork, qWorn), "without a shrunken head nothing claims the off-hand first");
	check(!smmIRPeridotDispatch(prioPeridot), "logged-out Peridot dispatch refuses without mutating gear");

	// Multi-turn workers (farm, acorn.block, cupid.collect) re-evaluate per combat.
	SmmIRWork acornWork; acornWork.kind = "acorn.block"; acornWork.zone = $location[The Oasis]; acornWork.allowed_turns = 5;
	SmmIRWork cupidWork; cupidWork.kind = "cupid.collect"; cupidWork.zone = $location[The Oasis]; cupidWork.allowed_turns = 5;
	SmmIRWork multiFarm; multiFarm.kind = "farm"; multiFarm.zone = $location[The Oasis]; multiFarm.allowed_turns = 5;
	check(smmIRBaseballMultiTurn(multiFarm) && smmIRBaseballMultiTurn(acornWork) && smmIRBaseballMultiTurn(cupidWork),
		"farm, acorn.block, and cupid.collect are marked for per-combat re-evaluation");
	check(!smmIRBaseballMultiTurn(locket) && !smmIRBaseballMultiTurn(prioPeridot),
		"single-combat workers are not multi-turn");
	SmmIRWork singleFarm; singleFarm.kind = "farm"; singleFarm.zone = $location[The Oasis]; singleFarm.allowed_turns = 1;
	check(smmIRBaseballDisplacementLoss(multiFarm, $item[Mayor Ghost's sash]) == smmIRBaseballDisplacementLoss(singleFarm, $item[Mayor Ghost's sash]),
		"multi-turn farm displacement is priced per combat because each turn re-evaluates");
	// Simulate 2 consecutive turns of a multi-turn filler farm starting at 4/9 with 4 priority targets queued:
	// turn 1 recruits slot #5, turn 2 declines and unequips to protect slots #6-#9.
	check(smmBaseballShouldRecruitSlot(4, false, 4, 5), "multi-turn farm turn 1 recruits slot #5");
	check(!smmBaseballShouldRecruitSlot(5, false, 4, 4) && smmBaseballShouldUnequipForSkip(5, 0, true, false),
		"multi-turn farm turn 2 declines and unequips to protect reserved slots #6-#9");

	// Decrementing recruitment queue counts inside a multi-turn priority farm block
	// (e.g. 9-turn priority block starting at 0/9) recruits all 9 slots instead of 1.
	smmIRBaseballQueuePriority = 9;
	smmIRBaseballQueueOther = 0;
	int recruitedInBlock = 0;
	for turn from 1 to 9 {
		int otherRem = max(0, (smmIRBaseballQueuePriority + smmIRBaseballQueueOther) - 1);
		if (smmBaseballShouldRecruitSlot(recruitedInBlock, true, smmIRBaseballQueuePriority, otherRem))
			recruitedInBlock += 1;
		// Decrement priority bucket after each encounter (simulating smmIRBaseballConsumeTurn).
		smmIRBaseballQueuePriority = max(0, smmIRBaseballQueuePriority - 1);
	}
	check(recruitedInBlock == 9 && smmIRBaseballQueuePriority == 0,
		"decrementing queue counts per turn lets a 9-turn priority block recruit all 9 slots: got " + recruitedInBlock);
	// Also verify smmIRBaseballConsumeTurn directly decrements the non-priority bucket for a filler work.
	smmIRBaseballQueuePriority = 0;
	smmIRBaseballQueueOther = 3;
	smmIRBaseballConsumeTurn(fillerWork);
	check(smmIRBaseballQueueOther == 2, "smmIRBaseballConsumeTurn decrements remaining count after an encounter");

	// Sword of S Words replacement loot pricing for off-hand displacement:
	// item-drop loss uses swordTarget when eligible & kills < 100, while Meat loss stays on encountered foe.
	check(smmIRBaseballLootMonsterFor(bunny, $familiar[Sword of S Words], "locket", goat, 50) == goat,
		"Sword of S Words with < 100 kills resolves item-drop displacement against replacement target");
	check(smmIRBaseballLootMonsterFor(bunny, $familiar[Sword of S Words], "locket", goat, 100) == bunny,
		"Sword of S Words at 100 kills falls back to encountered monster");
	check(smmIRBaseballLootMonsterFor(bunny, $familiar[Sword of S Words], "sword.seed", goat, 10) == bunny,
		"sword.seed fight keeps encountered monster for loot");
	check(smmIRBaseballLootMonsterFor(bunny, $familiar[Robortender], "locket", goat, 10) == bunny,
		"non-Sword familiar keeps encountered monster for loot");
	check(smmIRBaseballLootMonsterFor($monster[Embering Hulk], $familiar[Sword of S Words], "locket", goat, 10) == $monster[Embering Hulk],
		"uncopyable monster is not replaced by Sword of S Words");
	// Verify displacement loss reflects replacement loot value when Sword is active.
	item itemDropOffhand = $item[none];
	foreach it in $items[] if (to_slot(it) == offhand && !smmBaseballProtectedOffhand(it)
		&& numeric_modifier(it, "Item Drop") > numeric_modifier($item[Baseball Diamond], "Item Drop")) {
		itemDropOffhand = it;
		break;
	}
	item [int] goatDrops;
	foreach i, d in item_drops_array(goat) if (d.rate > 0 && (d.type == "" || d.type == "n" || d.type == "f")) goatDrops[count(goatDrops)] = d.drop;
	if (itemDropOffhand != $item[none] && count(goatDrops) > 0) {
		item sampleDrop = goatDrops[0];
		float priorPrice = smmIRPrices[sampleDrop];
		smmIRPrices[sampleDrop] = 5000.0;
		try {
			SmmIRWork swordFight; swordFight.kind = "locket"; swordFight.foe = bunny; swordFight.companion = $familiar[Sword of S Words]; swordFight.allowed_turns = 1;
			float withSword = smmIRBaseballDisplacementLossFor(swordFight, itemDropOffhand, goat, 10);
			float noSword = smmIRBaseballDisplacementLossFor(swordFight, itemDropOffhand, goat, 100);
			check(withSword > noSword,
				"Sword replacement loot increases item-drop displacement loss over low-value encountered monster (" + withSword + " vs " + noSword + ")");
		} finally {
			if (priorPrice == 0) remove smmIRPrices[sampleDrop];
			else smmIRPrices[sampleDrop] = priorPrice;
		}
	}

	// Farm profitability guard after Baseball Diamond preparation:
	// baseline clears floor, Diamond-equipped loadout falls below floor -> fall back to baseline (not stop, not recruit).
	check(smmBaseballFarmTurnAction(true, 4400.0, 4800.0, 4550.0) == "baseline",
		"when Diamond displacement drops farm income below floor while baseline clears it, fall back to baseline");
	check(smmBaseballFarmTurnAction(true, 4700.0, 4800.0, 4550.0) == "recruited",
		"when Diamond-equipped farm income stays above floor, keep Baseball Diamond equipped");
	check(smmBaseballFarmTurnAction(true, 4400.0, 4500.0, 4550.0) == "stop",
		"when both Diamond-equipped and baseline farm income fall below floor, stop before spending a paid turn");
	check(smmBaseballFarmTurnAction(false, 4500.0, 4500.0, 4550.0) == "stop",
		"when not recruited and baseline is at/below floor, stop before spending a paid turn");
	check(smmBaseballFarmTurnAction(false, 4800.0, 4800.0, 4550.0) == "baseline",
		"when not recruited and baseline clears floor, continue with baseline");

	// Required off-hands; inventory selection and refresh never clobber smmIRInventory.
	SmmIRWork heartWork; heartWork.kind = "heart.lucky";
	check(smmIRBaseballRequiredOffhand(heartWork, worn) == $item[none], "work without a product requires no off-hand");
	heartWork.product = plainOffhand;
	check(smmIRBaseballRequiredOffhand(heartWork, worn) == plainOffhand, "a worn off-hand the work is about must stay on");
	check(smmIRBaseballRequiredOffhand(heartWork, qWorn) == $item[none], "an off-hand product that is not worn does not hold the slot");
	string priorInv = smmIRInventory;
	string priorBaseballInv = smmIRBaseballInventory;
	boolean priorRefreshed = smmIRBaseballLinkRefreshed;
	try {
		clear(smmIRActions); clear(smmIRWorkers);
		smmIRInventory = "sentinel-which-1-3";
		smmIRBaseballInventory = "";
		smmIRBaseballLinkRefreshed = false;
		// Primary inventory lacks [play ball]; refresh populates smmIRBaseballInventory without clobbering smmIRInventory.
		smmIRGenerateBaseballWithRefresh(1, 0, full9, true, invFixture);
		check(smmIRInventory == "sentinel-which-1-3",
			"inventory refresh never clobbers smmIRInventory");
		check(smmIRBaseballInventory == invFixture && smmIRBaseballLinkRefreshed,
			"inventory refresh caches refreshed equipment HTML in smmIRBaseballInventory and sets refresh flag");
		check((smmIRActions contains "2026-04.baseball") && smmIRActions["2026-04.baseball"].limit == 3,
			"refreshed equipment HTML enables scheduling all 3 daily innings");
		// Once refreshed, a second call reuses smmIRBaseballInventory without overwriting it.
		clear(smmIRActions); clear(smmIRWorkers);
		smmIRGenerateBaseballWithRefresh(1, 0, full9, true, "stale-empty");
		check(smmIRBaseballInventory == invFixture && (smmIRActions contains "2026-04.baseball"),
			"subsequent generation reuses cached smmIRBaseballInventory");
		// When primary smmIRInventory already contains [play ball], primary is selected with no refresh.
		smmIRInventory = invFixture;
		smmIRBaseballInventory = "";
		smmIRBaseballLinkRefreshed = false;
		check(smmIRBaseballSelectInventory(smmIRInventory, "") == invFixture,
			"primary smmIRInventory is selected directly when it already has the play ball link");
	} finally {
		smmIRInventory = priorInv;
		smmIRBaseballInventory = priorBaseballInv;
		smmIRBaseballLinkRefreshed = priorRefreshed;
	}
	clear(smmIRActions); clear(smmIRWorkers);

	if (failures == 0) print("PASS smmBaseballTest: " + checks + " checks");
	else print("FAILED smmBaseballTest: " + failures + " of " + checks);
}
