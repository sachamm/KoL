// smmDaily during Crimbo 2026: guard towers and their drops (plan v5 2.6 and
// rule 5.4, decision D5, issue #515). See docs/daily-script.md.
//
// Two steps, each behind its own off / report / act switch, report by default
// (plan rule 5.4: a path that fights or spends Meat first runs one night that
// only logs what it would do):
//
//   crimbo.tower (smm.daily.crimboTowerFight): a guard tower standing on the
//     live map (2.6's reader) is fought once with the labyrinth's own combat
//     path, but only when a conservative rule finds the fight winnable. A
//     guard KoLmafia does not know, a guard stronger than the labyrinth's own
//     monsters, or a character not ready is never fought: the step stops and
//     sends the alert "guard tower standing, not fought: <reason>". A lost
//     fight is soft: it is recorded, Beaten Up is cured with owned means where
//     it can be, and the day goes on.
//   crimbo.towerbuy (smm.daily.crimboTowerBuy): one demonhorn cap and one
//     double-ended trumpet for inventory (held, not cased), each bought once,
//     only when none is held anywhere, at most its unit ceiling and the usual
//     verified price cap, within the day's shared spending allowance.
//
// Both items are kept out of every sell, listing, repricing and Display Case
// path (smmSpendHeldKeepFrom in smmSpend.ash).
//
// The decisions are pure functions (the first part of this file), tested
// offline in tests/ash/smmDailyCrimboTowerTest.ash. Everything that touches
// the game goes through smmDGTIo(), which the tests replace with a stand-in.

import <smmDailyCrimboLabyrinth.ash>

string kSmmDGTDefaultMonsters = "One More Tower=1-Horned Demon|Twoer=2-horned demon|Ranged Tower=3-99-horned demon";

boolean smmDGTSettings =
	smmDDeclare("crimboTowerFight", "report", "Crimbo 2026 guard towers (plan v5 2.6, D5): off, report (default: logs whether it would fight each standing tower; no fight) or act (fights a tower only when the winnability rule passes)")
	&& smmDDeclare("crimboTowerMonsters", kSmmDGTDefaultMonsters, "guard towers: the guard monster of each tower title, title=monster pairs separated by | (merged over the built-in defaults; use Title=none or Title=- to disable a default tower); a tower with no guard listed, or whose monster KoLmafia does not know, is never fought")
	&& smmDDeclare("crimboTowerBuy", "report", "D5: one demonhorn cap, one double-ended trumpet and one d3-99 for inventory: off, report (default: logs the price it would pay; no purchase) or act")
	&& smmDDeclare("crimboTowerCapCeiling", "16000000", "D5: the most Meat paid for the demonhorn cap")
	&& smmDDeclare("crimboTowerTrumpetCeiling", "9000000", "D5: the most Meat paid for the double-ended trumpet")
	&& smmDDeclare("crimboTowerD399Ceiling", "0", "D5: the most Meat paid for the d3-99 (0 by default: never bought until raised)");

string kSmmDGTTriedKey = "_smm.crimbo.towerTried";       // cleared at rollover: tower positions already fought (or tried) today, ";"-separated (a position has a comma)
string kSmmDGTReportKey = "_smm.crimbo.towerReport";     // cleared at rollover: the last crimbo.tower run, for smmdaily decisions
string kSmmDGTFightsKey = "smm.crimbo.towerFights";      // kept: every tower fight, "yyyyMMdd:pos:monster:outcome:items|..."
string kSmmDGTBuyReportKey = "_smm.crimbo.towerBuyReport"; // cleared at rollover: the last crimbo.towerbuy run
string kSmmDGTBoughtKey = "smm.crimbo.towerDropsBought"; // kept: the one-time purchases, "item:Meat:yyyyMMdd|..."
int kSmmDGTHitsToSurvive = 10; // maximum HP must take this many of the guard's expected hits

// ---------------------------------------------------------------------------
// Pure parts, tested offline

string smmDGTModeFrom(string setting) {
	string mode = setting.to_lower_case();
	return (mode == "report" || mode == "act") ? mode : "off";
}

string smmDGTTrim(string s) {
	while (length(s) > 0 && s.char_at(0) == " ") s = s.substring(1);
	while (length(s) > 0 && s.char_at(length(s) - 1) == " ") s = s.substring(0, length(s) - 1);
	return s;
}

// "Title=Monster|Title=Monster" -> lower-case title -> monster name.
string [string] smmDGTMonsterMapFrom(string setting) {
	string [string] out;
	foreach i, part in split_string(setting, "\\|") {
		int eq = part.index_of("=");
		if (eq <= 0) continue;
		string title = smmDGTTrim(part.substring(0, eq)).to_lower_case();
		string name = smmDGTTrim(part.substring(eq + 1));
		if (title != "" && name != "") out[title] = name;
	}
	return out;
}

