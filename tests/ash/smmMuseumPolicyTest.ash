// The Museum protection arithmetic (#466): first-place and top-ten targets from
// synthetic rankings, and the kept, missing and surplus copies that decide what
// the diet, the Crimbo store and the route may spend. Logged out; the Display
// Case and held counts come from smmMuseumTestMode, never from the game.
import <smmMuseumPolicy.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }
void same(float got, float want, string why) { check(got - want < 0.001 && want - got < 0.001, why + ": got " + got + ", expected " + want); }
void goalIs(SmmMuseumGoal g, int first, int minimum, int tenth, string why) {
 check(g.known && g.first == first && g.first_minimum == minimum && g.tenth == tenth,
  why + ": got known=" + g.known + " first=" + g.first + " min=" + g.first_minimum + " tenth=" + g.tenth
  + ", expected " + first + "/" + minimum + "/" + tenth);
}

// #609: the workshed plan's do-not-buy list is paused by default. Each row is
// "<item ID>:<how the item's name begins>" (KoLmafia adds a trademark sign to
// the three pills, and the jabanero gum has a tilde).
int listedDefaults(string level, string rows) {
 int n;
 foreach i, row in split_string(rows, "\\|") {
  int colon = row.index_of(":");
  int id = row.substring(0, colon).to_int();
  string want = row.substring(colon + 1);
  item it = id.to_item();
  check(it.name.index_of(want) == 0, "item " + id + " is " + want + ", got " + it);
  check(it.tradeable && is_displayable(it), want + " can be bought and displayed, so the pause matters");
  check(smmMuseumPauseDefault(id) == level && smmMuseumPause(it) == level, want + " is paused at " + level + " with no setting, got '" + smmMuseumPause(it) + "'");
  smmMuseumTestPause[id] = "off";
  check(smmMuseumPause(it) == "", want + ": off lifts the default");
  smmMuseumTestPause[id] = level == "buy" ? "top10" : "buy";
  check(smmMuseumPause(it) == smmMuseumTestPause[id], want + ": a stored level replaces the default");
  remove smmMuseumTestPause[id];
  n += 1;
 }
 return n;
}

