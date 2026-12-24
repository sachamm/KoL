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
// the game goes through smmDCTIo(), which the tests replace with a stand-in.

import <smmDailyCrimboLabyrinth.ash>

boolean smmDCTSettings =
	smmDDeclare("crimboTowerFight", "report", "Crimbo 2026 guard towers (plan v5 2.6, D5): off, report (default: logs whether it would fight each standing tower; no fight) or act (fights a tower only when the winnability rule passes)")
	&& smmDDeclare("crimboTowerMonsters", "One More Tower=1-Horned Demon", "guard towers: the guard monster of each tower title, title=monster pairs separated by |; a tower whose title is not listed, or whose monster KoLmafia does not know, is never fought")
	&& smmDDeclare("crimboTowerBuy", "report", "D5: one demonhorn cap and one double-ended trumpet for inventory: off, report (default: logs the price it would pay; no purchase) or act")
	&& smmDDeclare("crimboTowerCapCeiling", "16000000", "D5: the most Meat paid for the demonhorn cap")
	&& smmDDeclare("crimboTowerTrumpetCeiling", "9000000", "D5: the most Meat paid for the double-ended trumpet");

string kSmmDCTTriedKey = "_smm.crimbo.towerTried";       // cleared at rollover: tower positions already fought (or tried) today, ";"-separated (a position has a comma)
string kSmmDCTReportKey = "_smm.crimbo.towerReport";     // cleared at rollover: the last crimbo.tower run, for smmdaily decisions
string kSmmDCTFightsKey = "smm.crimbo.towerFights";      // kept: every tower fight, "yyyyMMdd:pos:monster:outcome:items|..."
string kSmmDCTBuyReportKey = "_smm.crimbo.towerBuyReport"; // cleared at rollover: the last crimbo.towerbuy run
string kSmmDCTBoughtKey = "smm.crimbo.towerDropsBought"; // kept: the one-time purchases, "item:Meat:yyyyMMdd|..."
int kSmmDCTHitsToSurvive = 10; // maximum HP must take this many of the guard's expected hits

// ---------------------------------------------------------------------------
// Pure parts, tested offline

string smmDCTModeFrom(string setting) {
	string mode = setting.to_lower_case();
	return (mode == "report" || mode == "act") ? mode : "off";
}

// "Title=Monster|Title=Monster" -> lower-case title -> monster name.
string [string] smmDCTMonsterMapFrom(string setting) {
	string [string] out;
	foreach i, part in split_string(setting, "\\|") {
		int eq = part.index_of("=");
		if (eq <= 0) continue;
		string title = part.substring(0, eq).to_lower_case();
		string name = part.substring(eq + 1);
		// trim
		while (length(title) > 0 && title.char_at(0) == " ") title = title.substring(1);
		while (length(title) > 0 && title.char_at(length(title) - 1) == " ") title = title.substring(0, length(title) - 1);
		while (length(name) > 0 && name.char_at(0) == " ") name = name.substring(1);
		while (length(name) > 0 && name.char_at(length(name) - 1) == " ") name = name.substring(0, length(name) - 1);
		if (title != "" && name != "") out[title] = name;
	}
	return out;
}

string smmDCTGuardNameFrom(string setting, string title) {
	string [string] m = smmDCTMonsterMapFrom(setting);
	string key = title.to_lower_case();
	return (m contains key) ? m[key] : "";
}

// What KoLmafia knows of a monster, as numbers for the rule. known is false
// when KoLmafia has no such monster.
record SmmDCTStats {
	boolean known;
	string name;
	int hp;
	int atk;
	int def;
	int init;
	int dmg;      // expected damage of one of its hits
	string attrs; // KoLmafia's monster attributes
};