// Merge built-in defaults underneath any explicit user setting: explicit
// entries override matching titles and add new ones, while unmentioned defaults
// stay available even if a saved property predates newer towers.
string smmDGTMergeMonstersFrom(string defaults, string explicit) {
	string [string] explicitPair;
	string [int] explicitKeys;
	foreach i, part in split_string(explicit, "\\|") {
		int eq = part.index_of("=");
		if (eq <= 0) continue;
		string title = smmDGTTrim(part.substring(0, eq));
		string name = smmDGTTrim(part.substring(eq + 1));
		string key = title.to_lower_case();
		if (key == "" || name == "") continue;
		if (!(explicitPair contains key)) explicitKeys[count(explicitKeys)] = key;
		explicitPair[key] = title + "=" + name;
	}
	boolean [string] emitted;
	buffer out;
	foreach i, part in split_string(defaults, "\\|") {
		int eq = part.index_of("=");
		if (eq <= 0) continue;
		string title = smmDGTTrim(part.substring(0, eq));
		string name = smmDGTTrim(part.substring(eq + 1));
		string key = title.to_lower_case();
		if (key == "" || name == "" || (emitted contains key)) continue;
		emitted[key] = true;
		if (out.length() > 0) out.append("|");
		out.append((explicitPair contains key) ? explicitPair[key] : (title + "=" + name));
	}
	foreach i, key in explicitKeys {
		if (emitted contains key) continue;
		emitted[key] = true;
		if (out.length() > 0) out.append("|");
		out.append(explicitPair[key]);
	}
	return out.to_string();
}

string smmDGTGuardNameFrom(string setting, string title) {
	string [string] m = smmDGTMonsterMapFrom(setting);
	string key = title.to_lower_case();
	if (!(m contains key)) return "";
	string name = m[key];
	if (name.to_lower_case() == "none" || name == "-") return "";
	return name;
}

string smmDGTFormatChoiceOpts(string [int] opts) {
	buffer b;
	boolean first = true;
	foreach opt, label in opts {
		if (!first) b.append("\n");
		first = false;
		string clean = label.replace_string("\r", " ").replace_string("\n", " ").replace_string("\t", " ");
		b.append(opt.to_string() + "\t" + clean);
	}
	return b.to_string();
}

string [int] smmDGTParseChoiceOpts(string text) {
	string [int] opts;
	if (text == "") return opts;
	foreach i, line in split_string(text, "\\r?\\n") {
		int tab = line.index_of("\t");
		if (tab <= 0) continue;
		string optStr = line.substring(0, tab);
		if (!optStr.is_integer()) continue;
		int opt = optStr.to_int();
		if (opt <= 0) continue;
		opts[opt] = line.substring(tab + 1);
	}
	return opts;
}

// Fail-closed fight option selector for guard tower POI choices: returns the
// option number iff exactly one option matches a fight verb and no leave verb.
int smmDGTFightChoiceFrom(string [int] opts) {
	int found = 0;
	int matches = 0;
	foreach opt, label in opts {
		if (opt <= 0) continue;
		if (!create_matcher("(?i)\\b(attack|fight|battle|challenge)\\b", label).find()) continue;
		if (create_matcher("(?i)\\b(leave|walk away|back away|ignore|retreat|flee|never\\s*mind|cancel)\\b", label).find()) continue;
		found = opt;
		matches += 1;
	}
	return matches == 1 ? found : 0;
}

// What KoLmafia knows of a monster, as numbers for the rule. known is false
// when KoLmafia has no such monster.
record SmmDGTStats {
	boolean known;
	string name;
	int hp;
	int atk;
	int def;
	int init;
	int dmg;      // expected damage of one of its hits
	string attrs; // KoLmafia's monster attributes
};

string smmDGTFormatStats(SmmDGTStats s) {
	return (s.known ? "1" : "0") + "|" + s.name + "|" + s.hp + "|" + s.atk + "|" + s.def + "|" + s.init + "|" + s.dmg + "|" + s.attrs;
}
SmmDGTStats smmDGTParseStats(string text) {
	SmmDGTStats s;
	string [int] f = split_string(text, "\\|");
	if (count(f) < 7) return s;
	s.known = f[0] == "1";
	s.name = f[1];
	s.hp = f[2].to_int();
	s.atk = f[3].to_int();
	s.def = f[4].to_int();
	s.init = f[5].to_int();
	s.dmg = f[6].to_int();
	if (count(f) > 7) s.attrs = f[7];
	return s;
}

// The winnability rule, conservative: "" when the guard may be fought, else
// why not. The guard must be a monster KoLmafia knows with stats it can work
// out, no boss and no damage resistance, and no stronger by KoLmafia's own
// numbers (HP, attack, defence, expected damage) than the weakest of the
// labyrinth's monsters, which the run fights every day with the same macro;
// and the character's maximum HP must take kSmmDGTHitsToSurvive of its hits.
// The last two move with gear and buffs, so they count only with gear = true:
// in the fight outfit, after the prep. Before it (and in report mode and
// smmdaily decisions) the rest of the rule decides.
string smmDGTWinBlockFrom(string title, SmmDGTStats guard, SmmDGTStats ref, int maxHp, boolean gear) {
	if (guard.name == "") return "no guard monster is recorded for the tower title '" + title + "' (smm.daily.crimboTowerMonsters)";
	if (!guard.known) return "the guard monster '" + guard.name + "' is unknown to KoLmafia";
	if (guard.hp <= 0 || guard.atk <= 0) return "KoLmafia has no HP or attack for " + guard.name;
	string attrs = guard.attrs.to_upper_case();
	if (create_matcher("\\bBOSS\\b", attrs).find()) return guard.name + " is a boss";
	if (attrs.contains_text("PHYS:") || attrs.contains_text("ELEM:")) return guard.name + " resists physical or elemental damage";
	if (!ref.known || ref.hp <= 0) return "no labyrinth monster to compare " + guard.name + " with";
	if (guard.hp > ref.hp) return guard.name + " has more HP than the labyrinth's monsters (" + guard.hp + " against " + ref.hp + ")";
	if (guard.atk > ref.atk) return guard.name + " attacks harder than the labyrinth's monsters (" + guard.atk + " against " + ref.atk + ")";
	if (guard.def > ref.def) return guard.name + " defends better than the labyrinth's monsters (" + guard.def + " against " + ref.def + ")";
	if (guard.init > ref.init) return guard.name + " acts sooner than the labyrinth's monsters (initiative " + guard.init + " against " + ref.init + ")";
	if (!gear) return "";
	if (guard.dmg > ref.dmg) return guard.name + " hits harder than the labyrinth's monsters (" + guard.dmg + " against " + ref.dmg + " a hit)";
	if (guard.dmg > 0 && maxHp < kSmmDGTHitsToSurvive * guard.dmg)
		return "maximum HP " + maxHp + " does not take " + kSmmDGTHitsToSurvive + " of " + guard.name + "'s hits (" + guard.dmg + " each)";
	return "";
}

