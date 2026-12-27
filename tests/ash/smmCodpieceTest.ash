// Offline test for The Eternity Codpiece's gems (#642): scripts/smmCodpiece.ash,
// the IoTM gem workers' counts and an smm item outfit, in KoLmafia r29555.
// It runs alone in the "codpiece" worker of tests/smmdaily-tests.sh: it adds
// items with KoLmafia's "test inventory add" and fills the gem slots by parsing
// a codpiece page (choice 1588) that it writes itself, so it must not share a
// KoLmafia with other tests. Nothing logs in.
import <smmDailyTasks.ash>

int checks = 0;
int failures = 0;
void check(boolean ok, string why) {
	checks++;
	if (!ok) {
		failures++;
		print("FAIL: " + why, "red");
	}
}

string kSmmCPTPage = "smm-codpiece-test.html";

// One gem slot as the codpiece page shows it: the mounted gem is the selected option.
string smmCPTSlot(int which, item gem) {
	string option = gem == $item[none] ? "" : "<option selected disabled  value=\"" + gem.to_int() + "\">" + gem + "</option>";
	return "<form action=\"choice.php\" method=\"post\"><input type=\"hidden\" name=\"whichchoice\" value=\"1588\" />"
		+ "<input type=\"hidden\" name=\"option\" value=\"1\" /><input type=\"hidden\" name=\"which\" value=\"" + which + "\" />"
		+ "<select name=\"iid\">" + option + "</select><input type=\"submit\" value=\"Replace\" class=\"button\"/></form>";
}

// Sets KoLmafia's codpiece slots the way a visit to inventory.php?action=docodpiece does.
void smmCPTFill(item g1, item g2, item g3, item g4, item g5) {
	buffer page;
	page.append("<html><head><title>Decorate Your Eternity Codpiece</title></head><body>");
	page.append(smmCPTSlot(1, g1));
	page.append(smmCPTSlot(2, g2));
	page.append(smmCPTSlot(3, g3));
	page.append(smmCPTSlot(4, g4));
	page.append(smmCPTSlot(5, g5));
	page.append("</body></html>");
	check(buffer_to_file(page, kSmmCPTPage), "the codpiece page fixture was written");
	cli_execute("test load " + kSmmCPTPage);
	cli_execute("test visit-choice");
}

// What a simulated maximize would put on.
boolean [item] smmCPTPlanned(string spec) {
	boolean [item] planned;
	foreach i, rec in maximize(spec, 0, 0, true, true)
		if (rec.item != $item[none] && rec.display.contains_text("equip ")) planned[rec.item] = true;
	return planned;
}
// Whether it plans to put on an IoTM gem as an accessory. Logged out, the plan
// also "fails" on gear the outfit asks for and the test character lacks.
boolean smmCPTPlansIotmGem(string spec) {
	foreach it in smmCPTPlanned(spec)
		if (kSmmCodpieceIotmGems contains it) return true;
	return false;
}

