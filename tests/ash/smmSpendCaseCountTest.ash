// #591 (garden slot plan F9): after a whole gap is bought, the case itself
// holds the milestone. The Museum stock count takes in the closet and storage,
// so the deposit after a purchase pulls stored copies when they close the
// place, with the operating keep met from stored copies first. Logged out: the
// stock and every transfer come from the dcTransferTestMode fixture.
import <smmSpend.ash>
int checks;
int failures;
void check(boolean ok, string why) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + why); } }

int [string] operations;
boolean caseFixture(string operation, int quantity, item it) {
	operations[operation] += quantity;
	int moved = quantity;
	if (operation == "storage") { moved = min(moved, dcTestStock.storage); dcTestStock.storage -= moved; dcTestStock.inventory += moved; }
	else if (operation == "closet") { moved = min(moved, dcTestStock.closet); dcTestStock.closet -= moved; dcTestStock.inventory += moved; }
	else if (operation == "deposit") { moved = min(moved, dcTestStock.inventory); dcTestStock.inventory -= moved; dcTestStock.displayed += moved; }
	else abort("Unexpected operation in the case fixture: " + operation);
	return moved == quantity;
}
void stock(int inventory, int closet, int storage, int displayed) {
	dcTestStock = new DCOwnedStock(inventory, closet, storage, displayed, true, true);
	clear(operations);
}

