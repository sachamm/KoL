// Expected aborts and D1a fence hardening checks, with fake quantities and no game requests.
import <smmDailyTasks.ash>

int d1aChecks;
int d1aFailures;

void d1aCheck(boolean ok, string reason) {
 d1aChecks += 1;
 if (!ok) {
  d1aFailures += 1;
  print("FAIL: " + reason, "red");
 }
}

void d1aFresh(string suffix) {
 clear(smmDTestProps);
 clear(smmDFenceTestInventory);
 clear(smmDFenceTestCloset);
 smmDTestMode = true;
 smmDFenceTestMode = true;
 smmDFenceTestFill = -1;
 smmDFenceTestMoves = 0;
 smmDFenceTestRejectWrite = false;
 smmDFenceFileOverride = "smm-daily-test-fence-" + suffix + ".txt";
 SmmDFenceState empty;
 empty.player = my_id().to_int();
 smmDFenceSave(empty);
 smmDFenceLoaded = false;
}

void runD1aChecks() {
 item leaf = $item[inflammable leaf];
 item drum = $item[drum machine];
 item cincho = $item[Cincho de Mayo];
 item seasoning = $item[Special Seasoning];

 // 1. Dynamic selective fence items & smmDFenceFor()
 boolean [item] noExits = smmDFenceEffectiveItems("inflammable leaf|drum machine", 0);
 d1aCheck((noExits contains leaf) && (noExits contains drum) && !(noExits contains cincho),
  "effective items omit Cincho when fiestaExitsLeft == 0");
 boolean [item] negExits = smmDFenceEffectiveItems("inflammable leaf|drum machine|Cincho de Mayo", -2);
 d1aCheck((negExits contains leaf) && (negExits contains drum) && !(negExits contains cincho),
  "effective items strip configured Cincho when fiestaExitsLeft < 0");
 boolean [item] stripped = smmDFenceEffectiveItems("drum machine|Special Seasoning|inflammable leaf|Cincho de Mayo", 0);
 d1aCheck((stripped contains drum) && (stripped contains seasoning) && (stripped contains leaf) && !(stripped contains cincho),
  "effective items strip Cincho from configured list while keeping other items");
 boolean [item] withExits = smmDFenceEffectiveItems("inflammable leaf|drum machine", 2);
 d1aCheck((withExits contains leaf) && (withExits contains drum) && (withExits contains cincho),
  "effective items dynamically add Cincho when fiestaExitsLeft > 0");
 boolean [item] keptExits = smmDFenceEffectiveItems("inflammable leaf|Cincho de Mayo", 1);
 d1aCheck((keptExits contains leaf) && (keptExits contains cincho) && count(keptExits) == 2,
  "effective items keep Cincho without duplicating when already listed and fiestaExitsLeft > 0");

 boolean [item] mapInput;
 mapInput[leaf] = true;
 mapInput[cincho] = true;
 boolean [item] mapZero = smmDFenceEffectiveItems(mapInput, 0);
 d1aCheck((mapZero contains leaf) && !(mapZero contains cincho) && (mapInput contains cincho),
  "item-map overload strips Cincho without mutating caller map");
 remove mapInput[cincho];
 boolean [item] mapPos = smmDFenceEffectiveItems(mapInput, 3);
 d1aCheck((mapPos contains leaf) && (mapPos contains cincho) && !(mapInput contains cincho),
  "item-map overload adds Cincho without mutating caller map");

 smmDTestMode = true;
 smmDSet("smm.daily.fenceItems", "inflammable leaf|drum machine");
 boolean [item] singleZero = smmDFenceEffectiveItems(0);
 boolean [item] singlePos = smmDFenceEffectiveItems(1);
 d1aCheck((singleZero contains leaf) && !(singleZero contains cincho) && (singlePos contains cincho),
  "single-arg smmDFenceEffectiveItems(int) reads smm.daily.fenceItems");

 // #796: top-1 relax keeps garbo fence; top-1+50% remove drops item from fence
 {
  item casing = $item[magical sausage casing];
  boolean [item] baseFence = {$item[inflammable leaf]: true, $item[drum machine]: true, casing: true, cincho: true};
  string [item] tiers = {$item[inflammable leaf]: "full", $item[drum machine]: "remove", casing: "relax"};
  boolean [item] filtered = smmDFenceFilterByMuseumTiers(baseFence, tiers);
  d1aCheck(smmDFenceKeepForMuseumTier("full") && smmDFenceKeepForMuseumTier("relax") && !smmDFenceKeepForMuseumTier("remove"),
   "#796 fence tier predicate keeps full/relax and drops remove");
  d1aCheck((filtered contains leaf) && !(filtered contains drum) && (filtered contains casing) && (filtered contains cincho),
   "#796 fence filter drops top-1+50% item while keeping full, relax, and unlisted operational gear");
 }

 d1aFresh("d1a-for");
 smmDSet("smm.daily.fenceItems", "inflammable leaf|drum machine|Cincho de Mayo");
 smmDSet("autoSatisfyWithCloset", "false");
 smmDFenceTestInventory[leaf] = 5;
 smmDFenceTestInventory[drum] = 3;
 smmDFenceTestInventory[cincho] = 1;
 smmDFenceFor(0);
 d1aCheck(smmDFenceTestInventory[leaf] == 0 && smmDFenceTestCloset[leaf] == 5
  && smmDFenceTestInventory[drum] == 0 && smmDFenceTestCloset[drum] == 3
  && smmDFenceTestInventory[cincho] == 1 && smmDFenceTestCloset[cincho] == 0,
  "smmDFenceFor(0) closets leaf and drum machine while leaving Cincho unfenced");
 smmDUnfence();
 d1aCheck(smmDFenceTestInventory[leaf] == 5 && smmDFenceTestInventory[drum] == 3 && smmDFenceTestInventory[cincho] == 1 && smmDFenceCurrent.fenced == "",
  "unfence restores smmDFenceFor(0) copies cleanly");

 smmDSet("smm.daily.fenceItems", "inflammable leaf|drum machine");
 smmDFenceFor(2);
 d1aCheck(smmDFenceTestInventory[leaf] == 0 && smmDFenceTestCloset[leaf] == 5
  && smmDFenceTestInventory[drum] == 0 && smmDFenceTestCloset[drum] == 3
  && smmDFenceTestInventory[cincho] == 0 && smmDFenceTestCloset[cincho] == 1,
  "smmDFenceFor(2) dynamically closets Cincho even when omitted from fenceItems");
 smmDUnfence();
 d1aCheck(smmDFenceTestInventory[cincho] == 1 && smmDFenceTestCloset[cincho] == 0 && smmDFenceCurrent.fenced == "",
  "unfence restores dynamically fenced Cincho");

 // Backward compatibility: zero-arg smmDFence() still closets configured fenceItems verbatim.
 smmDSet("smm.daily.fenceItems", "drum machine");
 smmDFence();
 d1aCheck(smmDFenceTestInventory[drum] == 0 && smmDFenceTestCloset[drum] == 3 && smmDFenceTestInventory[leaf] == 5 && smmDFenceTestInventory[cincho] == 1,
  "zero-arg smmDFence() remains backward compatible with configured fenceItems");
 smmDUnfence();

 // 2. Crash-persistent garbo preference save/restore (smm.daily.garboFencePrefs)
 d1aFresh("d1a-prefs");
 smmDSet("autoSatisfyWithCloset", "true");
 smmDSet("garbo_autoUserConfirm", "fixture-original");
 smmDGarboPrefsSave(true);
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "false" && smmDGet("garbo_autoUserConfirm") == "true" && smmDGet(kSmmDGarboPrefsKey) != "",
  "garboFencePrefs save persists originals and applies temporary fenced values");
 string savedOnce = smmDGet(kSmmDGarboPrefsKey);
 smmDGarboPrefsSave(true);
 d1aCheck(smmDGet(kSmmDGarboPrefsKey) == savedOnce && smmDGet("autoSatisfyWithCloset") == "false" && smmDGet("garbo_autoUserConfirm") == "true",
  "garboFencePrefs double-save is idempotent and never overwrites originals with temporary values");
 smmDGarboPrefsRestore();
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "true" && smmDGet("garbo_autoUserConfirm") == "fixture-original" && smmDGet(kSmmDGarboPrefsKey) == "",
  "garboFencePrefs restore puts back originals and clears key");

 // Empty originals and pipe characters survive save/restore.
 smmDSet("autoSatisfyWithCloset", "");
 smmDSet("garbo_autoUserConfirm", "");
 smmDGarboPrefsSave(true);
 smmDGarboPrefsRestore();
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "" && smmDGet("garbo_autoUserConfirm") == "" && smmDGet(kSmmDGarboPrefsKey) == "",
  "garboFencePrefs preserves empty original values");
 smmDSet("autoSatisfyWithCloset", "true");
 smmDSet("garbo_autoUserConfirm", "a|b=c");
 smmDGarboPrefsSave(true);
 smmDGarboPrefsRestore();
 d1aCheck(smmDGet("garbo_autoUserConfirm") == "a|b=c",
  "garboFencePrefs preserves delimiter characters in original values");

 // Selective restore leaves intentional changes intact.
 smmDSet("autoSatisfyWithCloset", "true");
 smmDSet("garbo_autoUserConfirm", "false");
 smmDGarboPrefsSave(true);
 smmDSet("garbo_autoUserConfirm", "manual-override");
 smmDGarboPrefsRestore();
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "true" && smmDGet("garbo_autoUserConfirm") == "manual-override" && smmDGet(kSmmDGarboPrefsKey) == "",
  "garboFencePrefs selective restore leaves intentional garbo_autoUserConfirm change intact");

 smmDSet("autoSatisfyWithCloset", "original-closet");
 smmDSet("garbo_autoUserConfirm", "false");
 smmDGarboPrefsSave(true);
 smmDSet("autoSatisfyWithCloset", "true");
 smmDGarboPrefsRestore();
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "true" && smmDGet("garbo_autoUserConfirm") == "false",
  "garboFencePrefs selective restore leaves intentional autoSatisfyWithCloset change intact");

 // saveAutoConfirm == false only touches autoSatisfyWithCloset.
 smmDSet("autoSatisfyWithCloset", "true");
 smmDSet("garbo_autoUserConfirm", "true");
 smmDGarboPrefsSave(false);
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "false" && smmDGet("garbo_autoUserConfirm") == "true",
  "garboFencePrefs save(false) leaves garbo_autoUserConfirm untouched");
 smmDGarboPrefsRestore();
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "true" && smmDGet("garbo_autoUserConfirm") == "true" && smmDGet(kSmmDGarboPrefsKey) == "",
  "garboFencePrefs restore after save(false) restores closet only and leaves garbo_autoUserConfirm untouched");

 // Zero-arg smmDGarboPrefsSave() follows smm.daily.garboAutoConfirm.
 smmDSet("smm.daily.garboAutoConfirm", "true");
 smmDSet("autoSatisfyWithCloset", "true");
 smmDSet("garbo_autoUserConfirm", "zero-arg-orig");
 smmDGarboPrefsSave();
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "false" && smmDGet("garbo_autoUserConfirm") == "true",
  "zero-arg smmDGarboPrefsSave() applies both prefs when garboAutoConfirm is true");
 smmDGarboPrefsRestore();
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "true" && smmDGet("garbo_autoUserConfirm") == "zero-arg-orig",
  "zero-arg smmDGarboPrefsSave() restores both originals cleanly");

 // Restore on empty or corrupt record is safe.
 smmDSet("autoSatisfyWithCloset", "true");
 smmDGarboPrefsRestore();
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "true", "garboFencePrefs restore on empty record is a no-op");
 smmDSet(kSmmDGarboPrefsKey, "corrupt-record");
 smmDSet("autoSatisfyWithCloset", "false");
 smmDGarboPrefsRestore();
 d1aCheck(smmDGet("autoSatisfyWithCloset") == "false" && smmDGet(kSmmDGarboPrefsKey) == "",
  "garboFencePrefs ignores and clears unreadable record without mutating prefs");

 // 3. Clean startup auto-unfence (direction == 0)
 d1aFresh("d1a-recover");
 smmDSet("smm.daily.fenceItems", "drum machine");
 smmDSet("autoSatisfyWithCloset", "false");
 d1aCheck(!smmDFenceAutoRecover(0, false) && smmDFenceTestMoves == 0,
  "auto-recover returns false with zero moves when nothing is fenced");

 smmDFenceTestInventory[drum] = 7;
 smmDFenceTestCloset[drum] = 2;
 smmDFence();
 smmDFenceTestMoves = 0;
 smmDFenceLoaded = false;
 smmDSet(kSmmDFencedKey, ""); // simulate process restart with stale/missing pref cache
 d1aCheck(smmDFenceAutoRecover(0, false), "auto-recover returns true on clean settled fence");
 d1aCheck(smmDFenceTestInventory[drum] == 7 && smmDFenceTestCloset[drum] == 2 && smmDFenceCurrent.fenced == "" && smmDGet(kSmmDFencedKey) == "",
  "auto-recover returns fenced copies without touching original closet stock");
 d1aCheck(smmDFenceTestMoves == 1, "auto-recover performs exactly one return transfer");

 // Zero-arg wrapper when logged out (round == 0, !inChoice)
 smmDFence();
 smmDFenceLoaded = false;
 d1aCheck(smmDFenceAutoRecover() && smmDFenceTestInventory[drum] == 7 && smmDFenceCurrent.fenced == "",
  "zero-arg smmDFenceAutoRecover() unfences cleanly when idle");

 // 4. Honest Hagnk's / mall-shop exposure warning
 string wStorage = smmDFenceExposedWarning(leaf, 40, 0, 100);
 d1aCheck(wStorage != "" && wStorage.contains_text("inflammable leaf") && wStorage.contains_text("40 in Hagnk's storage")
  && wStorage.contains_text("acquire.ts") && wStorage.contains_text("Display Case") && wStorage.contains_text("inventory"),
  "exposure warning flags Hagnk's storage copies when Museum still needs copies");
 string wShop = smmDFenceExposedWarning(drum, 0, 5, 12);
 d1aCheck(wShop != "" && wShop.contains_text("drum machine") && wShop.contains_text("5 in mall shop") && wShop.contains_text("acquire.ts"),
  "exposure warning flags mall shop copies when Museum still needs copies");
 string wBoth = smmDFenceExposedWarning(drum, 2, 3, 10);
 d1aCheck(wBoth.contains_text("2 in Hagnk's storage") && wBoth.contains_text("3 in mall shop"),
  "exposure warning reports both Hagnk's storage and mall shop when both hold copies");
 d1aCheck(smmDFenceExposedWarning(leaf, 40, 5, 0) == "" && smmDFenceExposedWarning(leaf, 40, 5, -1) == "",
  "exposure warning is empty when museumMissing <= 0");
 d1aCheck(smmDFenceExposedWarning(leaf, 0, 0, 100) == "" && smmDFenceExposedWarning($item[none], 10, 10, 10) == "",
  "exposure warning is empty when no copies sit in storage or shop or item is none");

 if (d1aFailures == 0) print("PASS smmDailyFenceFailureTest d1a: " + d1aChecks + " checks");
 else print("FAILED smmDailyFenceFailureTest d1a: " + d1aFailures + " of " + d1aChecks + " checks", "red");
}

