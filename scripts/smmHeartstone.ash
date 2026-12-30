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

// Tier 1 pays for its own turns, so it is exempt from the completion dailyBudget.
// BOOM is Tier 2: its kill costs its turn (#766), so it saves none and is combat
// utility like STUN, BUDS and BUFF, bought under the budget (#773).
string kSmmHTier1Words = "GONE|LUCK";
string kSmmHTier2Words = "BOOM|STUN|BUDS|BUFF";
string kSmmHWords = "BOOM|GONE|STUN|LUCK|BUDS|BUFF";
// Repeatable post-unlock word (4 odd-length steals -> Spooky VHS Tape).
string kSmmHTapeWord = "TAPE";
// Optional explicit override: "false" suppresses Heartstone stealing in smmConsult.ash;
// unset ("") or "true" steals across all non-garbo combats whenever Heartstone is equipped.
string kSmmHStealKey = "_smm.completion.heartstoneSteal";
// Optional explicit override for post-unlock TAPE stealing: unset ("") or "true"
// steals toward TAPE once all 6 Heartstone unlock prefs are confirmed true;
// "false" disables TAPE stealing.
string kSmmHTapeKey = "smm.heartstone.tape";
// Words seen completed in heartstoneLetters. It keeps a word from being spelled
// twice; it does not prove the skill. KoLmafia sets the unlock settings of the
// three fight skills (BOOM, GONE, STUN) from any fight with the Heartstone worn,
// but those of LUCK, BUDS and BUFF only when skillz.php lists the skill, which it
// does only while the Heartstone is worn (UseSkillRequest.parseResponse, #649).
// So a word on this list without its setting is unconfirmed until
// completion.read has read that page (smmHSettled).
string kSmmHSpelledKey = "smm.completion.heartstoneSpelled";
// a finished word still held that skillz.php did not list; cleared by the next letter
string kSmmHRefusedKey = "smm.completion.heartstoneRefused";
int kSmmHStealSkill = 7585; // Steal Monster's Heart
int kSmmHBoomLimit = 5;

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

// Words on the spelled record whose skill neither KoLmafia nor the game has shown.
string smmHUnconfirmedOf(string unlocked, string spelled) {
	return smmHLockedIn(spelled, unlocked, "");
}

// What a word unlocks (the skill's description on skillz.php and the KoL wiki).
string smmHSkillText(string word) {
	switch (word.to_upper_case()) {
		case "BOOM": return "a kill that costs its turn, 5 a day";
		case "GONE": return "a 50-turn banish, 5 a day";
		case "STUN": return "a stun, 5 a day";
		case "LUCK": return "Lucky!, once a day";
		case "BUDS": return "Best Pals, familiar weight, 5 a day (KoLmafia's setting says Pals)";
		case "BUFF": return "Ultraheart, 5 a day";
	}
	return "";
}

int smmHSkillId(string word) {
	switch (word.to_upper_case()) {
		case "BOOM": return 7586;
		case "GONE": return 7587;
		case "STUN": return 7588;
		case "LUCK": return 7589;
		case "BUDS": return 7590;
		case "BUFF": return 7591;
	}
	return 0;
}

// The words whose skill skillz.php lists.
string smmHPageWords(string page) {
	string listed = "";
	foreach i, word in split_string(kSmmHWords, "\\|")
		if (page.contains_text("rel=\"" + smmHSkillId(word) + "\"")) listed += (listed == "" ? "" : "|") + word;
	return listed;
}

// Whether the page can settle a missing word: it lists at least one Heartstone
// skill, and every one KoLmafia has seen. Anything else (a login page, a cut-off
// page, the Heartstone not worn) proves nothing.
boolean smmHPageTrusted(string page, string unlocked) {
	string listed = smmHPageWords(page);
	return listed != "" && smmHLockedIn(unlocked, listed, "") == "";
}

// KoLmafia's settings and the spelled record together.
record SmmHRecord {
	string letters;  // heartstoneLetters
	string unlocked; // words whose unlock setting is true
	string spelled;  // kSmmHSpelledKey
	string refused;  // kSmmHRefusedKey
};

// Notes a complete word in the letters on the spelled record.
SmmHRecord smmHNoteLetters(SmmHRecord was) {
	SmmHRecord r = new SmmHRecord(was.letters, was.unlocked, was.spelled, was.refused);
	if (r.letters != r.refused) r.refused = "";
	if (r.letters != "" && r.letters != r.refused && smmHListed(kSmmHWords, r.letters) && !smmHListed(r.spelled, r.letters))
		r.spelled += (r.spelled == "" ? "" : "|") + r.letters;
	return r;
}

// Makes both records match a skillz.php page read with the Heartstone worn: the
// spelled record becomes the words it lists, and KoLmafia's settings with it
// (KoLmafia sets them itself as it loads the page). A word taken off the record
// is locked again. A page that settles nothing changes nothing.
SmmHRecord smmHSettled(SmmHRecord was, string page) {
	SmmHRecord r = new SmmHRecord(was.letters, was.unlocked, was.spelled, was.refused);
	if (!smmHPageTrusted(page, r.unlocked)) return r;
	r.unlocked = smmHPageWords(page);
	r.spelled = r.unlocked;
	// A finished word still held in the letters would go straight back on.
	if (smmHListed(kSmmHWords, r.letters) && !smmHListed(r.spelled, r.letters)) r.refused = r.letters;
	return r;
}

