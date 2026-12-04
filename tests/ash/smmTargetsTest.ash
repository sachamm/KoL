// Offline tests for the IoTM package lookup in scripts/smmTargets.ash.
import <smmTargets.ash>

int checks = 0;
int failures = 0;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL " + what, "red");
	}
}

void main() {
	item tote = $item[January's Garbage Tote];
	item box = $item[January's Garbage Tote (unopened)];
	check(count(iotmItems()) > 100, "the IoTM map is shared: " + count(iotmItems()) + " packages");
	check(smmTGPackage(tote) == box, "an opened IoTM names its package");
	check(smmTGPackage(box) == $item[none], "a package is not its own product");
	check(smmTGPackage($item[seal tooth]) == $item[none], "an ordinary item has no package");
	check(!is_tradeable(tote) && is_tradeable(box), "the tote cannot be traded, its package can");
	check(smmTGAcquire(tote) == "package-buy" && smmTGBuyable(tote), "so Meat can get the tote: " + smmTGAcquire(tote));
	check(smmTGKind(tote) == "buyable", "and the register leaves it out: " + smmTGKind(tote));
	check(smmTGSource(tote).contains_text("Garbage Tote (unopened)"), "its source is the package: " + smmTGSource(tote));
	check(smmTGAcquire($item[seal tooth]) == "mall", "a tradeable item is still a mall item");

	check(smmTGDaysTo(0, 0, 0) == 0, "no shortfall takes no days");
	check(smmTGDaysTo(10, 0, 5) == -1 && smmTGDaysTo(10, 4, 0) == -1, "nothing measured, no estimate");
	check(smmTGDaysTo(10, 4, 2) == 5, "ten short at two a day is five days");
	check(smmTGDayGain(3, 5) == 2 && smmTGDayGain(5, 3) == 0 && smmTGDayGain(4, 4) == 0, "a day's net gain, never negative");
	check(smmTGDayAdd(2, 0) == 2 && smmTGDayAdd(3, 2) == 1 && smmTGDayAdd(2, 2) == 0 && smmTGDayAdd(1, 2) == 0, "a second close books only the new gain");
	check(smmTGDayClose("no-such-epoch") == 0, "no opening snapshot: nothing booked");
	check(smmTGDaysTo(10, 3, 1) == 4, "a part day counts as a day");
	check(smmTGMeasured($item[seal tooth]) == "", "an item never logged has no measured line");

	if (failures == 0) print("PASS smmTargetsTest: " + checks + " checks", "green");
	else print("FAIL smmTargetsTest: " + failures + " of " + checks + " checks failed", "red");
}