// #599: F7's keep-or-sell test, for section 7's pause table only.
void testKeepOrSell() {
 smmMuseumTestMode = true;
 clear(smmMuseumTestPause); clear(smmMuseumTestSettings);
 // The table names the items it means.
 string [int] names = { 11101: "groveling gravel", 11107: "whet stone", 11104: "milestone", 11102: "fruity pebble", 11105: "bolder boulder", 11108: "hard rock",
  11103: "lodestone", 11106: "molehill mountain", 11109: "strange stalagmite", 9183: "cornucopia", 9187: "cashew", 9175: "thanksgiving turkey", 10490: "mushroom slab",
  9807: "Unspeakachu", 9808: "Stooper", 9812: "Mu", 9809: "Disgeist", 9810: "Bowlet", 9811: "Cornbeefadon", 9761: "Pok", 10488: "colossal free-range mushroom",
  9814: "Egnaro berry", 12333: "statuary chunk", 12332: "black rose pentacle", 10498: "pristine piranha seed", 12331: "black thorn key", 12327: "pressed black garden rose",
  9162: "mini-marshmallow dispenser", 9163: "glass casserole dish", 9164: "stuffing fluffer", 9165: "can opener", 9166: "turkey blaster", 9167: "glass pie plate",
  9168: "potato masher", 9169: "gravy boat", 10487: "immense free-range mushroom" };
 foreach id, name in names check(id.to_item().name.index_of(name) == 0 && (kSmmKeepSellItems contains id), "item " + id + " is " + name + " and in the table");
 check(count(names) == count(kSmmKeepSellItems), "and the table holds nothing else");
 foreach id, row in kSmmKeepSellItems check((row == "hold") == !id.to_item().tradeable, "only the untradeable item is held: " + id);

 item gravel = $item[groveling gravel]; item stooper = $item[Stooper]; item masher = $item[potato masher]; item immense = $item[immense free-range mushroom];
 item seed = $item[pristine piranha seed]; item can = to_item(kSmmKeepSellFertilizer); item tooth = $item[seal tooth];
 SmmMuseumGoal goal; goal.known = true; goal.first = 200; goal.first_minimum = 190; goal.tenth = 20; goal.keep = 200;
 foreach i, it in item [int] { 0: gravel, 1: stooper, 2: masher, 3: immense, 4: seed, 5: can, 6: tooth, 7: $item[cashew], 8: $item[black rose pentacle] } {
  smmMuseumGoals[it] = goal; smmMuseumKeeps[it] = 0; smmMuseumTestDisplay[it] = 5; smmMuseumTestHeld[it] = 50;
 }

 // Off: every item behaves as today.
 check(smmMuseumPause(gravel) == "" && smmMuseumPauseTarget(gravel, goal) == 200 && smmMuseumPause(stooper) == "", "the test is off until smm.IR.keepOrSell is set");
 smmMuseumTestSettings["smm.IR.keepOrSell"] = "true";
 // An item outside the table behaves as today.
 check(smmMuseumPause(tooth) == "" && smmMuseumPauseTarget(tooth, goal) == 200 && smmMuseumMissing(tooth, goal) == 145, "an item outside the table keeps today's rule");

 // Gravel: the top ten is kept at any price, first place is for sale.
 check(smmMuseumPauseTarget(gravel, goal) == 20 && smmMuseumMissing(gravel, goal) == 0 && !smmMuseumPauseHolds(gravel, goal), "keep stops at the top ten; the rest may be listed");
 check(!smmMuseumPauseBlocksBuy(smmMuseumPause(gravel)), "and the portfolio may buy the top-ten gap");
 smmMuseumTestHeld[gravel] = 4;
 check(smmMuseumNeedsCopy(gravel) && smmMuseumMissing(gravel, goal) == 11, "a copy the kept step still needs is wanted");
 smmMuseumTestHeld[gravel] = 50;
 same(smmMuseumInput(gravel, 35, 10, 100), 350, "copies past the kept step cost their sale value");
 same(smmMuseumInput(gravel, 36, 10, 100), 450, "the kept ones cost their replacement");
 smmMuseumTestSettings["smm.IR.keepSell.11101.ten"] = "sell:0:20261225:sell";
 check(smmMuseumPauseTarget(gravel, goal) == 20, "no stored result changes a top ten kept at any price");
 smmMuseumTestDisplay[gravel] = 20;
 check(smmMuseumPause(gravel) == kSmmPauseSell && smmMuseumPauseTarget(gravel, goal) == 20 && !smmMuseumNeedsCopy(gravel) && smmMuseumProgress(gravel, 1) == 0, "past the top ten nothing more is deposited or wanted");
 smmMuseumTestSettings["smm.IR.keepSell.11101.first"] = "keep:0:20261225:keep";
 check(smmMuseumPause(gravel) == "" && smmMuseumPauseTarget(gravel, goal) == 200, "first place kept: deposits go on to first place and no further");

 // Stooper: sell. Never deposited, whatever was held for it.
 check(smmMuseumPause(stooper) == kSmmPauseSell && smmMuseumPauseTarget(stooper, goal) == 5, "a sell item is not deposited");
 check(smmMuseumDepositAmountFrom(50, 0, 5, smmMuseumPauseTarget(stooper, goal)) == 0 && smmMuseumHeldFrom(50, 50, true, smmMuseumPauseTarget(stooper, goal), 5, false) == 0, "and a hold set before is dropped, so it can be listed");
 check(!smmMuseumPauseHolds(stooper, goal) && smmMuseumMissing(stooper, goal) == 0, "it may be listed and lacks no copy");
 smmMuseumTestSettings["smm.IR.keepSell.9808.ten"] = "keep:0:20261225:keep";
 check(smmMuseumPauseTarget(stooper, goal) == 20, "once the test answers keep, it is deposited to the top ten");
 // An item no question names starts as sell.
 check(smmMuseumPause(seed) == kSmmPauseSell && smmMuseumPause($item[black rose pentacle]) == kSmmPauseSell, "unnamed items start as sell, a default top10 pause included");
 smmMuseumTestPause[seed.to_int()] = "top10";
 check(smmMuseumPause(seed) == "top10", "a pause set by hand wins");
 smmMuseumTestPause[seed.to_int()] = kSmmPauseKeepTen;
 check(smmMuseumPauseBlocksBuy(smmMuseumPause(seed)) && smmMuseumPauseTarget(seed, goal) == 5, "a test level typed as a pause is an unknown value");
 // Cashew: paused until the owned ones are spent, then the test.
 check(smmMuseumPause($item[cashew]) == "all" && smmMuseumPause($item[mushroom slab]) == "all", "cashews and slabs wait for their other use");
 smmMuseumTestPause[9187] = "off";
 check(smmMuseumPauseTarget($item[cashew], goal) == 20, "off hands the cashew to the test");
 // A shop place: filled from owned copies, once they reach it; never listed or bought.
 check(smmMuseumPause(masher) == kSmmPauseShop && smmMuseumPauseTarget(masher, goal) == 20 && smmMuseumPauseHolds(masher, goal) && smmMuseumPauseBlocksBuy(smmMuseumPause(masher)),
  "an approved shop item is deposited, not listed, and not bought");
 smmMuseumTestHeld[masher] = 14;
 check(smmMuseumPauseTarget(masher, goal) == 5, "owned copies one short of the place stay loose");
 // Immense mushrooms: untradeable, kept for breakdowns past the top ten.
 check(smmMuseumPauseTarget(immense, goal) == 20 && smmMuseumPause(immense) == "top10", "no immense mushroom goes past the top ten");
 // Fertilizer in use on the grass: neither listed nor deposited nor bought, whatever the settings say.
 check(smmMuseumPause(can) == kSmmPauseSell, "fertilizer is for sale while it is not used");
 smmMuseumTestSettings["smm.IR.museumSpend.9761"] = "true";
 foreach i, pause in string [int] { 0: "", 1: "off", 2: "top10", 3: "buy" } foreach on in $booleans[true, false] {
  smmMuseumTestPause[9761] = pause; smmMuseumTestSettings["smm.IR.keepOrSell"] = on.to_string();
  check(smmMuseumPauseTarget(can, goal) == 5 && smmMuseumPauseHolds(can, goal) && smmMuseumPauseBlocksBuy(smmMuseumPause(can)), "fertilizer in use, pause '" + pause + "', test " + on + ": left alone");
 }
 remove smmMuseumTestPause[9761]; smmMuseumTestSettings["smm.IR.keepOrSell"] = "true";
 smmMuseumTestSettings["smm.IR.gardenGrassStop"] = "true";
 check(smmMuseumPause(can) == kSmmPauseSell, "stopped: for sale again");

 // The test: half the steady c*, three buying days in a row.
 check(smmKeepSellResult(10, 4350, 87000) == "keep" && smmKeepSellResult(10, 4351, 87000) == "sell", "a step is kept while it costs at most half the steady c*");
 check(smmKeepSellResult(3000000, 2000, 87000) == "sell" && smmKeepSellResult(10, 0, 87000) == "" && smmKeepSellResult(10, 5, 0) == "", "a huge step sells; no price or no steady c* gives no result");
 string s = smmKeepSellNext("sell", "", 20270101, "keep");
 check(smmKeepSellAnswerFrom("sell", s) == "sell", "one buying day changes no answer");
 foreach i in $ints[1, 2, 3] s = smmKeepSellNext("sell", s, 20270101, "keep");
 check(smmKeepSellAnswerFrom("sell", s) == "sell", "nor do more passes the same day: " + s);
 s = smmKeepSellNext("sell", s, 20270105, "keep");
 string broken = smmKeepSellNext("sell", s, 20270106, "sell");
 s = smmKeepSellNext("sell", s, 20270106, "keep");
 check(smmKeepSellAnswerFrom("sell", s) == "keep", "the third buying day in a row does: " + s);
 check(smmKeepSellAnswerFrom("sell", smmKeepSellNext("sell", smmKeepSellNext("sell", broken, 20270107, "keep"), 20270108, "keep")) == "sell", "a day with the old result starts the count again");
 s = smmKeepSellNext("sell", s, 20270107, "sell");
 check(smmKeepSellAnswerFrom("sell", s) == "keep" && smmKeepSellNext("sell", s, 20270101, "keep") == s, "one dear day does not undo it, and an older day is ignored");
 check(smmKeepSellAnswerFrom("sell", smmKeepSellNext("sell", smmKeepSellNext("sell", smmKeepSellNext("sell", smmKeepSellNext("sell", "", 1, "keep"), 2, "keep"), 3, ""), 4, "keep")) == "sell", "a day without a result breaks the row");
 string unpriced = smmKeepSellNext("sell", s, 20270108, "");
 check(smmKeepSellAnswerFrom("sell", unpriced) == "keep" && smmKeepSellNext("sell", unpriced, 20270107, "sell") == unpriced, "a day without a price keeps a changed answer and its date");
 check(smmKeepSellAnswerFrom("sell", smmKeepSellNext("sell", smmKeepSellNext("sell", unpriced, 20270109, "sell"), 20270110, "sell")) == "keep", "and the row toward sell starts again after it");
 check(smmKeepSellAnswerFrom("keep", "nonsense") == "keep" && smmKeepSellAnswerFrom("sell", "keep:x:1:keep") == "sell", "a damaged record falls back to the starting answer");

 foreach i, it in item [int] { 0: gravel, 1: stooper, 2: masher, 3: immense, 4: seed, 5: can, 6: tooth, 7: $item[cashew], 8: $item[black rose pentacle] } {
  remove smmMuseumGoals[it]; remove smmMuseumKeeps[it];
 }
 clear(smmMuseumTestPause); clear(smmMuseumTestSettings); clear(smmMuseumTestDisplay); clear(smmMuseumTestHeld);
 smmMuseumTestMode = false;
}

