// Heartstone letters, for the completionism phase (docs/iotm-completion-audit.md).
//
// The Heartstone's Steal Monster's Heart skill (once a fight, no MP) takes the
// middle letter of the monster's name. Four letters in a row that spell one of
// six words unlock a skill for good: BOOM, GONE, STUN, LUCK, BUDS and BUFF.
// Any other four letters are spent on a 20-turn effect, and loose letters are
// lost on ascension, so a letter is only ever taken when it continues a word
// that is still locked.
//
// No imports: smmConsult.ash and smmCompletion.ash both use this file.

string kSmmHWords = "BOOM|GONE|STUN|LUCK|BUDS|BUFF";
// "true" while a completionism task is fighting: the consult script steals only then
string kSmmHStealKey = "_smm.completion.heartstoneSteal";
// words seen completed in heartstoneLetters, kept in case KoLmafia misses the unlock
string kSmmHSpelledKey = "smm.completion.heartstoneSpelled";
int kSmmHStealSkill = 7585; // Steal Monster's Heart

// ---------------------------------------------------------------------------
// Pure parts, tested offline in tests/ash/smmCompletionTest.ash

// The letter Steal Monster's Heart would take from a monster with this name:
// the middle one, spaces left out, when the count is odd and it is a letter.
// The game counts bytes, so a name with anything but plain printable ASCII
// (an accent, an HTML entity or markup) is left alone rather than guessed at.
string smmHMiddleLetter(string name) {
	string compact = create_matcher("\\s+", name).replace_all("");
	int size = compact.length();
	if (size == 0 || size % 2 == 0) return "";
	if (create_matcher("[^\\x21-\\x7E]|[&<>]", compact).find()) return "";
	string middle = compact.char_at((size - 1) / 2);
	if (!create_matcher("^[A-Za-z]$", middle).find()) return "";
	return middle.to_upper_case();
}

boolean smmHListed(string list, string word) {
	foreach i, entry in split_string(list, "\\|")
		if (entry != "" && entry == word) return true;
	return false;
}

// The letters worth taking next: for every locked word the held letters
// begin, its following letter. Four held letters are a finished set, so the
// next one starts afresh. "" when the held letters begin no locked word (a
// letter taken by hand): taking more would spend them on nothing.
string smmHWanted(string letters, string locked) {
	string held = letters.to_upper_case();
	if (held.length() >= 4) held = "";
	string wanted = "";
	foreach i, word in split_string(locked, "\\|") {
		if (word.length() != 4 || !word.to_upper_case().starts_with(held)) continue;
		string next = word.to_upper_case().char_at(held.length());
		if (!wanted.contains_text(next)) wanted += next;
	}
	return wanted;
}

// The preference KoLmafia sets when the word's skill is unlocked.
string smmHUnlockKey(string word) {
	switch (word.to_upper_case()) {
		case "BOOM": return "heartstoneKillUnlocked";
		case "GONE": return "heartstoneBanishUnlocked";
		case "STUN": return "heartstoneStunUnlocked";
		case "LUCK": return "heartstoneLuckUnlocked";
		case "BUDS": return "heartstonePalsUnlocked";
		case "BUFF": return "heartstoneBuffUnlocked";
	}
	return "";
}

// The six words, less those unlocked or already spelled.
string smmHLockedOf(string unlocked, string spelled) {
	string locked = "";
	foreach i, word in split_string(kSmmHWords, "\\|") {
		if (smmHListed(unlocked, word) || smmHListed(spelled, word)) continue;
		locked += (locked == "" ? "" : "|") + word;
	}
	return locked;
}

// ---------------------------------------------------------------------------
// Game state

// Words whose skill is still locked. A word standing complete in
// heartstoneLetters is remembered as spelled, so it is never spelled twice
// even if KoLmafia has not noticed the new skill yet.
string smmHLocked() {
	string spelled = get_property(kSmmHSpelledKey);
	string letters = get_property("heartstoneLetters").to_upper_case();
	string unlocked = "";
	foreach i, word in split_string(kSmmHWords, "\\|") {
		if (letters == word && !smmHListed(spelled, word)) {
			spelled += (spelled == "" ? "" : "|") + word;
			set_property(kSmmHSpelledKey, spelled);
		}
		if (get_property(smmHUnlockKey(word)) == "true") unlocked += (unlocked == "" ? "" : "|") + word;
	}
	return smmHLockedOf(unlocked, spelled);
}

string smmHWantedNow() {
	return smmHWanted(get_property("heartstoneLetters"), smmHLocked());
}

boolean smmHWantsMonster(monster foe, string wanted) {
	if (foe == $monster[none] || wanted == "") return false;
	string letter = smmHMiddleLetter(foe.manuel_name);
	return letter != "" && wanted.contains_text(letter);
}

// The macro text that steals this monster's letter, "" when it is not wanted
// or no completionism task is fighting.
string smmHStealMacro(monster foe) {
	if (get_property(kSmmHStealKey) != "true" || !have_equipped($item[Heartstone])) return "";
	if (!smmHWantsMonster(foe, smmHWantedNow())) return "";
	return "if hasskill " + kSmmHStealSkill + ";skill " + kSmmHStealSkill + ";endif;";
}