void main() {
	item codpiece = $item[The Eternity Codpiece];
	item gemstone = $item[massive gemstone];
	item peridot = $item[Peridot of Peril];
	item heart = $item[Heartstone];
	item bcz = $item[blood cubic zirconia];
	item sash = $item[Mayor Ghost's sash];

	// --- the pure helpers -----------------------------------------------------
	item [slot] gems;
	int [item] wearable;
	check(smmCodpieceExcludeHeldFrom("item", gems, wearable) == "item", "an empty codpiece leaves the max string alone");
	gems[$slot[codpiece1]] = gemstone; gems[$slot[codpiece2]] = peridot; gems[$slot[codpiece3]] = $item[none];
	gems[$slot[codpiece4]] = heart; gems[$slot[codpiece5]] = heart;
	check(smmCodpieceExcludeHeldFrom("item", gems, wearable) == "item, -equip Peridot of Peril, -equip Heartstone",
		"held equipment gems are kept out once each, a massive gemstone (not equipment) is not: " + smmCodpieceExcludeHeldFrom("item", gems, wearable));
	check(smmCodpieceExcludeHeldFrom("", gems, wearable) == "-equip Peridot of Peril, -equip Heartstone", "an empty max string gets only the exclusions");
	wearable[peridot] = 1;
	check(smmCodpieceExcludeHeldFrom("item", gems, wearable) == "item, -equip Heartstone", "a gem with a copy outside the codpiece stays available");
	wearable[peridot] = 0;
	check(smmCodpieceExcludeHeldFrom("item, equip Peridot of Peril", gems, wearable) == "item, equip Peridot of Peril, -equip Heartstone",
		"a max string that asks for the gem is not contradicted");
	check(smmCodpieceExcludeHeldFrom("item, -equip peridot of peril", gems, wearable) == "item, -equip peridot of peril, -equip Heartstone",
		"a gem the max string already excludes is not repeated");
	check(!smmCodpieceExcludeHeldFrom("item", gems, wearable).contains_text("bonus"), "the codpiece gets no bonus: the maximizer already scores its gems");
	check(smmCodpieceHeldIn(heart, gems) == 2 && smmCodpieceHeldIn(peridot, gems) == 1 && smmCodpieceHeldIn(bcz, gems) == 0
		&& smmCodpieceHeldIn($item[none], gems) == 0, "held copies are counted per gem, empty slots are not");
	check(smmCodpieceSlotIn(peridot, gems) == $slot[codpiece2], "the slot holding a gem is found");
	string note = smmCodpieceHeldNoteFor(peridot, gems, 0);
	check(note.contains_text("codpiece2") && note.contains_text("unequip codpiece2"), "the note names the slot and the command that frees it: " + note);
	check(smmCodpieceHeldNoteFor(peridot, gems, 1) == "", "no note while another copy can be worn");
	check(smmCodpieceHeldNoteFor(bcz, gems, 0) == "", "no note for a gem that is not in the codpiece");
	check(count(kSmmCodpieceIotmGems) == 3 && (kSmmCodpieceIotmGems contains heart) && (kSmmCodpieceIotmGems contains bcz)
		&& (kSmmCodpieceIotmGems contains peridot), "the IoTM gems are the Heartstone, the zirconia and the Peridot");

	// completion.read's codpiece line
	item [slot] none;
	string [int] row = smmCodpieceReadRow(none, 0);
	check(row[0].contains_text("not found") && row[1] == "", "no codpiece and no gems: the line says the gems are unknown");
	row = smmCodpieceReadRow(none, 1);
	check(row[0] == "codpiece1 empty, codpiece2 empty, codpiece3 empty, codpiece4 empty, codpiece5 empty; 0 of 5 massive gemstones"
		&& row[1].contains_text("\"equip codpiece1 massive gemstone\""), "an empty codpiece lists five empty slots and how to fill the first: " + row[0] + " / " + row[1]);
	row = smmCodpieceReadRow(gems, 1);
	check(row[0] == "codpiece1 massive gemstone, codpiece2 Peridot of Peril, codpiece3 empty, codpiece4 Heartstone, codpiece5 Heartstone; 1 of 5 massive gemstones",
		"each slot is listed: " + row[0]);
	check(row[1].contains_text("Peridot of Peril") && row[1].contains_text("\"unequip codpiece2\""), "an IoTM gem held comes first in the next step: " + row[1]);
	item [slot] five;
	foreach s in $slots[codpiece1, codpiece2, codpiece3, codpiece4, codpiece5] five[s] = gemstone;
	row = smmCodpieceReadRow(five, 0);
	check(row[0].ends_with("5 of 5 massive gemstones") && row[1] == "", "five massive gemstones need nothing more, even with the codpiece itself unread");
	five[$slot[codpiece4]] = $item[none];
	row = smmCodpieceReadRow(five, 1);
	check(row[1].starts_with("fill codpiece4 with a massive gemstone"), "one slot left asks for one gemstone: " + row[1]);

	// --- KoLmafia's maximizer and counts, logged out --------------------------
	foreach it in $items[The Eternity Codpiece, Mayor Ghost's sash, plastic detective badge, observational glasses, tiny die-cast goose a-laying]
		cli_execute("test inventory add " + it);
	check(item_amount(codpiece) == 1 && item_amount(sash) == 1, "the test inventory holds the codpiece and Mayor Ghost's sash");
	// One of the item-weighted smm outfits: smmUnrestricted.ash's item farming
	// dresses with selector "item" and this, which maximizerStringForDressup()
	// joins first. (Its location extras need a logged-in character: logged out
	// the quest preferences it reads are unset.)
	string outfit = maxStringAppend("item", "0.5 meat, -equip Kramco Sausage-o-Matic&trade;, -equip \"i voted!\" sticker");
	print("smm item outfit: " + outfit);
	check(outfit.starts_with("item") && outfit.contains_text("0.5 meat"), "the smm item outfit weights item drop: " + outfit);

	check(!(smmCPTPlanned(smmCodpieceExcludeHeld(outfit)) contains codpiece), "an empty codpiece is not worn for items");

	smmCPTFill(gemstone, gemstone, gemstone, gemstone, gemstone);
	check(smmCodpieceHeld(gemstone) == 5 && equipped_item($slot[codpiece3]) == gemstone, "the page fixture fills all five slots");
	check(numeric_modifier("EternityCodpiece:massive gemstone", "Item Drop") == 10.0, "a massive gemstone gives Item Drop +10 in the codpiece");
	string fiveOutfit = smmCodpieceExcludeHeld(outfit);
	check(fiveOutfit == outfit, "massive gemstones add nothing to the max string");
	boolean [item] planned = smmCPTPlanned(fiveOutfit);
	check(planned contains codpiece, "the smm item outfit wears the codpiece with five massive gemstones, with no bonus");
	check(!smmCPTPlansIotmGem(fiveOutfit), "and plans no IoTM gem");

	// The IoTM gems in the codpiece, with no other copy.
	smmCPTFill(bcz, gemstone, $item[none], heart, peridot);
	check(equipped_amount(peridot) == 1 && available_amount(heart) == 1 && item_amount(peridot) == 0 && !have_equipped(peridot),
		"KoLmafia counts a held gem as equipped and available, though it is neither worn nor in inventory");
	check(smmCodpieceHeld(peridot) == 1 && smmWornAmount(peridot) == 0 && smmWearableAmount(peridot) == 0,
		"the Peridot in the codpiece is neither worn nor wearable");
	check(smmWearableAmount(heart) == 0 && smmWearableAmount(bcz) == 0 && smmWornAmount(heart) == 0, "nor are the Heartstone and the zirconia");
	check(smmWearableAmount(codpiece) == 1, "the codpiece itself is wearable");
	check(!smmCHasHeartstone() && !smmCHeartstoneNeeded(), "the completion phase does not count a Heartstone held in the codpiece");
	check(!smmCPeridotZone($location[The Haunted Pantry]), "the locket sweep does not plan the Peridot held in the codpiece");
	check(!smmIREquip(peridot) && !smmIREquip(heart) && !smmIREquip(bcz), "the route's equip refuses a gem held in the codpiece without asking the game");
	check(smmCodpieceHeldNote(peridot).contains_text("unequip codpiece5"), "and says how to take the Peridot out");
	print("KoLmafia plans to wear the held Peridot as well: " + (smmCPTPlanned(outfit) contains peridot));
	string heldOutfit = smmCodpieceExcludeHeld(outfit);
	check(heldOutfit.contains_text("-equip Peridot of Peril") && heldOutfit.contains_text("-equip Heartstone")
		&& heldOutfit.contains_text("-equip blood cubic zirconia"), "the held IoTM gems are kept out of the outfit: " + heldOutfit);
	check(!smmCPTPlansIotmGem(heldOutfit), "so the maximizer does not plan to put on a gem it cannot reach");
	check(smmCPTPlanned(heldOutfit) contains codpiece, "and still wears the codpiece for its massive gemstone");

	// A loose Peridot as well: that copy can be worn.
	cli_execute("test inventory add Peridot of Peril");
	check(smmWearableAmount(peridot) == 1 && smmCodpieceHeldNote(peridot) == "", "a Peridot outside the codpiece is wearable again");
	check(!smmCodpieceExcludeHeld(outfit).contains_text("-equip Peridot of Peril"), "and is no longer kept out of the outfit");

	// Baseball Diamond held in the codpiece (#726): neither worn nor wearable.
	item diamond = $item[Baseball Diamond];
	smmCPTFill(diamond, gemstone, gemstone, gemstone, gemstone);
	check(smmCodpieceHeld(diamond) == 1 && smmWornAmount(diamond) == 0 && smmWearableAmount(diamond) == 0,
		"Baseball Diamond held in the codpiece is neither worn nor wearable");
	check(!smmBaseballDiamondWearable(), "Baseball Diamond recruitment refuses a copy held in the codpiece");
	check(smmCodpieceExcludeHeld(outfit).contains_text("-equip Baseball Diamond"),
		"codpiece-held Baseball Diamond is excluded from outfits");

	if (failures == 0) print("PASS smmCodpieceTest: " + checks + " checks");
	else print("FAILED smmCodpieceTest: " + failures + " of " + checks);
}
