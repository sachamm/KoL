import <smmYeti.ash>

int checks;
int failures;

void check(boolean ok, string why) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL: " + why);
	}
}

SmmYetiState baseState() {
	SmmYetiState s;
	s.owned = true;
	s.enabled = true;
	s.xp = 0;
	s.reserve = 400;
	s.spendableXp = 0;
	s.adventuresUsed = false;
	s.activeMode = "";
	s.lookingCoolTurns = 0;
	s.adventuresRemaining = 100;
	s.turnValue = 4500.0;
	s.drinkExtraAdv = 30.0; // 135,000 Meat gross -> 337.5 Meat/fxp
	s.lookingCoolMeatPerTurn = 250.0; // 25,000 Meat gross -> 111.11 Meat/fxp

	s.mayamOwned = true;
	s.mayamFurReady = true;
	s.mayamFurOppCost = 0.0;

	s.aprilingHelmetOwned = true;
	s.piccoloOwned = false;
	s.aprilingInstrumentsUsed = 1;
	s.piccoloUsesUsed = 0;
	s.piccoloSlotOppCost = 20000.0; // 166.67 Meat/fxp for 120 fxp
	s.piccoloPlayOppCost = 0.0;

	s.heartstoneWearable = true;
	s.heartstonePalsUnlocked = true;
	s.heartstonePalsSpendable = 5;
	s.bestPalsTurns = 0;
	s.heartstonePalsMpCost = 25;
	s.availableMp = 500;
	s.mpValue = 1.0;

	s.compatibleFreeFights = 30;
	s.freeFightBaseFxp = 2;
	s.freeFightDisplacedMeat = 900.0; // with BUDS (3 fxp/fight) -> 300 Meat/fxp < 337.5
	return s;
}