// The labyrinth's reference: the lowest HP, attack, defence and expected
// damage over its monsters, and the highest initiative.
SmmDGTStats smmDGTReferenceFrom(SmmDGTStats [int] monsters) {
	SmmDGTStats ref;
	foreach i, m in monsters {
		if (!m.known || m.hp <= 0) continue;
		if (!ref.known) {
			ref.known = true;
			ref.name = "the labyrinth's monsters";
			ref.hp = m.hp; ref.atk = m.atk; ref.def = m.def; ref.dmg = m.dmg; ref.init = m.init;
			continue;
		}
		ref.hp = min(ref.hp, m.hp);
		ref.atk = min(ref.atk, m.atk);
		ref.def = min(ref.def, m.def);
		ref.dmg = min(ref.dmg, m.dmg);
		ref.init = max(ref.init, m.init);
	}
	return ref;
}

boolean smmDGTListHas(string list, string value) {
	foreach i, part in split_string(list, ";") if (part == value) return true;
	return false;
}
string smmDGTListAdd(string list, string value) {
	if (smmDGTListHas(list, value)) return list;
	return list == "" ? value : list + ";" + value;
}

// A standing tower: 2.6's rule (smmDCLStandingTowersFrom), with its position.
record SmmDGTTower {
	string pos;
	string title;
	string element;
};
SmmDGTTower [int] smmDGTStandingFrom(SmmDCLMapRow [string] rows) {
	SmmDGTTower [int] out;
	foreach pos, row in rows {
		if (row.poiKey != "guardtower" || row.spent || row.towerOpen || row.towerUsed) continue;
		SmmDGTTower t;
		t.pos = pos;
		t.title = row.poiTitle != "" ? row.poiTitle : row.name;
		t.element = row.element == "" ? "physical" : row.element;
		out[count(out)] = t;
	}
	sort out by value.pos;
	return out;
}

// The purchase rule for one item: "" when it may be bought now (act) or would
// be (report), else why not. held counts inventory, closet, Display Case,
// storage, worn and shop copies. The limit is the usual verified price cap
// (average + 10%) and the unit ceiling, whichever is lower; the shared
// allowance must cover that limit (smmDailyGuardedBuyQuantity, the same rule
// smmSpendGuardedBuy enforces).
record SmmDGTBuyPlan {
	string block; // why not
	int limit;    // the most it would pay
};
SmmDGTBuyPlan smmDGTBuyPlanFrom(string name, boolean known, int held, boolean boughtBefore, int ceiling, float average, int mall, int budget, boolean fenced) {
	SmmDGTBuyPlan p;
	if (!known) { p.block = "this KoLmafia does not know the " + name + " (update it)"; return p; }
	if (held > 0) { p.block = held + " already held: nothing to buy"; return p; }
	if (boughtBefore) { p.block = "bought once already (" + kSmmDGTBoughtKey + "): not bought again"; return p; }
	if (ceiling <= 0) { p.block = "the ceiling is 0"; return p; }
	if (fenced) { p.block = "the no-buy fence is up"; return p; }
	if (average <= 0) { p.block = "no verified average price (Pricegun)"; return p; }
	p.limit = smmDailyPurchaseLimit(ceiling, average);
	if (mall <= 0) { p.block = "none for sale in the mall"; return p; }
	if (mall > p.limit) { p.block = "the mall's " + mall + " is over the limit of " + p.limit + " (ceiling " + ceiling + ", average " + round(average) + " + 10%)"; return p; }
	if (budget < 0) { p.block = "the day's spending ledger has not started"; return p; }
	if (smmDailyGuardedBuyQuantity(1, ceiling, average, budget, fenced) < 1) {
		p.block = "the day's shared allowance (" + budget + ") does not cover the limit of " + p.limit;
		return p;
	}
	return p;
}

boolean smmDGTBoughtFrom(string kept, string name) {
	foreach i, part in split_string(kept, "\\|")
		if (part.to_lower_case().starts_with(name.to_lower_case() + ":")) return true;
	return false;
}

// Whether a guard tower fight should equip combat lover's locket (#824):
// owned, equippable, known guard monster, and not yet in the locket.
boolean smmDGTWantLocketFrom(boolean haveLocket, boolean canEquipLocket, boolean guardKnown, boolean inLocket) {
	return haveLocket && canEquipLocket && guardKnown && !inLocket;
}

// ---------------------------------------------------------------------------
// Everything that touches the game, in one place. Tests name a stand-in in
// smmDGTTestIo (string op, string arg -> string); a live run never uses it.

string smmDGTTestIo;
string [int] smmDGTTestNotes;
familiar smmDGTPrevFam;
item smmDGTPrevFamEq;

