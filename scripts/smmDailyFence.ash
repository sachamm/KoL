// Persistent closet-transfer ownership, independent of the daily epoch.
import <smmDailyCore.ash>

// A fence refusal is an invariant breach: classify it before aborting, so the
// runner neither resumes nor changes gear afterwards.
void smmDFenceAbort(string message) {
 smmDSetHaltKind("INVARIANT");
 abort(message);
}

string kSmmDFencedKey = "smm.daily.fenced"; // "itemId:count|itemId:count"
string kSmmDGarboPrefsKey = "smm.daily.garboFencePrefs"; // "v1|<0|1>|<closet>|<confirm>|end"

// Plan v5 1.12(a) (#523): garbo.final's and diet.finish's last-call garbo runs
// with garbo_rolloverBuffer raised to crimboLastCallMin - 5. The original is
// saved here first ("v1|<original>|<temporary>|end") and put back by
// smmDGarboPrefsRestore after the call, or by the next run's start after a
// crash, unless the value was changed by hand in between.
string kSmmDGarboRolloverKey = "smm.daily.garboRolloverSaved";
void smmDGarboRolloverRestore() {
	string saved = smmDGet(kSmmDGarboRolloverKey);
	if (saved == "") return;
	string [int] fields = saved.split_string("\\|");
	if (count(fields) == 4 && fields[0] == "v1" && fields[3] == "end") {
		if (smmDGet("garbo_rolloverBuffer") == fields[2]) smmDSet("garbo_rolloverBuffer", url_decode(fields[1]));
	} else print("smmDaily: ignoring unreadable " + kSmmDGarboRolloverKey + " record: " + saved, "orange");
	smmDSet(kSmmDGarboRolloverKey, "");
}
// Raises garbo's own rollover stop to minutes (never lowers it) until the next restore.
void smmDGarboRolloverSet(int minutes) {
	smmDGarboRolloverRestore();
	string before = smmDGet("garbo_rolloverBuffer");
	int current = is_integer(before) && length(before) < 9 ? before.to_int() : 5; // garbo's default is 5
	if (minutes <= current) return;
	smmDSet(kSmmDGarboRolloverKey, "v1|" + url_encode(before) + "|" + minutes + "|end");
	smmDSet("garbo_rolloverBuffer", minutes.to_string());
}

void smmDGarboPrefsRestore() {
	smmDGarboRolloverRestore();
	string saved = smmDGet(kSmmDGarboPrefsKey);
	if (saved == "") return;
	string [int] fields = saved.split_string("\\|");
	if (count(fields) != 5 || fields[0] != "v1" || (fields[1] != "0" && fields[1] != "1") || fields[4] != "end") {
		print("smmDaily: ignoring unreadable " + kSmmDGarboPrefsKey + " record: " + saved, "orange");
		smmDSet(kSmmDGarboPrefsKey, "");
		return;
	}
	boolean restoreAutoConfirm = fields[1] == "1";
	// Only restore values that still hold the temporary fenced value; intentional changes stay intact.
	if (smmDGet("autoSatisfyWithCloset") == "false") smmDSet("autoSatisfyWithCloset", url_decode(fields[2]));
	if (restoreAutoConfirm && smmDGet("garbo_autoUserConfirm") == "true") smmDSet("garbo_autoUserConfirm", url_decode(fields[3]));
	smmDSet(kSmmDGarboPrefsKey, "");
}

void smmDGarboPrefsSave(boolean saveAutoConfirm) {
	// Never overwrite original saved values with temporary fenced ones on a double-save.
	smmDGarboPrefsRestore();
	string closetBefore = smmDGet("autoSatisfyWithCloset");
	string confirmBefore = saveAutoConfirm ? smmDGet("garbo_autoUserConfirm") : "";
	smmDSet(kSmmDGarboPrefsKey, "v1|" + (saveAutoConfirm ? "1" : "0") + "|" + url_encode(closetBefore) + "|" + url_encode(confirmBefore) + "|end");
	smmDSet("autoSatisfyWithCloset", "false");
	if (saveAutoConfirm) smmDSet("garbo_autoUserConfirm", "true");
}

void smmDGarboPrefsSave() {
	smmDGarboPrefsSave(smmDSettingBool("garboAutoConfirm"));
}

