// The Eternity Codpiece (2026 Item of the Year, #642): what its five gem slots
// hold, and what that means for scripts that wear a gem as its own accessory.
//
// KoLmafia keeps the gems in $slot[codpiece1] to $slot[codpiece5] (read from
// api.php's "eternitycod" and inventory.php?action=docodpiece) whether or not
// the codpiece is worn. Two consequences, both checked offline in
// tests/ash/smmCodpieceTest.ash against KoLmafia r29555:
//
// - The maximizer credits the gems. Its pre-filter scores the codpiece on its
//   own All Attributes +5, but that only drops items that would lower the score;
//   the shortlist is then ranked by speculating each item in the current
//   equipment, codpiece slots included. So "item" picks a codpiece holding a
//   massive gemstone over +5 accessories, with no bonus. A "bonus" would count
//   the gems twice, so the scripts add none.
// - A gem that is also equipment (Heartstone, blood cubic zirconia, Peridot of
//   Peril) and sits in the codpiece is counted by equipped_amount() and
//   available_amount() (have_equipped() and item_amount() say no), and the
//   maximizer plans to wear it ("fail & equip acc1 Peridot of Peril"), an
//   equip it cannot carry out. The helpers below count only copies outside the
//   codpiece, and smmCodpieceExcludeHeld() keeps such a gem out of a max string.
//
// The IoTM gems stay out of the codpiece while their workers wear them as
// separate accessories (docs/iotm-completion-audit.md, "The Eternity Codpiece").
// A worker that finds one in it skips that work and says how to take it out.

// The IoTM gems the route and the completion phase wear as accessories.
boolean [item] kSmmCodpieceIotmGems = $items[Heartstone, blood cubic zirconia, Peridot of Peril];

// The gem in each slot; $item[none] for an empty one.
item [slot] smmCodpieceGems() {
	item [slot] gems;
	foreach s in $slots[codpiece1, codpiece2, codpiece3, codpiece4, codpiece5]
		gems[s] = equipped_item(s);
	return gems;
}

int smmCodpieceHeldIn(item it, item [slot] gems) {
	int held = 0;
	if (it == $item[none]) return 0;
	foreach s, gem in gems
		if (gem == it) held++;
	return held;
}

slot smmCodpieceSlotIn(item it, item [slot] gems) {
	if (it == $item[none]) return $slot[none];
	foreach s, gem in gems
		if (gem == it) return s;
	return $slot[none];
}

// Copies of it in the codpiece's gem slots.
int smmCodpieceHeld(item it) { return smmCodpieceHeldIn(it, smmCodpieceGems()); }

// Copies worn in an ordinary slot: equipped_amount() without the codpiece's.
int smmWornAmount(item it) { return max(0, equipped_amount(it) - smmCodpieceHeld(it)); }

// Copies a script can put on: available_amount() without the codpiece's.
int smmWearableAmount(item it) { return max(0, available_amount(it) - smmCodpieceHeld(it)); }

// "" unless every copy of it is in the codpiece; then what to do about it.
string smmCodpieceHeldNoteFor(item it, item [slot] gems, int wearable) {
	slot at = smmCodpieceSlotIn(it, gems);
	if (at == $slot[none] || wearable > 0) return "";
	return it + " is in The Eternity Codpiece (" + at + "), where it cannot be worn as an accessory; "
		+ "take it out with \"unequip " + at + "\" to let this work run (#642)";
}
string smmCodpieceHeldNote(item it) {
	return smmCodpieceHeldNoteFor(it, smmCodpieceGems(), smmWearableAmount(it));
}

// The max string with "-equip <gem>" for each gem that is equipment, sits in
// the codpiece and has no other copy (wearable[gem] < 1), unless the string
// already names it. The codpiece is still scored with that gem's enchantment.
string smmCodpieceExcludeHeldFrom(string maxString, item [slot] gems, int [item] wearable) {
	string result = maxString;
	boolean [item] done;
	foreach s, gem in gems {
		if (gem == $item[none] || (done contains gem) || to_slot(gem) == $slot[none]) continue;
		done[gem] = true;
		if (wearable[gem] > 0) continue;
		if (result.to_lower_case().contains_text("equip " + gem.to_string().to_lower_case())) continue;
		result = result == "" ? "-equip " + gem : result + ", -equip " + gem;
	}
	return result;
}
string smmCodpieceExcludeHeld(string maxString) {
	item [slot] gems = smmCodpieceGems();
	int [item] wearable;
	foreach s, gem in gems
		if (gem != $item[none]) wearable[gem] = max(0, available_amount(gem) - smmCodpieceHeldIn(gem, gems));
	return smmCodpieceExcludeHeldFrom(maxString, gems, wearable);
}

// completion.read's "codpiece" line: what each slot holds and the next step.
// owned counts the codpieces KoLmafia sees anywhere; the gems are read even
// without one, since KoLmafia keeps them apart from the item. {0: state, 1: next}
string [int] smmCodpieceReadRow(item [slot] gems, int owned) {
	string state;
	int gemstones = 0;
	int filled = 0;
	slot open = $slot[none];
	slot iotmAt = $slot[none];
	foreach s in $slots[codpiece1, codpiece2, codpiece3, codpiece4, codpiece5] {
		item gem = gems[s];
		state += (state == "" ? "" : ", ") + s + " " + (gem == $item[none] ? "empty" : gem.to_string());
		if (gem != $item[none]) filled++;
		if (gem == $item[massive gemstone]) gemstones++;
		else if (open == $slot[none]) open = s;
		if ((kSmmCodpieceIotmGems contains gem) && iotmAt == $slot[none]) iotmAt = s;
	}
	string [int] row;
	if (owned < 1 && filled == 0) {
		row[0] = "not found, so its gems are unknown (see the ownership line)";
		row[1] = "";
		return row;
	}
	row[0] = state + "; " + gemstones + " of 5 massive gemstones";
	if (iotmAt != $slot[none])
		row[1] = "take the " + gems[iotmAt] + " out with \"unequip " + iotmAt + "\": the route and the completion phase wear it as an accessory";
	else if (gemstones < 5)
		row[1] = "fill " + open + (gemstones == 4 ? " with a massive gemstone" : " and the other slots with massive gemstones") + " (\"equip " + open + " massive gemstone\"; the steps are on #642)";
	else row[1] = "";
	return row;
}
