// The locket sweep's checked zones, its safe way out of a choice it has no
// answer for, and which missing monsters are worth a clan fax (#166).
// Shared by smmCompletion.ash and the choice hook smmSweepChoice.ash, so it
// imports nothing. Tested offline in tests/ash/smmCompletionTest.ash.

// Zones the locket sweep may enter although they hold noncombats or sit in a
// group on smm.daily.completionSkipZones. Each was checked one by one against
// KoLmafia's choice data (r29557) and search summaries of the KoL wiki, which
// refuses automated reads (2026-12-24). None has been tried live. The table in
// docs/daily-script.md says why each is in and why the others are out.
// Naming a zone itself on smm.daily.completionSkipZones keeps it out.
// Value: "choice:option" pairs set while the sweep is in the zone, or "leave"
// when its noncombats have no KoLmafia number but always offer to walk away.
string [string] kSmmCCheckedZones = {
	// 197, 198 option 2: swim back and fight a sewer gator or a giant zombie
	// goldfish, the two monsters wanted. 199 option 2: fight a C. H. U. M.
	// Never the tunnel (it can end in a cage), a grate or a valve (clan state).
	"A Maze of Sewer Tunnels": "197:2|198:2|199:2",
	// 191 Chatterboxing, option 1: Moxie substats. Option 2 uses a trinket.
	"The F'c'le": "191:1",
	// The Time-Twitching Tower: open only now and then, ordinary turns.
	"The Home of The Future": "",
	"The Primordial Stew": "",
	"Globe Theatre Main Stage": "",
	"Historically-Accurate Hamlet": "",
	"Spring Bros. Solenoids": "leave",
	"Boltsmann Bearings": "leave",
	// Rumpelstiltskin's zone, opened by a grimstone mask (below). All combat.
	// 844 option 3: back to the map, should the portal to the parents come up.
	"Ye Olde Medievale Villagee": "844:3"
};

string kSmmCSweepZoneKey = "_smm.completion.sweepZone";        // the zone the locket sweep is in now; "" outside it
string kSmmCPeridotWantKey = "_smm.completion.peridotWant";    // id of the monster the Peridot should pick there
string kSmmCPeridotPeaceKey = "_smm.completion.peridotPeace";  // "true" once the Peridot walked off this turn
string kSmmCPeridotTriedKey = "_smm.completion.peridotTried";  // zones where it was tried today
string kSmmCChoiceZonesKey = "smm.completion.choiceZones";     // kept: zones left after a choice without an answer
string kSmmCNotOfferedKey = "smm.completion.notOffered";       // kept: "<zone id>#<monster id>" the Peridot did not offer
string kSmmCScriptWasKey = "smm.completion.choiceScriptWas";   // choiceAdventureScript before the sweep
string kSmmCHookScript = "smmSweepChoice.ash";

boolean smmCHasEntry(string list, string entry) {
	if (entry == "") return false;
	foreach i, one in split_string(list, "\\|")
		if (one.to_lower_case() == entry.to_lower_case()) return true;
	return false;
}

string smmCWithEntry(string list, string entry) {
	if (entry == "" || smmCHasEntry(list, entry)) return list;
	return list + (list == "" ? "" : "|") + entry;
}

boolean smmCCheckedZone(string name) { return kSmmCCheckedZones contains name; }

// The skip list as it applies to one zone: a checked zone is kept out only by
// its own name, never by its group.
string smmCCheckedSkipList(string name, string skipList) {
	if (!smmCCheckedZone(name)) return skipList;
	return smmCHasEntry(skipList, name) ? name : "";
}

// The answers to set while the sweep is in a checked zone, by choice number.
int [int] smmCCheckedAnswers(string name) {
	int [int] answers;
	if (!smmCCheckedZone(name)) return answers;
	matcher m = create_matcher("(\\d+):(\\d+)", kSmmCCheckedZones[name]);
	while (m.find()) answers[m.group(1).to_int()] = m.group(2).to_int();
	return answers;
}

// ---------------------------------------------------------------------------
// Leaving a choice nothing has an answer for

string kSmmCExitWords = "(?i)\\b(leave|walk away|run away|back away|turn back|turn around|go back|head back|flee|skip|no,? thanks?|not now|not today|not interested|never ?mind|ignore|decline|refuse|escape|exit|wait|do nothing|don't|move on|keep (?:moving|walking|going)|get out|peace|forget it)\\b";
string kSmmCCostWords = "(?i)\\b(meat|pay|buy|purchase|spend|give|donate|trade|swap|use|sacrifice|fight|attack|punch|kick|kill|challenge|drink|eat|bet|gamble|sell|gnaw|sabotage|destroy|sign|\\d+ adventures)\\b";