void main() {
	// ---- the pure rule
	// The 12-23 bolder boulder case: one copy in storage, keep 1, the gap to the
	// top ten bought into the inventory. Before #591 the deposit held one back.
	check(smmSpendCaseDepositFrom(9, 1, 1, 0, 20, 9) == 9, "keep 1 met by the stored copy: all nine bought copies go in and the top ten is reached");
	check(smmSpendCaseDepositFrom(4, 4, 1, 3, 20, 10) == 7, "a gap covered partly from storage: four bought plus three stored, one stored copy kept");
	check(smmSpendCaseDepositFrom(4, 0, 1, 3, 20, 10) == 3, "nothing stored: the keep comes from the inventory as before");
	check(smmSpendCaseDepositFrom(2, 30, 1, 3, 20, 10) == 7, "storage is pulled only up to the milestone, never swept to first place");
	check(smmSpendCaseDepositFrom(2, 3, 1, 3, 20, 10) == 2, "stored copies that cannot close the place stay stored; the inventory still goes in");
	check(smmSpendCaseDepositFrom(30, 5, 1, 3, 20, 10) == 17, "the inventory still goes in up to the target (first place), as before");
	check(smmSpendCaseDepositFrom(4, 4, 1, 3, 3, 10) == 0, "a fully paused item (target = case) stays where it is");
	check(smmSpendCaseDepositFrom(4, 4, 1, 3, 10, 20) == 4, "a top10 item is not pulled toward first place");
	check(smmSpendCaseShortFrom(10, 9) == 1 && smmSpendCaseShortFrom(10, 10) == 0 && smmSpendCaseShortFrom(10, 12) == 0, "c* waits until the case holds the place");
	check(smmSpendPlacePrice(true, smmSpendCaseShortFrom(10, 9), 5000) == 0 && smmSpendPlacePrice(true, smmSpendCaseShortFrom(10, 10), 5000) == 10000,
		"a whole gap prices the Museum only once the case holds the milestone");

	// ---- the deposit after a purchase, through the shared transfer helper
	item it = $item[seal tooth];
	SmmMuseumGoal goal; goal.known = true; goal.first = 20; goal.first_minimum = 15; goal.tenth = 10; goal.keep = 20;
	smmMuseumGoals[it] = goal;
	smmMuseumKeeps[it] = 1;
	dcTransferTestMode = true; dcTestTransferAction = "caseFixture";
	smmMuseumTestMode = true; // the pause comes from smmMuseumTestPause
	try {
		// A gap covered partly from storage is closed in the case.
		stock(4, 0, 4, 3);
		check(smmSpendDeposit(it, goal.tenth) == 7 && dcTestStock.displayed == 10, "the bought gap is closed in the case: " + dcTestStock.displayed);
		check(operations["storage"] == 3 && dcTestStock.storage == 1 && dcTestStock.inventory == 0, "three stored copies pulled, the keep left in storage");
		// With a keep of 1 and one copy in storage, a bought gap reaches the top ten.
		stock(10, 0, 1, 0);
		check(smmSpendDeposit(it, goal.tenth) == 10 && dcTestStock.displayed == 10 && dcTestStock.storage == 1 && operations["storage"] == 0,
			"all ten bought copies go in; the stored copy is the keep");
		// The keep in the closet counts the same way.
		stock(10, 1, 0, 0);
		check(smmSpendDeposit(it, goal.tenth) == 10 && dcTestStock.closet == 1, "a closet copy meets the keep too");
		// A paused item stays in storage.
		smmMuseumTestPause[it.to_int()] = "all";
		stock(4, 0, 4, 3);
		check(smmSpendDeposit(it, goal.tenth) == 0 && dcTestStock.storage == 4 && dcTestStock.inventory == 4 && count(operations) == 0, "a paused item is neither pulled nor deposited");
		smmMuseumTestPause[it.to_int()] = "top10";
		stock(4, 0, 30, 12);
		check(smmSpendDeposit(it, goal.first) == 0 && dcTestStock.storage == 30, "a top10 item past the top ten stays in storage");
		remove smmMuseumTestPause[it.to_int()];
		// Locked storage (no mall access) is never counted as pullable.
		stock(4, 0, 4, 3); dcTestStock.storageAllowed = false;
		check(smmSpendDeposit(it, goal.tenth) == 3 && dcTestStock.displayed == 6 && dcTestStock.storage == 4, "locked storage stays put; the inventory above the keep goes in");

		// ---- the one-time repair: exact counts, never past the place
		stock(0, 0, 9, 5);
		check(smmSpendCloseCase(it, true) == 5 && count(operations) == 0 && dcTestStock.displayed == 5, "dry run: five to move, nothing moved");
		check(smmSpendCloseCase(it, false) == 5 && dcTestStock.displayed == 10 && dcTestStock.storage == 4, "exactly five go in; the rest stays stored");
		stock(0, 0, 3, 5);
		check(smmSpendCloseCase(it, false) == 0 && dcTestStock.storage == 3, "a place the copies cannot reach moves nothing");
		smmMuseumTestPause[it.to_int()] = "all";
		stock(0, 0, 9, 5);
		check(smmSpendCloseCase(it, false) == 0 && dcTestStock.storage == 9, "a paused item is left alone");
		remove smmMuseumTestPause[it.to_int()];
		stock(0, 0, 30, 12);
		check(smmSpendCloseCase(it, false) == 8 && dcTestStock.displayed == 20 && dcTestStock.storage == 22, "past the top ten the place is first, with its buffer");
		clear(operations);
		check(smmSpendCloseCase(it, false) == 0 && count(operations) == 0 && dcTestStock.displayed == 20, "run again, a case that holds the place moves nothing");
		stock(0, 0, 9, 25);
		check(smmSpendCloseCase(it, true) == 0 && smmSpendCloseCase(it, false) == 0 && count(operations) == 0, "nor does one past first place");
	} finally {
		dcTransferTestMode = false; dcTestTransferAction = "";
		smmMuseumTestMode = false; clear(smmMuseumTestPause);
		remove smmMuseumGoals[it]; remove smmMuseumKeeps[it];
	}

	// The portfolio deposits for the milestone it bought and prices it from the case.
	string src = file_to_buffer("scripts/smmSpend.ash").to_string();
	int at = src.index_of("\nvoid smmSpendPortfolio(");
	string portfolio = src.substring(at, src.index_of("\n}", at));
	check(portfolio.contains_text("smmSpendDeposit(it,milestone)") && portfolio.contains_text("smmSpendCaseShortFrom(milestone,"), "the portfolio deposits for its milestone and records c* only from the case");

	// ---- #703: inventoryFloor in smmSpendCaseDepositFrom, smmSpendDeposit, smmSpendDepositBought & smmSpendCloseCase
	check(smmSpendCaseDepositFrom(1, 1, 1, 0, 10, 5, 1) == 0, "inv=1, closet=1, keep=1, floor=1 non-closing deposits 0");
	check(smmSpendCaseDepositFrom(1, 1, 1, 0, 10, 1, 1) == 1, "inv=1, closet=1, keep=1, floor=1 closing deposits 1");
	check(smmSpendCaseDepositFrom(0, 2, 1, 0, 10, 1, 1) == 1, "inv=0, closet=2, keep=1, floor=1 closing deposits 1");
	check(smmSpendCaseDepositFrom(0, 1, 1, 0, 10, 1, 1) == 0, "inv=0, closet=1, keep=1, floor=1 closing deposits 0");
	check(smmSpendCaseDepositFrom(2, 0, 2, 0, 10, 1, 1) == 0 && smmSpendCaseDepositFrom(2, 1, 2, 0, 10, 1, 1) == 1, "keepFlex=1 can live in storage while floor=1 stays in inventory");

	item tattoo = to_item(12426); // Hellish tattoo (floor 1 when crimboCloseBuy != "off")
	if (tattoo != $item[none]) {
		SmmMuseumGoal tGoal; tGoal.known = true; tGoal.first = 5; tGoal.first_minimum = 3; tGoal.tenth = 1; tGoal.keep = 5;
		smmMuseumGoals[tattoo] = tGoal;
		smmMuseumKeeps[tattoo] = 1;
		dcTransferTestMode = true; dcTestTransferAction = "caseFixture";
		smmMuseumTestMode = true;
		clear(smmMuseumTestSettings);
		try {
			// inv=1, closet=1, floor=1, closing milestone=1 -> pulls 1 from closet, deposits 1, leaves inv=1
			stock(1, 1, 0, 0);
			check(smmSpendDeposit(tattoo, tGoal.tenth) == 1 && dcTestStock.displayed == 1 && dcTestStock.inventory == 1 && dcTestStock.closet == 0,
				"floored item closing milestone pulls closet and leaves inv=1");
			// smmSpendDepositBought with inv=1, floor=1 never deposits the floored copy
			stock(1, 0, 0, 0);
			check(smmSpendDepositBought(tattoo, 1, tGoal.tenth) == 0 && dcTestStock.displayed == 0 && dcTestStock.inventory == 1,
				"smmSpendDepositBought never breaches inventory floor");
		} finally {
			dcTransferTestMode = false; dcTestTransferAction = "";
			smmMuseumTestMode = false; clear(smmMuseumTestSettings);
			remove smmMuseumGoals[tattoo]; remove smmMuseumKeeps[tattoo];
		}
	}

	if (failures == 0) print("PASS smmSpendCaseCountTest: " + checks + " checks");
	else print("FAILED smmSpendCaseCountTest: " + failures + " of " + checks + " checks", "red");
}
