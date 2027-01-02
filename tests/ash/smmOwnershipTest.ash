// Offline tests for completion.read's ownership check (#641):
// scripts/smmOwnership.ash. The holdings are made up here; nothing reads the game.
import <smmOwnership.ash>
import <smmIotmItems.ash>

int checks;
int failures;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL " + what, "red");
	}
}

boolean has(string text, string part) { return contains_text(text, part); }

void main() {
	// The list is the statement's (docs/iotm-completion-audit.md, Ownership).
	check(count(kSmmOwnIotm) == 123, "123 Items of the Month are covered, not " + count(kSmmOwnIotm));
	check(count(kSmmOwnIoty) == 7, "7 Items of the Year are covered, not " + count(kSmmOwnIoty));
	check(count(kSmmOwnNot) == 7, "7 items are listed as not owned, not " + count(kSmmOwnNot));

	// Every name resolves in KoLmafia's data.
	boolean [string] gardens = $strings[thanksgarden, grass, mushroom, rock, black_rose, beer];
	foreach list in $strings[iotm, ioty, not] foreach box, spec in smmOwnRows(list) {
		foreach i, t in smmOwnTokens(spec) {
			string kind = smmOwnKind(t);
			string value = smmOwnValue(t);
			boolean ok = false;
			if (kind == "") ok = value.to_item() != $item[none] && value.to_item() != box;
			else if (kind == "fam") ok = value.to_familiar() != $familiar[none];
			else if (kind == "skill") ok = value.to_skill() != $skill[none];
			else if (kind == "pref") ok = create_matcher("^[A-Za-z_]+$", value).find();
			else if (kind == "garden") ok = gardens contains value;
			else if (kind == "mail") ok = kSmmDENames contains value.to_int();
			check(ok, box + ": '" + t + "' names something KoLmafia knows");
		}
		foreach other in $strings[iotm, ioty, not]
			if (other != list) check(!(smmOwnRows(other) contains box), box + " is in one list only");
	}

	// The exceptions and the items the statement does not cover stay out.
	foreach it in $items[Horsery contract, packaged Portable Laughing Stock, crated wardrobe-o-matic, Allied Radio Backpack Pack,
		Xi Receiver Unit, Gordon Beer's Beer Garden Catalog, lucky Tam O'Shatner, hopeful candle, kerosene-soaked skip, elf sleeper agent,
		Clan Carnival Game, clan underground fireworks shop, photo booth sized crate, potted tea tree, deed to Oliver's Place]
		check(!(kSmmOwnIotm contains it) && !(kSmmOwnIoty contains it), it + " is not covered");
	check(kSmmOwnNot contains $item[Horsery contract] && kSmmOwnNot contains $item[packaged Portable Laughing Stock], "the two exceptions are looked for as not owned");
	check(kSmmOwnIotm contains $item[Dear Past Self Package] && kSmmOwnIotm contains $item[boxed Hell's Bell Choir]
		&& kSmmOwnIotm contains $item[packaged pegasus petasus]
		&& kSmmOwnIoty contains $item[Retrospecs try-at-home kit] && kSmmOwnIoty contains $item[discreetly-wrapped Eternity Codpiece],
		"the first and last items of both ranges are covered");

	// Against smmIotmItems.ash: every package there from the Dear Past Self
	// Package on is covered, apart from the six the statement leaves out, and
	// every covered package is in smmIotmItems.ash.
	boolean [item] leftOut = $items[Clan Carnival Game, clan underground fireworks shop, photo booth sized crate,
		hopeful candle, kerosene-soaked skip, elf sleeper agent];
	int first = $item[Dear Past Self Package].to_int();
	foreach box in iotmItems() if (box.to_int() >= first)
		check((kSmmOwnIotm contains box) || (kSmmOwnIoty contains box) || (leftOut contains box), box + " from smmIotmItems.ash is covered or left out on purpose");
	foreach box in kSmmOwnIotm check(iotmItems() contains box, box + " is an Item of the Month smmIotmItems.ash knows");
	foreach box in kSmmOwnIoty check(iotmItems() contains box, box + " is an Item of the Year smmIotmItems.ash knows");

	// Where each kind of evidence is found.
	SmmOwnHoldings h;
	h.read = true;
	h.mailRead = true;
	h.places[$item[boxed Hell's Bell Choir]] = "inventory 1";
	h.places[$item[pegasus petasus]] = "worn 1";
	h.places[$item[Time-Spinner]] = "storage 1, display 1";
	h.places[$item[A Guide to Burning Leaves]] = "installed";
	h.places[$item[miniature crystal ball]] = "on Hobo in Sheep's Clothing";
	h.places[$item[autumn-aton]] = "inventory 1";
	h.terrarium[$familiar[Grey Goose]] = true;
	h.terrarium[$familiar[Hobo in Sheep's Clothing]] = true;
	h.prefs["hasAutumnaton"] = true;
	h.skills[$skill[Just the Facts]] = true;
	h.garden = "mushroom";
	h.mail[4] = true;
	check(smmOwnWhere($item[boxed Hell's Bell Choir], kSmmOwnIotm[$item[boxed Hell's Bell Choir]], h) == "package: boxed Hell's Bell Choir (inventory 1)",
		"a package still held is marked as one: " + smmOwnWhere($item[boxed Hell's Bell Choir], kSmmOwnIotm[$item[boxed Hell's Bell Choir]], h));
	check(smmOwnWhere($item[packaged pegasus petasus], kSmmOwnIotm[$item[packaged pegasus petasus]], h) == "pegasus petasus (worn 1)",
		"pegasus petasus resolves from its opened hat: " + smmOwnWhere($item[packaged pegasus petasus], kSmmOwnIotm[$item[packaged pegasus petasus]], h));
	check(smmOwnWhere($item[Dear Past Self Package], kSmmOwnIotm[$item[Dear Past Self Package]], h) == "Time-Spinner (storage 1, display 1)",
		"an opened item shows every place it is in");
	check(smmOwnWhere($item[A Guide to Burning Leaves], kSmmOwnIotm[$item[A Guide to Burning Leaves]], h) == "A Guide to Burning Leaves (installed)",
		"an item that is its own package is not called a package");
	check(smmOwnWhere($item[packaged miniature crystal ball], kSmmOwnIotm[$item[packaged miniature crystal ball]], h) == "miniature crystal ball (on Hobo in Sheep's Clothing)",
		"equipment on a familiar in the terrarium counts");
	check(smmOwnWhere($item[grey gosling], kSmmOwnIotm[$item[grey gosling]], h) == "terrarium: Grey Goose", "a familiar in the terrarium counts");
	check(smmOwnWhere($item[boxed autumn-aton], kSmmOwnIotm[$item[boxed autumn-aton]], h) == "autumn-aton (inventory 1); used: hasAutumnaton=true",
		"every piece of evidence is listed: " + smmOwnWhere($item[boxed autumn-aton], kSmmOwnIotm[$item[boxed autumn-aton]], h));
	check(smmOwnWhere($item[book of facts], kSmmOwnIotm[$item[book of facts]], h) == "used: knows Just the Facts", "a skill it teaches counts");
	check(smmOwnWhere($item[Better Shrooms and Gardens catalog], kSmmOwnIotm[$item[Better Shrooms and Gardens catalog]], h) == "installed: mushroom garden",
		"the planted garden counts");
	check(smmOwnWhere($item[Rock Garden Guide], kSmmOwnIotm[$item[Rock Garden Guide]], h) == "", "another garden does not");
	check(smmOwnWhere($item[New-You Club Membership Form], kSmmOwnIotm[$item[New-You Club Membership Form]], h) == "Options page: New-You Club",
		"a correspondent on the Options page counts");
	check(smmOwnWhere($item[discreetly-wrapped Eternity Codpiece], kSmmOwnIoty[$item[discreetly-wrapped Eternity Codpiece]], h) == "", "nothing found is empty");

	// The report: 10 found (Hell's Bell Choir, pegasus petasus, Time-Spinner,
	// Burning Leaves, crystal ball, Grey Goose, Hobo in Sheep's Clothing,
	// autumn-aton, book of facts, mushroom garden) and the New-You Club makes 11.
	SmmOwnReport r = smmOwnReportFrom(h);
	check(r.covered == 130 && r.found == 11 && r.unconfirmed == 119 && r.unread == 0,
		"counts: covered " + r.covered + ", found " + r.found + ", unconfirmed " + r.unconfirmed + ", unread " + r.unread);
	check(r.lines.starts_with("ownership\tfound 11\tunconfirmed 119\tunread 0\tcovered 130\n"), "the count line comes first");
	check(has(r.lines, "\nowned\tiotm\t12396\tboxed Hell's Bell Choir\tpackage: boxed Hell's Bell Choir (inventory 1)\n"), "an owned line carries kind, id, name and place");
	check(has(r.lines, "\nowned\tiotm\t12530\tpackaged pegasus petasus\tpegasus petasus (worn 1)\n"), "pegasus petasus is reported as owned with package id 12530");
	check(has(r.lines, "\nowned\tioty\t" + $item[unoccupied sheep suit].to_int() + "\tunoccupied sheep suit\tterrarium: Hobo in Sheep's Clothing\n"), "an Item of the Year is marked ioty");
	check(has(r.lines, "\nownership.unconfirmed\tioty\t12066\tdiscreetly-wrapped Eternity Codpiece\tlooked for: discreetly-wrapped Eternity Codpiece|The Eternity Codpiece\n"),
		"an item found nowhere is flagged by name with what was looked for");
	check(has(r.lines, "\nownership.unconfirmed\tiotm\t" + $item[Our Daily Candles&trade; order form].to_int() + "\t"), "a correspondent missing from a read Options page is unconfirmed");
	boolean named = false;
	foreach i, name in r.unconfirmedNames if (name == "discreetly-wrapped Eternity Codpiece") named = true;
	check(named && count(r.unconfirmedNames) == 119, "the unconfirmed names are kept for the printed summary");
	check(has(r.lines, "\nnotowned.found\t0\tof 7\n") && !has(r.lines, "\nnotowned\t"), "no not-owned item found, none listed");

	// An Options page that was not read leaves the correspondents unread, not unconfirmed.
	h.mailRead = false;
	r = smmOwnReportFrom(h);
	check(r.found == 10 && r.unread == 3 && r.unconfirmed == 117, "unread correspondents: found " + r.found + ", unread " + r.unread + ", unconfirmed " + r.unconfirmed);
	check(has(r.lines, "\nownership.unread\tiotm\t" + $item[New-You Club Membership Form].to_int() + "\tNew-You Club Membership Form\tthe Options page was not read\n"),
		"an unread correspondent says why");
	h.places[$item[Black and White Apron Enrollment Form]] = "inventory 1";
	r = smmOwnReportFrom(h);
	check(r.found == 11 && r.unread == 2, "a held form is found even without the Options page");

	// KoLmafia holding nothing for the character flags nothing.
	SmmOwnHoldings empty;
	r = smmOwnReportFrom(empty);
	check(r.found == 0 && r.unconfirmed == 0 && r.unread == 130 && count(r.unconfirmedNames) == 0, "nothing read, nothing flagged");
	check(r.lines == "ownership.unread\tKoLmafia lists no inventory or campground for this character\n", "nothing read says so in one line");

	// A not-owned item found anywhere is reported; it never counts as covered.
	SmmOwnHoldings odd;
	odd.read = true;
	odd.mailRead = true;
	odd.mail[3] = true;
	odd.garden = "beer";
	odd.prefs["horseryAvailable"] = true;
	odd.places[$item[Portable Laughing Stock]] = "closet 1";
	r = smmOwnReportFrom(odd);
	check(r.found == 0 && r.unconfirmed == 130, "not-owned items never count as covered ones");
	check(count(r.notOwnedFound) == 4 && has(r.lines, "\nnotowned.found\t4\tof 7\n"), "four not-owned items found: " + count(r.notOwnedFound));
	check(has(r.lines, "\nnotowned\t7730\tXi Receiver Unit\tOptions page: Xi Receiver Unit\n"), "the Xi on the Options page is reported");
	check(has(r.lines, "\nnotowned\t6750\tGordon Beer's Beer Garden Catalog\tinstalled: beer garden\n"), "a planted beer garden is reported");
	check(has(r.lines, "\nnotowned\t9527\tHorsery contract\tused: horseryAvailable=true\n"), "the Horsery is reported");
	check(has(r.notOwnedFound[$item[packaged Portable Laughing Stock]], "Portable Laughing Stock (closet 1)"), "the Laughing Stock is reported");
	check(has(smmOwnNotOwnedNext($item[Gordon Beer's Beer Garden Catalog]), "garden.md section 6"), "a beer garden points at the garden plan");
	check(has(smmOwnNotOwnedNext($item[Xi Receiver Unit]), "correspondence.md section 5"), "an Xi points at the correspondence plan");
	check(has(smmOwnNotOwnedNext($item[Horsery contract]), "iotm-completion-audit.md"), "anything else points at the ownership record");

	// The items the live read looks for: every package and every item it opens into.
	boolean [item] wanted = smmOwnItems();
	check((wanted contains $item[boxed Hell's Bell Choir]) && (wanted contains $item[Hell's Bell Choir])
		&& (wanted contains $item[packaged pegasus petasus]) && (wanted contains $item[pegasus petasus])
		&& (wanted contains $item[The Eternity Codpiece])
		&& (wanted contains $item[Asdon Martin keyfob (on ring)]) && (wanted contains $item[Portable Laughing Stock]) && !(wanted contains $item[none]),
		"the live read looks for packages and what they open into");

	if (failures == 0) print("PASS smmOwnershipTest: " + checks + " checks", "green");
	else print("FAIL smmOwnershipTest: " + failures + " of " + checks + " checks failed", "red");
}