int [item] smmDParseFenced(string stored) {
	int [item] fenced;
	foreach i, part in stored.split_string("\\|") {
		string [int] fields = part.split_string(":");
		if (count(fields) != 2) continue;
		item it = fields[0].to_int().to_item();
		int amount = fields[1].to_int();
		if (it != $item[none] && amount > 0) fenced[it] += amount;
	}
	return fenced;
}

string smmDFencedToString(int [item] fenced) {
	buffer out;
	foreach it, amount in fenced {
		if (amount <= 0) continue;
		if (out.length() > 0) out.append("|");
		out.append(it.to_int() + ":" + amount);
	}
	return out.to_string();
}

boolean [item] smmDFenceEffectiveItems(boolean [item] configuredItems, int fiestaExitsLeft) {
	boolean [item] items;
	foreach it, enabled in configuredItems {
		if (enabled && it != $item[none]) items[it] = true;
	}
	if (fiestaExitsLeft > 0) items[$item[Cincho de Mayo]] = true;
	else remove items[$item[Cincho de Mayo]];
	return items;
}

boolean [item] smmDFenceEffectiveItems(string configuredItems, int fiestaExitsLeft) {
	boolean [item] parsed;
	foreach i, name in configuredItems.split_string("\\|") {
		item it = name.to_item();
		if (it != $item[none]) parsed[it] = true;
		else if (name != "") abort("smmDaily: smm.daily.fenceItems names an unknown item: " + name);
	}
	return smmDFenceEffectiveItems(parsed, fiestaExitsLeft);
}

// #436: the default list dropped Special Seasoning because garbo runs with
// nodiet. With smm.daily.garboNoDiet=false garbo eats again, and the game uses
// one Special Seasoning with each food, so it is fenced for that run again.
boolean smmDFenceNeedsSeasoning(boolean garboNoDiet) { return !garboNoDiet; }

boolean [item] smmDFenceEffectiveItems(int fiestaExitsLeft) {
	boolean [item] items = smmDFenceEffectiveItems(smmDSetting("fenceItems"), fiestaExitsLeft);
	if (smmDFenceNeedsSeasoning(smmDSettingBool("garboNoDiet"))) items[$item[Special Seasoning]] = true;
	return items;
}

// Sacha (2027-01-01): keep Museum-fenced items protected from unguarded garbo
// while below top 1 ("full") or in the top-1 relaxation band ("relax"); remove
// from the fence completely once Display Case reaches top 1 + 50% ("remove").
boolean smmDFenceKeepForMuseumTier(string tier) {
	return tier != "remove";
}

boolean [item] smmDFenceFilterByMuseumTiers(boolean [item] items, string [item] tiers) {
	boolean [item] kept;
	foreach it, enabled in items {
		if (!enabled || it == $item[none]) continue;
		if ((tiers contains it) && !smmDFenceKeepForMuseumTier(tiers[it])) continue;
		kept[it] = true;
	}
	return kept;
}

boolean [item] smmDFenceItems() {
	boolean [item] items;
	foreach i, name in smmDSetting("fenceItems").split_string("\\|") {
		item it = name.to_item();
		if (it != $item[none]) items[it] = true;
		else if (name != "") abort("smmDaily: smm.daily.fenceItems names an unknown item: " + name);
	}
	return items;
}

// Pure diagnostic: inventory-only closeting cannot protect copies sitting in
// Hagnk's storage or the mall store from garbo's acquire.ts.
string smmDFenceExposedWarning(item it, int storageCount, int shopCount, int museumMissing) {
	if (it == $item[none] || museumMissing <= 0 || (storageCount <= 0 && shopCount <= 0)) return "";
	string where = "";
	if (storageCount > 0 && shopCount > 0) where = storageCount + " in Hagnk's storage and " + shopCount + " in mall shop";
	else if (storageCount > 0) where = storageCount + " in Hagnk's storage";
	else where = shopCount + " in mall shop";
	return "smmDaily: " + it + " needs " + museumMissing + " more Display Case copies, but " + where
		+ " are exposed: inventory-only closeting does not protect Hagnk's storage or mall shop copies from garbo's acquire.ts;"
		+ " deposit them into the Display Case or pull them to inventory before fencing.";
}

