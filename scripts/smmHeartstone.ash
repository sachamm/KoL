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

string kSmmHTier1Words = "BOOM|GONE|LUCK";
string kSmmHTier2Words = "STUN|BUDS|BUFF";
string kSmmHWords = "BOOM|GONE|STUN|LUCK|BUDS|BUFF";
// Optional explicit override: "false" suppresses Heartstone stealing in smmConsult.ash;
// unset ("") or "true" steals across all non-garbo combats whenever Heartstone is equipped.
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

boolean smmHIsTier1Word(string word) {
	return smmHListed(kSmmHTier1Words, word.to_upper_case());
}

boolean smmHHasLockedTier1(string locked) {
	foreach i, word in split_string(locked, "\\|")
		if (word != "" && smmHIsTier1Word(word)) return true;
	return false;
}

// Words from a candidate list that are neither unlocked nor already spelled.
string smmHLockedIn(string words, string unlocked, string spelled) {
	string locked = "";
	foreach i, word in split_string(words, "\\|") {
		if (word == "" || smmHListed(unlocked, word) || smmHListed(spelled, word)) continue;
		locked += (locked == "" ? "" : "|") + word;
	}
	return locked;
}

// The six words, less those unlocked or already spelled.
string smmHLockedOf(string unlocked, string spelled) {
	return smmHLockedIn(kSmmHWords, unlocked, spelled);
}

// Active locked words with Tier-1 priority (docs/maximize-daily-goals-plan.md §3.4):
// - If held letters (length 1-3) already form a non-empty prefix of a locked
//   Tier-2 word and NOT of any locked Tier-1 word, finish that Tier-2 word so
//   loose letters are never stranded.
// - Otherwise, while any Tier-1 word (BOOM, GONE, LUCK) remains locked, return
//   only locked Tier-1 words so smmHWanted() never unions STUN/BUDS/BUFF ahead.
// - Once all three Tier-1 words are unlocked/spelled, fall through to Tier-2.
string smmHActiveLockedOf(string letters, string unlocked, string spelled) {
	string tier1 = smmHLockedIn(kSmmHTier1Words, unlocked, spelled);
	string tier2 = smmHLockedIn(kSmmHTier2Words, unlocked, spelled);
	if (tier1 == "") return tier2;
	string held = letters.to_upper_case();
	if (held.length() >= 4) held = "";
	if (held != "" && smmHWanted(held, tier1) == "" && smmHWanted(held, tier2) != "") return tier2;
	return tier1;
}

// ---------------------------------------------------------------------------
// Game state

// Reads unlocked preferences and records any complete word in heartstoneLetters
// into kSmmHSpelledKey, so a word is never spelled twice if KoLmafia missed it.
string smmHUnlockedRecorded() {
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
	return unlocked;
}

// All six words whose skill is still locked (regardless of tier), for reporting.
string smmHAllLocked() {
	string unlocked = smmHUnlockedRecorded();
	return smmHLockedOf(unlocked, get_property(kSmmHSpelledKey));
}

// Active locked words prioritized by Tier-1 (BOOM|GONE|LUCK) before Tier-2
// (STUN|BUDS|BUFF), preserving any in-progress Tier-2 prefix in heartstoneLetters.
string smmHLocked() {
	string unlocked = smmHUnlockedRecorded();
	return smmHActiveLockedOf(get_property("heartstoneLetters"), unlocked, get_property(kSmmHSpelledKey));
}

string smmHWantedNow() {
	return smmHWanted(get_property("heartstoneLetters"), smmHLocked());
}

boolean smmHWantsMonster(monster foe, string wanted) {
	if (foe == $monster[none] || wanted == "") return false;
	string letter = smmHMiddleLetter(foe.manuel_name);
	return letter != "" && wanted.contains_text(letter);
}

// Pure macro builder: steals this monster's letter when Heartstone is equipped
// and the monster supplies a wanted letter.
string smmHStealMacroFor(boolean equipped, monster foe, string wanted) {
	if (!equipped || !smmHWantsMonster(foe, wanted)) return "";
	return "if hasskill " + kSmmHStealSkill + ";skill " + kSmmHStealSkill + ";endif;";
}

boolean smmHStealEnabled(string stealFlag) {
	return stealFlag.to_lower_case() != "false";
}

string smmHStealMacroFor(boolean equipped, monster foe, string wanted, string stealFlag) {
	if (!smmHStealEnabled(stealFlag)) return "";
	return smmHStealMacroFor(equipped, foe, wanted);
}

// The macro text that steals this monster's letter across all non-garbo
// combats whenever Heartstone is equipped and a wanted letter is available,
// unless explicitly disabled via _smm.completion.heartstoneSteal = false.
string smmHStealMacro(monster foe) {
	return smmHStealMacroFor(have_equipped($item[Heartstone]), foe, smmHWantedNow(), get_property(kSmmHStealKey));
}