SmmDGTStats smmDGTStatsOf(monster m) {
	SmmDGTStats s;
	if (m == $monster[none]) return s;
	s.known = true;
	s.name = m.to_string();
	s.hp = monster_hp(m);
	s.atk = monster_attack(m);
	s.def = monster_defense(m);
	s.init = monster_initiative(m);
	s.dmg = expected_damage(m);
	s.attrs = m.attributes.replace_string("|", " ");
	return s;
}

monster smmDGTMonster(string name) {
	if (name == "") return $monster[none];
	monster m = name.to_monster();
	return m != $monster[none] && m.to_string().to_lower_case() == name.to_lower_case() ? m : $monster[none];
}

// The page a tower visit showed, kept (password hashes redacted) for the
// first evidence of how a tower fight goes.
void smmDGTKeepPage(string pos, string what, string page) {
	buffer b;
	b.append("smmdaily " + smmDEpoch() + " guard tower " + pos + " " + what + " (password hashes redacted)\n");
	b.append(smmDCLRedactPage(page));
	string file = "smm-crimbo26-tower-" + smmGameDate() + "-" + my_id() + "-" + pos.replace_string(",", "_") + "-" + what + ".txt";
	if (!buffer_to_file(b, file)) smmDLog("crimbo.tower", "NOTE", "could not keep the tower page in " + file);
}