// Takes an item off wherever it is worn, so it can go into the closet.
void smmDTakeOff(item it) {
	if (equipped_amount(it) <= 0) return;
	foreach sl in $slots[hat, back, shirt, weapon, off-hand, pants, acc1, acc2, acc3, familiar] {
		if (equipped_item(sl) != it) continue;
		boolean off = equip(sl, $item[none]);
		if (!off) abort("smmDaily: could not take " + it + " off before fencing");
	}
}

record SmmDFenceState {
 int generation;
 int player;
 string fenced;
 int direction; // 1 to closet, -1 from closet, 0 settled
 int itemId;
 int requested;
 int inventoryBefore;
 int closetBefore;
 string seal; // last column detects incomplete record writes
};
SmmDFenceState smmDFenceCurrent;
boolean smmDFenceLoaded;
string smmDFenceFileOverride;
boolean smmDFenceTestMode;
boolean smmDFenceTestRejectWrite;
int [item] smmDFenceTestInventory;
int [item] smmDFenceTestCloset;
int smmDFenceTestFill = -1;
int smmDFenceTestMoves;

SmmDFenceState smmDFenceCopy(SmmDFenceState state) {
 SmmDFenceState copy;
 copy.generation = state.generation;
 copy.player = state.player;
 copy.fenced = state.fenced;
 copy.direction = state.direction;
 copy.itemId = state.itemId;
 copy.requested = state.requested;
 copy.inventoryBefore = state.inventoryBefore;
 copy.closetBefore = state.closetBefore;
 copy.seal = state.seal;
 return copy;
}

boolean smmDFenceSame(SmmDFenceState a, SmmDFenceState b) {
 return a.generation == b.generation && a.player == b.player && a.fenced == b.fenced && a.direction == b.direction
  && a.itemId == b.itemId && a.requested == b.requested && a.inventoryBefore == b.inventoryBefore && a.closetBefore == b.closetBefore && a.seal == b.seal;
}

string smmDFenceFile() { return smmDFenceFileOverride != "" ? smmDFenceFileOverride : "smm-daily-fence-" + my_id() + ".txt"; }
string smmDFenceBackupFile() { return smmDFenceFile().replace_string(".txt", "-backup.txt"); }
int smmDFenceInventory(item it) { return smmDFenceTestMode ? smmDFenceTestInventory[it] : item_amount(it); }
int smmDFenceCloset(item it) { return smmDFenceTestMode ? smmDFenceTestCloset[it] : closet_amount(it); }

boolean smmDFenceRecordValid(string text) {
 if (text == "") return true;
 if (!create_matcher("^[0-9]+:[1-9][0-9]*(\\|[0-9]+:[1-9][0-9]*)*$", text).find()) return false;
 foreach i, part in text.split_string("\\|") if (part.split_string(":")[0].to_int().to_item() == $item[none]) return false;
 return true;
}

boolean smmDFenceStateValid(SmmDFenceState state) {
 if (state.seal != "complete-v1" || state.generation <= 0 || state.player != my_id().to_int() || !smmDFenceRecordValid(state.fenced)) return false;
 if (state.direction == 0) return state.itemId == 0 && state.requested == 0 && state.inventoryBefore == 0 && state.closetBefore == 0;
 if (state.direction != 1 && state.direction != -1) return false;
 if (state.itemId.to_item() == $item[none] || state.requested <= 0 || state.inventoryBefore < 0 || state.closetBefore < 0) return false;
 if (state.direction == 1) return state.requested <= state.inventoryBefore;
 return state.requested <= state.closetBefore && state.requested <= smmDParseFenced(state.fenced)[state.itemId.to_item()];
}

record SmmDFenceInspect {
 boolean ok;
 boolean active;
 boolean corrupt;
 string reason;
 SmmDFenceState state;
};