void testWorkshedDefaults() {
 smmMuseumTestMode = true;
 int buy = listedDefaults("buy",
   "12398:steak Tartarus|12399:Sheolive bread|12400:Discuit|"
   +  "12401:Hades Bee's Knees|12402:Manhabbadon|12403:Vesperebus|12404:Hellish gimp mask|12405:Hellish harness|"
   +  "12406:Hellish chaps|12407:Hellish face-knife|12408:Hellish pocketwatch|12409:Hellish poppet|"
   +  "12410:Hellish swizzle stick|12411:Hellish bib|12412:Hellish belt|12413:Hellish lip coil|3698:velcro ore|"
   +  "1675:cardboard ore|641:toast|787:bottle of rum|328:bottle of whiskey|238:bottle of vodka|"
   +  "1004:bottle of tequila|300:jaba|4341:BitterSweetTarts|1161:pile of candy|"
   +  "297:tamarind-flavored chewing gum|5455:green gummi ingot|5456:yellow gummi ingot|1344:Gummi-Gnauga|"
   +  "5454:red gummi ingot|4340:Piddles|2307:lavender candy heart|912:pixellated candy heart|4192:sugar shard|"
   +  "4342:Polka Pop|2305:pink candy heart|2309:green candy heart|2304:white candy heart|"
   +  "2308:yellow candy heart|2306:orange candy heart|905:Yummy Tummy bean|1163:marzipan skull|911:Senior Mints|"
   +  "2088:Daffy Taffy|908:Cold Hots candy|907:Mr. Mediocrebar|906:Rock Pops");
 // #613: visit goods that fail both milestones are not deposited either
 int sell = listedDefaults("sell", "10824:Doc's Fortifying Wine|10825:Doc's Smartifying Wine|10826:Doc's Limbering Wine|11695:packaged luxury garment");
 check(smmMuseumPauseBlocksBuy("sell") && smmMuseumPauseStopsDeposits("sell") && smmMuseumPauseHoldsFrom("sell", 0, 5) && smmMuseumPauseTargetFrom("sell", 20, 5, 3) == 3,
  "sell buys nothing and deposits nothing");
 int top = listedDefaults("top10",
   "10829:Extrovermectin|10828:Homebodyl|10831:Fleshazole|10827:Doc's Medical-Grade Wine|"
   +  "10838:Doc's Special Reserve Wine|10820:bowl of prescription candy|10833:anti-freeze cream|"
   +  "10832:anti-burn cream|10835:anti-odor cream|10837:anti-pain cream|237:bottle of gin|1005:boxed wine|"
   +  "3451:cotton candy smidgen|3455:cotton candy bale|3450:cotton candy pinch|1346:Sugar Cog|"
   +  "1767:pack of chewing gum|4152:Elvish delight|5476:gummi salamander|"
   +  "298:lime-and-chile-flavored chewing gum");
 check(buy == 48 && sell == 4 && top == 20, "the list has 48 buy, 4 sell and 20 top10 items, got " + buy + ", " + sell + " and " + top);
 // #596: the drops of the rose maze's monsters (garden plan, section 7).
 int rose = listedDefaults("all", "12331:black thorn key|12333:statuary chunk") + listedDefaults("top10", "12332:black rose pentacle");
 // #599: garden goods with another use before the case.
 int garden = listedDefaults("all", "9187:cashew|10490:mushroom slab");
 // #515, #705: guard tower drops are held for inventory, not cased.
 int tower = listedDefaults("all", "12529:demonhorn cap|12534:double-ended trumpet|12535:d3-99");
 // #703 / #824: Dec 23-26 Crimbo items paused in full (12532 demon cuticle unpaused #824 so it deposits into DC).
 check(smmMuseumPauseDefault(12532) == "", "demon cuticle (12532) is unpaused by default (#824)");
 string [int] dec23Names = { 12522: "infernal shaker", 12520: "encoded tattoo" };
 int dec23 = 0;
 foreach id, wantName in dec23Names {
  check(smmMuseumPauseDefault(id) == "all", "item " + id + " (" + wantName + ") defaults to pause all");
  item it = id.to_item();
  if (it != $item[none]) {
   check(it.name == wantName, "item " + id + " is " + wantName + ", got " + it.name);
   check(smmMuseumPause(it) == "all", it + " is paused at all with no setting");
   smmMuseumTestPause[id] = "off";
   check(smmMuseumPause(it) == "", it + ": off lifts the default");
   remove smmMuseumTestPause[id];
  }
  dec23 += 1;
 }
 check(count(kSmmMuseumPauseDefaults) == buy + sell + top + rose + garden + tower + dec23 + 1, "nothing but the lists and the Apron meal kit is paused by default, got " + count(kSmmMuseumPauseDefaults));
 // #824: expiring items (quest, Lasts Until Rollover, perishable) are excluded from Museum consideration.
 string [int] noAttrs;
 string [int] perishableAttrs = { 0: "perishable" };
 check(smmMuseumItemExpiringFrom(true, false, noAttrs), "quest flag marks item expiring");
 check(smmMuseumItemExpiringFrom(false, true, noAttrs), "Lasts Until Rollover marks item expiring");
 check(smmMuseumItemExpiringFrom(false, false, perishableAttrs), "perishable attribute marks item expiring");
 check(!smmMuseumItemExpiringFrom(false, false, noAttrs), "ordinary permanent item is not expiring");
 check(smmMuseumDisplayable($item[seal tooth]), "seal tooth is permanent and displayable");
 check(!smmMuseumDisplayable($item[none]), "$item[none] is not displayable");
 item rolloverExpiring = "burning paper hat".to_item();
 if (rolloverExpiring != $item[none]) check(smmMuseumItemExpiring(rolloverExpiring) && !smmMuseumDisplayable(rolloverExpiring), "Lasts Until Rollover item excluded from Museum: " + rolloverExpiring);
 item perishableCrimbo = to_item(12465);
 if (perishableCrimbo != $item[none]) check(smmMuseumItemExpiring(perishableCrimbo) && !smmMuseumDisplayable(perishableCrimbo), "perishable Crimbo item 12465 excluded from Museum: " + perishableCrimbo);
 item sweater = "eye-crossing Crimbo sweater".to_item();
 if (sweater != $item[none]) check(smmMuseumItemExpiring(sweater) && !smmMuseumDisplayable(sweater), "perishable eye-crossing Crimbo sweater excluded from Museum");
 item cuticle = to_item(12532);
 if (cuticle != $item[none]) check(!smmMuseumItemExpiring(cuticle) && smmMuseumDisplayable(cuticle), "demon cuticle (12532) is permanent and Museum-displayable");
 check(smmMuseumPauseDefault(kSmmMuseumApronKit) == "buy", "the Apron meal kit keeps its own default");
 // What section 6.2 leaves to the spending step.
 foreach it in $items[Breathitin, groggles, tankard of spiced Goldschlepper, star pop, vinyl ore, chili powder cutlass, frozen tofu pop, anti-creep cream,
  diabolic pizza cube, chrome ore, linoleum ore, asbestos ore, teflon ore, styrofoam ore, bubblewrap ore, anchor bomb, anti-goosebump cream,
  cotton candy skoshe, cotton candy plug, cotton candy cone, cotton candy pillow, candy brain, Bit O' Ectoplasm]
  check(smmMuseumPause(it) == "", it + " needs no block");
 // A default works like a setting: the held gin fills the top ten and stops there.
 item gin = $item[bottle of gin];
 SmmMuseumGoal goal; goal.known = true; goal.first = 1336518; goal.first_minimum = 1336508; goal.tenth = 19670; goal.keep = 1336518;
 smmMuseumGoals[gin] = goal; smmMuseumKeeps[gin] = 1;
 smmMuseumTestDisplay[gin] = 0; smmMuseumTestHeld[gin] = 34361;
 check(smmMuseumPauseTarget(gin, goal) == 19670 && !smmMuseumNeedsCopy(gin), "gin: the case may take the top ten, and the stock covers it");
 smmMuseumTestDisplay[gin] = 19670; smmMuseumTestHeld[gin] = 14691;
 check(smmMuseumPauseHolds(gin, goal) && smmMuseumDepositAmountFrom(14691, 1, 19670, smmMuseumPauseTarget(gin, goal)) == 0, "gin: at the top ten nothing more goes in");
 remove smmMuseumGoals[gin]; remove smmMuseumKeeps[gin];
 clear(smmMuseumTestDisplay); clear(smmMuseumTestHeld);
 smmMuseumTestMode = false;
}

void main() {
 testWorkshedDefaults();
 testKeepOrSell();
 // ---- smmMuseumBounds: pure, from the ranking list alone
 int [int, string] full; // eleven others, player absent
 full[1, "Alpha"] = 500; full[2, "Bravo"] = 400; full[3, "Charlie"] = 300; full[4, "Delta"] = 250;
 full[5, "Echo"] = 200; full[6, "Foxtrot"] = 150; full[7, "Golf"] = 100; full[8, "Hotel"] = 80;
 full[9, "India"] = 60; full[10, "Juliet"] = 40; full[11, "Kilo"] = 20;
 goalIs(smmMuseumBounds(full, "Tquilla", 11), 511, 501, 41, "player absent: first beats the strongest by the buffer, tenth beats the tenth-strongest by one");
 goalIs(smmMuseumBounds(full, "Tquilla", 1), 501, 501, 41, "a buffer of one makes first exactly the strongest plus one");
 goalIs(smmMuseumBounds(full, "Tquilla", 0), 501, 501, 41, "a buffer below one still needs one more than the strongest");
 goalIs(smmMuseumBounds(full, "Tquilla", -5), 501, 501, 41, "a negative buffer is treated as one");

 int [int, string] mine; // player first, ten others
 mine[1, "TQUILLA"] = 900; mine[2, "Bravo"] = 400; mine[3, "Charlie"] = 300; mine[4, "Delta"] = 250;
 mine[5, "Echo"] = 200; mine[6, "Foxtrot"] = 150; mine[7, "Golf"] = 100; mine[8, "Hotel"] = 80;
 mine[9, "India"] = 60; mine[10, "Juliet"] = 40; mine[11, "Kilo"] = 20;
 goalIs(smmMuseumBounds(mine, "tquilla", 11), 411, 401, 21, "our own entry (any case) is not a rival: targets come from the others");

 int [int, string] few; // fewer than ten others
 few[1, "Alpha"] = 30; few[2, "Bravo"] = 20; few[3, "Charlie"] = 10;
 goalIs(smmMuseumBounds(few, "Tquilla", 11), 41, 31, 1, "with fewer than ten others one copy reaches the top ten");

 int [int, string] tied;
 tied[1, "Alpha"] = 50; tied[1, "Bravo"] = 50; tied[3, "Charlie"] = 10;
 goalIs(smmMuseumBounds(tied, "Tquilla", 11), 61, 51, 1, "a tie at the top counts its amount once");

 int [int, string] onlyMe;
 onlyMe[1, "Tquilla"] = 7;
 goalIs(smmMuseumBounds(onlyMe, "Tquilla", 11), 11, 1, 1, "alone on the list: the buffer alone is the first-place target");

 int [int, string] empty;
 check(!smmMuseumBounds(empty, "Tquilla", 11).known, "no ranking: the goal is unknown, not zero");
 int [int, string] gap;
 gap[1, "Alpha"] = 50; gap[3, "Bravo"] = 10;
 check(!smmMuseumBounds(gap, "Tquilla", 11).known, "a malformed ranking (rank gap) is unknown");

 // KoLUtils computes the same first-place target for the reserve guards.
 int margin = smmMuseumFirstMargin();
 check(smmMuseumFirstTarget(full) == smmMuseumBounds(full, my_name(), margin).first,
  "smmMuseumFirstTarget (museumSafe* guards) and smmMuseumBounds agree on first place");
 check(smmMuseumFirstTarget(empty) == -1, "KoLUtils reports no ranking as -1");
 check(smmMuseumScarceTarget(11, 10) == 17, "scarce items keep first place plus 50% (1.5 x 11)");
 check(smmMuseumScarceTarget(100, 10) == 100, "the scarce target is never below the buffered first-place target");
 check(smmMuseumScarceTarget(-1, 10) == -1, "no target stays no target for scarce items");

 // ---- smmMuseumRankValue: explicit weight, then c*/2, then the turn value
 same(smmMuseumRankValue("500", "3000", 4500), 500, "an explicit rank value wins");
 same(smmMuseumRankValue("-5", "3000", 4500), 0, "a negative explicit rank value is zero");
 same(smmMuseumRankValue("", "3000", 4500), 1500, "a recorded place price gives half a point per milestone");
 same(smmMuseumRankValue("", "0", 4500), 4500, "a zero place price falls back to the turn value");
 same(smmMuseumRankValue("", "abc", 4500), 4500, "a malformed place price falls back to the turn value");
 same(smmMuseumRankValue("", "", -10), 0, "a negative turn value is zero");

 // ---- the stock-dependent functions, on fixed counts
 smmMuseumTestMode = true;
 item it = $item[seal tooth];
 check(is_displayable(it), "fixture item is displayable");
 SmmMuseumGoal goal; goal.known = true; goal.first = 20; goal.first_minimum = 15; goal.tenth = 5; goal.keep = 20;
 smmMuseumGoals[it] = goal;
 smmMuseumKeeps[it] = 2; // operating reserve, never counted as collection stock

 smmMuseumTestDisplay[it] = 3; smmMuseumTestHeld[it] = 6;
 check(smmMuseumStock(it) == 4, "stock is held copies less the operating reserve");
 check(smmMuseumMissing(it, goal) == 13, "missing = first - displayed - stock (20 - 3 - 4)");
 smmMuseumTestHeld[it] = 1;
 check(smmMuseumStock(it) == 0 && smmMuseumMissing(it, goal) == 17, "held copies under the reserve are not stock");
 smmMuseumTestDisplay[it] = 25;
 check(smmMuseumMissing(it, goal) == 0, "above first place nothing is missing");
 SmmMuseumGoal unknown;
 check(smmMuseumMissing(it, unknown) == 0, "an unknown goal reports nothing missing (the caller keeps every copy)");

 // smmMuseumMoney: copies the case still needs are worth at least their replacement
 smmMuseumTestDisplay[it] = 3; smmMuseumTestHeld[it] = 6; // missing 13
 same(smmMuseumMoney(it, 5, 10, 100), 500, "all five gains fill the case: replacement value");
 same(smmMuseumMoney(it, 15, 10, 100), 13 * 100 + 2 * 10, "beyond the gap, gains are worth their sale");
 same(smmMuseumMoney(it, 5, 10, 0), 50, "no replacement price: sale value");
 same(smmMuseumMoney(it, 0, 10, 100), 0, "no quantity, no value");

 // smmMuseumInput: spending copies costs their replacement unless they are surplus
 smmMuseumTestDisplay[it] = 18; smmMuseumTestHeld[it] = 12; // stock 10, total 28, surplus 8 over max(first, keep)=20
 same(smmMuseumInput(it, 5, 10, 100), 50, "surplus copies cost only their sale value");
 same(smmMuseumInput(it, 8, 10, 100), 80, "exactly the surplus still costs only sale value");
 same(smmMuseumInput(it, 10, 10, 100), 8 * 10 + 2 * 100, "the ninth and tenth copies cut into the case: replacement value");
 same(smmMuseumInput(it, 10, 10, 0), 1000000000.0, "a needed copy with no replacement price is priceless");
 goal.keep = 25; smmMuseumGoals[it] = goal; // a scarce item keeps more than first place
 same(smmMuseumInput(it, 5, 10, 100), 3 * 10 + 2 * 100, "the scarce keep, not first place, bounds the surplus");
 goal.keep = 20; smmMuseumGoals[it] = goal;
 smmMuseumTestDisplay[it] = 3; smmMuseumTestHeld[it] = 6;
 same(smmMuseumInput(it, 1, 10, 100), 100, "below first place every copy costs its replacement");
 smmMuseumGoals[it] = unknown;
 same(smmMuseumInput(it, 3, 10, 100), 300, "an unknown goal has no surplus");
 smmMuseumGoals[it] = goal;

 // smmMuseumProgress: Meat for rank progress toward the next milestone
 string savedRankValue = get_property("smm.IR.museumRankValue");
 set_property("smm.IR.museumRankValue", "30000"); // pinned, so the ambient profile cannot change rv
 float rv = smmMuseumRankValue();
 check(rv > 0, "a rank is worth some Meat, so the progress checks below are not 0 == 0");
 smmMuseumTestDisplay[it] = 2; smmMuseumTestHeld[it] = 2; // stock 0, total 2, below the top ten (5)
 same(smmMuseumProgress(it, 1), rv / 3, "one of the three copies to the top ten");
 same(smmMuseumProgress(it, 10), rv, "progress past the milestone is capped at one milestone");
 smmMuseumTestDisplay[it] = 8; // total 8: next milestone is first-place minimum (15)
 same(smmMuseumProgress(it, 1), rv / 7, "one of the seven copies to first place");
 smmMuseumTestDisplay[it] = 15;
 same(smmMuseumProgress(it, 1), 0, "at first place minimum there is no more rank progress");
 same(smmMuseumProgress(it, 0), 0, "no quantity, no progress");
 smmMuseumGoals[it] = unknown;
 smmMuseumTestDisplay[it] = 2;
 same(smmMuseumProgress(it, 1), 0, "an unknown goal prices no progress");
 set_property("smm.IR.museumRankValue", savedRankValue);
 smmMuseumGoals[it] = goal;

 // smmMuseumMilestone: the next target from the Display Case count
 smmMuseumTestDisplay[it] = 2; check(smmMuseumMilestone(it) == 5, "below the top ten the milestone is the tenth place");
 smmMuseumTestDisplay[it] = 8; check(smmMuseumMilestone(it) == 15, "in the top ten the milestone is first place");
 smmMuseumTestDisplay[it] = 16; check(smmMuseumMilestone(it) == 20, "at first place the milestone is the buffered target");

 // smmMuseumSpareCopies: no ranking, no spare copies
 item unranked = $item[helmet turtle];
 smmMuseumGoals[unranked] = unknown;
 check(smmMuseumSpareCopies(unranked) == 0, "an item with no ranking has no spare copies");

 // ---- #590: the per-item pause (smm.IR.museumPause.<item ID>), levels all / top10 / buy
 check(smmMuseumPauseTargetFrom("", 20, 5, 3) == 20 && smmMuseumPauseTargetFrom("buy", 20, 5, 3) == 20, "no pause, or buy, deposits toward first place");
 check(smmMuseumPauseTargetFrom("all", 20, 5, 3) == 3 && smmMuseumPauseTargetFrom("bye", 20, 5, 3) == 3, "all, or a typo, keeps the case where it is");
 check(smmMuseumPauseTargetFrom("top10", 20, 5, 3) == 5 && smmMuseumPauseTargetFrom("top10", 4, 5, 3) == 4, "top10 stops at the top ten, never past first place");
 check(smmMuseumPauseTargetFrom("all", 20, 5, 25) == 20, "the target is never above first place");
 check(!smmMuseumPauseHoldsFrom("", 3, 5) && !smmMuseumPauseHoldsFrom("buy", 30, 5), "buy and no pause never stop deposits or listings");
 check(smmMuseumPauseHoldsFrom("all", 0, 5) && smmMuseumPauseHoldsFrom("bye", 0, 5), "all holds from the start");
 check(!smmMuseumPauseHoldsFrom("top10", 4, 5) && smmMuseumPauseHoldsFrom("top10", 5, 5), "top10 holds once the case holds the top ten");
 check(smmMuseumPauseBlocksBuy("buy") && smmMuseumPauseBlocksBuy("bye") && !smmMuseumPauseBlocksBuy("all") && !smmMuseumPauseBlocksBuy("top10") && !smmMuseumPauseBlocksBuy(""),
  "only buy (or a typo) stops every smmSpend purchase");
 check(smmMuseumDepositAmountFrom(6, 2, 3, 20) == 4 && smmMuseumDepositAmountFrom(30, 2, 3, 20) == 17, "deposits: inventory above the keep, up to the target");
 check(smmMuseumDepositAmountFrom(6, 2, 3, 3) == 0 && smmMuseumDepositAmountFrom(6, 2, 7, 5) == 0, "nothing at or past the target");
 check(smmMuseumHeldFrom(6, 4, true, 20, 3, false) == 4 && smmMuseumHeldFrom(2, 4, false, 0, 0, false) == 2, "a hold is the recorded copies, at most the inventory");
 check(smmMuseumHeldFrom(6, 4, true, 3, 3, false) == 0 && smmMuseumHeldFrom(6, 4, true, 5, 3, false) == 2, "a ranked hold is cut to what the pause's target still needs");
 check(smmMuseumHeldFrom(6, 4, false, 0, 0, true) == 0, "an unranked item paused in full drops a hold made before the pause");

 // A fully paused item with stock and an open gap: no deposit, no hold, no need, no progress.
 set_property("smm.IR.museumRankValue", "30000");
 smmMuseumTestDisplay[it] = 3; smmMuseumTestHeld[it] = 6; // stock 4, 13 missing for first place
 check(smmMuseumMissing(it, goal) == 13 && smmMuseumNeedsCopy(it) && smmMuseumProgress(it, 1) > 0, "unpaused: the gap is open and a copy is progress");
 smmMuseumTestPause[it.to_int()] = "all";
 check(smmMuseumPauseTarget(it, goal) == 3, "all: the case may not grow");
 check(smmMuseumDepositAmountFrom(6, smmMuseumKeep(it), smmMuseumDisplay(it), smmMuseumPauseTarget(it, goal)) == 0, "all: no copy is deposited");
 check(smmMuseumStock(it) == 4 && smmMuseumMissing(it, goal) == 13, "all: owned copies still count as stock");
 check(!smmMuseumNeedsCopy(it) && smmMuseumProgress(it, 1) == 0, "all: the route neither needs nor values a copy for the case");
 // smm.IR.museumSell (KoLUtils' sale override, which lets a paused item be
 // listed) never lifts the pause: no deposit path reads it. Settings do not
 // exist logged out, so this is checked in the source.
 string policySrc = file_to_buffer("scripts/smmMuseumPolicy.ash").to_string();
 check(policySrc.length() > 0 && !policySrc.contains_text("museumSell"), "the deposit target does not read smm.IR.museumSell");
 check(smmMuseumPauseHolds(it, goal), "all: the pause holds, whatever the sale override says");

 // top10: deposits stop at the top ten.
 smmMuseumTestPause[it.to_int()] = "top10";
 smmMuseumTestDisplay[it] = 2; smmMuseumTestHeld[it] = 2;
 check(smmMuseumPauseTarget(it, goal) == 5 && smmMuseumDepositAmountFrom(10, 2, 2, smmMuseumPauseTarget(it, goal)) == 3, "top10 below the top ten: deposits up to tenth place only");
 check(smmMuseumNeedsCopy(it) && smmMuseumProgress(it, 1) > 0 && !smmMuseumPauseHolds(it, goal), "top10 below the top ten: a copy is still progress and the pause does not hold");
 smmMuseumTestDisplay[it] = 5;
 check(smmMuseumDepositAmountFrom(10, 2, 5, smmMuseumPauseTarget(it, goal)) == 0 && smmMuseumPauseHolds(it, goal), "top10 at the top ten: nothing more goes in");
 check(!smmMuseumNeedsCopy(it) && smmMuseumProgress(it, 1) == 0, "top10 at the top ten: first place is not progress");
 // Section 7: before F7's test is live, a "keep" answer lowers a full pause to top10.
 smmMuseumTestPause[it.to_int()] = "all"; smmMuseumTestDisplay[it] = 2;
 check(smmMuseumPauseTarget(it, goal) == 2, "full pause: no deposit");
 smmMuseumTestPause[it.to_int()] = "top10";
 check(smmMuseumPauseTarget(it, goal) == 5, "a keep answer (top10) deposits to the top ten and stops there");
 // buy: deposits go on as before.
 smmMuseumTestPause[it.to_int()] = "buy";
 check(smmMuseumPauseTarget(it, goal) == 20 && smmMuseumNeedsCopy(it), "buy still deposits toward first place");
 smmMuseumTestPause[it.to_int()] = "off";
 check(smmMuseumPauseTarget(it, goal) == 20, "off is no pause");
 // An item paused before its lookup needs no copy, unless only top10 is set.
 smmMuseumTestPause[unranked.to_int()] = "all";
 check(!smmMuseumNeedsCopy(unranked), "an unranked item paused in full needs no copy");
 smmMuseumTestPause[unranked.to_int()] = "top10";
 check(smmMuseumNeedsCopy(unranked), "an unranked top10 item still waits for its ranking");
 remove smmMuseumTestPause[unranked.to_int()];
 check(smmMuseumNeedsCopy(unranked), "and so does an unpaused one");
 clear(smmMuseumTestPause);
 set_property("smm.IR.museumRankValue", savedRankValue);

 // ---- #703: dynamic smmMuseumMinInventoryFloor, smmMuseumDepositKeep, smmMuseumStock & expiry
 clear(smmMuseumTestSettings);
 item tattoo = to_item(12426); // Hellish tattoo
 if (tattoo != $item[none]) {
  check(tattoo.name == "Hellish tattoo", "item 12426 is Hellish tattoo, got " + tattoo.name);
  SmmMuseumGoal tGoal; tGoal.known = true; tGoal.first = 10; tGoal.first_minimum = 5; tGoal.tenth = 3; tGoal.keep = 10;
  smmMuseumGoals[tattoo] = tGoal; smmMuseumKeeps[tattoo] = 0;
  smmMuseumTestDisplay[tattoo] = 0; smmMuseumTestHeld[tattoo] = 1;
  smmMuseumTestSettings["smm.daily.crimboCloseBuy"] = "report";
  smmMuseumTestSettings[kSmmDCCTattooSeenKey] = "20261226"; // floor holds even with closeTattooSeen set!
  check(smmMuseumMinInventoryFloor(tattoo) == 1 && smmMuseumDepositKeep(tattoo) == 1, "Hellish tattoo keeps floor 1 whenever crimboCloseBuy != off, even if closeTattooSeen is set");
  check(smmMuseumStock(tattoo) == 0 && smmMuseumMissing(tattoo, tGoal) == 10, "floored Hellish tattoo is not counted as depositable stock");
  check(smmMuseumDepositAmountFrom(1, smmMuseumDepositKeep(tattoo), 0, 3) == 0, "route deposit for 1 held Hellish tattoo is 0");
  smmMuseumTestSettings["smm.daily.crimboCloseBuy"] = "off";
  check(smmMuseumMinInventoryFloor(tattoo) == 0 && smmMuseumStock(tattoo) == 1, "crimboCloseBuy=off lifts Hellish tattoo floor");
  remove smmMuseumGoals[tattoo]; remove smmMuseumKeeps[tattoo];
  remove smmMuseumTestDisplay[tattoo]; remove smmMuseumTestHeld[tattoo];
 }
 // 5 D3 sinners
 string [int] sinnerNames = { 12431: "flame-broiled sinner", 12436: "flash-frozen sinner", 12441: "bile-drowned sinner", 12446: "oblivion-haunted sinner", 12451: "lard-bound sinner" };
 smmMuseumTestSettings["smm.daily.crimboCloseBuy"] = "act";
 foreach sid, sName in sinnerNames {
  item sinner = to_item(sid);
  if (sinner != $item[none]) {
   check(sinner.name == sName, "item " + sid + " is " + sName + ", got " + sinner.name);
   check(smmMuseumMinInventoryFloor(sinner) == 1, sinner + " has floor 1 while familiar unowned and crimboCloseBuy != off");
  }
 }
 smmMuseumTestSettings["smm.daily.crimboCloseBuy"] = "off";
 foreach sid, sName in sinnerNames {
  item sinner = to_item(sid);
  if (sinner != $item[none]) check(smmMuseumMinInventoryFloor(sinner) == 0, sinner + " has floor 0 when crimboCloseBuy=off");
 }
 // gift-wrapping scissors (12533) expiry rules
 item scissors = to_item(12533);
 if (scissors != $item[none]) {
  check(scissors.name == "gift-wrapping scissors", "item 12533 is gift-wrapping scissors, got " + scissors.name);
  clear(smmMuseumTestSettings);
  smmMuseumTestSettings["_test.today"] = "20270108";
  check(smmMuseumMinInventoryFloor(scissors) == 1, "gift-wrapping scissors keep floor 1 before default end 20270109");
  smmMuseumTestSettings["_test.today"] = "20270109";
  check(smmMuseumMinInventoryFloor(scissors) == 0, "gift-wrapping scissors floor expires on default end 20270109");
  smmMuseumTestSettings["_test.today"] = "20270104";
  smmMuseumTestSettings["smm.daily.crimboEventEnd"] = "20270104";
  check(smmMuseumMinInventoryFloor(scissors) == 0, "gift-wrapping scissors floor expires on explicit crimboEventEnd");
  smmMuseumTestSettings["smm.daily.crimboEventEnd"] = "bad-date";
  check(smmMuseumMinInventoryFloor(scissors) == 1, "invalid crimboEventEnd keeps scissors floor active");
  smmMuseumTestSettings[kSmmDCStoreClosedKey] = "20270105";
  check(smmMuseumMinInventoryFloor(scissors) == 0, "storeClosed expires scissors floor");
 }
 // chicken vapor has no inventory floor (deposits unchanged at close)
 item vapor = "chicken vapor".to_item();
 if (vapor != $item[none]) check(smmMuseumMinInventoryFloor(vapor) == 0, "chicken vapor has no dynamic inventory floor");
 clear(smmMuseumTestSettings);

 // ---- #796: top-1 relax / top-1+50% remove Museum protection tiers
 {
  SmmMuseumGoal sGoal; sGoal.known = true; sGoal.first = 16021; sGoal.first_minimum = 16011; sGoal.tenth = 5000; sGoal.keep = 24017;
  check(smmMuseumTop1Plus50Target(sGoal) == 24017, "#796 top 1 + 50% target for strongest=16010 is 24017");
  check(smmMuseumProtectionTierFrom(false, 99999, 16011, 24017) == "full", "#796 unknown rank stays full");
  check(smmMuseumProtectionTierFrom(true, 16010, 16011, 24017) == "full", "#796 below top 1 stays full");
  check(smmMuseumProtectionTierFrom(true, 16011, 16011, 24017) == "relax", "#796 at top 1 relaxes");
  check(smmMuseumProtectionTierFrom(true, 16021, 16011, 24017) == "relax", "#796 between top 1 and top 1 + 50% relaxes");
  check(smmMuseumProtectionTierFrom(true, 24016, 16011, 24017) == "relax", "#796 one below top 1 + 50% still relaxes");
  check(smmMuseumProtectionTierFrom(true, 24017, 16011, 24017) == "remove", "#796 at top 1 + 50% removes");
  item casing = $item[magical sausage casing];
  smmMuseumGoals[casing] = sGoal;
  smmMuseumTestDisplay[casing] = 16010;
  check(smmMuseumProtectionTier(casing) == "full", "#796 live helper below top 1 -> full");
  smmMuseumTestDisplay[casing] = 16021;
  check(smmMuseumProtectionTier(casing) == "relax", "#796 live helper at top 1 -> relax");
  smmMuseumTestDisplay[casing] = 24017;
  check(smmMuseumProtectionTier(casing) == "remove", "#796 live helper at top 1 + 50% -> remove");
  check(smmMuseumProtectionTier($item[none]) == "full", "#796 none fails closed to full");
  remove smmMuseumGoals[casing]; remove smmMuseumTestDisplay[casing];
 }

 smmMuseumTestMode = false;
 clear(smmMuseumTestDisplay); clear(smmMuseumTestHeld); clear(smmMuseumTestPause);
 remove smmMuseumGoals[it]; remove smmMuseumGoals[unranked]; remove smmMuseumKeeps[it];
 if (failures == 0) print("PASS smmMuseumPolicyTest: " + checks + " checks");
 else print("FAILED smmMuseumPolicyTest: " + failures + " of " + checks + " checks", "red");
}