void main(string mode) {
 if (mode == "d1a") {
  runD1aChecks();
  return;
 }
 smmDTestMode = true;
 smmDFenceTestMode = true;
 smmDFenceFileOverride = "smm-daily-test-fence-" + mode + ".txt";
 smmDSet("smm.daily.fenceItems", "drum machine");
 item it = $item[drum machine];
 SmmDFenceState initial;
 initial.player = my_id().to_int();
 smmDFenceSave(initial);
 smmDFenceTestInventory[it] = 10;
 try {
  if (mode == "write" || mode == "garbo") {
   smmDFenceTestRejectWrite = true;
   if (mode == "garbo") {
    smmDSet("autoSatisfyWithCloset", "true");
    smmDSet("garbo_autoUserConfirm", "fixture-original");
    smmDSet("smm.daily.garboAutoConfirm", "true");
    smmDSet("smm.daily.garboFence", "true"); // off by default since #109; this checks it when on
    smmDTGarboRun("garbo", "ash print(\"UNSAFE_GARBO_EXECUTED\");");
   } else smmDFence();
  } else if (mode == "pending") {
   smmDFenceIntent(1, it, 10);
   smmDFenceLoaded = false;
   smmDSet(kSmmDFencedKey, "");
   smmDFenceEnsureReady();
  } else if (mode == "ambiguous") {
   smmDFenceIntent(1, it, 10);
   boolean moved = smmDFenceMove(1, it, 10);
   smmDFenceTestCloset[it] += 1;
   smmDFenceLoaded = false;
   smmDUnfence();
  } else if (mode == "corrupt" || mode == "conflict") {
   SmmDFenceState broken = smmDFenceCopy(smmDFenceCurrent);
   broken.fenced = it.to_int() + ":1";
   if (mode == "corrupt") broken.seal = "";
   SmmDFenceState [int] saved;
   saved[1] = broken;
   map_to_file(saved, smmDFenceFile());
   if (mode == "corrupt") map_to_file(saved, smmDFenceBackupFile());
   smmDFenceLoaded = false;
   smmDFenceEnsureReady();
  } else if (mode == "recover-pending") {
   smmDFenceIntent(1, it, 10);
   smmDFenceLoaded = false;
   boolean unused = smmDFenceAutoRecover(0, false);
  } else if (mode == "recover-combat" || mode == "recover-choice") {
   smmDSet("autoSatisfyWithCloset", "false");
   smmDFence();
   smmDFenceTestMoves = 0;
   smmDFenceLoaded = false;
   boolean unused = smmDFenceAutoRecover(mode == "recover-combat" ? 1 : 0, mode == "recover-choice");
  } else if (mode == "recover-missing") {
   smmDSet("autoSatisfyWithCloset", "false");
   smmDFence();
   smmDFenceTestMoves = 0;
   smmDFenceTestCloset[it] = 3; // missing 7 copies
   smmDFenceLoaded = false;
   boolean unused = smmDFenceAutoRecover(0, false);
  } else if (mode == "effective-unknown") {
   boolean [item] unused = smmDFenceEffectiveItems("inflammable leaf|not a real kol item name", 1);
  }
  print("UNSAFE_TASK_EXECUTED");
 } finally {
  print("FENCE_TEST_MOVES " + smmDFenceTestMoves);
  print("FENCE_TEST_HALT " + smmDGet("_smm.daily.haltKind"));
  if (mode == "garbo") print("FENCE_TEST_RESTORED " + smmDGet("autoSatisfyWithCloset") + " " + smmDGet("garbo_autoUserConfirm"));
 }
}