// Status and readiness use the same generation selection as recovery, without
// loading the mutable fence cache or recording an invariant halt.
SmmDFenceInspect smmDFenceInspect() {
 SmmDFenceInspect result;
 SmmDFenceState [int] primary;
 SmmDFenceState [int] backup;
 file_to_map(smmDFenceFile(), primary);
 file_to_map(smmDFenceBackupFile(), backup);
 boolean p = count(primary) == 1 && smmDFenceStateValid(primary[1]);
 boolean b = count(backup) == 1 && smmDFenceStateValid(backup[1]);
 if (p && b && primary[1].generation == backup[1].generation && !smmDFenceSame(primary[1], backup[1]))
  result.reason = "smmDaily: conflicting fence records require reconciliation; no closet move was authorized";
 else if (p && (!b || primary[1].generation >= backup[1].generation)) result.state = primary[1];
 else if (b) result.state = backup[1];
 else if (count(primary) > 0 || count(backup) > 0 || file_to_buffer(smmDFenceFile()).length() > 0 || file_to_buffer(smmDFenceBackupFile()).length() > 0)
  result.reason = "smmDaily: unreadable fence records require reconciliation; no closet move was authorized";
 else {
  result.state.player = my_id().to_int();
  result.state.fenced = smmDGet(kSmmDFencedKey);
  if (!smmDFenceRecordValid(result.state.fenced)) result.reason = "smmDaily: invalid legacy fence record requires reconciliation";
 }
 result.corrupt = result.reason != "";
 result.active = result.state.direction != 0 || result.state.fenced != "";
 if (!result.corrupt && result.active) result.reason = "fenced items remain unreconciled";
 result.ok = !result.corrupt && !result.active;
 return result;
}

SmmDFenceState smmDFenceRead() {
 SmmDFenceInspect result = smmDFenceInspect();
 if (result.corrupt) smmDFenceAbort(result.reason);
 return result.state;
}

void smmDFenceLoad() {
 if (!smmDFenceLoaded) {
  smmDFenceCurrent = smmDFenceRead();
  smmDFenceLoaded = true;
 }
}

void smmDFenceSave(SmmDFenceState state) {
 state = smmDFenceCopy(state);
 state.generation += 1;
 state.seal = "complete-v1";
 SmmDFenceState [int] saved;
 saved[1] = state;
 // Write intent to both copies before sending a game request. A crash during
 // a later settlement leaves at least one complete pending/settled record.
 if (smmDFenceTestRejectWrite || !map_to_file(saved, smmDFenceBackupFile()) || !map_to_file(saved, smmDFenceFile()))
  smmDFenceAbort("smmDaily: could not write the fence record; no further closet move is authorized");
 smmDFenceCurrent = state;
 smmDFenceLoaded = true;
 smmDSet(kSmmDFencedKey, state.fenced); // compatibility cache, never the only record
}

// -1 means unrelated changes make the transfer ambiguous. Zero is a verified
// no-op, not a successful transfer of the requested amount.
int smmDFenceObserved(int direction, int requested, int inventoryBefore, int closetBefore, int inventoryAfter, int closetAfter) {
 int inventoryDelta = (inventoryBefore - inventoryAfter) * direction;
 int closetDelta = (closetAfter - closetBefore) * direction;
 if (inventoryDelta != closetDelta || inventoryDelta < 0 || inventoryDelta > requested) return -1;
 return inventoryDelta;
}

void smmDFenceIntent(int direction, item it, int requested) {
 smmDFenceLoad();
 if (smmDFenceCurrent.direction != 0) smmDFenceAbort("smmDaily: a pending fence transfer must be reconciled before another move");
 SmmDFenceState pending = smmDFenceCopy(smmDFenceCurrent);
 pending.direction = direction;
 pending.itemId = it.to_int();
 pending.requested = requested;
 pending.inventoryBefore = smmDFenceInventory(it);
 pending.closetBefore = smmDFenceCloset(it);
 pending.seal = "complete-v1";
 // New records have no generation until their first persisted intent.
 pending.generation = max(1, pending.generation);
 if (!smmDFenceStateValid(pending)) smmDFenceAbort("smmDaily: invalid fence transfer intent; no closet move was authorized");
 smmDFenceSave(pending);
}

int smmDFenceSettle() {
 smmDFenceLoad();
 if (smmDFenceCurrent.direction == 0) return 0;
 SmmDFenceState settled = smmDFenceCopy(smmDFenceCurrent);
 item it = settled.itemId.to_item();
 int moved = smmDFenceObserved(settled.direction, settled.requested, settled.inventoryBefore, settled.closetBefore, smmDFenceInventory(it), smmDFenceCloset(it));
 if (moved < 0) smmDFenceAbort("smmDaily: ambiguous pending fence transfer for " + it + "; inspect inventory and closet against smmdaily fence-status before reconciling");
 int [item] fenced = smmDParseFenced(settled.fenced);
 fenced[it] += settled.direction * moved;
 settled.fenced = smmDFencedToString(fenced);
 settled.direction = 0;
 settled.itemId = 0;
 settled.requested = 0;
 settled.inventoryBefore = 0;
 settled.closetBefore = 0;
 smmDFenceSave(settled);
 return moved;
}