string smmDGTPrep(string elem) {
	string macro = smmDCLMacro();
	if (!smmDCLMacroOk(macro)) return "smm.daily.crimboMacro uses an item or has an abort line";
	if (current_round() != 0 || handling_choice()) return "a fight or choice is already open";
	if (my_inebriety() > inebriety_limit()) return "overdrunk: the nightcap is in";
	boolean cured; // the effect check below decides
	if (have_effect($effect[Beaten Up]) > 0 && have_skill($skill[Tongue of the Walrus]) && my_mp() >= mp_cost($skill[Tongue of the Walrus]))
		cured = smmCast(1, $skill[Tongue of the Walrus]);
	if (have_effect($effect[Beaten Up]) > 0) return "Beaten Up, and owned MP cannot cure it";
	if (smmDCapacityLocked()) return "the liver-capacity lock is active";
	string rested = get_property("timesRested");
	smmDCLOutfitDone = "";
	if (!smmDCLDress(elem)) return "the outfit for a " + elem + " room could not be put on";
	if (smmDCLForceLocket && !have_equipped($item[combat lover's locket])) return "could not equip combat lover's locket";
	if (!smmSpendMood()) return "the mood used a free rest";
	int mpWanted = smmDCLMpWanted();
	int target = smmDCLStartHpTarget(elem, my_maxhp(), smmDSettingInt("crimboHotMaxHp"), smmDSettingInt("crimboHotStartHp"), smmDSettingInt("crimboHpFloor"), true);
	skill cocoon = $skill[Cannelloni Cocoon];
	int healMp = my_hp() >= target || !have_skill(cocoon) ? 0 : ((target - my_hp()) / 1000 + 1) * mp_cost(cocoon);
	if (my_mp() < mpWanted + healMp) smmRestoreOwnedMP(min(my_maxmp(), mpWanted + healMp)); // owned restorers only, never a rest
	if (my_hp() < target) smmSpendRestoreOwnedHP(target);
	if (get_property("timesRested") != rested) return "HP recovery used a free rest";
	if (!smmDCLHpSafe(elem, my_maxhp(), my_hp(), smmDSettingInt("crimboHotMaxHp"), smmDSettingInt("crimboHotStartHp"), smmDSettingInt("crimboHpFloor"), true))
		return "HP " + my_hp() + "/" + my_maxhp() + " is under the labyrinth's floors for a " + elem + " room";
	if (my_mp() < mpWanted) smmRestoreOwnedMP(min(my_maxmp(), mpWanted));
	if (my_mp() < mpWanted && smmDSetting("crimboMacro") == "") return "owned MP restorers reached " + my_mp() + " of " + mpWanted + " MP for the macro's spells";
	return smmGateFightProblem(macro, smmDSetting("crimboMacro") == "" ? smmDCLMacroMp() : 0);
}

string smmDGTIo(string op, string arg) {
	if (smmDTestMode) {
		if (smmDGTTestIo == "") abort("smmDGTIo: a test called '" + op + "' with no stand-in");
		return call string smmDGTTestIo(op, arg);
	}
	switch (op) {
		case "today": return smmGameDate();
		case "adventures": return my_adventures().to_string();
		case "maxhp": return my_maxhp().to_string();
		case "map": return (smmDCLHasLiveMap() || smmDCLRefreshMapOnce()).to_string();
		case "guard": return smmDGTFormatStats(smmDGTStatsOf(smmDGTMonster(arg)));
		case "ref": {
			SmmDGTStats [int] all;
			location loc = smmDCLLocation();
			if (loc != $location[none]) foreach i, m in get_monsters(loc) all[count(all)] = smmDGTStatsOf(m);
			return smmDGTFormatStats(smmDGTReferenceFrom(all));
		}
		case "checkpoint":
			smmDGTPrevFam = my_familiar();
			smmDGTPrevFamEq = familiar_equipped_equipment(smmDGTPrevFam);
			return cli_execute("checkpoint").to_string();
		case "restore": {
			smmDCLOutfitDone = "";
			if (current_round() != 0 || handling_choice()) return "false";
			boolean outfitOk = outfit("checkpoint");
			return (smmDCLRestoreFamiliar(smmDGTPrevFam, smmDGTPrevFamEq) && outfitOk).to_string();
		}
		case "wantlocket": {
			item locket = $item[combat lover's locket];
			monster m = smmDGTMonster(arg);
			boolean inLocket = m != $monster[none] && (get_locket_monsters() contains m);
			return smmDGTWantLocketFrom(available_amount(locket) > 0, can_equip(locket), m != $monster[none], inLocket).to_string();
		}
		case "prep": {
			if (arg.ends_with("|locket")) {
				smmDCLForceLocket = true;
				try { return smmDGTPrep(arg.substring(0, length(arg) - 7)); }
				finally { smmDCLForceLocket = false; }
			}
			return smmDGTPrep(arg);
		}
		case "poi": {
			string page = visit_url("crimbo26.php?action=poi&pos=" + arg, false);
			smmDGTKeepPage(arg, "poi", page);
			return page;
		}
		case "choice": return handling_choice().to_string();
		case "choiceid": return last_choice().to_string();
		case "choiceopts": return smmDGTFormatChoiceOpts(available_choice_options());
		case "choose": {
			string [int] parts = split_string(arg, "\\|");
			string pos = count(parts) > 0 ? parts[0] : "";
			int opt = count(parts) > 1 ? parts[1].to_int() : 0;
			string page = run_choice(opt, false);
			smmDGTKeepPage(pos, "start", page);
			return page;
		}
		case "round": return current_round().to_string();
		case "sync": {
			string page = visit_url("main.php", false);
			smmDGTKeepPage(arg, "sync", page);
			return page;
		}
		case "combat": {
			string page = smmGateRunCombat(smmDCLMacro());
			smmDGTKeepPage(arg, "end", page);
			return page;
		}
		case "lastmonster": return last_monster().to_string();
		case "leave": {
			smmDCLLeave();
			return (current_round() == 0 && !handling_choice()).to_string();
		}
		case "beatenup": return (have_effect($effect[Beaten Up]) > 0).to_string();
		case "cure": {
			boolean cured; // the effect check below decides
			if (have_effect($effect[Beaten Up]) > 0 && have_skill($skill[Tongue of the Walrus]) && my_mp() >= mp_cost($skill[Tongue of the Walrus]))
				cured = smmCast(1, $skill[Tongue of the Walrus]);
			return (have_effect($effect[Beaten Up]) == 0).to_string();
		}
		// the purchase
		case "known": return (smmDCItem(arg) != $item[none]).to_string();
		case "held": {
			item it = smmDCItem(arg);
			if (it == $item[none]) return "0";
			return (item_amount(it) + closet_amount(it) + display_amount(it) + storage_amount(it) + equipped_amount(it) + shop_amount(it)).to_string();
		}
		case "tradeable": return smmDCItem(arg).tradeable.to_string();
		case "mall": {
			item it = smmDCItem(arg);
			if (it == $item[none]) return "0";
			// mall_price() alone is a cache with no age limit: a search made now replaces it
			cli_execute_output("searchmall \"" + it.name + "\" with limit " + kSmmSpendMallSearchLimit);
			return mall_price(it).to_string();
		}
		case "average": return smmSpendAveragePrice(smmDCItem(arg)).to_string();
		case "budget": return (smmSpendStarted() ? smmSpendBudget() : -1).to_string();
		case "fenced": return (get_property("smm.daily.buyFence") != "").to_string();
		case "meat": return my_meat().to_string();
		case "buy": {
			string [int] parts = split_string(arg, "\\|");
			item it = smmDCItem(parts[0]);
			return smmSpendGuardedBuy(1, it, parts[1].to_int(), "D5 guard tower drop for inventory (#515)").to_string();
		}
	}
	abort("smmDGTIo: unknown operation " + op);
	return "";
}
string smmDGTIo(string op) { return smmDGTIo(op, ""); }

void smmDGTNote(string task, string text) {
	if (smmDTestMode) { smmDGTTestNotes[count(smmDGTTestNotes)] = task + ": " + text; return; }
	smmDLog(task, "NOTE", text);
}

// One line the runner's log check reads as a problem, so the owner is told
// (tools/KolDailyDiagnostics.ps1). The day itself goes on.
void smmDGTAlert(string task, string text) {
	print("SMM_DAILY_ALERT " + task + ": " + text, "red");
	smmDGTNote(task, "ALERT: " + text);
}

// ---------------------------------------------------------------------------
// crimbo.tower

string smmDGTFightMode() { return smmDGTModeFrom(smmDSetting("crimboTowerFight")); }

string smmDGTFightReady() {
	if (smmDGTFightMode() == "off") return "smm.daily.crimboTowerFight is off (report or act switches the guard tower step on)";
	if (!smmDTestMode && smmDCLLocation() == $location[none]) return "this KoLmafia does not know the Endless Hell Labyrinth";
	return "";
}

// The verdict for one standing tower, from the game's numbers now.
string smmDGTVerdict(SmmDGTTower t, int maxHp, boolean gear) {
	string merged = smmDGTMergeMonstersFrom(kSmmDGTDefaultMonsters, smmDSetting("crimboTowerMonsters"));
	string name = smmDGTGuardNameFrom(merged, t.title);
	SmmDGTStats guard;
	if (name != "") guard = smmDGTParseStats(smmDGTIo("guard", name));
	if (name != "" && guard.name == "") guard.name = name; // unknown to KoLmafia: keep the name for the message
	return smmDGTWinBlockFrom(t.title, guard, smmDGTParseStats(smmDGTIo("ref")), maxHp, gear);
}

// Verified POI fight state machine for guard towers (issue #705).
// Uses granular smmDGTIo ops so every branch is exercised offline.
string smmDGTResolveFight(string pos) {
	string page = smmDGTIo("poi", pos);
	if (smmDGTIo("choice") == "true") {
		string choiceId = smmDGTIo("choiceid");
		string rawOpts = smmDGTIo("choiceopts");
		string [int] opts = smmDGTParseChoiceOpts(rawOpts);
		smmDGTNote("crimbo.tower", "guard tower " + pos + " choice " + choiceId + ": " + rawOpts.replace_string("\n", "; ").replace_string("\t", "="));
		int fightOpt = smmDGTFightChoiceFrom(opts);
		if (fightOpt <= 0) {
			smmDGTIo("leave");
			return (smmDGTIo("round").to_int() != 0 || smmDGTIo("choice") == "true") ? "open||" : "choice||";
		}
		page = smmDGTIo("choose", pos + "|" + fightOpt);
	}
	boolean inRound = smmDGTIo("round").to_int() > 0;
	boolean inChoice = smmDGTIo("choice") == "true";
	boolean wonAlready = smmDCLWon(page);
	string syncPage = "";
	if (!inRound && !inChoice && !wonAlready) {
		syncPage = smmDGTIo("sync", pos);
		inRound = smmDGTIo("round").to_int() > 0;
		inChoice = smmDGTIo("choice") == "true";
		wonAlready = wonAlready || smmDCLWon(syncPage);
	}
	if (inChoice && !inRound && !wonAlready) {
		smmDGTIo("leave");
		return (smmDGTIo("round").to_int() != 0 || smmDGTIo("choice") == "true") ? "open||" : "choice||";
	}
	if (!inRound && !inChoice && !wonAlready) {
		if (smmDGTIo("beatenup") == "true") return "lost||";
		smmDGTIo("leave");
		if (smmDGTIo("round").to_int() != 0 || smmDGTIo("choice") == "true") return "open||";
		return "nofight||";
	}
	string mon = smmDGTIo("lastmonster");
	string endPage = page + syncPage;
	if (inRound) endPage += smmDGTIo("combat", pos);
	string got = smmDCLAcquiredText(smmDCLAcquired(endPage));
	if (smmDGTIo("round").to_int() != 0 || smmDGTIo("choice") == "true") return "open|" + mon + "|" + got;
	smmDGTIo("leave");
	if (smmDGTIo("round").to_int() != 0 || smmDGTIo("choice") == "true") return "open|" + mon + "|" + got;
	return (smmDCLWon(endPage) ? "won" : "lost") + "|" + mon + "|" + got;
}

// One fight. Returns the outcome word; the result is recorded and journaled.
string smmDGTFightOne(string task, SmmDGTTower t) {
	string where = t.title + " at " + t.pos;
	smmDSet(kSmmDGTTriedKey, smmDGTListAdd(smmDGet(kSmmDGTTriedKey), t.pos)); // never twice a day, whatever happens next
	string merged = smmDGTMergeMonstersFrom(kSmmDGTDefaultMonsters, smmDSetting("crimboTowerMonsters"));
	string guardName = smmDGTGuardNameFrom(merged, t.title);
	boolean wantLocket = guardName != "" && smmDGTIo("wantlocket", guardName) == "true";
	string why = "";
	if (wantLocket) {
		why = smmDGTIo("prep", t.element + "|locket");
		if (why == "") why = smmDGTVerdict(t, smmDGTIo("maxhp").to_int(), true);
		if (why != "") {
			smmDGTNote(task, "guard tower " + where + ": locket outfit did not pass (" + why + "); retrying without combat lover's locket");
			why = smmDGTIo("prep", t.element);
			if (why == "") why = smmDGTVerdict(t, smmDGTIo("maxhp").to_int(), true);
		}
	} else {
		why = smmDGTIo("prep", t.element);
		if (why == "") why = smmDGTVerdict(t, smmDGTIo("maxhp").to_int(), true); // the whole rule, in the fight outfit: max HP and expected damage move with gear
	}
	if (why != "") {
		smmDGTAlert(task, "guard tower standing, not fought: " + where + ": " + why);
		return "notready";
	}
	SmmDCLTurn visit;
	int meatBefore = 0;
	if (!smmDTestMode) {
		if (!smmDCLBeginAction(task, "tower", t.pos, -1.0, "guard", -1.0, smmDCLFloorNow(), "")) return "notready";
		visit = smmDCLNewTurn("tower", t.pos, "", t.element);
		meatBefore = my_meat();
	}
	string [int] r = split_string(smmDGTResolveFight(t.pos), "\\|");
	string outcome = count(r) > 0 ? r[0] : "nofight";
	string mon = count(r) > 1 ? r[1] : "";
	string got = count(r) > 2 ? r[2] : "";
	if (!smmDTestMode) {
		visit.poiType = "guardtower";
		visit.items = got;
		visit.monster = mon;
		visit.outcome = outcome == "won" ? "collected" : (outcome == "lost" ? "failed" : "unknown");
		visit.meat = my_meat() - meatBefore;
		visit.hpAfter = my_hp();
		smmDCLWrite(smmDEpoch() + "|" + my_turncount() + "|" + t.pos, visit);
	}
	string stamp = smmDGTIo("today");
	string entry = stamp + ":" + t.pos + ":" + mon + ":" + outcome + ":" + got.replace_string("|", " ").replace_string(":", "=");
	string kept = smmDGet(kSmmDGTFightsKey);
	smmDSet(kSmmDGTFightsKey, kept == "" ? entry : kept + "|" + entry);
	string line = "guard tower " + where + ": " + outcome + (mon != "" ? " against " + mon : "") + (got != "" ? "; drops: " + got : "; no drop");
	if (outcome == "won") {
		smmDGTNote(task, line + " (if the tower remains standing tomorrow, tomorrow's run will see it again)");
		return outcome;
	}
	if (outcome == "open") {
		// a fight or choice left open is the one hard stop: nothing may start on top of it
		smmDGTAlert(task, line + ": a fight or choice was left open");
		if (smmDTaskProblem == "") smmDTaskProblem = "crimbo.tower: a fight or choice was left open at " + t.pos;
		return outcome;
	}
	if (outcome == "choice" || outcome == "nofight") {
		smmDGTAlert(task, "guard tower standing, not fought: " + where + ": the visit " + (outcome == "choice" ? "showed a choice, not a fight (left it; the page is kept in data/)" : "did not start a fight") + "; fight it by hand");
		return outcome;
	}
	// lost: soft. Beaten Up is cured with owned means where it can be; the day goes on
	string cured = smmDGTIo("beatenup") == "true" ? (smmDGTIo("cure") == "true" ? "; Beaten Up cured" : "; still Beaten Up (garbo recovers on its own)") : "";
	smmDGTAlert(task, line + cured + "; the tower is left for Sacha");
	return outcome;
}

string smmDGTRunLine(string mode, string [int] parts) {
	buffer b;
	b.append("guard towers [" + mode + "]: ");
	if (count(parts) == 0) b.append("none standing");
	foreach i, p in parts { if (i > 0) b.append("; "); b.append(p); }
	return b.to_string();
}

void smmDGTFightRun() {
	string task = "crimbo.tower";
	string mode = smmDGTFightMode();
	if (mode == "off") return;
	string [int] parts;
	if (smmDGTIo("map") != "true") {
		parts[0] = "no live map today: nothing checked";
		smmDSet(kSmmDGTReportKey, smmDGTRunLine(mode, parts));
		smmDGTNote(task, smmDGet(kSmmDGTReportKey));
		return;
	}
	SmmDGTTower [int] towers = smmDGTStandingFrom(smmDCLMapRows());
	boolean act = mode == "act";
	boolean checkpointed = false;
	string stopWhy = ""; // set once a fight is lost or left open: later towers are only alerted
	try {
		foreach i, t in towers {
			string where = t.title + " at " + t.pos;
			if (smmDGTListHas(smmDGet(kSmmDGTTriedKey), t.pos)) { parts[count(parts)] = where + ": tried already today"; continue; }
			string block = stopWhy != "" ? stopWhy : smmDGTVerdict(t, smmDGTIo("maxhp").to_int(), false);
			boolean noAdventure = smmDGTIo("adventures").to_int() < 1;
			if (block == "" && act && noAdventure) block = "no adventure left";
			if (block != "") {
				parts[count(parts)] = where + ": not fought: " + block;
				smmDGTAlert(task, "guard tower standing, not fought: " + where + ": " + block);
				continue;
			}
			if (!act) {
				string caveat = "max HP and expected damage are checked in the fight outfit" + (noAdventure ? "; no adventure left now" : "");
				parts[count(parts)] = where + ": would fight (report mode; " + caveat + ")";
				smmDGTAlert(task, "guard tower standing, not fought (report mode, would fight; " + caveat + "): " + where + "; fight it by hand or set smm.daily.crimboTowerFight = act");
				continue;
			}
			if (!checkpointed) {
				if (smmDGTIo("checkpoint") != "true") {
					stopWhy = "the outfit checkpoint could not be saved";
					parts[count(parts)] = where + ": not fought: " + stopWhy;
					smmDGTAlert(task, "guard tower standing, not fought: " + where + ": " + stopWhy);
					continue;
				}
				checkpointed = true;
			}
			string outcome = smmDGTFightOne(task, t);
			parts[count(parts)] = where + ": " + outcome;
			if (outcome == "lost" || outcome == "open") stopWhy = "a tower fight was " + (outcome == "lost" ? "lost" : "left open") + " earlier in this run"; // no more fights today; the rest are alerted
		}
	} finally {
		if (checkpointed && smmDGTIo("restore") != "true") smmDGTNote(task, "the checkpoint outfit or familiar could not be put back (garbo dresses itself)");
	}
	string line = smmDGTRunLine(mode, parts);
	smmDSet(kSmmDGTReportKey, line);
	smmDGTNote(task, line);
	if (!smmDTestMode) print("smmDaily: " + line, "blue");
}

// ---------------------------------------------------------------------------
// crimbo.towerbuy

string smmDGTBuyMode() { return smmDGTModeFrom(smmDSetting("crimboTowerBuy")); }

string smmDGTBuyReady() {
	if (smmDGTBuyMode() == "off") return "smm.daily.crimboTowerBuy is off (report or act switches the one-time purchase on)";
	return "";
}

string [int] smmDGTBuyNames() {
	string [int] n;
	n[0] = "demonhorn cap";
	n[1] = "double-ended trumpet";
	n[2] = "d3-99";
	return n;
}
int smmDGTCeilingOf(string name) {
	if (name == "demonhorn cap") return max(0, smmDSettingInt("crimboTowerCapCeiling"));
	if (name == "double-ended trumpet") return max(0, smmDSettingInt("crimboTowerTrumpetCeiling"));
	if (name == "d3-99") return max(0, smmDSettingInt("crimboTowerD399Ceiling"));
	return 0;
}

void smmDGTBuyRun() {
	string task = "crimbo.towerbuy";
	string mode = smmDGTBuyMode();
	if (mode == "off") return;
	boolean act = mode == "act";
	string [int] parts;
	foreach i, name in smmDGTBuyNames() {
		int ceiling = smmDGTCeilingOf(name);
		boolean known = smmDGTIo("known", name) == "true";
		int held = known ? smmDGTIo("held", name).to_int() : 0;
		boolean before = smmDGTBoughtFrom(smmDGet(kSmmDGTBoughtKey), name);
		SmmDGTBuyPlan p = smmDGTBuyPlanFrom(name, known, held, before, ceiling, 0.0, 0, -1, false);
		// the cheap checks first: no price is read for an item already held
		if (p.block == "" || p.block.starts_with("no verified average")) {
			if (known && smmDGTIo("tradeable", name) != "true") p.block = "not tradeable";
			else if (smmDGTIo("fenced") == "true") p.block = "the no-buy fence is up";
			else {
				float average = smmDGTIo("average", name).to_float();
				p = smmDGTBuyPlanFrom(name, known, held, before, ceiling, average, average > 0 ? smmDGTIo("mall", name).to_int() : 0, smmDGTIo("budget").to_int(), false);
			}
		}
		if (p.block != "") { parts[count(parts)] = name + ": " + p.block; continue; }
		if (!act) { parts[count(parts)] = name + ": would buy 1 at up to " + p.limit + " (report mode)"; continue; }
		int meat = smmDGTIo("meat").to_int();
		int got = smmDGTIo("buy", name + "|" + ceiling).to_int();
		int paid = max(0, meat - smmDGTIo("meat").to_int());
		if (got < 1) {
			parts[count(parts)] = name + ": the purchase at up to " + p.limit + " did not go through";
			smmDGTAlert(task, name + ": the one-time purchase at up to " + p.limit + " did not go through; buy it by hand if wanted");
			continue;
		}
		string entry = name + ":" + paid + ":" + smmDGTIo("today");
		string kept = smmDGet(kSmmDGTBoughtKey);
		smmDSet(kSmmDGTBoughtKey, kept == "" ? entry : kept + "|" + entry);
		parts[count(parts)] = name + ": bought 1 for " + paid + " Meat (held for inventory; never sold, listed or cased by a script)";
	}
	buffer b;
	b.append("tower drops [" + mode + "]: ");
	foreach i, p in parts { if (i > 0) b.append("; "); b.append(p); }
	string line = b.to_string();
	smmDSet(kSmmDGTBuyReportKey, line);
	smmDGTNote(task, line);
	if (!smmDTestMode) print("smmDaily: " + line, "blue");
}

// ---------------------------------------------------------------------------
// smmdaily decisions: read only (no request, no preference written). The
// verdict for each standing tower on today's cached map uses KoLmafia's local
// monster data; the purchase shows holdings and the last run's prices.

string [int] smmDGTDecisionLines() {
	string [int] lines;
	string mode = smmDGTFightMode();
	lines[count(lines)] = "smm.daily.crimboTowerFight = " + mode + (mode == "off" ? " (no tower is checked or fought)" : mode == "report" ? " (logs whether it would fight; no fight)" : " (fights a standing tower when the rule passes)")
		+ "; guards known by title: " + smmDGTMergeMonstersFrom(kSmmDGTDefaultMonsters, smmDSetting("crimboTowerMonsters"));
	if (mode != "off") {
		boolean live = smmDTestMode ? smmDCLMapLoaded : smmDCLHasLiveMap();
		if (!live) lines[count(lines)] = "no live map today: the step loads it when it runs";
		else {
			SmmDGTTower [int] towers = smmDGTStandingFrom(smmDCLMapRows());
			if (count(towers) == 0) lines[count(lines)] = "no guard tower standing on today's map";
			foreach i, t in towers {
				string block = smmDGTListHas(smmDGet(kSmmDGTTriedKey), t.pos) ? "tried already today" : smmDGTVerdict(t, smmDGTIo("maxhp").to_int(), false);
				lines[count(lines)] = t.title + " at " + t.pos + ": " + (block == "" ? (mode == "act" ? "would fight" : "would fight with act (report: alert only)") + " if max HP and expected damage also pass in the fight outfit" : "would not fight: " + block);
			}
		}
	}
	string report = smmDGet(kSmmDGTReportKey);
	lines[count(lines)] = "last crimbo.tower run today: " + (report == "" ? "none" : report);
	string buyMode = smmDGTBuyMode();
	lines[count(lines)] = "smm.daily.crimboTowerBuy = " + buyMode + (buyMode == "off" ? " (nothing bought)" : buyMode == "report" ? " (logs the price it would pay; no purchase)" : " (buys once when none is held)")
		+ "; ceilings: demonhorn cap " + smmDGTCeilingOf("demonhorn cap") + ", double-ended trumpet " + smmDGTCeilingOf("double-ended trumpet") + ", d3-99 " + smmDGTCeilingOf("d3-99");
	foreach i, name in smmDGTBuyNames() {
		boolean known = smmDGTIo("known", name) == "true";
		lines[count(lines)] = name + ": " + (!known ? "unknown to this KoLmafia" : smmDGTIo("held", name) + " held")
			+ (smmDGTBoughtFrom(smmDGet(kSmmDGTBoughtKey), name) ? "; bought once already" : "");
	}
	string buyReport = smmDGet(kSmmDGTBuyReportKey);
	lines[count(lines)] = "last crimbo.towerbuy run today: " + (buyReport == "" ? "none (prices are read when it runs)" : buyReport);
	return lines;
}
