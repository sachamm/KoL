// The Hell's Bell Choir demons and the combat lover's locket's refusal list
// (workshed plan follow-up 10, #648; docs/slot-plans/workshed.md 3.4, 4.1
// rule 0, 6.3 and 7). Pure parts, with no imports, so the completion phase
// (smmCompletion.ash), the workshed selector's rule 0 and the Choir worker
// (#646) can share them. Tested offline in tests/ash/smmCompletionTest.ash.
//
// smm.completion.locketRefused is a lasting list of monsters the locket has
// refused, kept across days, one entry per monster separated by |:
//
//   <monster id>=refused    a fight with the locket on showed "too painful"
//   <monster id>=presumed   not tested; presumed refused because the demons
//                           tested before it were all refused
//
// for example "2548=refused|2549=presumed". A name may stand in place of the
// id. Any state other than "refused" reads as presumed, so a mistyped entry is
// still skipped by the fax and rule 0 and still shown in the locket report,
// never silently chased. The Choir worker of #646 writes the list (with
// smmLRRecord and smmLRFormat); nothing here writes a preference.
//
// What reads it: a confirmed refusal is left out of the locket's missing
// monsters for good (smmCMissing). A presumed one stays missing, but the fax
// (smmCFaxCandidates, which also covers ask.fax), the locket sweep and rule 0
// skip it, and the locket report of completion.read lists it on a line of its
// own until a tested refusal, or a locket entry, replaces the mark.

string kSmmLRKey = "smm.completion.locketRefused";
string kSmmLRConfirmed = "refused";
string kSmmLRPresumed = "presumed";

// The seven Hell's Bell Choir demons (KoLmafia ids 2547 to 2553). None has a
// zone in KoLmafia's data, so the locket sweep never reaches one, and the fax
// counts them as hardest.
boolean [monster] kSmmChoirDemons = $monsters[knife-faced demon, vibrating demon, collector demon, boozehound demon, abdominous demon, overdressed demon, attentive demon];

// The five monsters of the Black Rose Garden's maze. garden.open fights the
// ones the locket lacks for free (smmGarden.ash, #596), so the clan fax leaves
// them alone while the schedule can plant the rose.
boolean [monster] kSmmRoseFoes = $monsters[rose golem, giant flamingo statue, rose garden gnome, hollow-eyed angel statue, rose garden ghost];

// The demons as a |-separated list of names, the default of the completion
// phase's exclusion setting (smm.daily.completionLocketExclude).
string smmLRChoirDemonList() {
	string out = "";
	int [int] ids;
	foreach foe in kSmmChoirDemons ids[foe.id] = foe.id;
	foreach id in ids out += (out == "" ? "" : "|") + id.to_monster().to_string();
	return out;
}

string smmLRTrim(string s) { return replace_all(create_matcher("^\\s+|\\s+$", s), ""); }

// One monster from a name or an id; none when it is neither, or "none".
monster smmLRMonster(string raw) {
	string name = raw.smmLRTrim();
	if (name == "" || name.to_lower_case() == "none") return $monster[none];
	if (is_integer(name) && length(name) < 10) return name.to_int().to_monster();
	monster foe = name.to_monster();
	// to_monster may match part of a name; only an exact name counts.
	if (foe != $monster[none] && foe.to_string().to_lower_case() != name.to_lower_case()) return $monster[none];
	return foe;
}

// A |-separated list of monster names or ids. "none", "" and names KoLmafia
// does not know add nothing, so "none" clears a list.
boolean [monster] smmLRMonsters(string raw) {
	boolean [monster] out;
	foreach i, entry in split_string(raw, "\\|") {
		monster foe = smmLRMonster(entry);
		if (foe != $monster[none]) out[foe] = true;
	}
	return out;
}

// The refusal list, monster -> "refused" or "presumed".
string [monster] smmLRParse(string raw) {
	string [monster] out;
	foreach i, entry in split_string(raw, "\\|") {
		if (entry.smmLRTrim() == "") continue;
		int eq = entry.index_of("=");
		string who = eq < 0 ? entry : entry.substring(0, eq);
		string state = eq < 0 ? "" : entry.substring(eq + 1).smmLRTrim().to_lower_case();
		monster foe = smmLRMonster(who);
		if (foe == $monster[none]) continue;
		boolean confirmed = state == kSmmLRConfirmed || (out contains foe && out[foe] == kSmmLRConfirmed);
		out[foe] = confirmed ? kSmmLRConfirmed : kSmmLRPresumed;
	}
	return out;
}

// The list as smm.completion.locketRefused stores it, lowest id first.
string smmLRFormat(string [monster] list) {
	string [int] byId;
	foreach foe, state in list
		if (foe != $monster[none]) byId[foe.id] = state == kSmmLRConfirmed ? kSmmLRConfirmed : kSmmLRPresumed;
	string out = "";
	foreach id, state in byId out += (out == "" ? "" : "|") + id + "=" + state;
	return out;
}

// The list with one fight's result added: a tested refusal replaces a
// presumed mark, and a presumed mark never replaces a tested refusal. For the
// writer (#646), which stores smmLRFormat of the result.
string [monster] smmLRRecord(string [monster] list, monster foe, boolean confirmed) {
	string [monster] out;
	foreach who, state in list out[who] = state;
	if (foe == $monster[none]) return out;
	if (confirmed || !(out contains foe)) out[foe] = confirmed ? kSmmLRConfirmed : kSmmLRPresumed;
	return out;
}

boolean [monster] smmLRWithState(string [monster] list, string state) {
	boolean [monster] out;
	foreach foe, s in list if (s == state) out[foe] = true;
	return out;
}
boolean [monster] smmLRConfirmed(string [monster] list) { return smmLRWithState(list, kSmmLRConfirmed); }
boolean [monster] smmLRPresumed(string [monster] list) { return smmLRWithState(list, kSmmLRPresumed); }

// Rule 0 of the workshed plan (4.1): the demons still missing from the locket
// and not on the refusal list, presumed or confirmed. The Choir's locket block
// is wanted while this is not empty.
boolean [monster] smmLRChoirWanted(boolean [monster] have, string [monster] refused) {
	boolean [monster] out;
	foreach foe in kSmmChoirDemons
		if (!(have contains foe) && !(refused contains foe)) out[foe] = true;
	return out;
}

// The report's text for a presumed refusal (workshed plan, follow-up 10).
string kSmmLRPresumedText = "presumed not copyable, untested: a test needs one Choir morning, about 13,800 Meat of turns plus about 32,000 Meat for the visit, and Sacha's yes";