boolean smmDFenceMove(int direction, item it, int requested) {
 // Intent must already be durable before this function is reached.
 if (smmDFenceCurrent.direction != direction || smmDFenceCurrent.itemId != it.to_int() || smmDFenceCurrent.requested != requested)
  smmDFenceAbort("smmDaily: closet move has no matching durable fence intent");
 if (!smmDFenceTestMode) return direction == 1 ? put_closet(requested, it) : take_closet(requested, it);
 smmDFenceTestMoves += 1;
 int available = direction == 1 ? smmDFenceTestInventory[it] : smmDFenceTestCloset[it];
 int moved = min(requested, min(available, smmDFenceTestFill < 0 ? requested : smmDFenceTestFill));
 smmDFenceTestInventory[it] -= direction * moved;
 smmDFenceTestCloset[it] += direction * moved;
 return moved == requested;
}

void smmDFenceEnsureReady() {
 smmDFenceLoad();
 if (smmDFenceCurrent.direction != 0) smmDFenceAbort("smmDaily: pending fence transfer; inspect smmdaily fence-status, then smmdaily unfence to reconcile before running tasks");
 smmDSet(kSmmDFencedKey, smmDFenceCurrent.fenced);
 if (smmDFenceCurrent.fenced != "") smmDFenceAbort("smmDaily: fenced items remain from an earlier run; smmdaily unfence before running tasks");
}

void smmDFenceStatus() {
 SmmDFenceInspect inspection = smmDFenceInspect();
 if (inspection.corrupt) {
  print(inspection.reason, "red");
  return;
 }
 SmmDFenceState state = inspection.state;
 print("smmDaily: fence generation " + state.generation + "; recorded items " + (state.fenced == "" ? "none" : state.fenced));
 if (state.direction == 0) return;
 item it = state.itemId.to_item();
 print("smmDaily: pending " + (state.direction == 1 ? "closet " : "return ") + state.requested + " " + it
  + "; inventory before/now " + state.inventoryBefore + "/" + smmDFenceInventory(it)
  + "; closet before/now " + state.closetBefore + "/" + smmDFenceCloset(it), "orange");
}

void smmDFence(boolean [item] items) {
 if (smmDGet("autoSatisfyWithCloset") == "true") smmDFenceAbort("smmDaily: closet sourcing must be disabled before garbo can be fenced");
 smmDFenceLoad();
 if (smmDFenceCurrent.direction != 0) smmDFenceAbort("smmDaily: pending fence transfer must be reconciled before garbo can start");
 foreach it, enabled in items {
  if (!enabled || it == $item[none]) continue;
  if (!smmDFenceTestMode) smmDTakeOff(it);
  int amount = smmDFenceInventory(it);
  if (amount <= 0) continue;
  smmDFenceIntent(1, it, amount);
  boolean ok = smmDFenceMove(1, it, amount);
  int confirmed = smmDFenceSettle();
  if (!ok || confirmed != amount || smmDFenceInventory(it) > 0 || (!smmDFenceTestMode && equipped_amount(it) > 0))
   smmDFenceAbort("smmDaily: could not closet all " + amount + " " + it + "; garbo was not started");
  print("smmDaily: closeted " + confirmed + " " + it + " for the garbo run.", "blue");
 }
}

void smmDFenceFor(int fiestaExitsLeft) {
 smmDFence(smmDFenceEffectiveItems(fiestaExitsLeft));
}

void smmDFence() {
 smmDFence(smmDFenceItems());
}

int smmDFenceRemaining(int owed, int requested, int inventoryBefore, int inventoryAfter) {
 return max(0, owed - max(0, min(requested, inventoryAfter - inventoryBefore)));
}

