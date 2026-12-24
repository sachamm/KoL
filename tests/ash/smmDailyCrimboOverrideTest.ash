// The smmDCItem test override (#393, council plan 5.1 fallback): on a
// KoLmafia that predates Crimbo 2026 (CI's r29462, until #470) the store, shop
// and vapor paths stop at "this KoLmafia does not know ...". With stand-in
// items they run logged out to their end and, owning nothing, act on nothing.
// CI's r29555 knows the items; a $item[none] stand-in hides them again.
import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks++; if (!ok) { failures++; print("FAIL: " + why); } }

int countPrefixed(string prefix) {
	int n = 0;
	foreach name in smmDTestProps if (name.starts_with(prefix)) n += 1;
	return n;
}

void main() {
	string epoch = "20261221:231:1";
	smmDTestEpoch = epoch;

	// What this KoLmafia resolves on its own: the real items on CI's r29555
	// (none on a jar older than Crimbo 2026).
	item nativeRuby = smmDCItem("Hell ruby");
	item nativeVapor = smmDCItem("chicken vapor");

	// A live run never reads the map, even when something filled it.
	smmDTestMode = false;
	smmDCItemTestOverride["hell ruby"] = $item[hot wad];
	smmDCItemTestOverride["seal-clubbing club"] = $item[hot wad];
	check(smmDCItem("Hell ruby") == nativeRuby && smmDCItem("seal-clubbing club") == $item[seal-clubbing club], "outside smmDTestMode the override is ignored");
	clear(smmDCItemTestOverride);

	smmDTestMode = true;
	clear(smmDTestProps);
	check(smmDCItem("Hell ruby") == nativeRuby && smmDCItem("chicken vapor") == nativeVapor, "an empty override changes nothing in test mode");
	// A $item[none] stand-in hides an item this KoLmafia knows.
	smmDCItemTestOverride["hell ruby"] = $item[none];
	smmDCItemTestOverride["chicken vapor"] = $item[none];
	check(smmDCItem("Hell ruby") == $item[none] && smmDCStoreReady() != "" && smmDCVaporReady() != "" && smmDCShopReady().contains_text("A Demonic Store"),
		"with the items unknown the store, shop and vapor tasks wait for a newer KoLmafia");
	clear(smmDCItemTestOverride);

	smmDCItemTestOverride["hell diamond"] = $item[twinkly wad];
	smmDCItemTestOverride["hell ruby"] = $item[hot wad];
	smmDCItemTestOverride["hell sapphire"] = $item[cold wad];
	smmDCItemTestOverride["hell emerald"] = $item[stench wad];
	smmDCItemTestOverride["hell hematite"] = $item[spooky wad];
	smmDCItemTestOverride["hell amethyst"] = $item[sleaze wad];
	smmDCItemTestOverride["chicken vapor"] = $item[fortune cookie];
	smmDCItemTestOverride["bottle of lacryma diaboli"] = $item[bottle of whiskey];

	check(smmDCItem("Hell ruby") == $item[hot wad] && smmDCItem("hell RUBY") == $item[hot wad], "a stand-in resolves by name, case ignored");
	check(smmDCItem("seal-clubbing club") == $item[seal-clubbing club] && smmDCItem("seal-clubbing") == $item[none], "names without a stand-in keep the exact-name rule");

	// crimbo.store: ready, runs to its daily mark, lists nothing it does not own
	check(smmDCStoreReady() == "", "crimbo.store is ready with stand-ins: " + smmDCStoreReady());
	smmDCStore();
	check(smmDGet(kSmmDCStoreKey) == epoch, "crimbo.store runs to its daily mark");
	check(countPrefixed("_smm.daily.crimboListed.") == 0 && smmDGet("smm.daily.crimboManagedShop") == "", "crimbo.store lists and manages nothing it does not own");

	// crimbo.shop: runs every row to its daily mark and makes nothing.
	// r29555 knows A Demonic Store and, logged out, calls it accessible (only
	// a removed zone is not), so the task is ready and every row is reached.
	check(smmDCShopReady() == "", "crimbo.shop is ready with stand-ins: " + smmDCShopReady());
	smmDCShopEarly();
	smmDCShop();
	check(smmDGet(kSmmDCShopEarlyKey) == epoch && smmDGet(kSmmDCShopKey) == epoch, "crimbo.shop.early and crimbo.shop.close run to their daily marks");
	check(countPrefixed("_smm.daily.crimboMade") == 0, "crimbo.shop makes nothing without the store");

	// crimbo.vapor: the item gate opens, every way is a confirmed no_tx
	check(smmDCVaporReady() == "", "crimbo.vapor is ready with stand-ins: " + smmDCVaporReady());
	item vapor = smmDCItem("chicken vapor");
	check(smmDCVaporAcquireState("owned", vapor, 4500, 0) == "no_tx", "no owned spare vapor: no_tx");
	check(smmDCVaporAcquireState("rubies", vapor, 4500, 0) == "no_tx", "no spare rubies: no_tx");
	check(smmDGet(kSmmDCVaporAttemptKey) == "", "no attempt is recorded when nothing was tried");
	check(smmDCShouldDeferVapor(false, smmDCItem("Hell ruby") != $item[none]), "a known ruby lets an unused vapor be deferred to the labyrinth");
	check(!smmDCVaporRetryDeferred(50000.0), "the deferred retry needs today's deferral");
	smmDSet(kSmmDCVaporDeferredKey, epoch);
	check(!smmDCVaporRetryDeferred(50000.0) && smmDGet(kSmmDCVaporAttemptKey) == "", "and spare rubies; it records no attempt");

	clear(smmDCItemTestOverride);
	check(smmDCItem("Hell ruby") == nativeRuby && smmDCItem("chicken vapor") == nativeVapor, "clearing the override restores this KoLmafia's own view");
	clear(smmDTestProps);
	smmDTestEpoch = "";
	smmDTestMode = false;
	if (failures == 0) print("PASS smmDailyCrimboOverrideTest: " + checks + " checks");
	else print("FAILED smmDailyCrimboOverrideTest: " + failures + " of " + checks);
}
