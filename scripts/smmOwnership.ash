// completion.read's ownership check (#641): where each Item of the Month and
// Item of the Year Tquilla owns is, and which ones the account does not show.
// Read-only. It reads what KoLmafia already holds for the character, plus the
// correspondent list on the game's Options page. It opens, uses, buys and moves
// nothing.
//
// The covered items start from Sacha's statement of 2026-12-24
// (docs/iotm-completion-audit.md, "Ownership", #626): every Item of the Month
// from the Time-Spinner through December 2026 except the three clan
// furnishings, and every Item of the Year from Retrospecs on, The Eternity
// Codpiece included. #816 extends the IoTM list to January 2027 (packaged
// pegasus petasus; reported under ownership.unconfirmed until acquired/opened),
// making 123 Items of the Month and 7 Items of the Year (130 total). The
// Horsery contract and the
// Portable Laughing Stock are exceptions; the wiki does not list either as an
// Item of the Month. The list is written out instead of derived from item
// numbers or dates so that the exceptions stay out. Change it together with
// the audit.

import <smmDailyEudora.ash> // smmDEOptionsFrom and smmDEName: the correspondent list

// Each package (the item Mr. Store sells), and what it turns into once opened or
// used, separated by |:
//   a name         an item it opens into
//   fam:<name>     a familiar it hatches into
//   pref:<name>    a KoLmafia preference that is true once it is used
//   skill:<name>   a skill it teaches when it is used
//   garden:<type>  the garden it plants, as my_garden_type() names it
//   mail:<n>       a correspondent, by its option number on the Options page
// The package itself is looked for too. Keyed by item, so a map runs in item
// number order. The hints follow av-snapshot's Mr. Store list
// (github.com/m-e-meyer/av-snapshot, RELEASE/data/av-snapshot-mritems.txt, read
// 2026-12-24), checked against KoLmafia r29587's data (plus January 2027, #816).
string [item] kSmmOwnIotm = {
	$item[Dear Past Self Package]: "Time-Spinner",
	$item[li'l orphan tot]: "fam:Trick-or-Treating Tot",
	$item[Granny Tood's Thanksgarden Catalog]: "packet of thanksgarden seeds|garden:thanksgarden",
	$item[Build-a-City Gingerbread kit]: "pref:gingerbreadCityAvailable",
	$item[space planula]: "fam:Space Jellyfish",
	$item[heart-shaped crate]: "pref:loveTunnelAvailable",
	$item[unpowered Robortender]: "fam:Robortender",
	$item[Spacegate access badge]: "pref:spacegateAlways",
	$item[New-You Club Membership Form]: "mail:4",
	$item[Suspicious package]: "Kremlin's Greatest Briefcase",
	$item[LI-11 Motor Pool voucher]: "Asdon Martin keyfob (on ring)",
	$item[Pocket Meteor Guide]: "Pocket Meteor Guide (well-thumbed)|skill:Meteor Lore",
	$item[corked genie bottle]: "genie bottle",
	$item[xo-skeleton-in-a-box]: "fam:XO Skeleton",
	$item[pantogram]: "portable pantogram",
	$item[locked mumming trunk]: "mumming trunk",
	$item[January's Garbage Tote (unopened)]: "January's Garbage Tote",
	$item[Pok&eacute;fam Guide to Capturing All of Them]: "packet of tall grass seeds|garden:grass",
	$item[FantasyRealm membership packet]: "pref:frAlways",
	$item[God Lobster Egg]: "fam:God Lobster",
	$item[SongBoom&trade; BoomBox Box]: "SongBoom&trade; BoomBox",
	$item[kitten burglar]: "fam:Cat Burglar",
	$item[Bastille Battalion control rig crate]: "Bastille Battalion control rig",
	$item[Neverending Party invitation envelope]: "pref:neverendingPartyAlways",
	$item[latte lovers club card]: "latte lovers member's mug",
	$item[voter registration form]: "pref:voteAlways",
	$item[Boxing Day care package]: "pref:daycareOpen",
	$item[Kramco Industries packing carton]: "Kramco Sausage-o-Matic&trade;",
	$item[mint condition Lil' Doctor&trade; bag]: "Lil' Doctor&trade; bag",
	$item[vampyric cloake pattern]: "vampyric cloake",
	$item[PirateRealm membership packet]: "pref:prAlways",
	$item[Fourth of May Cosplay Saber kit]: "Fourth of May Cosplay Saber",
	$item[rune-strewn spoon cocoon]: "hewn moon-rune spoon",
	$item[Beach Comb Box]: "Beach Comb",
	$item[Distant Woods Getaway Brochure]: "pref:getawayCampsiteUnlocked",
	$item[packaged Pocket Professor]: "fam:Pocket Professor",
	$item[Unopened Eight Days a Week Pill Keeper]: "Eight Days a Week Pill Keeper",
	$item[unopened diabolic pizza cube box]: "diabolic pizza cube",
	$item[red-spotted snapper roe]: "fam:Red-Nosed Snapper",
	$item[unopened Bird-a-Day calendar]: "Bird-a-Day calendar",
	$item[mint-in-box Powerful Glove]: "Powerful Glove",
	$item[Better Shrooms and Gardens catalog]: "packet of mushroom spores|garden:mushroom",
	$item[sinistral homunculus]: "fam:Left-Hand Man",
	$item[Guzzlr application]: "Guzzlr tablet",
	$item[bag of Iunion stones]: "Iunion Crown",
	$item[baby camelCalf]: "fam:Melodramedary",
	$item[packaged SpinMaster&trade; lathe]: "SpinMaster&trade; lathe",
	$item[Bagged Cargo Cultist Shorts]: "Cargo Cultist Shorts",
	$item[Comprehensive Cartographic Compendium]: "Comprehensive Cartographic Compendium (well-read)|skill:Map the Monsters",
	$item[packaged knock-off retro superhero cape]: "unwrapped knock-off retro superhero cape",
	$item[box o' ghosts]: "gregarious ghostling|greedy ghostling|grinning ghostling|fam:Ghost of Crimbo Carols|fam:Ghost of Crimbo Cheer|fam:Ghost of Crimbo Commerce",
	$item[packaged miniature crystal ball]: "miniature crystal ball",
	$item[emotion chip]: "spinal-fluid-covered emotion chip|skill:Emotionally Chipped",
	$item[power seed]: "potted power plant",
	$item[packaged backup camera]: "backup camera",
	$item[shortest-order cook]: "fam:Shorter-Order Cook",
	$item[packaged familiar scrapbook]: "familiar scrapbook",
	$item[Our Daily Candles&trade; order form]: "mail:5",
	$item[packaged industrial fire extinguisher]: "industrial fire extinguisher",
	$item[bottled Vampire Vintner]: "fam:Vampire Vintner",
	$item[packaged Daylight Shavings Helmet]: "Daylight Shavings Helmet",
	$item[packaged cold medicine cabinet]: "cold medicine cabinet",
	$item[undrilled cosmic bowling ball]: "cosmic bowling ball|pref:hasCosmicBowlingBall",
	$item[combat lover's locket lockbox]: "combat lover's locket",
	$item[grey gosling]: "fam:Grey Goose",
	$item[undamaged Unbreakable Umbrella]: "unbreakable umbrella",
	$item[MayDay&trade; contract]: "pref:hasMaydayContract",
	$item[packaged June cleaver]: "June cleaver",
	$item[designer sweatpants (new old stock)]: "designer sweatpants",
	$item[unopened tiny stillsuit]: "tiny stillsuit",
	$item[packaged Jurassic Parka]: "Jurassic Parka",
	$item[boxed autumn-aton]: "autumn-aton|pref:hasAutumnaton",
	$item[mummified entombed cookbookbat]: "fam:Cookbookbat",
	$item[packaged model train set]: "model train set",
	$item[Rock Garden Guide]: "packet of rock seeds|garden:rock",
	$item[S.I.T. Course Voucher]: "S.I.T. Course Completion Certificate",
	$item[closed-circuit phone system]: "closed-circuit pay phone",
	$item[cursed monkey glove]: "cursed monkey's paw",
	$item[shrink-wrapped Cincho de Mayo]: "Cincho de Mayo",
	$item[shrink-wrapped 2002 Mr. Store Catalog]: "2002 Mr. Store Catalog",
	$item[sleeping patriotic eagle]: "fam:Patriotic Eagle",
	$item[boxed august scepter]: "august scepter",
	$item[book of facts]: "book of facts (dog-eared)|skill:Just the Facts",
	$item[Dark Jill-of-All-Trades]: "fam:Jill-of-All-Trades",
	$item[A Guide to Burning Leaves]: "",
	$item[wrapped candy cane sword cane]: "candy cane sword cane",
	$item[baby chest mimic]: "fam:Chest Mimic",
	$item[in-the-box spring shoes]: "spring shoes",
	$item[packaged Everfull Dart Holster]: "Everfull Dart Holster",
	$item[boxed Apriling band helmet]: "Apriling band helmet",
	$item[boxed Mayam Calendar]: "Mayam Calendar",
	$item[mini kiwi egg]: "fam:Mini Kiwi",
	$item[packaged Roman Candelabra]: "Roman Candelabra",
	$item[untorn tearaway pants package]: "tearaway pants",
	$item[boxed Sept-Ember Censer]: "Sept-Ember Censer",
	$item[boxed bat wings]: "bat wings",
	$item[peace turkey outline]: "fam:Peace Turkey",
	$item[Sealed TakerSpace letter of Marque]: "TakerSpace letter of Marque",
	$item[McHugeLarge deluxe ski set]: "McHugeLarge duffel bag",
	$item[new-in-box toy Cupid bow]: "toy Cupid bow",
	$item[assemble-it-yourself Leprecondo]: "Leprecondo",
	$item[Packaged April Shower Thoughts Calendar]: "April Shower Thoughts shield",
	$item[Unpeeled Peridot of Peril]: "Peridot of Peril",
	$item[packaged prismatic beret]: "prismatic beret",
	$item[yeti in a travel cooler]: "fam:Cooler Yeti",
	$item[M&ouml;bius ring box]: "M&ouml;bius ring",
	$item[packaged Monodent of the Sea]: "Monodent of the Sea",
	$item[lab-grown blood cubic zirconia]: "blood cubic zirconia",
	$item[shrunken head in a duffel bag]: "shrunken head|pref:hasShrunkenHead",
	$item[stocking full of bones]: "fam:Skeleton of Crimbo Past",
	$item[seal-clubbing club loot box]: "legendary seal-clubbing club",
	$item[boxed Heartstone]: "Heartstone",
	$item[boxed Archaeologist's Spade]: "Archaeologist's Spade",
	$item[wrapped Baseball Diamond]: "Baseball Diamond",
	$item[pasta wand loot box]: "legendary pasta wand",
	$item[scabbarded Sword of S Words]: "fam:Sword of S Words",
	$item[shrink-wrapped Cup of 13s]: "Cup of 13s",
	$item[Interesting Coin Inheritance Letter]: "Interesting Coin|pref:hasInterestingCoin",
	$item[meat shield toddler]: "fam:Meat Shield Maiden",
	$item[black rosebud]: "black garden rose|garden:black_rose",
	$item[unopened legendary acorndion]: "legendary acorndion",
	$item[boxed Hell's Bell Choir]: "Hell's Bell Choir",
	$item[packaged pegasus petasus]: "pegasus petasus"
};

string [item] kSmmOwnIoty = {
	$item[Retrospecs try-at-home kit]: "Retrospecs",
	$item[fresh can of paint]: "fresh coat of paint",
	$item[mint condition magnifying glass]: "cursed magnifying glass",
	$item[unoccupied sheep suit]: "fam:Hobo in Sheep's Clothing",
	$item[Black and White Apron Enrollment Form]: "mail:6",
	$item[CyberRealm keycode]: "server room key|pref:crAlways",
	$item[discreetly-wrapped Eternity Codpiece]: "The Eternity Codpiece"
};

// The seven items the audit lists as not owned ("Not owned"). A copy found
// anywhere is reported, so that a file-based "not owned" can be overturned.
string [item] kSmmOwnNot = {
	$item[Gordon Beer's Beer Garden Catalog]: "packet of beer seeds|garden:beer",
	$item[Xi Receiver Unit]: "mail:3",
	$item[Horsery contract]: "pref:horseryAvailable",
	$item[crated wardrobe-o-matic]: "wardrobe-o-matic",
	$item[Allied Radio Backpack Pack]: "Allied Radio Backpack",
	$item[packaged Portable Laughing Stock]: "Portable Laughing Stock",
	$item[lucky Tam O'Shatner]: ""
};

// What finding the Beer Garden or the Xi Receiver Unit sets off; any other
// not-owned item found means the ownership record is wrong.
string smmOwnNotOwnedNext(item box) {
	if (box == $item[Gordon Beer's Beer Garden Catalog])
		return "an unowned seed is acquired: docs/slot-plans/garden.md section 6, and the garden plan needs a council re-score";
	if (box == $item[Xi Receiver Unit])
		return "the Xi steps of docs/slot-plans/correspondence.md section 5 apply, and the plan needs a council re-score";
	return "correct the ownership record in docs/iotm-completion-audit.md (#626)";
}

// ---------------------------------------------------------------------------
// Pure parts, tested offline in tests/ash/smmOwnershipTest.ash

record SmmOwnHoldings {
	boolean read;                 // false: KoLmafia holds nothing for the character
	string [item] places;         // where each item is: "inventory 1, storage 2"
	boolean [familiar] terrarium; // owned familiars
	boolean [string] prefs;       // preferences that are true
	boolean [skill] skills;       // skills known
	string garden;                // my_garden_type()
	boolean mailRead;             // the Options page's list was understood
	boolean [int] mail;           // owned correspondents, by option number
};

// The rows of one list: iotm, ioty or not.
string [item] smmOwnRows(string list) {
	if (list == "iotm") return kSmmOwnIotm;
	if (list == "ioty") return kSmmOwnIoty;
	return kSmmOwnNot;
}

string [int] smmOwnTokens(string spec) {
	string [int] tokens;
	foreach i, t in split_string(spec, "\\|") if (t != "") tokens[count(tokens)] = t;
	return tokens;
}

// The kind of a token (fam, pref, skill, garden or mail); "" for an item name.
string smmOwnKind(string token) {
	matcher m = create_matcher("^(fam|pref|skill|garden|mail):", token);
	return m.find() ? m.group(1) : "";
}

// A token without its kind.
string smmOwnValue(string token) {
	string kind = smmOwnKind(token);
	return kind == "" ? token : substring(token, length(kind) + 1);
}

// Where one token was found; "" when it was not.
string smmOwnFound(string token, SmmOwnHoldings h) {
	string kind = smmOwnKind(token);
	string value = smmOwnValue(token);
	if (kind == "fam") {
		familiar f = value.to_familiar();
		return (h.terrarium contains f) ? "terrarium: " + f.to_string() : "";
	}
	if (kind == "pref") return (h.prefs contains value) ? "used: " + value + "=true" : "";
	if (kind == "skill") {
		skill s = value.to_skill();
		return (h.skills contains s) ? "used: knows " + s.name : "";
	}
	if (kind == "garden") return h.garden == value ? "installed: " + value + " garden" : "";
	if (kind == "mail") {
		int id = value.to_int();
		return (h.mailRead && (h.mail contains id)) ? "Options page: " + smmDEName(id) : "";
	}
	item it = value.to_item();
	return (it != $item[none] && (h.places contains it)) ? it.name + " (" + h.places[it] + ")" : "";
}

// Every place the package, or what it became, was found; "" when none. A
// package that turns into something is marked "package:" while it is still held.
string smmOwnWhere(item box, string spec, SmmOwnHoldings h) {
	string [int] tokens = smmOwnTokens(spec);
	string where;
	if (h.places contains box)
		where = (count(tokens) > 0 ? "package: " : "") + box.name + " (" + h.places[box] + ")";
	foreach i, t in tokens {
		string found = smmOwnFound(t, h);
		if (found != "") where += (where == "" ? "" : "; ") + found;
	}
	return where;
}

// True when nothing but the unread Options page could show the item.
boolean smmOwnNeedsMail(string spec, SmmOwnHoldings h) {
	if (h.mailRead) return false;
	foreach i, t in smmOwnTokens(spec) if (smmOwnKind(t) == "mail") return true;
	return false;
}

record SmmOwnReport {
	string lines;                 // for data/smm-completion-live-<id>.txt
	int covered;
	int found;
	int unconfirmed;
	int unread;
	string [int] unconfirmedNames;
	string [item] notOwnedFound;  // package -> where
};

// The ownership lines. Fields are separated by tabs:
//   ownership              found, unconfirmed and unread counts, and how many items are covered
//   owned                  iotm or ioty, package id, package name, where it is
//   ownership.unconfirmed  the same, then what was looked for, for an item found nowhere
//   ownership.unread       the same, for an item only the unread Options page could show
//   notowned.found         how many of the seven not-owned items were found
//   notowned               package id, name and where, for each of those found
SmmOwnReport smmOwnReportFrom(SmmOwnHoldings h) {
	SmmOwnReport r;
	r.covered = count(kSmmOwnIotm) + count(kSmmOwnIoty);
	if (!h.read) {
		r.unread = r.covered;
		r.lines = "ownership.unread\tKoLmafia lists no inventory or campground for this character\n";
		return r;
	}
	buffer body;
	foreach kind in $strings[iotm, ioty] {
		foreach box, spec in smmOwnRows(kind) {
			string head = kind + "\t" + box.to_int() + "\t" + box.name + "\t";
			string where = smmOwnWhere(box, spec, h);
			if (where != "") {
				r.found += 1;
				body.append("owned\t" + head + where + "\n");
			}
			else if (smmOwnNeedsMail(spec, h)) {
				r.unread += 1;
				body.append("ownership.unread\t" + head + "the Options page was not read\n");
			}
			else {
				r.unconfirmed += 1;
				r.unconfirmedNames[count(r.unconfirmedNames)] = box.name;
				body.append("ownership.unconfirmed\t" + head + "looked for: " + box.name + (spec == "" ? "" : "|" + spec) + "\n");
			}
		}
	}
	buffer notOwned;
	foreach box, spec in kSmmOwnNot {
		string where = smmOwnWhere(box, spec, h);
		if (where == "") continue;
		r.notOwnedFound[box] = where;
		notOwned.append("notowned\t" + box.to_int() + "\t" + box.name + "\t" + where + "\n");
	}
	r.lines = "ownership\tfound " + r.found + "\tunconfirmed " + r.unconfirmed + "\tunread " + r.unread + "\tcovered " + r.covered + "\n"
		+ body.to_string() + "notowned.found\t" + count(r.notOwnedFound) + "\tof " + count(kSmmOwnNot) + "\n" + notOwned.to_string();
	return r;
}

// ---------------------------------------------------------------------------
// Game state. Reads only; the one request is the Options page.

// Every item a row names: the packages and the items they turn into.
boolean [item] smmOwnItems() {
	boolean [item] wanted;
	foreach list in $strings[iotm, ioty, not]
		foreach box, spec in smmOwnRows(list) {
			wanted[box] = true;
			foreach i, t in smmOwnTokens(spec) if (smmOwnKind(t) == "") wanted[t.to_item()] = true;
		}
	remove wanted[$item[none]];
	return wanted;
}

SmmOwnHoldings smmOwnHoldingsNow() {
	SmmOwnHoldings h;
	int [item] camp = get_campground();
	h.read = count(get_inventory()) > 0 || count(camp) > 0;
	if (!h.read) return h;
	item shed = get_workshed();
	boolean [item] wanted = smmOwnItems();
	foreach it in wanted {
		string where;
		int [string] at = { "inventory": item_amount(it), "closet": closet_amount(it), "storage": storage_amount(it),
			"display": display_amount(it), "worn": equipped_amount(it) };
		foreach place in $strings[inventory, closet, storage, display, worn]
			if (at[place] > 0) where += (where == "" ? "" : ", ") + place + " " + at[place];
		if ((camp contains it) || shed == it) where += (where == "" ? "" : ", ") + "installed";
		if (where != "") h.places[it] = where;
	}
	// Equipment on a familiar in the terrarium; the current familiar's counts as worn.
	foreach f in $familiars[] {
		if (!have_familiar(f)) continue;
		h.terrarium[f] = true;
		item gear = familiar_equipped_equipment(f);
		if (f == my_familiar() || gear == $item[none] || !(wanted contains gear)) continue;
		h.places[gear] = ((h.places contains gear) ? h.places[gear] + ", " : "") + "on " + f.to_string();
	}
	foreach list in $strings[iotm, ioty, not]
		foreach box, spec in smmOwnRows(list) foreach i, t in smmOwnTokens(spec) {
			string value = smmOwnValue(t);
			if (smmOwnKind(t) == "pref" && get_property(value) == "true") h.prefs[value] = true;
			if (smmOwnKind(t) == "skill" && have_skill(value.to_skill())) h.skills[value.to_skill()] = true;
		}
	h.garden = my_garden_type();
	if (my_id() > 0) {
		SmmDEOptions o = smmDEOptionsFrom(visit_url("account.php?tab=correspondence"));
		h.mailRead = o.problem == "";
		if (h.mailRead) h.mail = o.listed;
	}
	return h;
}