void smmDUnfence() {
 if (!smmDFenceTestMode && (handling_choice() || current_round() > 0)) abort("smmDaily: resolve the encounter before unfencing");
 smmDFenceLoad();
 // The same-process finally block or an explicit unfence request may reconcile
 // conserved counts. A restarted daily run itself never infers the outcome.
 if (smmDFenceCurrent.direction != 0) smmDFenceSettle();
 int [item] fenced = smmDParseFenced(smmDFenceCurrent.fenced);
 foreach it, amount in fenced {
  int take = min(amount, smmDFenceCloset(it));
  if (take <= 0) { print("smmDaily: fenced items remain unreconciled: closet is missing " + amount + " " + it + " (smmdaily unfence accept-missing writes them off)", "red"); continue; }
  smmDFenceIntent(-1, it, take);
  boolean ok = smmDFenceMove(-1, it, take);
  int confirmed = smmDFenceSettle();
  if (!ok || confirmed < amount) print("smmDaily: fenced items remain unreconciled for " + it + "; missing copies stay recorded", "red");
  if (confirmed > 0) print("smmDaily: took " + confirmed + " " + it + " back out of the closet.", "blue");
 }
}

// Operator way out when fenced copies left the closet some other way (#427):
// "smmdaily unfence accept-missing" first returns every copy the closet still
// holds, exactly as unfence does, then writes off what the record still claims
// for an item whose closet is empty, and clears those entries. The shortfall is
// printed and kept in smm.daily.fenceWrittenOff. An item whose closet still
// holds copies (a failed take) stays recorded, and a pending transfer must
// settle first, so nothing ambiguous is written off.
string kSmmDFenceWrittenOffKey = "smm.daily.fenceWrittenOff"; // "itemId:count|..." accumulated

int [item] smmDFenceWriteOffs(int [item] fenced, int [item] closet) {
 int [item] gone;
 foreach it, amount in fenced if (amount > 0 && closet[it] <= 0) gone[it] = amount;
 return gone;
}

void smmDFenceAcceptMissing() {
 smmDUnfence();
 if (smmDFenceCurrent.direction != 0) smmDFenceAbort("smmDaily: pending fence transfer; inspect smmdaily fence-status before accepting missing copies");
 int [item] fenced = smmDParseFenced(smmDFenceCurrent.fenced);
 int [item] closet;
 foreach it in fenced closet[it] = smmDFenceCloset(it);
 int [item] gone = smmDFenceWriteOffs(fenced, closet);
 if (count(gone) == 0) {
  if (count(fenced) > 0) print("smmDaily: the closet still holds fenced copies; nothing was written off (" + smmDFenceCurrent.fenced + ")", "red");
  return;
 }
 int [item] writtenOff = smmDParseFenced(smmDGet(kSmmDFenceWrittenOffKey));
 foreach it, amount in gone {
  print("smmDaily: accepted " + amount + " missing fenced " + it + "; the record no longer claims them.", "orange");
  writtenOff[it] += amount;
  remove fenced[it];
 }
 SmmDFenceState cleared = smmDFenceCopy(smmDFenceCurrent);
 cleared.fenced = smmDFencedToString(fenced);
 smmDFenceSave(cleared);
 smmDSet(kSmmDFenceWrittenOffKey, smmDFencedToString(writtenOff));
}

// Startup auto-unfence for a cleanly settled fence (direction == 0). Ambiguous
// mid-transfer states (direction != 0), open encounters, and missing copies
// still fail closed with an INVARIANT abort.
boolean smmDFenceAutoRecover(int round, boolean inChoice) {
 smmDFenceLoad();
 if (smmDFenceCurrent.direction != 0)
  smmDFenceAbort("smmDaily: pending fence transfer; inspect smmdaily fence-status, then smmdaily unfence to reconcile before running tasks");
 smmDSet(kSmmDFencedKey, smmDFenceCurrent.fenced);
 if (smmDFenceCurrent.fenced == "") return false;
 if (round > 0 || inChoice)
  smmDFenceAbort("smmDaily: cannot auto-unfence during an active fight or choice; resolve the encounter first");
 print("smmDaily: cleanly settled fence remains from an earlier run (" + smmDFenceCurrent.fenced + "); auto-unfencing.", "orange");
 smmDUnfence();
 if (smmDFenceCurrent.direction != 0 || smmDFenceCurrent.fenced != "")
  smmDFenceAbort("smmDaily: auto-unfence left fenced items unreconciled (" + smmDFenceCurrent.fenced + "); inspect smmdaily fence-status, then smmdaily unfence accept-missing if those copies are gone");
 return true;
}

boolean smmDFenceAutoRecover() {
 return smmDFenceAutoRecover(current_round(), handling_choice());
}