void main() {
	if (my_id() > 0) abort("smmYetiTest must run logged out.");
	// 1. Initial climb from 0 XP: picks cheapest net-positive sources in order and holds (no Looking Cool bleed).
	SmmYetiState s1 = baseState();
	SmmYetiPlan p1 = smmYetiPlan(s1);
	check(p1.mode == "climb" && !p1.admitAdventures && !p1.admitEffect,
		"initial climb from 0 XP enters climb mode without prematurely admitting adventures or Looking Cool");
	check(p1.targetXp == 800 && p1.deficit == 800, "initial climb targets 800 XP (400 cost + 400 reserve)");
	check(count(p1.picked) == 4 && p1.picked[0].id == "mayam.fur" && p1.picked[1].id == "apriling.piccolo"
		&& p1.picked[2].id == "heartstone.buds" && p1.picked[3].id == "free.fights",
		"initial climb picks sources in cheapest cost/fxp order: mayam.fur, apriling.piccolo, heartstone.buds, free.fights");
	check(p1.picked[1].needAcquire && p1.picked[1].units == 3 && p1.picked[1].fxp == 120,
		"unowned piccolo is acquired for all 3 plays (+120 fxp) when slot opp cost beats marginal fxp value");
	check(p1.picked[2].fxp == 25 && p1.picked[3].units == 25 && p1.picked[3].fxp == 50,
		"Heartstone BUDS adds +25 fxp across 25 boosted fights without bundling net-negative unboosted fights");
	check(p1.plannedFxp == 295 && p1.netValue > 0.0, "initial climb totals +295 fxp with positive net value");

	// 1b. budsReady with 50 compatible free fights still caps at 25 boosted fights when unboosted fights are net-negative.
	SmmYetiState s1b = baseState();
	s1b.compatibleFreeFights = 50; // unboosted 900/2 = 450 >= 337.5 (net-negative), boosted 900/3 = 300 < 337.5
	SmmYetiPlan p1b = smmYetiPlan(s1b);
	check(p1b.mode == "climb" && count(p1b.picked) == 4 && p1b.picked[2].id == "heartstone.buds"
		&& p1b.picked[2].fxp == 25 && p1b.picked[3].units == 25 && p1b.picked[3].fxp == 50 && p1b.plannedFxp == 295,
		"budsReady caps at 25 boosted fights even with 50 compatible free fights when unboosted fights are net-negative");

	// 1c. Active Best Pals splits boosted (<= bestPalsTurns) and unboosted fights accurately.
	SmmYetiState s1c = baseState();
	s1c.xp = 710;
	s1c.spendableXp = 710; // deficit = 90
	s1c.mayamOwned = false;
	s1c.aprilingHelmetOwned = false;
	s1c.bestPalsTurns = 5;
	s1c.compatibleFreeFights = 30;
	s1c.freeFightBaseFxp = 2;
	s1c.freeFightDisplacedMeat = 900.0; // boosted 300 < 337.5, unboosted 450 >= 337.5
	SmmYetiPlan p1c = smmYetiPlan(s1c);
	check(p1c.mode == "climb" && count(p1c.picked) == 1 && p1c.picked[0].id == "free.fights"
		&& p1c.picked[0].units == 5 && p1c.picked[0].fxp == 15,
		"active Best Pals (5 turns) takes only the 5 boosted fights (+15 fxp) when unboosted fights are net-negative");
	s1c.freeFightDisplacedMeat = 500.0; // boosted 166.7 < 337.5, unboosted 250 < 337.5
	SmmYetiPlan p1d = smmYetiPlan(s1c);
	check(p1d.mode == "climb" && count(p1d.picked) == 1 && p1d.picked[0].id == "free.fights"
		&& p1d.picked[0].units == 30 && p1d.picked[0].fxp == 65,
		"active Best Pals (5 turns) counts 5*3 + 25*2 = 65 fxp across 30 fights instead of overstating 30*3 = 90");

	// 2. Sustaining 400 fxp/day reaches 800 XP and admits adventures.
	SmmYetiState s2 = baseState();
	s2.xp = 400;
	s2.spendableXp = 400;
	s2.compatibleFreeFights = 60;
	s2.freeFightBaseFxp = 3; // 4 fxp/fight with BUDS (first 25 = 100 fxp), 3 fxp/fight after (27 fights = 81 fxp)
	SmmYetiPlan p2 = smmYetiPlan(s2);
	check(p2.mode == "adventures" && p2.admitAdventures && !p2.admitEffect,
		"sustaining 400 fxp/day from 400 XP admits adventures once projected XP reaches 800");
	check(p2.plannedFxp == 401 && p2.netValue > 0.0,
		"sustain plan supplies 100 (mayam) + 120 (piccolo) + 25 (buds) + 156 (52 free fights) = 401 fxp");

	// 3. Cheapest-source selection: owned piccolo (0/fxp) beats costly Mayam fur (50/fxp) and stops once deficit is met.
	SmmYetiState s3 = baseState();
	s3.xp = 720;
	s3.spendableXp = 720;
	s3.mayamFurOppCost = 5000.0; // 50 Meat/fxp
	s3.piccoloOwned = true;
	s3.piccoloPlayOppCost = 0.0; // 0 Meat/fxp
	SmmYetiPlan p3 = smmYetiPlan(s3);
	check(p3.mode == "adventures" && p3.admitAdventures, "720 XP + 2 owned piccolo plays reaches 800 XP and admits adventures");
	check(count(p3.picked) == 1 && p3.picked[0].id == "apriling.piccolo" && p3.picked[0].units == 2 && p3.picked[0].fxp == 80,
		"owned piccolo (0/fxp) beats Mayam fur (50/fxp) and only uses the 2 plays needed for the 80 fxp deficit");
	check(p3.skipped["mayam.fur"] == "deficit already covered by cheaper sources",
		"more expensive Mayam fur is skipped once cheaper source covers the deficit");
	check(p3.skipped["free.fights"] == "deficit already covered by 0-turn sources",
		"combat sources are skipped when 0-turn sources already cover the deficit");

	// 4. Opportunity-cost rejection: overpriced free fights and overpriced piccolo slot are skipped.
	SmmYetiState s4 = baseState();
	s4.xp = 400;
	s4.spendableXp = 400;
	s4.piccoloSlotOppCost = 50000.0; // 416.7/fxp > 337.5
	s4.freeFightDisplacedMeat = 2000.0; // 666.7/fxp > 337.5
	SmmYetiPlan p4 = smmYetiPlan(s4);
	check(p4.mode == "climb" && count(p4.picked) == 1 && p4.picked[0].id == "mayam.fur",
		"overpriced piccolo slot and free fights are skipped while cheap Mayam fur is still selected");
	check(p4.skipped["apriling.piccolo"] == "opportunity cost exceeds marginal fxp value",
		"overpriced piccolo records opportunity-cost skip reason");
	check(p4.skipped["free.fights"] == "opportunity cost exceeds marginal fxp value",
		"overpriced free fights record opportunity-cost skip reason");

	// 5. Reserve compliance (smm.IR.yetiXpReserve > 400).
	SmmYetiState s5 = baseState();
	s5.xp = 900;
	s5.spendableXp = 900;
	s5.reserve = 600; // target 1000
	s5.mayamOwned = false;
	s5.aprilingHelmetOwned = false;
	s5.compatibleFreeFights = 0;
	SmmYetiPlan p5 = smmYetiPlan(s5);
	check(p5.mode == "skip" && !p5.admitAdventures && p5.targetXp == 1000 && p5.deficit == 100,
		"explicit reserve of 600 requires 1000 XP for adventures and refuses at 900 XP");
	s5.xp = 1000;
	s5.spendableXp = 1000;
	SmmYetiPlan p5b = smmYetiPlan(s5);
	check(p5b.mode == "adventures" && p5b.admitAdventures && p5b.deficit == 0,
		"1000 XP meets explicit 600 reserve + 400 cost and admits adventures immediately");

	// 6. Planner reservation compliance on yeti.xp, mayam.fur, and heart.pals.
	SmmYetiState s6 = baseState();
	s6.xp = 800;
	s6.spendableXp = 700; // 100 yeti.xp reserved by another planner owner
	s6.mayamFurReady = false; // mayam.fur reserved by another planner owner
	s6.heartstonePalsSpendable = 0; // heart.pals reserved by another planner owner
	s6.aprilingHelmetOwned = false;
	s6.freeFightBaseFxp = 4; // 900/4 = 225 < 337.5, so free fights without BUDS still net-positive
	SmmYetiPlan p6 = smmYetiPlan(s6);
	check(p6.deficit == 100 && p6.skipped["mayam.fur"].contains_text("reserved in planner"),
		"yeti.xp and mayam.fur planner reservations are respected");
	check(p6.skipped["heartstone.buds"].contains_text("reserved in planner"),
		"heart.pals planner reservation skips Heartstone: BUDS");
	check(count(p6.picked) == 1 && p6.picked[0].id == "free.fights" && p6.picked[0].units == 25 && p6.admitAdventures,
		"with mayam.fur and heart.pals reserved, Yeti uses 25 unboosted free fights (+100 fxp) to cover the 100 fxp gap");

	// 7. Holding during climb vs Looking Cool fallback.
	SmmYetiState s7 = baseState();
	s7.xp = 650;
	s7.spendableXp = 650;
	s7.mayamOwned = false;
	s7.aprilingHelmetOwned = false;
	s7.compatibleFreeFights = 0;
	SmmYetiPlan p7 = smmYetiPlan(s7);
	check(p7.mode == "skip" && !p7.admitAdventures && !p7.admitEffect,
		"at 650 XP with adventures still eligible and no sources left today, holds XP instead of bleeding 225 on Looking Cool");

	// 7b. Post-doubling Looking Cool is surplus-only (225 + 400 + reserve = 1025) when booze doubling beats Looking Cool per fxp.
	s7.adventuresUsed = true;
	SmmYetiPlan p7bSkip = smmYetiPlan(s7);
	check(p7bSkip.mode == "skip" && !p7bSkip.admitAdventures && !p7bSkip.admitEffect && p7bSkip.targetXp == 1025,
		"after doubling booze today, 650 XP is preserved for next-day doubling rather than spent on Looking Cool");

	// 7b2. Starting at 825 XP post-doubling with unused Mayam fur and Apriling piccolo does not spend daily supply or drain XP on Looking Cool.
	SmmYetiState s7b2 = baseState();
	s7b2.xp = 825;
	s7b2.spendableXp = 825;
	s7b2.adventuresUsed = true;
	SmmYetiPlan p7b2 = smmYetiPlan(s7b2);
	check(p7b2.mode == "skip" && !p7b2.admitEffect && count(p7b2.picked) == 0 && p7b2.targetXp == 1025,
		"post-doubling at 825 XP with unused Mayam fur and Apriling piccolo skips Looking Cool and spends no daily supply");

	// 7b3. Post-doubling at 1025 XP (true surplus above 400 + reserve) admits Looking Cool without spending daily supply.
	s7b2.xp = 1025;
	s7b2.spendableXp = 1025;
	SmmYetiPlan p7b3 = smmYetiPlan(s7b2);
	check(p7b3.mode == "effect" && !p7b3.admitAdventures && p7b3.admitEffect && count(p7b3.picked) == 0 && p7b3.targetXp == 1025,
		"post-doubling at 1025 XP admits Looking Cool from true surplus while keeping 800 XP for next-day doubling");

	// 7c. Looking Cool fallback when no sober drink exists in diet.
	s7.adventuresUsed = false;
	s7.drinkExtraAdv = 0.0;
	SmmYetiPlan p7c = smmYetiPlan(s7);
	check(p7c.mode == "effect" && !p7c.admitAdventures && p7c.admitEffect,
		"falls back to Looking Cool when diet has no eligible sober drink");

	// 7d. Looking Cool beats tiny drink (2 adv -> 22.5/fxp < 111.1/fxp).
	s7.drinkExtraAdv = 2.0;
	SmmYetiPlan p7d = smmYetiPlan(s7);
	check(p7d.mode == "effect" && p7d.admitEffect,
		"prefers Looking Cool when doubling a small drink has lower value per fxp");

	// 7e. Looking Cool refuses overpriced unowned piccolo (166.7/fxp > 111.1/fxp) when no sober drink exists.
	SmmYetiState s7e = baseState();
	s7e.xp = 500;
	s7e.spendableXp = 500;
	s7e.drinkExtraAdv = 0.0;
	s7e.mayamOwned = false;
	s7e.compatibleFreeFights = 0;
	SmmYetiPlan p7e = smmYetiPlan(s7e);
	check(p7e.mode == "skip" && !p7e.admitEffect && p7e.skipped["apriling.piccolo"] == "opportunity cost exceeds marginal fxp value",
		"Looking Cool does not pay 20k Apriling slot opportunity cost (166.7/fxp > 111.1/fxp)");

	// 7f. Looking Cool incremental duration valuation: existing duration covering remaining adventures yields 0 value.
	check(smmYetiEffectValue(49, 25, 250.0) == 0.0,
		"Looking Cool with 49 turns left and only 25 adventures remaining has zero incremental value");
	check(smmYetiEffectValue(40, 100, 250.0) == 15000.0,
		"Looking Cool with 40 turns left and 100 adventures remaining values only the 60 uncovered adventures");
	SmmYetiState s7f = baseState();
	s7f.xp = 625;
	s7f.spendableXp = 625;
	s7f.adventuresUsed = true;
	s7f.lookingCoolTurns = 49;
	s7f.adventuresRemaining = 25;
	SmmYetiPlan p7f = smmYetiPlan(s7f);
	check(p7f.mode == "skip" && !p7f.admitEffect,
		"planner skips Looking Cool when existing duration already covers all remaining adventures");

	// 7g. Tiny combat deficit: unboosted free fight beats BUDS when both take 1 fight and BUDS adds MP cost.
	SmmYetiState s7g = baseState();
	s7g.xp = 798;
	s7g.spendableXp = 798;
	s7g.mayamOwned = false;
	s7g.aprilingHelmetOwned = false;
	s7g.freeFightBaseFxp = 2;
	s7g.freeFightDisplacedMeat = 500.0; // 250/fxp < 337.5
	SmmYetiPlan p7g = smmYetiPlan(s7g);
	check(p7g.mode == "adventures" && count(p7g.picked) == 1 && p7g.picked[0].id == "free.fights"
		&& p7g.skipped["heartstone.buds"] == "unboosted free fights cover deficit at lower cost",
		"skips Heartstone: BUDS when unboosted free fights satisfy the same deficit at lower total cost");

	// 8. Mayam symbol availability helper (regression test for $strings[...] key iteration and planner holds).
	SmmRPResource [string] mayamPools;
	foreach sym in $strings[fur,meat,wall,yam4] mayamPools["mayam." + sym] = new SmmRPResource("Mayam " + sym, 1, true, "");
	SmmRPReservation [int] noHolds;
	check(smmYetiMayamFurReady("", mayamPools, noHolds, "yeti.test"),
		"Mayam fur helper returns true when fur, meat, wall, and yam4 are unused and unreserved");
	check(!smmYetiMayamFurReady("yam1,fur,clock", mayamPools, noHolds, "yeti.test"),
		"Mayam fur helper returns false when fur is already used");
	SmmRPReservation [int] otherHold;
	otherHold[0] = new SmmRPReservation("mayam.yam4", "other.task", 1);
	check(!smmYetiMayamFurReady("", mayamPools, otherHold, "yeti.test"),
		"Mayam fur helper respects another owner's planner reservation on yam4");
	SmmRPReservation [int] ownHold;
	ownHold[0] = new SmmRPReservation("mayam.fur", "yeti.test", 1);
	check(smmYetiMayamFurReady("", mayamPools, ownHold, "yeti.test"),
		"Mayam fur helper allows the owner's own planner reservation");

	// 9. Guard conditions and logged-out safety.
	SmmYetiState s8 = baseState();
	s8.enabled = false;
	check(smmYetiPlan(s8).mode == "skip", "disabled Yeti (smm.IR.yeti=false) skips");
	s8.enabled = true;
	s8.owned = false;
	check(smmYetiPlan(s8).mode == "skip", "unowned Yeti skips");
	s8.owned = true;
	s8.activeMode = "adventures";
	check(smmYetiPlan(s8).mode == "skip", "already-prepared Yeti skips");
	check(my_id() < 1 && !smmYetiWantsAprilingPiccolo() && !smmYetiWantsMayamFur() && smmYetiSupply(30.0).mode == "skip",
		"logged-out live wrappers refuse cleanly without acting");

	if (failures == 0) print("PASS smmYetiTest: " + checks + " checks");
	else print("FAILED smmYetiTest: " + failures + " of " + checks);
}