// The option that gets out of a choice most safely, 0 when every option says
// it costs something (KoLmafia then stops the run, as it does without this).
// In order: the last option that reads like leaving, the only option there is,
// the last option that names no cost.
int smmCSafeExit(string [int] options) {
	int leaving = 0;
	int harmless = 0;
	int only = 0;
	foreach n, text in options {
		string plain = replace_string(replace_string(text, "&#39;", "'"), "’", "'").to_string();
		only = n;
		if (create_matcher(kSmmCCostWords, plain).find()) continue;
		harmless = n;
		if (create_matcher(kSmmCExitWords, plain).find()) leaving = n;
	}
	if (leaving > 0) return leaving;
	if (count(options) == 1) return only;
	return harmless;
}

// True when KoLmafia has an answer it can use: a set option the page offers.
boolean smmCChoiceAnswered(string setting, string [int] options) {
	int amp = setting.index_of("&");
	string option = amp < 0 ? setting : setting.substring(0, amp);
	return option.is_integer() && option.to_int() > 0 && (options contains option.to_int());
}

// ---------------------------------------------------------------------------
// Grimstone mask (#166). Used, it asks which tale to enter (choice 829); the
// gnome's tale, Rumpelstiltskin, opens the Villagee for 30 turns, over as many
// days as they take. A new mask replaces the tale in progress and destroys its
// crafting materials. All from KoLmafia's source (GrimstoneManager,
// RumpleManager, KoLAdventure); no archived log shows a mask in use.

string kSmmCMaskZone = "Ye Olde Medievale Villagee";
int kSmmCMaskChoice = 829;       // We All Wear Masks
int kSmmCMaskGnome = 4;          // the option for Rumpelstiltskin
int kSmmCMaskNone = 6;           // take none: the mask is kept
int kSmmCMaskTurns = 30;         // turns a tale lasts
int kSmmCPortalChoice = 844;     // The Portal to Horrible Parents
// Most masks the sweep ever uses. Five missing monsters take about ten turns
// of the 30, so one is enough; the second is for a tale lost on the way (another
// mask used by hand, an ascension).
int kSmmCMaskLifetime = 2;

string kSmmCMaskTales = "(?i)(stepmother|cinderella|wolf|\\bwitch|\\bhare\\b|rabbit|candy)";
string kSmmCMaskGnomeWords = "(?i)(gnome|rumpel|rumple)";

// The option that opens Rumpelstiltskin's tale, 0 when the page is not the one
// KoLmafia describes: number 829 with options 4 and 6, where 4 names no other
// tale and nothing but 4 names the gnome.
int smmCMaskOption(int choice, string [int] options) {
	if (choice != kSmmCMaskChoice || !(options contains kSmmCMaskGnome) || !(options contains kSmmCMaskNone)) return 0;
	foreach n, text in options
		if (n != kSmmCMaskGnome && create_matcher(kSmmCMaskGnomeWords, text).find()) return 0;
	string gnome = options[kSmmCMaskGnome];
	if (create_matcher(kSmmCMaskTales, gnome).find() || create_matcher(kSmmCExitWords, gnome).find()) return 0;
	return kSmmCMaskGnome;
}

// The way out that keeps the mask, 0 when none is sure. Unlike smmCSafeExit it
// never settles for an option that merely names no cost: that could be a tale.
int smmCMaskLeave(int choice, string [int] options) {
	int leave = 0; // says it leaves
	int none = 0;  // KoLmafia's number for taking none
	foreach n, text in options {
		if (create_matcher(kSmmCMaskTales, text).find() || create_matcher(kSmmCMaskGnomeWords, text).find()) continue;
		if (create_matcher(kSmmCExitWords, text).find() && !create_matcher(kSmmCCostWords, text).find()) leave = n;
		if (choice == kSmmCMaskChoice && n == kSmmCMaskNone) none = n;
	}
	return leave > 0 ? leave : none;
}

// Why a new mask would cost a tale, from what KoLmafia tracks. "" when not.
// tale = grimstoneMaskPath, used = that tale's turns, materials = straw,
// leather, clay and what is made of them.
string smmCMaskPathBlock(string tale, int used, int materials) {
	if (tale != "" && used < kSmmCMaskTurns)
		return "the " + tale + " tale is still in progress (" + used + " of " + kSmmCMaskTurns + " turns) and a new mask would replace it";
	if (materials > 0) return "a new mask would destroy the " + materials + " crafting materials held from Rumpelstiltskin's workshop";
	return "";
}

