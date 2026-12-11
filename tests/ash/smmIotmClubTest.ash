import <smmIotmRoute.ash>

int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }

SmmIRClubValue makeAcrossRow() {
 SmmIRClubValue row;
 row.zone = $location[Noob Cave];
 row.carrier = $monster[fluffy bunny];
 row.target = $monster[fluffy bunny];
 row.horizon = 0;
 row.net = 500;
 row.mp = 0;
 row.measured = 1000;
 row.evidence = "complete offline fixture";
 row.context = "ctx-across";
 row.complete = true;
 row.choice_id = 1600;
 row.option_label = "Fight the fluffy bunny";
 return row;
}

void main() {
 // --- 1. Kind, skill, and counter mappings ---
 check(smmIRClubKind("across.barf") == "club.across"
     && smmIRClubKind("nextweek.barf") == "club.nextweek"
     && smmIRClubKind("backtime.barf") == "club.backtime"
     && smmIRClubKind("other.barf") == "",
     "club IDs map strictly to across, nextweek, and backtime kinds");
 check(smmIRClubSkill("club.across") == to_skill(7582)
     && smmIRClubSkill("club.nextweek") == to_skill(7583)
     && smmIRClubSkill("club.backtime") == to_skill(7584)
     && smmIRClubSkill("club.unknown") == $skill[none],
     "club kinds map to exact native skill IDs 7582-7584");
 check(smmIRClubCounter("club.across") == "_clubEmBattlefieldUsed"
     && smmIRClubCounter("club.nextweek") == "_clubEmNextWeekUsed"
     && smmIRClubCounter("club.backtime") == "_clubEmTimeUsed",
     "club kinds map to native daily counter preferences");

 // --- 2. Reject reasons & freshness validation ---
 SmmIRClubValue row = makeAcrossRow();
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == ""
     && smmIRClubFresh("club.across", row, "ctx-across", 1100, 30),
     "complete fresh Across row passes validation");
 check(smmIRClubRejectReason("club.other", row, "ctx-across", 1100, 30) == "unknown club kind",
     "unknown club kind is rejected with explicit reason");

 row.complete = false;
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "incomplete full-chain evidence",
     "incomplete club evidence is rejected");
 row.complete = true;

 row.zone = $location[none];
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "missing zone",
     "missing zone is rejected");
 row.zone = $location[Noob Cave];

 check(!$monster[Embering Hulk].copyable, "fixture monster Embering Hulk is noncopyable in native data");
 row.carrier = $monster[Embering Hulk]; // noncopyable
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "ineligible carrier",
     "uncopyable carrier is rejected");
 monster noInsta = $monster[none];
 foreach m in $monsters[] if (!m.boss && m.copyable && m.attributes.contains_text("NOINSTAKILL")) { noInsta = m; break; }
 check(noInsta != $monster[none], "native monster data includes a copyable non-boss NOINSTAKILL fixture");
 row.carrier = noInsta;
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "ineligible carrier",
     "NOINSTAKILL carrier is rejected");
 row.carrier = $monster[fluffy bunny];

 row.net = 0;
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "invalid net value",
     "zero net value is rejected");
 row.net = 2000000000.0;
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "invalid net value",
     "excessive net value above bound is rejected");
 row.net = 500;

 row.mp = -1;
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "negative mp",
     "negative MP forecast is rejected");
 row.mp = 0;

 check(smmIRClubRejectReason("club.across", row, "wrong-ctx", 1100, 30) == "context mismatch"
     && smmIRClubRejectReason("club.across", row, "", 1100, 30) == "context mismatch",
     "mismatched or empty context is rejected");
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1000 + 31 * 86400, 30) == "stale or undated evidence"
     && smmIRClubRejectReason("club.across", row, "ctx-across", 999, 30) == "stale or undated evidence"
     && smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 0) == "stale or undated evidence",
     "stale, future-dated, and zero-max-age evidence are rejected");

 // Across-specific menu guards
 row.horizon = 1;
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "across horizon must be zero",
     "Across rejects nonzero horizon");
 row.horizon = 0;

 row.choice_id = 1557;
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "invalid across choice id",
     "Across rejects colliding Peridot choice ID 1557");
 row.choice_id = 1562;
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "invalid across choice id",
     "Across rejects colliding Mobius choice ID 1562");
 row.choice_id = 1600;

 row.option_label = "Fight the spooky vampire";
 check(smmIRClubRejectReason("club.across", row, "ctx-across", 1100, 30) == "across option label does not name target",
     "Across rejects option_label that does not name the declared target before spending the skill");
 row.option_label = "Fight the fluffy bunny";

 // Across option matcher
 string [int] offered;
 offered[1] = "Fight the spooky vampire";
 offered[3] = "Fight the fluffy bunny";
 check(smmIRClubOption(offered, "Fight the fluffy bunny", $monster[fluffy bunny]) == 3,
     "Across option matcher selects shuffled option number matching exact label and target");
 offered[4] = "Fight the fluffy bunny";
 check(smmIRClubOption(offered, "Fight the fluffy bunny", $monster[fluffy bunny]) == 0,
     "Across option matcher refuses ambiguous duplicate labels");
 check(smmIRClubOption(offered, "", $monster[fluffy bunny]) == 0
     && smmIRClubOption(offered, "Fight the fluffy bunny", $monster[none]) == 0,
     "Across option matcher refuses empty label or none target");

 // Next Week & Back in Time bounds
 SmmIRClubValue nw = makeAcrossRow();
 nw.context = "ctx-nw";
 check(smmIRClubRejectReason("club.nextweek", nw, "ctx-nw", 1100, 30) == "unexpected across fields",
     "Next Week rejects leftover Across choice/target fields");
 nw.target = $monster[none]; nw.choice_id = 0; nw.option_label = "";
 nw.horizon = 7;
 check(smmIRClubRejectReason("club.nextweek", nw, "ctx-nw", 1100, 30) == "nextweek horizon out of bounds",
     "Next Week rejects horizon below 8");
 nw.horizon = 21;
 check(smmIRClubRejectReason("club.nextweek", nw, "ctx-nw", 1100, 30) == "nextweek horizon out of bounds",
     "Next Week rejects horizon above 20");
 nw.horizon = 8;
 check(smmIRClubFresh("club.nextweek", nw, "ctx-nw", 1100, 30),
     "Next Week accepts bounded 8-encounter horizon");
 nw.horizon = 20;
 check(smmIRClubFresh("club.nextweek", nw, "ctx-nw", 1100, 30),
     "Next Week accepts bounded 20-encounter horizon");

 SmmIRClubValue bt = makeAcrossRow();
 bt.target = $monster[none]; bt.choice_id = 0; bt.option_label = ""; bt.horizon = 1; bt.context = "ctx-bt";
 check(smmIRClubRejectReason("club.backtime", bt, "ctx-bt", 1100, 30) == "backtime horizon must be zero",
     "Back in Time rejects nonzero horizon");
 bt.horizon = 0;
 check(smmIRClubFresh("club.backtime", bt, "ctx-bt", 1100, 30),
     "Back in Time accepts zero-horizon complete forecast");

 // --- 3. Offline full-chain valuation calibration helper ---
 SmmIRClubChain chain;
 chain.complete = true;
 chain.gross_reward = 10000;
 chain.displaced_native = 1200;
 chain.paid_turns = 1;
 chain.turn_value = 4500;
 chain.combat_cost = 50;
 chain.block_mp = 20;
 chain.mp_value = 1;
 chain.gear_displacement = 230;
 chain.followup_delta = 0;
 SmmIRClubQuote qAcross = smmIRClubEvaluateChain("club.across", 0, chain);
 check(qAcross.valid && qAcross.total_cost == 6000.0 && qAcross.net == 4000.0,
     "Across full-chain quote subtracts displaced native loot, turn/combat cost, MP, and gear displacement");

 chain.complete = false;
 SmmIRClubQuote qIncomplete = smmIRClubEvaluateChain("club.across", 0, chain);
 check(!qIncomplete.valid && qIncomplete.reason == "incomplete full-chain inputs",
     "incomplete full-chain inputs refuse to produce a valid forecast");
 chain.complete = true;

 // Next Week: must include all horizon+1 paid turns and any negative follow-up delta
 SmmIRClubChain nwChain;
 nwChain.complete = true;
 nwChain.gross_reward = 60000;
 nwChain.displaced_native = 500;
 nwChain.paid_turns = 9; // 1 carrier + 8 landing turns
 nwChain.turn_value = 4500;
 nwChain.combat_cost = 50;
 nwChain.block_mp = 50;
 nwChain.mp_value = 1;
 nwChain.gear_displacement = 500;
 nwChain.followup_delta = -2000;
 SmmIRClubQuote qNW = smmIRClubEvaluateChain("club.nextweek", 8, nwChain);
 check(qNW.valid && qNW.total_cost == 42000.0 && qNW.net == 16000.0,
     "Next Week full-chain quote includes all horizon+1 turns and negative follow-up delta");

 nwChain.paid_turns = 8; // undercounted!
 check(!smmIRClubEvaluateChain("club.nextweek", 8, nwChain).valid,
     "Next Week refuses undercounted paid turns (< horizon + 1)");

 // Back in Time: zero paid turns, zero followup_delta, subtracts destroyed native loot
 SmmIRClubChain btChain;
 btChain.complete = true;
 btChain.gross_reward = 4500;
 btChain.displaced_native = 1500;
 btChain.paid_turns = 0;
 btChain.turn_value = 4500;
 btChain.combat_cost = 50;
 btChain.block_mp = 0;
 btChain.mp_value = 1;
 btChain.gear_displacement = 200;
 btChain.followup_delta = 0;
 SmmIRClubQuote qBT = smmIRClubEvaluateChain("club.backtime", 0, btChain);
 check(qBT.valid && qBT.total_cost == 1750.0 && qBT.net == 2750.0,
     "Back in Time full-chain quote subtracts destroyed native loot, carrier combat cost, and gear displacement with zero paid turns");

 SmmIRClubChain btCombatLoss;
 btCombatLoss.complete = true;
 btCombatLoss.gross_reward = 100;
 btCombatLoss.combat_cost = 150;
 SmmIRClubQuote qBTCombatLoss = smmIRClubEvaluateChain("club.backtime", 0, btCombatLoss);
 check(!qBTCombatLoss.valid && qBTCombatLoss.total_cost == 150.0 && qBTCombatLoss.net == -50.0
     && qBTCombatLoss.reason == "non-positive marginal net",
     "Back in Time counts carrier combat cost even when paid_turns is zero");

 btChain.paid_turns = 1;
 check(!smmIRClubEvaluateChain("club.backtime", 0, btChain).valid,
     "Back in Time rejects nonzero paid turns");
 btChain.paid_turns = 0; btChain.followup_delta = 500;
 check(!smmIRClubEvaluateChain("club.backtime", 0, btChain).valid,
     "Back in Time rejects invented follow-up income");
 btChain.followup_delta = 0; btChain.displaced_native = 5000;
 SmmIRClubQuote qNeg = smmIRClubEvaluateChain("club.backtime", 0, btChain);
 check(!qNeg.valid && qNeg.reason == "non-positive marginal net" && qNeg.net < 0,
     "non-positive full-chain net value is rejected");

 // --- 4. Candidate selector (smmIRClubBest) ---
 SmmIRClubValue [string] table;
 string [string] ctxs;
 int nowRef = 1000 + 40 * 86400;
 SmmIRClubValue staleHigh = makeAcrossRow(); staleHigh.net = 99999; staleHigh.measured = 100; staleHigh.context = "c1";
 table["across.stale"] = staleHigh; ctxs["across.stale"] = "c1";
 SmmIRClubValue validLow = makeAcrossRow(); validLow.net = 1200; validLow.measured = nowRef - 100; validLow.context = "c2";
 table["across.valid"] = validLow; ctxs["across.valid"] = "c2";
 SmmIRClubValue validHigh = bt; validHigh.net = 2800; validHigh.measured = nowRef - 100; validHigh.context = "c3";
 table["backtime.valid"] = validHigh; ctxs["backtime.valid"] = "c3";
 check(smmIRClubBest(table, ctxs, nowRef + 35 * 86400, 30) == "",
     "selector returns empty when all candidates are stale");
 check(smmIRClubBest(table, ctxs, nowRef, 30) == "backtime.valid",
     "selector ignores higher-net stale/invalid rows and picks highest valid net");
 staleHigh.measured = nowRef - 100; staleHigh.complete = false; table["across.stale"] = staleHigh;
 check(smmIRClubBest(table, ctxs, nowRef, 30) == "backtime.valid",
     "selector ignores incomplete high-net rows");

 // --- 5. Logged-out readiness, dispatch, and combat-prefix refusal ---
 check(!smmIRClubReady("club.across", row) && !smmIRClubReady("club.nextweek", nw) && !smmIRClubReady("club.backtime", bt),
     "all three club workers refuse readiness while logged out");
 SmmIRWork cw; cw.kind = "club.across"; cw.counter = "across.valid"; cw.zone = row.zone; cw.foe = row.carrier; cw.cast = to_skill(7582); cw.allowed_turns = 1;
 check(!smmIRClubDispatch(cw), "Across dispatch refuses cleanly while logged out");
 cw.kind = "club.nextweek"; cw.counter = "nextweek.valid"; cw.cast = to_skill(7583); cw.option = 8; cw.allowed_turns = 9;
 check(!smmIRClubDispatch(cw), "Next Week dispatch refuses cleanly while logged out");
 cw.kind = "club.backtime"; cw.counter = "backtime.valid"; cw.cast = to_skill(7584); cw.option = 0; cw.allowed_turns = 0;
 check(!smmIRClubDispatch(cw), "Back in Time dispatch refuses cleanly while logged out");
 check(smmIRCombatPrefix($monster[fluffy bunny]) == "",
     "combat prefix refuses outside an active route epoch");

 // --- 6. Skeleton of Crimbo Past worker guards ---
 check(smmIRBoneValue() == 0,
     "Skeleton knucklebone valuation is bounded at 0 when logged out with no unbought shop prices");
 SmmIRWork boneWork; boneWork.kind = "bones.buy"; boneWork.product = $item[Smoking Pope]; boneWork.counter = "_crimboPastSmokingPope";
 check(!smmIRDispatch(boneWork),
     "Skeleton bones.buy dispatch refuses cleanly while logged out");

 // --- 7. Meat Shield Maiden worker guards ---
 check(smmIRBlessingEffect("Physical") == $effect[Blessing of the Wind Shield]
     && smmIRBlessingEffect("Hot") == $effect[Blessing of the Heat Shield]
     && smmIRBlessingEffect("Cold") == $effect[Blessing of the Riot Shield]
     && smmIRBlessingEffect("Spooky") == $effect[Blessing of the Mental Shield]
     && smmIRBlessingEffect("Stench") == $effect[Blessing of the Privacy Shield]
     && smmIRBlessingEffect("Sleaze") == $effect[Blessing of the Tax Shield]
     && smmIRBlessingEffect("Unknown") == $effect[none],
     "Maiden blessing types map to all six exact native shield effects");

 monster safePhys = $monster[none];
 monster bossMob = $monster[none];
 monster poisonMob = $monster[none];
 foreach m in $monsters[] {
  if (safePhys == $monster[none] && !m.boss && m.base_attack > 0 && m.poison == $effect[none] && smmIRBlessingType(m) == "Physical") safePhys = m;
  if (bossMob == $monster[none] && m.boss && m.base_attack > 0) bossMob = m;
  if (poisonMob == $monster[none] && !m.boss && m.base_attack > 0 && m.poison != $effect[none]) poisonMob = m;
  if (safePhys != $monster[none] && bossMob != $monster[none] && poisonMob != $monster[none]) break;
 }
 check(safePhys != $monster[none], "native monster data includes a safe Physical Maiden fixture");
 int safeHp = 4 * safePhys.base_attack + 200;
 check(smmIRMaidenSafe(safePhys, safePhys.base_attack, safeHp)
     && !smmIRMaidenSafe(safePhys, safePhys.base_attack, safePhys.base_attack),
     "Maiden safety check enforces >4x attack + 100 HP survival margin");
 check(bossMob != $monster[none], "native monster data includes a boss Maiden fixture");
 check(!smmIRMaidenSafe(bossMob, bossMob.base_attack, 1000000),
     "Maiden safety check excludes boss monsters regardless of HP");
 check(poisonMob != $monster[none], "native monster data includes a poisonous Maiden fixture");
 check(!smmIRMaidenSafe(poisonMob, poisonMob.base_attack, 1000000),
     "Maiden safety check excludes poisonous monsters");
 check(!smmIRMaidenSafe($monster[none], 10, 100000),
     "Maiden safety check rejects $monster[none]");
 check(smmIRMaidenPrefix($monster[fluffy bunny]) == "",
     "Maiden combat prefix refuses when Maiden is not active");

 SmmIRWork maidenWork; maidenWork.kind = "extra.maiden"; maidenWork.companion = $familiar[Meat Shield Maiden];
 maidenWork.foe = $monster[fluffy bunny]; maidenWork.counter = "Physical"; maidenWork.choice_id = 1463;
 check(!smmIRExtraDispatch(maidenWork),
     "Maiden blessing dispatch refuses cleanly while logged out");
 SmmIRWork maidenSong; maidenSong.kind = "extra.maiden.song"; maidenSong.cast = to_skill(7598);
 check(!smmIRExtraDispatch(maidenSong),
     "Maiden song dispatch refuses cleanly while logged out");

 if (failures == 0) print("PASS smmIotmClubTest: " + checks + " checks");
 else print("FAILED smmIotmClubTest: " + failures + " of " + checks);
}
