import <smmDailyTasks.ash>
int checks;
int failures;
int casts;
int gain;
boolean skillOk;
skill lastHealer;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
boolean healFixture(skill healer) {
 casts += 1; lastHealer = healer;
 if (!skillOk) return false;
 smmDTestHealingState.mp -= healer == $skill[Cannelloni Cocoon] ? smmDTestHealingState.cocoonCost : healer == $skill[Lasagna Bandages] ? smmDTestHealingState.bandagesCost : smmDTestHealingState.walrusCost;
 smmDTestHealingState.hp += gain;
 return true;
}
void fresh(int hp, int mp) {
 clear(smmDTestProps); smmDSet("smm.daily.active", smmDEpoch());
 smmDTestHealAction = "healFixture";
 smmDTestHealingState.hp = hp; smmDTestHealingState.mp = mp;
 smmDTestHealingState.cocoon = true; smmDTestHealingState.cocoonCost = 20;
 smmDTestHealingState.walrus = true; smmDTestHealingState.walrusCost = 10;
 smmDTestHealingState.bandages = false;
 casts = 0; gain = 1000; skillOk = true; lastHealer = $skill[none];
}
void main() {
 smmDTestMode = true;
 fresh(500, 1000);
 check(smmDHealToTarget(25000) && casts == 25 && smmDTestHealingState.hp == 25500, "high-HP outfit can require more than eight successful Cocoons");
 check(smmDTestHealingState.mp == 500, "only the confirmed healing casts consume the available MP");
 fresh(8000, 500);
 check(smmDHealToTarget(24000) && casts == 16, "retry finishes the remaining healing without lowering the requested target");
 fresh(0, 240);
 smmDTestHealingState.walrus = false;
 check(!smmDHealToTarget(20000) && casts == 12 && smmDTestHealingState.mp == 0, "MP bounds healing without an arbitrary cast limit or sourcing more MP");
 fresh(1000, 0);
 check(smmDHealToTarget(1000) && casts == 0, "already-ready HP does not require MP or another cast");
 fresh(999, 100); gain = 10;
 smmDTestHealingState.bandages = true; smmDTestHealingState.bandagesCost = 6;
 check(smmDHealToTarget(1000) && casts == 1 && lastHealer == $skill[Lasagna Bandages] && smmDTestHealingState.mp == 94, "use one cheaper bandage for a small deficit");
 fresh(0, 100); gain = 0;
 check(!smmDHealToTarget(1000) && casts == 1, "successful command with no HP gain stops immediately");
 fresh(0, 100); skillOk = false;
 check(!smmDHealToTarget(1000) && casts == 1, "failed cast is not retried automatically");
 fresh(0, 100); smmDTestHealingState.cocoon = false; gain = 40;
 check(smmDHealToTarget(150) && casts == 4 && lastHealer == $skill[Tongue of the Walrus], "known affordable Walrus heals can reach the target");
 fresh(0, 10); gain = 40;
 check(smmDHealToTarget(40) && casts == 1 && lastHealer == $skill[Tongue of the Walrus], "unaffordable Cocoon permits an affordable known healer");
 fresh(0, 100); smmDTestHealingState.cocoon = false; smmDTestHealingState.walrus = false;
 check(!smmDHealToTarget(1000) && casts == 0, "unknown healing skills cannot be cast");
 fresh(0, 0); smmDTestHealingState.cocoonCost = 0;
 check(smmDHealToTarget(9000) && casts == 9, "zero-cost healing remains bounded by strict HP progress");
 fresh(0, 0); smmDTestHealingState.cocoonCost = 0; gain = 0;
 check(!smmDHealToTarget(9000) && casts == 1, "zero-cost no-progress casts cannot loop forever");
 fresh(0, 100); smmDTestHealingState.cocoonCost = -1; smmDTestHealingState.walrus = false;
 check(!smmDHealToTarget(1000) && casts == 0, "invalid healing cost does not authorize a cast");
 // #378: owned MP for a sober heal includes what burnMP holds; capped at max MP
 check(smmDHealMPTarget(700, 0, 64827) == 700 && smmDHealMPTarget(700, 300, 64827) == 1000, "heal MP target adds MP held for others");
 check(smmDHealMPTarget(70000, 0, 64827) == 64827 && smmDHealMPTarget(-5, 0, 100) == 0, "heal MP target capped at max MP, never negative");
 // #378: a heal-short mark set during the interrupted task fails it for today; not before it began, not a critical task
 check(smmDHealShortFails("1200|The Daily Dungeon|62925|40966|1", 1190, false), "heal-short mark inside the task fails it");
 check(!smmDHealShortFails("1180|The Daily Dungeon|62925|40966|1", 1190, false), "a mark from before the task began is ignored");
 check(!smmDHealShortFails("1200|x|1|1|1", 1190, true) && !smmDHealShortFails("", 1190, false), "critical tasks and no mark keep the old behaviour");
 if (failures == 0) print("PASS smmDailyHealingTest: " + checks + " checks");
 else print("FAILED smmDailyHealingTest: " + failures + " of " + checks);
}