// The same from the game's own map of the woods, for a tale KoLmafia did not
// see being opened. The gnome's zone stays on the map when its tale is over.
string smmCMaskWoodsBlock(string page, string tale) {
	if (!page.contains_text("The Distant Woods") || !page.contains_text("whichplace=woods")) return "the map of the Distant Woods could not be read";
	if (create_matcher("(?i)(ioty2014_(?!rumple)|snarfblat=373\\b|skidrow\\.gif|i911\\.gif)", page).find())
		return "the Distant Woods show another Grimstone tale in progress";
	if (tale != "gnome" && create_matcher("(?i)(ioty2014_rumple|rumplehome\\.gif)", page).find())
		return "Rumpelstiltskin's zone is on the map, but KoLmafia does not know how many turns it has left";
	return "";
}

// ---------------------------------------------------------------------------
// Peridot of Peril: once a day in each zone, worn, it offers that zone's
// monsters to pick from (choice 1557). Option 2 walks off without a turn.

boolean smmCPeridotOffered(string page, int foeId) {
	if (foeId < 1) return false;
	matcher inputs = create_matcher("(?is)<input\\b[^>]*bandersnatch[^>]*>", page);
	while (inputs.find())
		if (create_matcher("(?i)\\svalue\\s*=\\s*[\"']?" + foeId + "(?!\\d)", inputs.group(0)).find()) return true;
	return false;
}

boolean smmCPeridotUsed(int zoneId, string used) {
	foreach i, id in split_string(used, ",")
		if (id != "" && id == zoneId.to_string()) return true;
	return false;
}

// A zone's rates without the monsters the Peridot showed are not there for
// this character (the F'c'le has one clingy pirate of two, for example).
float [monster] smmCOfferedRates(float [monster] rates, int zoneId, string notOffered) {
	float [monster] kept;
	foreach foe, rate in rates
		if (!smmCHasEntry(notOffered, zoneId + "#" + foe.to_int())) kept[foe] = rate;
	return kept;
}

// Which missing monster to pick in a zone: the one an ordinary turn there is
// least likely to meet, then the lowest id. none when the zone has none.
monster smmCPeridotPick(float [monster] rates, boolean [monster] missing) {
	monster pick = $monster[none];
	foreach foe, rate in rates {
		if (foe == $monster[none] || rate <= 0.0 || foe.to_int() < 1 || !(missing contains foe) || is_banished(foe)) continue;
		if (pick == $monster[none] || rate < rates[pick] || (rate == rates[pick] && foe.to_int() < pick.to_int())) pick = foe;
	}
	return pick;
}

// The accessory slot to use for an item, from what each slot holds: one with
// nothing the coming turn needs, slot 2 first. none when all are needed.
slot smmCSpareSlot(item [slot] worn, boolean [item] needed) {
	foreach acc in $slots[acc2, acc1, acc3]
		if (worn[acc] == $item[none] || !(needed contains worn[acc])) return acc;
	return $slot[none];
}

