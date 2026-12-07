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
	boolean [item] none;
	boolean [item] masks = {$item[Mer-kin scholar mask]: true, $item[crappy Mer-kin mask]: true};
	boolean [item] tank = {$item[old SCUBA tank]: true, $item[crappy Mer-kin mask]: true};
	check(smmSeaCastleGear(true, tank) == $item[none], "a character who can already breathe underwater changes nothing before a castle visit");
	check(smmSeaCastleGear(false, tank) == $item[old SCUBA tank], "a land outfit puts on the SCUBA tank first");
	check(smmSeaCastleGear(false, masks) == $item[crappy Mer-kin mask], "without a tank, an owned Mer-kin mask is used");
	check(smmSeaCastleGear(false, none) == $item[none], "with no breathing gear the visit is not attempted");
	check(smmSeaFamilyNextStep().starts_with("stop: "), "logged out, with no quest state, the live reader stops instead of aborting");
	print((failures == 0 ? "PASS" : "FAILED") + " smmSeaFamilyTest: " + checks + " checks");
}