// Active locked words with Tier-1 priority (docs/maximize-daily-goals-plan.md §3.4):
// - If held letters (length 1-3) already form a non-empty prefix of a locked
//   Tier-2 word and NOT of any locked Tier-1 word, finish that Tier-2 word so
//   loose letters are never stranded (a held B finishes BOOM, BUDS or BUFF).
// - Otherwise, while a Tier-1 word (GONE, LUCK) remains locked, return only
//   locked Tier-1 words so smmHWanted() never unions a Tier-2 word ahead.
// - Once both Tier-1 words are unlocked/spelled, fall through to Tier-2. BOOM is
//   there because Heartstone: BOOM costs its turn (#766): it saves no turn, so
//   its letters are charged to the dailyBudget (#773).
string smmHActiveLockedOf(string letters, string unlocked, string spelled) {
	string tier1 = smmHLockedIn(kSmmHTier1Words, unlocked, spelled);
	string tier2 = smmHLockedIn(kSmmHTier2Words, unlocked, spelled);
	if (tier1 == "") return tier2;
	string held = letters.to_upper_case();
	if (held.length() >= 4) held = "";
	if (held != "" && smmHWanted(held, tier1) == "" && smmHWanted(held, tier2) != "") return tier2;
	return tier1;
}

// True only when all six Heartstone unlock preferences are confirmed true
// (spelled-but-unconfirmed words do not count).
boolean smmHAllUnlocked(string unlocked) {
	return smmHLockedIn(kSmmHWords, unlocked, "") == "";
}

boolean smmHTapeEnabled(string tapeFlag) {
	return tapeFlag.to_lower_case() != "false";
}

// Wanted next letters with unlock priority and optional post-unlock TAPE mode (#727):
// 1. Any locked unlock word (Tier-1 before Tier-2) always takes priority.
// 2. Only when all 6 unlock prefs are confirmed true AND tapeEnabled is true,
//    steal toward TAPE (4 odd-length steals -> Spooky VHS Tape).
string smmHWantedWithTape(string letters, string unlocked, string spelled, boolean tapeEnabled) {
	string activeLocked = smmHActiveLockedOf(letters, unlocked, spelled);
	if (activeLocked != "") return smmHWanted(letters, activeLocked);
	if (tapeEnabled && smmHAllUnlocked(unlocked)) return smmHWanted(letters, kSmmHTapeWord);
	return "";
}

// Heartstone: BOOM (skill 7586) kills for certain 5 times a day, but each kill
// costs its turn: it is not a free kill (#766).
// wearable excludes copies held in The Eternity Codpiece (smmWearableAmount).
int smmHBoomRemaining(boolean unlocked, int used, int wearable) {
	if (!unlocked || wearable < 1) return 0;
	return max(0, kSmmHBoomLimit - max(0, used));
}

// KoLmafia's Heartstone skill names use placeholders ("Heartstone: %kill"),
// which KoL's combat macro parser rejects; emit the numeric skill ID for them.
string smmHSkillMacroRef(skill sk) {
	int id = sk.to_int();
	if (id >= 7586 && id <= 7591) return id.to_string();
	return sk.to_string();
}

// ---------------------------------------------------------------------------
// Game state

// Both records as they stand in the settings.
SmmHRecord smmHLoad() {
	SmmHRecord r;
	r.letters = get_property("heartstoneLetters").to_upper_case();
	r.spelled = get_property(kSmmHSpelledKey);
	r.refused = get_property(kSmmHRefusedKey);
	foreach i, word in split_string(kSmmHWords, "\\|")
		if (get_property(smmHUnlockKey(word)) == "true") r.unlocked += (r.unlocked == "" ? "" : "|") + word;
	return r;
}

void smmHSave(SmmHRecord r) {
	if (get_property(kSmmHSpelledKey) != r.spelled) set_property(kSmmHSpelledKey, r.spelled);
	if (get_property(kSmmHRefusedKey) != r.refused) set_property(kSmmHRefusedKey, r.refused);
	foreach i, word in split_string(r.unlocked, "\\|")
		if (word != "" && get_property(smmHUnlockKey(word)) != "true") set_property(smmHUnlockKey(word), "true");
}

// Both records, with any word that now stands complete in heartstoneLetters
// noted, so that it is not spelled twice while KoLmafia's setting is unset.
SmmHRecord smmHRecordNow() {
	SmmHRecord r = smmHNoteLetters(smmHLoad());
	smmHSave(r);
	return r;
}

// All six words whose skill is still locked (regardless of tier), for reporting.
string smmHAllLocked() {
	SmmHRecord r = smmHRecordNow();
	return smmHLockedOf(r.unlocked, r.spelled);
}

// Words spelled but not confirmed: neither locked (no letter is spent on them)
// nor counted as unlocked.
string smmHUnconfirmed() {
	SmmHRecord r = smmHRecordNow();
	return smmHUnconfirmedOf(r.unlocked, r.spelled);
}

// Active locked words prioritized by Tier-1 (GONE|LUCK) before Tier-2
// (BOOM|STUN|BUDS|BUFF), preserving any in-progress Tier-2 prefix in heartstoneLetters.
string smmHLocked() {
	SmmHRecord r = smmHRecordNow();
	return smmHActiveLockedOf(r.letters, r.unlocked, r.spelled);
}

string smmHWantedNow() {
	SmmHRecord r = smmHRecordNow();
	return smmHWantedWithTape(r.letters, r.unlocked, r.spelled, smmHTapeEnabled(get_property(kSmmHTapeKey)));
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
