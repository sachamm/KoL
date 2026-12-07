// Offline only: the next step of the Grandma and Mom Sea Monkees helper.
import <smmSeaFamily.ash>

int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL seaFamily: " + why); } }

string next(int stage, boolean note, boolean fuchsia, boolean chartreuse, boolean map, boolean glass, int dollars) {
	return smmSeaFamilyNextStep(stage, note, fuchsia, chartreuse, map, glass, dollars);
}

void main() {
	check(next(kMaxInt, false, false, false, false, false, 0) == "done", "a finished quest has nothing left");
	check(next(5, false, false, false, false, false, 0).starts_with("stop: "), "the helper does not start before the Outpost");
	check(next(-1, false, false, false, false, false, 0).starts_with("stop: "), "an unstarted quest stops");
	check(next(6, false, false, false, false, false, 0) == "outpost", "step6 searches the Outpost");
	check(next(7, true, false, true, false, false, 0) == "outpost", "the note alone sends the helper back for the yarns");
	check(next(7, true, true, true, false, false, 0) == "grandpa", "note and both yarns: ask Grandpa");
	check(next(7, false, false, false, true, false, 0) == "outpost", "with Grandma's map the Outpost is next");
	check(next(8, false, false, false, true, false, 0) == "outpost", "step8 rescues Grandma in the Outpost");
	check(next(9, false, false, false, false, false, 0) == "littleBrother", "step9 talks to Little Brother");
	check(next(10, false, false, false, false, false, 0) == "bigBrother", "step10 talks to Big Brother");
	check(next(11, false, false, false, false, false, 13) == "buyGlass", "13 sand dollars buy the black glass");
	check(next(11, false, false, false, false, false, 12).starts_with("stop: "), "12 sand dollars stop without a mall buy");
	check(next(11, false, false, false, false, true, 0) == "abyss", "an owned black glass goes straight to the Abyss");
	check(next(12, false, false, false, false, true, 0) == "abyss", "step12 looks for Mom in the Abyss");
	check(next(12, false, false, false, false, false, 50).starts_with("stop: "), "step12 without the glass stops");
	check(next(13, false, false, false, false, true, 0).starts_with("stop: "), "an unknown stage stops");
	check(smmSeaFamilyAdventures("outpost") && smmSeaFamilyAdventures("abyss") && !smmSeaFamilyAdventures("grandpa") && !smmSeaFamilyAdventures("buyGlass"), "only the Outpost and Abyss spend turns");
	check(smmSeaFamilyLocation("outpost") == $location[The Mer-Kin Outpost] && smmSeaFamilyLocation("abyss") == $location[The Caliginous Abyss] && smmSeaFamilyLocation("bigBrother") == $location[none], "steps map to their zones");
	int [item] empty;
	int [item] maskOnHand = {$item[crappy Mer-kin mask]: 1};
	int [item] helmetStored = {$item[aerated diving helmet]: 1};
	int [item] tankAndMask = {$item[old SCUBA tank]: 1, $item[crappy Mer-kin mask]: 1};
	item [int] order = smmSeaCastleGearOrder(true, tankAndMask, helmetStored, true);
	check(count(order) == 0, "a character who can already breathe underwater changes nothing before a castle visit");
	order = smmSeaCastleGearOrder(false, tankAndMask, empty, true);
	check(count(order) == 2 && order[0] == $item[old SCUBA tank] && order[1] == $item[crappy Mer-kin mask], "a land outfit tries the SCUBA tank, then the mask if the tank fails");
	order = smmSeaCastleGearOrder(false, maskOnHand, helmetStored, false);
	check(count(order) == 1 && order[0] == $item[crappy Mer-kin mask], "a stored helmet that cannot be pulled does not hide the mask in inventory");
	order = smmSeaCastleGearOrder(false, maskOnHand, helmetStored, true);
	check(count(order) == 2 && order[0] == $item[crappy Mer-kin mask] && order[1] == $item[aerated diving helmet], "gear on hand comes before gear that must be pulled from storage");
	order = smmSeaCastleGearOrder(false, empty, empty, true);
	check(count(order) == 0, "with no breathing gear the visit is not attempted");
	check(!smmSeaCanVisitCastle(), "logged out, with nothing worn, the native underwater test says no (a Crown of Ed outside fish mode would say no too)");
	check(smmSeaFamilyNextStep().starts_with("stop: "), "logged out, with no quest state, the live reader stops instead of aborting");
	print((failures == 0 ? "PASS" : "FAILED") + " smmSeaFamilyTest: " + checks + " checks");
}