// What a turn of the sweep must keep on; the Heartstone only while it still has
// a word to spell.
boolean [item] smmCTurnAccessories(boolean peridot, boolean fledges, boolean heartstone) {
	boolean [item] needed;
	needed[$item[combat lover's locket]] = true;
	if (heartstone) needed[$item[Heartstone]] = true;
	if (peridot) needed[$item[Peridot of Peril]] = true;
	if (fledges) needed[$item[pirate fledges]] = true;
	return needed;
}

// ---------------------------------------------------------------------------
// How hard a monster is to get without the fax

// 3 = the zone is gone for good, 2 = closed (a path, a quest or paid access),
// 1 = within reach: open now, a checked zone that opens again by itself, or
// opened by a grimstone mask.
int smmCZoneHardness(string name, string zone, string parent, boolean open) {
	foreach group in $strings[Removed, PastEvents] if (zone == group || parent == group) return 3;
	if (open || smmCCheckedZone(name) || zone == "Rumpelstiltskin's Home For Children") return 1;
	if (zone.starts_with("Crimbo") || parent.starts_with("Crimbo")) return 3;
	return 2;
}

string smmCHardnessText(int hardness) {
	switch (hardness) {
		case 1: return "its zone can be entered, but not at a price the sweep pays";
		case 2: return "its zone is closed to this character now";
	}
	return "no zone KoLmafia knows still has it";
}

// ---------------------------------------------------------------------------
// Clan dungeon zones KoL refused. KoLmafia calls every one of them open without
// looking (KoLAdventure.canAdventure), so only the refusal tells. No turn is
// lost by it, but asking again every day is pointless: a zone opens again when
// the clan starts its dungeon anew, so a refused one is left alone for a week.

string kSmmCClosedZonesKey = "smm.completion.closedZones"; // kept: "<zone>#<yyyyMMdd>#<why>"
int kSmmCClosedDays = 7;

// The one cause that lasts until the clan acts. On 2026-12-25 KoL refused the
// sewers although the clan's pages showed their map (sewer1.gif) and no way
// deeper: those pages look the same before and after the raid's end. The clan's
// chat had said on December 14 that the instance was complete. Only the raid
// log tells, so such a zone stays closed while the log says so, and is free as
// soon as it no longer does, not after a week.
string kSmmCRaidOver = "the clan's Hobopolis raid is over (Hodgman is defeated)";
string kSmmCRaidCheckedKey = "_smm.completion.raidChecked"; // the raid log was read again today
string kSmmCNoCause = "no known reason";

// The raid log (clan_raidlogs.php) lists what was done in the raids under way.
boolean smmCRaidLogRead(string log) { return create_matcher("(?i)clan dungeons", log).find(); }
boolean smmCRaidOver(string log) { return smmCRaidLogRead(log) && create_matcher("(?i)defeated\\s+(?:<[^>]*>\\s*)*Hodgman, The Hoboverlord", log).find(); }

boolean smmCClanDungeon(string zone) { return $strings[Clan Basement, Hobopolis, Dreadsylvania] contains zone; }

// Why KoL refused a clan dungeon zone, from the clan's basement page, the
// Hobopolis page and the raid log. The markers of the first two are the ones
// canadv.ash has long relied on.
string smmCClosedCause(string name, string zone, string basement, string hobopolis, string raidLog) {
	if (basement.contains_text("not allowed")) return "the clan does not let this character into its dungeons";
	string note;
	if (zone == "Hobopolis") {
		if (smmCRaidOver(raidLog)) return kSmmCRaidOver;
		boolean crossed = hobopolis.contains_text("deeper.gif");
		if (name == "A Maze of Sewer Tunnels" && crossed) return "this character has already crossed the sewers";
		if (name != "A Maze of Sewer Tunnels" && !crossed) {
			// The sewers' own map without a way deeper: not crossed yet.
			if (hobopolis.contains_text("hobopolis/sewer1.gif")) return "this character has not crossed the sewers";
			// Neither: perhaps no Hobopolis at all, so the pictures are still named.
			note = "no way past the sewers is shown; ";
		}
		note += smmCRaidLogRead(raidLog) ? "the raid log shows no defeat of Hodgman; " : "the raid log could not be read; ";
	}
	// Name the pictures, Hobopolis first, so the next log shows what to look for.
	string seen;
	int shown = 0;
	matcher pictures = create_matcher("otherimages/([A-Za-z0-9_/.-]+\\.gif)", hobopolis + basement);
	while (pictures.find() && shown < 8) {
		string picture = pictures.group(1);
		if ((" " + seen + " ").contains_text(" " + picture + " ")) continue;
		seen += (seen == "" ? "" : " ") + picture;
		shown += 1;
	}
	return note + kSmmCNoCause + " on the clan's pages, which show " + (seen == "" ? "no pictures" : seen);
}

// Whole days between two yyyyMMdd dates; rounded, as a clock change makes one
// of them 23 or 25 hours long.
int smmCDaysBetween(string first, string last) {
	if (!create_matcher("^\\d{8}$", first).find() || !create_matcher("^\\d{8}$", last).find()) return -1;
	return round((date_to_timestamp("yyyyMMdd", last) - date_to_timestamp("yyyyMMdd", first)) / 86400000.0);
}

boolean smmCClosedStill(string date, string today) {
	int days = smmCDaysBetween(date, today);
	return days >= 0 && days < kSmmCClosedDays;
}

string smmCClosedUntil(string why) {
	return why.contains_text(kSmmCRaidOver) ? "when the raid log shows a new raid" : "after " + kSmmCClosedDays + " days";
}

// Why a zone is left alone now, "" when it is not.
string smmCClosedWhy(string list, string name, string today) {
	foreach i, entry in split_string(list, "\\|") {
		string [int] part = split_string(entry, "#");
		if (count(part) == 3 && part[0] == name && smmCClosedStill(part[1], today))
			return "KoL refused it on " + part[1] + " (" + part[2] + "); it is tried again " + smmCClosedUntil(part[2]);
	}
	return "";
}

// The list with a zone refused today; its older entry and any that ran out go.
string smmCWithClosed(string list, string name, string today, string why) {
	string kept;
	foreach i, entry in split_string(list, "\\|") {
		string [int] part = split_string(entry, "#");
		if (count(part) == 3 && part[0] != name && smmCClosedStill(part[1], today)) kept = smmCWithEntry(kept, entry);
	}
	return smmCWithEntry(kept, name + "#" + today + "#" + replace_all(create_matcher("[|#]", why), " "));
}

// The list after another look at the raid log: zones closed by the raid's end
// stay closed from today, or are free again once a new raid is under way. A
// page that is not the raid log changes nothing, so they then end by date.
string smmCRaidLooked(string list, string today, string raidLog) {
	if (!smmCRaidLogRead(raidLog)) return list;
	string kept;
	foreach i, entry in split_string(list, "\\|") {
		string [int] part = split_string(entry, "#");
		if (count(part) == 3 && part[2] == kSmmCRaidOver) {
			if (!smmCRaidOver(raidLog)) continue;
			entry = part[0] + "#" + today + "#" + part[2];
		}
		kept = smmCWithEntry(kept, entry);
	}
	return kept;
}

// ---------------------------------------------------------------------------
// The hook's work, called by KoLmafia through choiceAdventureScript for every
// choice met while the locket sweep adventures.

record SmmCChoicePlan {
	int option;         // the option to take, 0 = leave the choice to KoLmafia
	string choiceZone;  // a zone to skip from now on
	string notOffered;  // a "<zone id>#<monster id>" the Peridot did not offer
	string line;        // what to print
};

// zone = where the sweep is ("" outside it), want = the Peridot's monster id,
// setting = choiceAdventure<choice>, options = what the page offers.
SmmCChoicePlan smmCPlanChoice(int choice, string page, string zone, int want, string setting, string [int] options) {
	SmmCChoicePlan plan;
	if (zone == "" || choice == 1562) return plan; // not the sweep's turn, or the Mobius ring
	if (choice == 1557) {
		if (want < 1 || smmCPeridotOffered(page, want)) return plan; // choiceAdventure1557 answers it
		plan.option = 2; // I choose peace
		plan.notOffered = zone.to_location().to_int() + "#" + want;
		plan.line = "smmDaily: completion.locket: the Peridot of Peril does not offer " + want.to_monster() + " in " + zone + "; no turn spent.";
		return plan;
	}
	if (smmCChoiceAnswered(setting, options)) return plan;
	plan.option = smmCSafeExit(options);
	boolean expected = smmCCheckedZone(zone) && kSmmCCheckedZones[zone] == "leave" && plan.option > 0;
	if (!expected) plan.choiceZone = zone;
	plan.line = "smmDaily: completion.locket: choice " + choice + " in " + zone + " has no answer; "
		+ (plan.option > 0 ? "taking option " + plan.option + " (" + options[plan.option] + ")" : "every option costs something, so the run stops here")
		+ (expected ? "." : ". The sweep skips the zone from now on (" + kSmmCChoiceZonesKey + ").");
	return plan;
}

void smmCAnswerChoice(int choice, string page) {
	int want = get_property(kSmmCPeridotWantKey).to_int();
	SmmCChoicePlan plan = smmCPlanChoice(choice, page, get_property(kSmmCSweepZoneKey), want,
		get_property("choiceAdventure" + choice), available_choice_options());
	// Written before the choice is answered, so an abort cannot lose it.
	if (plan.choiceZone != "") set_property(kSmmCChoiceZonesKey, smmCWithEntry(get_property(kSmmCChoiceZonesKey), plan.choiceZone));
	// A banished monster may be back another day, so that is not remembered.
	if (plan.notOffered != "" && !is_banished(want.to_monster()))
		set_property(kSmmCNotOfferedKey, smmCWithEntry(get_property(kSmmCNotOfferedKey), plan.notOffered));
	if (plan.notOffered != "") set_property(kSmmCPeridotPeaceKey, "true");
	if (plan.line != "") print(plan.line, plan.notOffered != "" ? "gray" : "orange");
	if (plan.option > 0) run_choice(plan.option);
}