string smmDCTFormatStats(SmmDCTStats s) {
	return (s.known ? "1" : "0") + "|" + s.name + "|" + s.hp + "|" + s.atk + "|" + s.def + "|" + s.init + "|" + s.dmg + "|" + s.attrs;
}
SmmDCTStats smmDCTParseStats(string text) {
	SmmDCTStats s;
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
// and the character's maximum HP must take kSmmDCTHitsToSurvive of its hits.
// The last two move with gear and buffs, so they count only with gear = true:
// in the fight outfit, after the prep. Before it (and in report mode and
// smmdaily decisions) the rest of the rule decides.
string smmDCTWinBlockFrom(string title, SmmDCTStats guard, SmmDCTStats ref, int maxHp, boolean gear) {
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
	if (guard.dmg > 0 && maxHp < kSmmDCTHitsToSurvive * guard.dmg)
		return "maximum HP " + maxHp + " does not take " + kSmmDCTHitsToSurvive + " of " + guard.name + "'s hits (" + guard.dmg + " each)";
	return "";
}

// The labyrinth's reference: the lowest HP, attack, defence and expected
// damage over its monsters, and the highest initiative.
SmmDCTStats smmDCTReferenceFrom(SmmDCTStats [int] monsters) {
	SmmDCTStats ref;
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

boolean smmDCTListHas(string list, string value) {
	foreach i, part in split_string(list, ";") if (part == value) return true;
	return false;
}
string smmDCTListAdd(string list, string value) {
	if (smmDCTListHas(list, value)) return list;
	return list == "" ? value : list + ";" + value;
}

// A standing tower: 2.6's rule (smmDCLStandingTowersFrom), with its position.
record SmmDCTTower {
	string pos;
	string title;
	string element;
};
SmmDCTTower [int] smmDCTStandingFrom(SmmDCLMapRow [string] rows) {
	SmmDCTTower [int] out;
	foreach pos, row in rows {
		if (row.poiKey != "guardtower" || row.spent || row.towerOpen || row.towerUsed) continue;
		SmmDCTTower t;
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
record SmmDCTBuyPlan {
	string block; // why not
	int limit;    // the most it would pay
};
SmmDCTBuyPlan smmDCTBuyPlanFrom(string name, boolean known, int held, boolean boughtBefore, int ceiling, float average, int mall, int budget, boolean fenced) {
	SmmDCTBuyPlan p;
	if (!known) { p.block = "this KoLmafia does not know the " + name + " (update it)"; return p; }
	if (held > 0) { p.block = held + " already held: nothing to buy"; return p; }
	if (boughtBefore) { p.block = "bought once already (" + kSmmDCTBoughtKey + "): not bought again"; return p; }
	if (ceiling <= 0) { p.block = "the ceiling is 0"; return p; }
	if (fenced) { p.block = "the no-buy fence is up"; return p; }
	if (average <= 0) { p.block = "no verified average price (Pricegun)"; return p; }
	p.limit = smmDailyPurchaseLimit(ceiling, average);
	if (mall <= 0) { p.block = "none for sale in the mall"; return p; }
	if (mall > p.limit) { p.block = "the mall's " + mall + " is over the limit of " + p.limit + " (ceiling " + ceiling + ", average " + round(average) + " + 10%)"; return p; }
	if (budget >= 0 && smmDailyGuardedBuyQuantity(1, ceiling, average, budget, fenced) < 1) {
		p.block = "the day's shared allowance (" + budget + ") does not cover the limit of " + p.limit;
		return p;
	}
	return p;
}

boolean smmDCTBoughtFrom(string kept, string name) {
	foreach i, part in split_string(kept, "\\|")
		if (part.to_lower_case().starts_with(name.to_lower_case() + ":")) return true;
	return false;
}

// ---------------------------------------------------------------------------
// Everything that touches the game, in one place. Tests name a stand-in in
// smmDCTTestIo (string op, string arg -> string); a live run never uses it.

string smmDCTTestIo;
string [int] smmDCTTestNotes;
familiar smmDCTPrevFam;
item smmDCTPrevFamEq;

SmmDCTStats smmDCTStatsOf(monster m) {
	SmmDCTStats s;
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

monster smmDCTMonster(string name) {
	if (name == "") return $monster[none];
	monster m = name.to_monster();
	return m != $monster[none] && m.to_string().to_lower_case() == name.to_lower_case() ? m : $monster[none];
}

// The page a tower visit showed, kept (password hashes redacted) for the
// first evidence of how a tower fight goes.
void smmDCTKeepPage(string pos, string what, string page) {
	buffer b;
	b.append("smmdaily " + smmDEpoch() + " guard tower " + pos + " " + what + " (password hashes redacted)\n");
	b.append(smmDCLRedactPage(page));
	string file = "smm-crimbo26-tower-" + smmGameDate() + "-" + my_id() + "-" + pos.replace_string(",", "_") + "-" + what + ".txt";
	if (!buffer_to_file(b, file)) smmDLog("crimbo.tower", "NOTE", "could not keep the tower page in " + file);
}

string smmDCTPrep(string elem) {
	string macro = smmDCLMacro();
	if (!smmDCLMacroOk(macro)) return "smm.daily.crimboMacro uses an item or has an abort line";
	if (current_round() != 0 || handling_choice()) return "a fight or choice is already open";
	if (my_inebriety() > inebriety_limit()) return "overdrunk: the nightcap is in";
	if (have_effect($effect[Beaten Up]) > 0 && have_skill($skill[Tongue of the Walrus]) && my_mp() >= mp_cost($skill[Tongue of the Walrus]))
		use_skill(1, $skill[Tongue of the Walrus]);
	if (have_effect($effect[Beaten Up]) > 0) return "Beaten Up, and owned MP cannot cure it";
	if (smmDCapacityLocked()) return "the liver-capacity lock is active";
	string rested = get_property("timesRested");
	smmDCLOutfitDone = "";
	if (!smmDCLDress(elem)) return "the outfit for a " + elem + " room could not be put on";
	if (!smmSpendRunOwnedOnly("mood execute")) return "the mood used a free rest";
	int mpWanted = smmDCLMpWanted();
	int target = my_maxhp();
	skill cocoon = $skill[Cannelloni Cocoon];
	int healMp = my_hp() >= target || !have_skill(cocoon) ? 0 : ((target - my_hp()) / 1000 + 1) * mp_cost(cocoon);
	if (my_mp() < mpWanted + healMp) smmRestoreOwnedMP(min(my_maxmp(), mpWanted + healMp)); // owned restorers only, never a rest
	if (my_hp() < target) smmSpendRestoreOwnedHP(target);
	if (get_property("timesRested") != rested) return "HP recovery used a free rest";
	if (!smmDCLHpSafe(elem, my_maxhp(), my_hp(), smmDSettingInt("crimboHotMaxHp"), smmDSettingInt("crimboHotStartHp"), smmDSettingInt("crimboHpFloor"), true))
		return "HP " + my_hp() + "/" + my_maxhp() + " is not full or is under the labyrinth's floors for a " + elem + " room";
	if (my_mp() < mpWanted) smmRestoreOwnedMP(min(my_maxmp(), mpWanted));
	if (my_mp() < mpWanted && smmDSetting("crimboMacro") == "") return "owned MP restorers reached " + my_mp() + " of " + mpWanted + " MP for the macro's spells";
	return "";
}

string smmDCTIo(string op, string arg) {
	if (smmDTestMode) {
		if (smmDCTTestIo == "") abort("smmDCTIo: a test called '" + op + "' with no stand-in");
		return call string smmDCTTestIo(op, arg);
	}
	switch (op) {
		case "today": return smmGameDate();
		case "adventures": return my_adventures().to_string();
		case "maxhp": return my_maxhp().to_string();
		case "map": return (smmDCLHasLiveMap() || smmDCLRefreshMapOnce()).to_string();
		case "guard": return smmDCTFormatStats(smmDCTStatsOf(smmDCTMonster(arg)));
		case "ref": {
			SmmDCTStats [int] all;
			location loc = smmDCLLocation();
			if (loc != $location[none]) foreach i, m in get_monsters(loc) all[count(all)] = smmDCTStatsOf(m);
			return smmDCTFormatStats(smmDCTReferenceFrom(all));
		}
		case "checkpoint":
			smmDCTPrevFam = my_familiar();
			smmDCTPrevFamEq = familiar_equipped_equipment(smmDCTPrevFam);
			return cli_execute("checkpoint").to_string();
		case "restore": {
			smmDCLOutfitDone = "";
			if (current_round() != 0 || handling_choice()) return "false";
			boolean outfitOk = outfit("checkpoint");
			return (smmDCLRestoreFamiliar(smmDCTPrevFam, smmDCTPrevFamEq) && outfitOk).to_string();
		}
		case "prep": return smmDCTPrep(arg);
		case "fight": {
			string page = visit_url("crimbo26.php?action=adventure&pos=" + arg, false);
			smmDCTKeepPage(arg, "start", page);
			if (current_round() == 0 && !smmDCLWon(page) && !page.contains_text("fight.php")) {
				boolean choice = handling_choice();
				if (choice) smmDCLLeave();
				if (current_round() != 0 || handling_choice()) return "open||"; // the way out did not close it
				if (have_effect($effect[Beaten Up]) > 0) return "lost||"; // beaten on the first page
				return (choice ? "choice" : "nofight") + "||";
			}
			string mon = last_monster().to_string();
			if (!(current_round() == 0 && smmDCLWon(page))) page += run_combat(smmDCLMacro()); // keeps round-0 drops
			smmDCTKeepPage(arg, "end", page);
			string got = smmDCLAcquiredText(smmDCLAcquired(page));
			if (current_round() != 0 || handling_choice()) return "open|" + mon + "|" + got;
			return (smmDCLWon(page) ? "won" : "lost") + "|" + mon + "|" + got;
		}
		case "beatenup": return (have_effect($effect[Beaten Up]) > 0).to_string();
		case "cure":
			if (have_effect($effect[Beaten Up]) > 0 && have_skill($skill[Tongue of the Walrus]) && my_mp() >= mp_cost($skill[Tongue of the Walrus]))
				use_skill(1, $skill[Tongue of the Walrus]);
			return (have_effect($effect[Beaten Up]) == 0).to_string();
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
	abort("smmDCTIo: unknown operation " + op);
	return "";
}
string smmDCTIo(string op) { return smmDCTIo(op, ""); }

void smmDCTNote(string task, string text) {
	if (smmDTestMode) { smmDCTTestNotes[count(smmDCTTestNotes)] = task + ": " + text; return; }
	smmDLog(task, "NOTE", text);
}

// One line the runner's log check reads as a problem, so the owner is told
// (tools/KolDailyDiagnostics.ps1). The day itself goes on.
void smmDCTAlert(string task, string text) {
	print("SMM_DAILY_ALERT " + task + ": " + text, "red");
	smmDCTNote(task, "ALERT: " + text);
}

// ---------------------------------------------------------------------------
// crimbo.tower

string smmDCTFightMode() { return smmDCTModeFrom(smmDSetting("crimboTowerFight")); }

string smmDCTFightReady() {
	if (smmDCTFightMode() == "off") return "smm.daily.crimboTowerFight is off (report or act switches the guard tower step on)";
	if (!smmDTestMode && smmDCLLocation() == $location[none]) return "this KoLmafia does not know the Endless Hell Labyrinth";
	return "";
}

// The verdict for one standing tower, from the game's numbers now.
string smmDCTVerdict(SmmDCTTower t, int maxHp, boolean gear) {
	string name = smmDCTGuardNameFrom(smmDSetting("crimboTowerMonsters"), t.title);
	SmmDCTStats guard;
	if (name != "") guard = smmDCTParseStats(smmDCTIo("guard", name));
	if (name != "" && guard.name == "") guard.name = name; // unknown to KoLmafia: keep the name for the message
	return smmDCTWinBlockFrom(t.title, guard, smmDCTParseStats(smmDCTIo("ref")), maxHp, gear);
}

// One fight. Returns the outcome word; the result is recorded and journaled.
string smmDCTFightOne(string task, SmmDCTTower t) {
	string where = t.title + " at " + t.pos;
	smmDSet(kSmmDCTTriedKey, smmDCTListAdd(smmDGet(kSmmDCTTriedKey), t.pos)); // never twice a day, whatever happens next
	string why = smmDCTIo("prep", t.element);
	if (why == "") why = smmDCTVerdict(t, smmDCTIo("maxhp").to_int(), true); // the whole rule, in the fight outfit: max HP and expected damage move with gear
	if (why != "") {
		smmDCTAlert(task, "guard tower standing, not fought: " + where + ": " + why);
		return "notready";
	}
	string [int] r = split_string(smmDCTIo("fight", t.pos), "\\|");
	string outcome = count(r) > 0 ? r[0] : "nofight";
	string mon = count(r) > 1 ? r[1] : "";
	string got = count(r) > 2 ? r[2] : "";
	string stamp = smmDCTIo("today");
	string entry = stamp + ":" + t.pos + ":" + mon + ":" + outcome + ":" + got.replace_string("|", " ").replace_string(":", "=");
	string kept = smmDGet(kSmmDCTFightsKey);
	smmDSet(kSmmDCTFightsKey, kept == "" ? entry : kept + "|" + entry);
	string line = "guard tower " + where + ": " + outcome + (mon != "" ? " against " + mon : "") + (got != "" ? "; drops: " + got : "; no drop");
	if (outcome == "won") {
		smmDCTNote(task, line);
		return outcome;
	}
	if (outcome == "open") {
		// a fight or choice left open is the one hard stop: nothing may start on top of it
		smmDCTAlert(task, line + ": a fight or choice was left open");
		if (smmDTaskProblem == "") smmDTaskProblem = "crimbo.tower: a fight or choice was left open at " + t.pos;
		return outcome;
	}
	if (outcome == "choice" || outcome == "nofight") {
		smmDCTAlert(task, "guard tower standing, not fought: " + where + ": the visit " + (outcome == "choice" ? "showed a choice, not a fight (left it; the page is kept in data/)" : "did not start a fight") + "; fight it by hand");
		return outcome;
	}
	// lost: soft. Beaten Up is cured with owned means where it can be; the day goes on
	string cured = smmDCTIo("beatenup") == "true" ? (smmDCTIo("cure") == "true" ? "; Beaten Up cured" : "; still Beaten Up (garbo recovers on its own)") : "";
	smmDCTAlert(task, line + cured + "; the tower is left for Sacha");
	return outcome;
}

string smmDCTRunLine(string mode, string [int] parts) {
	buffer b;
	b.append("guard towers [" + mode + "]: ");
	if (count(parts) == 0) b.append("none standing");
	foreach i, p in parts { if (i > 0) b.append("; "); b.append(p); }
	return b.to_string();
}

void smmDCTFightRun() {
	string task = "crimbo.tower";
	string mode = smmDCTFightMode();
	if (mode == "off") return;
	string [int] parts;
	if (smmDCTIo("map") != "true") {
		parts[0] = "no live map today: nothing checked";
		smmDSet(kSmmDCTReportKey, smmDCTRunLine(mode, parts));
		smmDCTNote(task, smmDGet(kSmmDCTReportKey));
		return;
	}
	SmmDCTTower [int] towers = smmDCTStandingFrom(smmDCLMapRows());
	boolean act = mode == "act";
	boolean checkpointed = false;
	string stopWhy = ""; // set once a fight is lost or left open: later towers are only alerted
	try {
		foreach i, t in towers {
			string where = t.title + " at " + t.pos;
			if (smmDCTListHas(smmDGet(kSmmDCTTriedKey), t.pos)) { parts[count(parts)] = where + ": tried already today"; continue; }
			string block = stopWhy != "" ? stopWhy : smmDCTVerdict(t, smmDCTIo("maxhp").to_int(), false);
			boolean noAdventure = smmDCTIo("adventures").to_int() < 1;
			if (block == "" && act && noAdventure) block = "no adventure left";
			if (block != "") {
				parts[count(parts)] = where + ": not fought: " + block;
				smmDCTAlert(task, "guard tower standing, not fought: " + where + ": " + block);
				continue;
			}
			if (!act) {
				string caveat = "max HP and expected damage are checked in the fight outfit" + (noAdventure ? "; no adventure left now" : "");
				parts[count(parts)] = where + ": would fight (report mode; " + caveat + ")";
				smmDCTAlert(task, "guard tower standing, not fought (report mode, would fight; " + caveat + "): " + where + "; fight it by hand or set smm.daily.crimboTowerFight = act");
				continue;
			}
			if (!checkpointed) {
				if (smmDCTIo("checkpoint") != "true") {
					stopWhy = "the outfit checkpoint could not be saved";
					parts[count(parts)] = where + ": not fought: " + stopWhy;
					smmDCTAlert(task, "guard tower standing, not fought: " + where + ": " + stopWhy);
					continue;
				}
				checkpointed = true;
			}
			string outcome = smmDCTFightOne(task, t);
			parts[count(parts)] = where + ": " + outcome;
			if (outcome == "lost" || outcome == "open") stopWhy = "a tower fight was " + (outcome == "lost" ? "lost" : "left open") + " earlier in this run"; // no more fights today; the rest are alerted
		}
	} finally {
		if (checkpointed && smmDCTIo("restore") != "true") smmDCTNote(task, "the checkpoint outfit or familiar could not be put back (garbo dresses itself)");
	}
	string line = smmDCTRunLine(mode, parts);
	smmDSet(kSmmDCTReportKey, line);
	smmDCTNote(task, line);
	if (!smmDTestMode) print("smmDaily: " + line, "blue");
}

// ---------------------------------------------------------------------------
// crimbo.towerbuy

string smmDCTBuyMode() { return smmDCTModeFrom(smmDSetting("crimboTowerBuy")); }

string smmDCTBuyReady() {
	if (smmDCTBuyMode() == "off") return "smm.daily.crimboTowerBuy is off (report or act switches the one-time purchase on)";
	return "";
}

string [int] smmDCTBuyNames() {
	string [int] n;
	n[0] = "demonhorn cap";
	n[1] = "double-ended trumpet";
	return n;
}
int smmDCTCeilingOf(string name) {
	return max(0, smmDSettingInt(name == "demonhorn cap" ? "crimboTowerCapCeiling" : "crimboTowerTrumpetCeiling"));
}

void smmDCTBuyRun() {
	string task = "crimbo.towerbuy";
	string mode = smmDCTBuyMode();
	if (mode == "off") return;
	boolean act = mode == "act";
	string [int] parts;
	foreach i, name in smmDCTBuyNames() {
		int ceiling = smmDCTCeilingOf(name);
		boolean known = smmDCTIo("known", name) == "true";
		int held = known ? smmDCTIo("held", name).to_int() : 0;
		boolean before = smmDCTBoughtFrom(smmDGet(kSmmDCTBoughtKey), name);
		SmmDCTBuyPlan p = smmDCTBuyPlanFrom(name, known, held, before, ceiling, 0.0, 0, -1, false);
		// the cheap checks first: no price is read for an item already held
		if (p.block == "" || p.block.starts_with("no verified average")) {
			if (known && smmDCTIo("tradeable", name) != "true") p.block = "not tradeable";
			else if (smmDCTIo("fenced") == "true") p.block = "the no-buy fence is up";
			else {
				float average = smmDCTIo("average", name).to_float();
				p = smmDCTBuyPlanFrom(name, known, held, before, ceiling, average, average > 0 ? smmDCTIo("mall", name).to_int() : 0, smmDCTIo("budget").to_int(), false);
			}
		}
		if (p.block != "") { parts[count(parts)] = name + ": " + p.block; continue; }
		if (!act) { parts[count(parts)] = name + ": would buy 1 at up to " + p.limit + " (report mode)"; continue; }
		int meat = smmDCTIo("meat").to_int();
		int got = smmDCTIo("buy", name + "|" + ceiling).to_int();
		int paid = max(0, meat - smmDCTIo("meat").to_int());
		if (got < 1) {
			parts[count(parts)] = name + ": the purchase at up to " + p.limit + " did not go through";
			smmDCTAlert(task, name + ": the one-time purchase at up to " + p.limit + " did not go through; buy it by hand if wanted");
			continue;
		}
		string entry = name + ":" + paid + ":" + smmDCTIo("today");
		string kept = smmDGet(kSmmDCTBoughtKey);
		smmDSet(kSmmDCTBoughtKey, kept == "" ? entry : kept + "|" + entry);
		parts[count(parts)] = name + ": bought 1 for " + paid + " Meat (held for inventory; never sold, listed or cased by a script)";
	}
	buffer b;
	b.append("tower drops [" + mode + "]: ");
	foreach i, p in parts { if (i > 0) b.append("; "); b.append(p); }
	string line = b.to_string();
	smmDSet(kSmmDCTBuyReportKey, line);
	smmDCTNote(task, line);
	if (!smmDTestMode) print("smmDaily: " + line, "blue");
}

// ---------------------------------------------------------------------------
// smmdaily decisions: read only (no request, no preference written). The
// verdict for each standing tower on today's cached map uses KoLmafia's local
// monster data; the purchase shows holdings and the last run's prices.

string [int] smmDCTDecisionLines() {
	string [int] lines;
	string mode = smmDCTFightMode();
	lines[count(lines)] = "smm.daily.crimboTowerFight = " + mode + (mode == "off" ? " (no tower is checked or fought)" : mode == "report" ? " (logs whether it would fight; no fight)" : " (fights a standing tower when the rule passes)")
		+ "; guards known by title: " + smmDSetting("crimboTowerMonsters");
	if (mode != "off") {
		boolean live = smmDTestMode ? smmDCLMapLoaded : smmDCLHasLiveMap();
		if (!live) lines[count(lines)] = "no live map today: the step loads it when it runs";
		else {
			SmmDCTTower [int] towers = smmDCTStandingFrom(smmDCLMapRows());
			if (count(towers) == 0) lines[count(lines)] = "no guard tower standing on today's map";
			foreach i, t in towers {
				string block = smmDCTListHas(smmDGet(kSmmDCTTriedKey), t.pos) ? "tried already today" : smmDCTVerdict(t, smmDCTIo("maxhp").to_int(), false);
				lines[count(lines)] = t.title + " at " + t.pos + ": " + (block == "" ? (mode == "act" ? "would fight" : "would fight with act (report: alert only)") + " if max HP and expected damage also pass in the fight outfit" : "would not fight: " + block);
			}
		}
	}
	string report = smmDGet(kSmmDCTReportKey);
	lines[count(lines)] = "last crimbo.tower run today: " + (report == "" ? "none" : report);
	string buyMode = smmDCTBuyMode();
	lines[count(lines)] = "smm.daily.crimboTowerBuy = " + buyMode + (buyMode == "off" ? " (nothing bought)" : buyMode == "report" ? " (logs the price it would pay; no purchase)" : " (buys once when none is held)")
		+ "; ceilings: demonhorn cap " + smmDCTCeilingOf("demonhorn cap") + ", double-ended trumpet " + smmDCTCeilingOf("double-ended trumpet");
	foreach i, name in smmDCTBuyNames() {
		boolean known = smmDCTIo("known", name) == "true";
		lines[count(lines)] = name + ": " + (!known ? "unknown to this KoLmafia" : smmDCTIo("held", name) + " held")
			+ (smmDCTBoughtFrom(smmDGet(kSmmDCTBoughtKey), name) ? "; bought once already" : "");
	}
	string buyReport = smmDGet(kSmmDCTBuyReportKey);
	lines[count(lines)] = "last crimbo.towerbuy run today: " + (buyReport == "" ? "none (prices are read when it runs)" : buyReport);
	return lines;
}
