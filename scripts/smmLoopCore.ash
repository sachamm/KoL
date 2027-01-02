// smmLoopCore.ash -- 1-day looping orchestrator library for smmdaily (#797).
//
// Coordinates the two-leg daily loop:
//   1. leg1   pre-ascension aftercore (morning dailies + fenced garbo ascend)
//   2. ascend pre-ascension safety gates -> Eudora -> Valhalla perms -> reincarnate
//   3. path   1-day ascension path script (loopsmol for Shrunken Adventurer, or instant for Community Service)
//   4. leg2   post-prism prefs restore + fresh-epoch smmdaily run (Seal Clubber + Furious Wallop)
//
// Safety invariants:
//   - Never touches Display Case (smm.dcAllowRemoval stays false).
//   - Refuses ascension on any active fence, outstanding clan stash loan, open encounter,
//     unspent adventures past smm.loop.maxWastedAdv, missing path script, missing required
//     stock, insufficient karma for known non-reusable checklist skills, or missing opt-in
//     authorization (smm.loop.enabled=true, smm.loop.autoAscend=true, smm.daily.runner=true).
//   - Dry-run / status / plan never mutate game state.

import <smmDailyTasks.ash>

string kSmmLoopLeg1Key = "smm.loop.lastLeg1Epoch"; // "<YYYYMMDD>:<ascension>:<playerid>"

// Priority perm list from docs/ascension-checklist.md & docs/missing-skills.md:
// learned skills without a reusable "(used)" book plus class starter/used-book skills.
skill [int] smmLoopDefaultPermPriority() {
	skill [int] list;
	string [int] names = {
		"Furious Wallop",
		"Gluttony Enthusiast",
		"Wrath Enthusiast",
		"Steely-Eyed Squint",
		"OVERCLOCK(10)",
		"SLEEP(5)",
		"STATS+++",
		"Pinch Ghost",
		"Dinsey Operations Expert",
		"Sloth Enthusiast",
		"Greed Enthusiast",
		"Lust Enthusiast",
		"Envy Enthusiast",
		"Pride Enthusiast",
		"Pyromania",
		"Olfactory Burnout",
		"Garbage Nova",
		"Inappropriate Backrub",
		"Creepy Lullaby",
		"Maximum Chill",
		"Mudbath",
		"Shivering Monkey Technique",
		"Iron Palm Technique",
		"Stealth Mistletoe",
		"Clobber",
		"Spaghetti Spear",
		"Salsaball",
		"Sing"
	};
	foreach i, name in names {
		skill sk = to_skill(name);
		if (sk != $skill[none]) list[count(list)] = sk;
	}
	return list;
}

string smmLoopTrim(string s) {
	matcher m = create_matcher("^\\s*(.*?)\\s*$", s);
	return m.find() ? m.group(1) : s;
}

string smmLoopProp(string key, string fallback) {
	string v = smmLoopTrim(smmDGet("smm.loop." + key));
	return v != "" ? v : fallback;
}

boolean smmLoopPropBool(string key, boolean fallback) {
	string v = to_lower_case(smmLoopTrim(smmDGet("smm.loop." + key)));
	if (v == "true") return true;
	if (v == "false") return false;
	return fallback;
}

int smmLoopPropInt(string key, int fallback) {
	string v = smmLoopTrim(smmDGet("smm.loop." + key));
	return (v != "" && is_integer(v) && length(v) < 10) ? v.to_int() : fallback;
}

// Moon sign name -> KoL Valhalla ID (1..9), 0 when invalid.
int smmLoopMoonId(string moon) {
	switch (to_lower_case(smmLoopTrim(moon))) {
	case "mongoose": return 1;
	case "wallaby": return 2;
	case "vole": return 3;
	case "platypus": return 4;
	case "opossum": return 5;
	case "marmot": return 6;
	case "wombat": return 7;
	case "blender": return 8;
	case "packrat": return 9;
	}
	return 0;
}

// Lifestyle name -> KoL Valhalla asctype (1=casual, 2=softcore, 3=hardcore), 0 when invalid.
int smmLoopLifestyleId(string lifestyle) {
	switch (to_lower_case(smmLoopTrim(lifestyle))) {
	case "casual": return 1;
	case "softcore":
	case "normal": return 2;
	case "hardcore": return 3;
	}
	return 0;
}

int smmLoopGenderId(string gender) {
	string g = to_lower_case(smmLoopTrim(gender));
	return g == "male" ? 1 : 2;
}

boolean smmLoopValidAstralDeli(item it) {
	return it == $item[none]
		|| it == $item[astral six-pack]
		|| it == $item[astral hot dog dinner]
		|| it == $item[carton of astral energy drinks];
}

boolean smmLoopValidAstralPet(item it) {
	return it == $item[none]
		|| ($items[astral bludgeon, astral shield, astral chapeau, astral bracer, astral longbow, astral shorts,
			astral mace, astral trousers, astral ring, astral statuette, astral pistol, astral mask,
			astral pet sweater, astral shirt, astral belt] contains it);
}

record SmmLoopConfig {
	string pathKey;      // "smol", "cs", or custom path name
	path targetPath;
	string script;       // CLI command for the in-run path script (e.g. "loopsmol" or "instant")
	class targetClass;
	string moon;
	int moonId;
	string lifestyle;
	int lifestyleId;
	string eudora;
	item astralDeli;
	item astralPet;
	int maxWastedAdv;
	int minKarmaReserve;
	boolean enabled;
	boolean autoAscend;
	boolean leg1AscendGarbo;
};

SmmLoopConfig smmLoopResolveConfig(string pathKeyRaw, string scriptRaw, string classRaw, string moonRaw,
		string lifestyleRaw, string eudoraRaw, string deliRaw, string petRaw,
		int maxWastedAdv, int minKarmaReserve, boolean enabled, boolean autoAscend, boolean leg1AscendGarbo) {
	SmmLoopConfig cfg;
	string pk = to_lower_case(smmLoopTrim(pathKeyRaw));
	if (pk == "") pk = "smol";
	cfg.pathKey = pk;
	if (pk == "smol" || pk == "shrunken") {
		cfg.targetPath = to_path("A Shrunken Adventurer am I");
		cfg.script = smmLoopTrim(scriptRaw) != "" ? smmLoopTrim(scriptRaw) : "loopsmol";
		cfg.moon = smmLoopTrim(moonRaw) != "" ? smmLoopTrim(moonRaw) : "Vole";
		cfg.astralPet = smmLoopTrim(petRaw) != "" ? to_item(smmLoopTrim(petRaw)) : $item[astral belt];
	} else if (pk == "cs" || pk == "community service") {
		cfg.targetPath = to_path("Community Service");
		cfg.script = smmLoopTrim(scriptRaw) != "" ? smmLoopTrim(scriptRaw) : "instant";
		cfg.moon = smmLoopTrim(moonRaw) != "" ? smmLoopTrim(moonRaw) : "Blender";
		cfg.astralPet = smmLoopTrim(petRaw) != "" ? to_item(smmLoopTrim(petRaw)) : $item[astral statuette];
	} else {
		cfg.targetPath = to_path(smmLoopTrim(pathKeyRaw));
		cfg.script = smmLoopTrim(scriptRaw);
		cfg.moon = smmLoopTrim(moonRaw) != "" ? smmLoopTrim(moonRaw) : "Vole";
		cfg.astralPet = smmLoopTrim(petRaw) != "" ? to_item(smmLoopTrim(petRaw)) : $item[none];
	}
	cfg.targetClass = smmLoopTrim(classRaw) != "" ? to_class(smmLoopTrim(classRaw)) : $class[Seal Clubber];
	cfg.moonId = smmLoopMoonId(cfg.moon);
	cfg.lifestyle = smmLoopTrim(lifestyleRaw) != "" ? smmLoopTrim(lifestyleRaw) : "softcore";
	cfg.lifestyleId = smmLoopLifestyleId(cfg.lifestyle);
	cfg.eudora = smmLoopTrim(eudoraRaw) != "" ? smmLoopTrim(eudoraRaw) : "New-You";
	cfg.astralDeli = smmLoopTrim(deliRaw) != "" ? to_item(smmLoopTrim(deliRaw)) : $item[astral six-pack];
	cfg.maxWastedAdv = max(0, maxWastedAdv);
	cfg.minKarmaReserve = max(0, minKarmaReserve);
	cfg.enabled = enabled;
	cfg.autoAscend = autoAscend;
	cfg.leg1AscendGarbo = leg1AscendGarbo;
	return cfg;
}

SmmLoopConfig smmLoopConfigNow() {
	return smmLoopResolveConfig(
		smmLoopProp("path", "smol"),
		smmLoopProp("script", ""),
		smmLoopProp("class", "Seal Clubber"),
		smmLoopProp("moon", ""),
		smmLoopProp("lifestyle", "softcore"),
		smmLoopProp("eudora", "New-You"),
		smmLoopProp("astralDeli", "astral six-pack"),
		smmLoopProp("astralPet", ""),
		smmLoopPropInt("maxWastedAdv", 0),
		smmLoopPropInt("minKarmaReserve", 0),
		smmLoopPropBool("enabled", false),
		smmLoopPropBool("autoAscend", false),
		smmLoopPropBool("leg1AscendGarbo", true)
	);
}

// Parse explicit smm.loop.permSkills ("Skill A|Skill B") using exact
// case-insensitive skill name matching so typos never fuzzy-match another skill,
// or fall back to the docs/ascension-checklist.md priority list.
skill [int] smmLoopParsePermPriority(string explicit) {
	string trimmed = smmLoopTrim(explicit);
	if (trimmed == "") return smmLoopDefaultPermPriority();
	skill [int] list;
	foreach i, part in split_string(trimmed, "\\|") {
		string clean = smmLoopTrim(part);
		if (clean == "") continue;
		skill sk = to_skill(clean);
		if (sk != $skill[none] && to_lower_case(sk.to_string()) == to_lower_case(clean)) list[count(list)] = sk;
	}
	return list;
}

// Select known, permable skills not yet permed at the target lifestyle, in
// priority order within (bankedKarma - reserveKarma).
skill [int] smmLoopSelectPermsFrom(skill [int] priority, boolean [skill] known, boolean [skill] permed,
		int bankedKarma, int reserveKarma, int permCost) {
	skill [int] chosen;
	if (permCost <= 0) return chosen;
	int avail = max(0, bankedKarma - max(0, reserveKarma));
	boolean [skill] seen;
	foreach i, sk in priority {
		if (sk == $skill[none] || (seen contains sk)) continue;
		seen[sk] = true;
		if (!known[sk] || !sk.permable) continue;
		// permed[sk] present means at least SC permed (true=HC, false=SC).
		boolean alreadySc = permed contains sk;
		boolean alreadyHc = alreadySc && permed[sk];
		int need = 0;
		if (permCost == 100) need = alreadySc ? 0 : 100;
		else if (permCost == 200) need = alreadyHc ? 0 : (alreadySc ? 100 : 200);
		if (need <= 0 || avail < need) continue;
		avail -= need;
		chosen[count(chosen)] = sk;
	}
	return chosen;
}

// Count known, permable priority skills that cannot be afforded with bankedKarma.
int smmLoopUnaffordablePermCount(skill [int] priority, boolean [skill] known, boolean [skill] permed,
		int bankedKarma, int reserveKarma, int permCost) {
	if (permCost <= 0) return 0;
	int avail = max(0, bankedKarma - max(0, reserveKarma));
	int shortCount = 0;
	boolean [skill] seen;
	foreach i, sk in priority {
		if (sk == $skill[none] || (seen contains sk)) continue;
		seen[sk] = true;
		if (!known[sk] || !sk.permable) continue;
		boolean alreadySc = permed contains sk;
		boolean alreadyHc = alreadySc && permed[sk];
		int need = permCost == 100 ? (alreadySc ? 0 : 100) : (alreadyHc ? 0 : (alreadySc ? 100 : 200));
		if (need <= 0) continue;
		if (avail >= need) avail -= need;
		else shortCount += 1;
	}
	return shortCount;
}

// Current loop stage for the game day.
//   "in-run"         !kingLiberated or in a challenge path
//   "leg2-aftercore" kingLiberated and already ascended once today (lastLeg1Epoch
//                    matches todayDate + playerId with an earlier ascension number)
//   "leg1-aftercore" kingLiberated in aftercore before today's ascension
string smmLoopStageFrom(boolean kingLiberated, path currentPath, int ascensions, string lastLeg1Epoch, string todayDate, string playerId) {
	if (!kingLiberated || currentPath != $path[none]) return "in-run";
	if (lastLeg1Epoch != "" && todayDate != "" && playerId != "") {
		string [int] parts = split_string(lastLeg1Epoch, ":");
		if (count(parts) == 3 && parts[0] == todayDate && parts[2] == playerId && is_integer(parts[1])) {
			if (ascensions > parts[1].to_int()) return "leg2-aftercore";
		}
	}
	return "leg1-aftercore";
}

string smmLoopStageNow() {
	return smmLoopStageFrom(get_property("kingLiberated").to_boolean(), my_path(), my_ascensions(),
		smmDGet(kSmmLoopLeg1Key), smmGameDate(), my_id());
}

// Required pre-ascension stock items (in inventory, closet, or Hagnk's storage;
// Display Case is never counted because smm.dcAllowRemoval is false).
string [int] smmLoopRequiredStockNames(string pathKey) {
	string [int] req;
	string pk = to_lower_case(smmLoopTrim(pathKey));
	if (pk == "smol" || pk == "shrunken") {
		req[0] = "Pizza of Legend";
	} else if (pk == "cs" || pk == "community service") {
		req[0] = "Pizza of Legend";
		req[1] = "Calzone of Legend";
		req[2] = "Deep Dish of Legend";
		req[3] = "borrowed time";
		req[4] = "one-day ticket to Dinseylandfill";
	}
	return req;
}

string [int] smmLoopMissingStockFrom(string [int] requiredNames, int [string] ownedCounts) {
	string [int] missing;
	foreach i, name in requiredNames {
		if (!(ownedCounts contains name) || ownedCounts[name] < 1) missing[count(missing)] = name;
	}
	return missing;
}

int [string] smmLoopOwnedStockCounts(string [int] names) {
	int [string] counts;
	foreach i, name in names {
		item it = to_item(name);
		if (it == $item[none]) { counts[name] = 0; continue; }
		counts[name] = item_amount(it) + closet_amount(it) + storage_amount(it);
	}
	return counts;
}

// Detect whether the configured path script is installed via git_list() or scripts/.
boolean smmLoopScriptInstalledFrom(string scriptCmd, string [int] gitProjects, boolean filePresent) {
	string cmd = to_lower_case(smmLoopTrim(scriptCmd));
	if (cmd == "") return false;
	int sp = index_of(cmd, " ");
	string base = sp > 0 ? substring(cmd, 0, sp) : cmd;
	if (filePresent) return true;
	foreach i, proj in gitProjects {
		string p = to_lower_case(proj);
		if (contains_text(p, base)) return true;
		if (base == "instant" && contains_text(p, "instantsccs")) return true;
	}
	return false;
}

string smmLoopInstallHint(string pathKey) {
	string pk = to_lower_case(smmLoopTrim(pathKey));
	if (pk == "cs" || pk == "community service") return "git checkout https://github.com/Pantocyclus/instantsccs.git release";
	return "git checkout https://github.com/Kasekopf/loopsmol release";
}

boolean smmLoopScriptInstalledNow(string scriptCmd) {
	string cmd = smmLoopTrim(scriptCmd);
	if (cmd == "") return false;
	int sp = index_of(cmd, " ");
	string base = sp > 0 ? substring(cmd, 0, sp) : cmd;
	boolean filePresent = length(file_to_buffer("scripts/" + base + ".ash")) > 0
		|| length(file_to_buffer("scripts/" + base + ".js")) > 0;
	return smmLoopScriptInstalledFrom(scriptCmd, git_list(), filePresent);
}

// Comprehensive pre-ascension blocker check (pure & unit-testable).
// Empty list means every safety and authorization gate passes.
string [int] smmLoopAscendBlockers(SmmLoopConfig cfg, boolean runnerOn, boolean kingLiberated, path currentPath,
		string stage, boolean dailyActive, boolean fenceOk, boolean stashLoans, boolean inEncounter,
		int adventuresLeft, boolean scriptInstalled, string [int] missingStock, int unaffordablePerms) {
	string [int] blockers;
	if (!cfg.enabled) blockers[count(blockers)] = "smm.loop.enabled is false";
	if (!cfg.autoAscend) blockers[count(blockers)] = "smm.loop.autoAscend is false (manual confirmation/opt-in required)";
	if (!runnerOn) blockers[count(blockers)] = "smm.daily.runner is false on this machine";
	if (!kingLiberated || currentPath != $path[none]) blockers[count(blockers)] = "character is not in unrestricted aftercore";
	if (stage == "leg2-aftercore") blockers[count(blockers)] = "already ascended today (current stage is leg2-aftercore)";
	if (dailyActive) blockers[count(blockers)] = "smm.daily.active lock is set (finish or run smmdaily reset first)";
	if (!fenceOk) blockers[count(blockers)] = "garbo fence has unreconciled items (run smmdaily unfence)";
	if (stashLoans) blockers[count(blockers)] = "outstanding clan stash loans remain (run garbo returnstash)";
	if (inEncounter) blockers[count(blockers)] = "active fight or choice encounter is open";
	if (adventuresLeft > cfg.maxWastedAdv) blockers[count(blockers)] = adventuresLeft + " adventures remain (maxWastedAdv=" + cfg.maxWastedAdv + ")";
	if (cfg.targetPath == $path[none] || cfg.targetPath.id <= 0) blockers[count(blockers)] = "invalid target path: " + cfg.pathKey;
	if (cfg.targetClass == $class[none] || cfg.targetClass.id <= 0) blockers[count(blockers)] = "invalid target class";
	if (cfg.moonId < 1 || cfg.moonId > 9) blockers[count(blockers)] = "invalid moon sign: " + cfg.moon;
	if (cfg.lifestyleId < 1 || cfg.lifestyleId > 3) blockers[count(blockers)] = "invalid lifestyle: " + cfg.lifestyle;
	if (!smmLoopValidAstralDeli(cfg.astralDeli)) blockers[count(blockers)] = "invalid astral deli item: " + cfg.astralDeli;
	if (!smmLoopValidAstralPet(cfg.astralPet)) blockers[count(blockers)] = "invalid astral pet item: " + cfg.astralPet;
	if (!scriptInstalled) blockers[count(blockers)] = "path script '" + cfg.script + "' is not installed (" + smmLoopInstallHint(cfg.pathKey) + ")";
	if (count(missingStock) > 0) {
		string joined = "";
		foreach i, m in missingStock joined += (joined == "" ? "" : ", ") + m;
		blockers[count(blockers)] = "missing required prep stock: " + joined;
	}
	if (unaffordablePerms > 0) blockers[count(blockers)] = unaffordablePerms + " known checklist skill(s) lack banked karma to perm";
	return blockers;
}

// Build the exact Valhalla URL sequence (matching libram's ascend.ts protocol).
string [int] smmLoopValhallaUrls(SmmLoopConfig cfg, skill [int] toPerm, int genderId) {
	string [int] urls;
	urls[count(urls)] = "afterlife.php?action=pearlygates";
	if (cfg.astralDeli != $item[none])
		urls[count(urls)] = "afterlife.php?action=buydeli&whichitem=" + cfg.astralDeli.to_int();
	if (cfg.astralPet != $item[none])
		urls[count(urls)] = "afterlife.php?action=buyarmory&whichitem=" + cfg.astralPet.to_int();
	string permVerb = cfg.lifestyleId == 3 ? "hcperm" : "scperm";
	foreach i, sk in toPerm {
		if (sk != $skill[none]) urls[count(urls)] = "afterlife.php?action=" + permVerb + "&whichskill=" + sk.to_int();
	}
	urls[count(urls)] = "afterlife.php?action=ascend&confirmascend=1&whichsign=" + cfg.moonId
		+ "&gender=" + genderId
		+ "&whichclass=" + cfg.targetClass.id
		+ "&whichpath=" + cfg.targetPath.id
		+ "&asctype=" + cfg.lifestyleId
		+ "&nopetok=1&noskillsok=1&lamepathok=1&lamesignok=1&pwd";
	return urls;
}

boolean smmLoopIsInValhalla() {
	string pane = visit_url("charpane.php");
	return create_matcher("<img src=\"[^\"]*/otherimages/inf_\\w+\\.gif\">", pane).find();
}

boolean [skill] smmLoopKnownSkillsNow(skill [int] priority) {
	boolean [skill] known;
	foreach i, sk in priority if (have_skill(sk)) known[sk] = true;
	return known;
}

void smmLoopRunDailySelector(string selector) {
	string acquisition = smmAcquisitionBuyAdapter;
	string crafting = smmAcquisitionCraftAdapter;
	string casting = smmRPCastAdapter;
	try {
		smmRPCastAdapter = "smmSpendLibraryCast";
		smmAcquisitionBuyAdapter = "smmSpendLibraryBuy";
		smmAcquisitionCraftAdapter = "smmSpendLibraryCraft";
		smmDRun(selector);
	} finally {
		smmRPCastAdapter = casting;
		smmAcquisitionBuyAdapter = acquisition;
		smmAcquisitionCraftAdapter = crafting;
	}
}

void smmLoopPrintStatus() {
	SmmLoopConfig cfg = smmLoopConfigNow();
	string stage = smmLoopStageNow();
	SmmDFenceInspect fence = smmDFenceInspect();
	boolean stashLoans = smmDTGarboStashHasLoans(smmDGet("garboStashItems"));
	boolean installed = smmLoopScriptInstalledNow(cfg.script);
	string [int] reqStock = smmLoopRequiredStockNames(cfg.pathKey);
	string [int] missingStock = smmLoopMissingStockFrom(reqStock, smmLoopOwnedStockCounts(reqStock));
	skill [int] priority = smmLoopParsePermPriority(smmLoopProp("permSkills", ""));
	boolean [skill] known = smmLoopKnownSkillsNow(priority);
	boolean [skill] permed = get_permed_skills();
	int karma = get_property("bankedKarma").to_int();
	int permCost = cfg.lifestyleId == 3 ? 200 : 100;
	skill [int] toPerm = smmLoopSelectPermsFrom(priority, known, permed, karma, cfg.minKarmaReserve, permCost);
	int shortPerms = smmLoopUnaffordablePermCount(priority, known, permed, karma, cfg.minKarmaReserve, permCost);

	print("smmLoop status (" + smmDEpoch() + "): stage=" + stage + ", class=" + my_class() + ", path=" + my_path(), "blue");
	print("  Target: " + cfg.lifestyle + " " + cfg.targetPath.name + " as " + cfg.targetClass + " (" + cfg.moon + "), script=" + cfg.script
		+ (installed ? " [installed]" : " [MISSING: " + smmLoopInstallHint(cfg.pathKey) + "]"), installed ? "blue" : "orange");
	print("  Astral: deli=" + cfg.astralDeli + ", pet=" + cfg.astralPet + ", eudora=" + cfg.eudora, "blue");
	print("  Clan stash: garbo_stashClan=" + get_property("garbo_stashClan") + ", outstanding loans=" + (stashLoans ? "YES" : "none"), stashLoans ? "red" : "blue");
	print("  Fence: " + (fence.ok ? "clean" : fence.reason), fence.ok ? "blue" : "red");
	print("  Karma: " + karma + " banked (reserve " + cfg.minKarmaReserve + "); skills to perm: " + count(toPerm)
		+ (shortPerms > 0 ? " (" + shortPerms + " unaffordable!)" : ""), shortPerms > 0 ? "red" : "blue");
	foreach i, sk in toPerm print("    perm: " + sk, "gray");
	string [int] blockers = smmLoopAscendBlockers(cfg, smmDSettingBool("runner"), get_property("kingLiberated").to_boolean(),
		my_path(), stage, smmDGet("smm.daily.active") != "", fence.ok, stashLoans,
		current_round() > 0 || handling_choice(), my_adventures(), installed, missingStock, shortPerms);
	if (count(blockers) == 0) print("  Ascension readiness: READY", "green");
	else {
		print("  Ascension blockers (" + count(blockers) + "):", "orange");
		foreach i, b in blockers print("    - " + b, "orange");
	}
}

// Leg 1 phase list (#822): skip paid Museum grinds and completionism on Leg 1
// by default (smm.loop.leg1Grinds=false) so they run once per day on Leg 2
// instead of spending 59+ paid turns twice.
string [int] smmLoopLeg1Phases(boolean runGrinds) {
	if (runGrinds) return {"preflight", "breakfast", "free", "grinds", "completion"};
	return {"preflight", "breakfast", "free"};
}

// Pre-garbo tasks on Leg 1 (#822): include crimbo.freekills when Crimbo is active,
// and run diet.turngen before the sober Barf burn when garbo runs nodiet so Leg 1
// captures sausages, chocolates, tofu, Sweat Out Some Booze, and owned cleaners.
string [int] smmLoopLeg1PreGarboTasks(boolean crimboActive, boolean runTurngen) {
	string [int] tasks;
	tasks[count(tasks)] = "forced.nc";
	tasks[count(tasks)] = "diet.pregarbo";
	if (crimboActive) tasks[count(tasks)] = "crimbo.freekills";
	if (runTurngen) tasks[count(tasks)] = "diet.turngen";
	return tasks;
}

// True when Leg 1 can safely use borrowed time (+20 free sober turns whose -20
// rollover penalty is cleared upon ascending) from spare owned stock (#822).
boolean smmLoopShouldUseBorrowedTime(boolean leg1Ascend, boolean alreadyUsed, int spareCopies, boolean overdrunk) {
	return leg1Ascend && !alreadyUsed && spareCopies > 0 && !overdrunk;
}

// True when Leg 1 should run diet.finish + Drunkula's wineglass overdrunk burn
// right before Valhalla (captures stillsuit + Cooler Yeti nightcap turns, #822).
boolean smmLoopShouldRunLeg1Overdrunk(boolean leg1Ascend, boolean noDiet, boolean hasWineglass, boolean canEquipWineglass) {
	return leg1Ascend && noDiet && hasWineglass && canEquipWineglass;
}

boolean smmLoopRunLeg1(boolean dry) {
	SmmLoopConfig cfg = smmLoopConfigNow();
	string stage = smmLoopStageNow();
	if (stage != "leg1-aftercore") {
		print("smmLoop leg1: skipped (current stage is " + stage + ").", "blue");
		return stage != "in-run";
	}
	boolean runGrinds = smmLoopPropBool("leg1Grinds", false);
	boolean noDiet = smmDSettingBool("garboNoDiet");
	boolean crimboActive = smmDCLLocation() != $location[none] && smmDSettingBool("crimboFreeKills");
	if (dry || smmDIsDryRun() || !cfg.enabled || !smmDSettingBool("runner")) {
		print("smmLoop leg1 [DRY RUN]: would run pre-ascension dailies (phases "
			+ (runGrinds ? "0-4" : "0-2") + (crimboActive ? " + crimbo.freekills/labyrinth" : "")
			+ (noDiet ? " + diet.turngen" : "")
			+ (cfg.leg1AscendGarbo ? " + borrowed time" : "")
			+ (cfg.leg1AscendGarbo && noDiet ? " + overdrunk wineglass" : "") + ") and fenced '"
			+ smmDTGarboCommandForLoop(0, smmDSetting("garboArgs"), noDiet, cfg.leg1AscendGarbo) + "'.", "blue");
		return true;
	}
	string startPreflight = smmDPreflight();
	if (startPreflight != "") {
		print("smmLoop leg1: preflight blocked run (" + startPreflight + ").", "red");
		return false;
	}
	// Run morning preflight/breakfast/free phases (and optionally grinds/completion).
	string [int] leg1Phases = smmLoopLeg1Phases(runGrinds);
	foreach i, ph in leg1Phases {
		smmLoopRunDailySelector(ph);
		if (smmDStopRun != "" || smmDGet(kSmmDHaltKindKey) != "") {
			print("smmLoop leg1: stopped during " + ph + " (" + (smmDStopRun != "" ? smmDStopRun : smmDGet(kSmmDHaltKindKey)) + ").", "red");
			return false;
		}
	}
	// On a Crimbo labyrinth day, run morning garbo nobarf + crimbo.labyrinth before
	// the Leg 1 Barf spend-down so high-EV Crimbo piles/rooms above VOA are harvested.
	boolean labDay = smmDCLabyrinthDay();
	string [int] preGarboTasks = smmLoopLeg1PreGarboTasks(crimboActive, noDiet && !labDay);
	foreach i, tId in preGarboTasks {
		smmLoopRunDailySelector(tId);
		if (smmDStopRun != "" || smmDGet(kSmmDHaltKindKey) != "") {
			print("smmLoop leg1: stopped during " + tId + " (" + (smmDStopRun != "" ? smmDStopRun : smmDGet(kSmmDHaltKindKey)) + ").", "red");
			return false;
		}
	}
	string preflight = smmDPreflight();
	if (preflight != "") {
		print("smmLoop leg1: preflight blocked garbo (" + preflight + ").", "red");
		return false;
	}
	string garboReady = smmDTGarboReady();
	if (garboReady != "") {
		print("smmLoop leg1: garbo not ready (" + garboReady + ").", "red");
		return false;
	}
	if (labDay) {
		smmLoopRunDailySelector("garbo");
		if (smmDStopRun != "" || smmDGet(kSmmDHaltKindKey) != "") {
			print("smmLoop leg1: stopped during garbo (" + (smmDStopRun != "" ? smmDStopRun : smmDGet(kSmmDHaltKindKey)) + ").", "red");
			return false;
		}
		smmLoopRunDailySelector("crimbo.labyrinth");
		if (smmDStopRun != "" || smmDGet(kSmmDHaltKindKey) != "") {
			print("smmLoop leg1: stopped during crimbo.labyrinth (" + (smmDStopRun != "" ? smmDStopRun : smmDGet(kSmmDHaltKindKey)) + ").", "red");
			return false;
		}
		if (noDiet) {
			smmLoopRunDailySelector("diet.turngen");
			if (smmDStopRun != "" || smmDGet(kSmmDHaltKindKey) != "") {
				print("smmLoop leg1: stopped during diet.turngen (" + (smmDStopRun != "" ? smmDStopRun : smmDGet(kSmmDHaltKindKey)) + ").", "red");
				return false;
			}
		}
	}
	// Use 1 spare borrowed time (+20 free sober turns; ascension erases the -20 rollover penalty).
	if (smmLoopShouldUseBorrowedTime(cfg.leg1AscendGarbo, get_property("_borrowedTimeUsed").to_boolean(),
			min(item_amount($item[borrowed time]), smmMuseumSpareCopies($item[borrowed time])), my_inebriety() > inebriety_limit())) {
		boolean usedBt = use(1, $item[borrowed time]);
		if (usedBt) print("smmLoop leg1: used 1 borrowed time (+20 sober adventures before ascending).", "blue");
	}
	smmDSet(kSmmLoopLeg1Key, smmDEpoch());
	string prevEpoch = smmDRunEpoch;
	boolean ok = false;
	boolean stashOk = false;
	try {
		smmDRunEpoch = smmDEpoch();
		ok = cfg.leg1AscendGarbo
			? smmDTGarboRunAscend("loop.leg1.garbo", smmDSetting("garboArgs"))
			: smmDTGarboRunFor("loop.leg1.garbo", smmDTGarboCommandForLoop(0, smmDSetting("garboArgs"), noDiet, false), false, 0);
		stashOk = smmDTGarboReturnStashIfNeeded("loop.leg1.garbo");
		// When garbo ran nodiet, drink the Leg 1 nightcap (stillsuit + Cooler Yeti
		// nightcap) and burn all resulting overdrunk turns with Drunkula's wineglass
		// down to 0 adventures right before Valhalla (#822).
		if (ok && stashOk && smmLoopShouldRunLeg1Overdrunk(cfg.leg1AscendGarbo, noDiet,
				available_amount($item[Drunkula's wineglass]) > 0, can_equip($item[Drunkula's wineglass]))) {
			smmLoopRunDailySelector("diet.finish");
			if (smmDStopRun != "" || smmDGet(kSmmDHaltKindKey) != "") {
				print("smmLoop leg1: stopped during diet.finish (" + (smmDStopRun != "" ? smmDStopRun : smmDGet(kSmmDHaltKindKey)) + ").", "red");
				ok = false;
			} else if (my_adventures() > 0) {
				if (my_inebriety() > inebriety_limit()) {
					ok = smmDTGarboRunAscend("loop.leg1.overdrunk", smmDSetting("garboArgs"));
					stashOk = smmDTGarboReturnStashIfNeeded("loop.leg1.overdrunk");
				} else {
					print("smmLoop leg1: diet.finish left " + my_adventures() + " sober adventure(s) (not overdrunk); spending before ascension.", "orange");
					ok = smmDTGarboRunAscend("loop.leg1.postfinish", smmDSetting("garboArgs"));
					stashOk = smmDTGarboReturnStashIfNeeded("loop.leg1.postfinish");
				}
			}
		}
	} finally {
		smmDRunEpoch = prevEpoch;
	}
	if (ok && stashOk) smmLoopRunDailySelector("close.book");
	return ok && stashOk;
}

boolean smmLoopRunAscend(boolean dry) {
	SmmLoopConfig cfg = smmLoopConfigNow();
	boolean effectiveDry = dry || smmDIsDryRun();
	boolean runnerOn = smmDSettingBool("runner");
	if (!effectiveDry && cfg.enabled && cfg.autoAscend && runnerOn && smmDTGarboStashHasLoans(smmDGet("garboStashItems")))
		smmDTGarboReturnStashIfNeeded("loop.ascend");
	SmmDFenceInspect fence = smmDFenceInspect();
	boolean stashLoans = smmDTGarboStashHasLoans(smmDGet("garboStashItems"));
	boolean installed = smmLoopScriptInstalledNow(cfg.script);
	string [int] reqStock = smmLoopRequiredStockNames(cfg.pathKey);
	string [int] missingStock = smmLoopMissingStockFrom(reqStock, smmLoopOwnedStockCounts(reqStock));
	skill [int] priority = smmLoopParsePermPriority(smmLoopProp("permSkills", ""));
	boolean [skill] known = smmLoopKnownSkillsNow(priority);
	boolean [skill] permed = get_permed_skills();
	int karma = get_property("bankedKarma").to_int();
	int permCost = cfg.lifestyleId == 3 ? 200 : 100;
	skill [int] toPerm = smmLoopSelectPermsFrom(priority, known, permed, karma, cfg.minKarmaReserve, permCost);
	int shortPerms = smmLoopUnaffordablePermCount(priority, known, permed, karma, cfg.minKarmaReserve, permCost);
	string [int] blockers = smmLoopAscendBlockers(cfg, runnerOn, get_property("kingLiberated").to_boolean(),
		my_path(), smmLoopStageNow(), smmDGet("smm.daily.active") != "", fence.ok, stashLoans,
		current_round() > 0 || handling_choice(), my_adventures(), installed, missingStock, shortPerms);
	int genderId = smmLoopGenderId(smmLoopProp("gender", "female"));
	string [int] urls = smmLoopValhallaUrls(cfg, toPerm, genderId);
	if (effectiveDry) {
		print("smmLoop ascend [DRY RUN]: eudora -> " + cfg.eudora + "; " + count(urls) + " Valhalla steps (perming " + count(toPerm) + " skill(s)).", "blue");
		foreach i, b in blockers print("  blocker: " + b, "orange");
		return count(blockers) == 0;
	}
	if (count(blockers) > 0) {
		print("smmLoop ascend: refused due to " + count(blockers) + " blocker(s):", "red");
		foreach i, b in blockers print("  - " + b, "red");
		return false;
	}
	if (cfg.eudora != "" && to_lower_case(eudora()) != to_lower_case(cfg.eudora)) {
		if (!eudora(cfg.eudora)) print("smmLoop ascend: warning: could not switch Eudora to " + cfg.eudora, "orange");
	}
	smmDSet(kSmmLoopLeg1Key, smmDEpoch());
	if (!smmLoopIsInValhalla()) visit_url("ascend.php?action=ascend&confirm=on&confirm2=on", true);
	if (!smmLoopIsInValhalla()) {
		print("smmLoop ascend: failed to enter Valhalla (pending trade offer or unfinished state?).", "red");
		return false;
	}
	foreach i, url in urls visit_url(url, true);
	if (my_path() != cfg.targetPath) {
		print("smmLoop ascend: unexpected post-ascension path " + my_path() + " (expected " + cfg.targetPath + ").", "red");
		return false;
	}
	print("smmLoop ascend: started " + cfg.lifestyle + " " + cfg.targetPath.name + " as " + my_class() + ".", "green");
	return true;
}

boolean smmLoopRunPath(boolean dry) {
	SmmLoopConfig cfg = smmLoopConfigNow();
	if (get_property("kingLiberated").to_boolean() && my_path() == $path[none]) {
		print("smmLoop path: already in aftercore (king liberated).", "blue");
		return true;
	}
	if (!smmLoopScriptInstalledNow(cfg.script)) {
		print("smmLoop path: script '" + cfg.script + "' is not installed (" + smmLoopInstallHint(cfg.pathKey) + ").", "red");
		return false;
	}
	if (dry || smmDIsDryRun() || !cfg.enabled || !smmDSettingBool("runner")) {
		print("smmLoop path [DRY RUN]: would run '" + cfg.script + "'.", "blue");
		return true;
	}
	boolean ok = cli_execute(cfg.script);
	if (!ok || !get_property("kingLiberated").to_boolean()) {
		print("smmLoop path: '" + cfg.script + "' did not finish liberating the King.", "red");
		return false;
	}
	return true;
}

boolean smmLoopRunLeg2(boolean dry) {
	SmmLoopConfig cfg = smmLoopConfigNow();
	if (!get_property("kingLiberated").to_boolean() || my_path() != $path[none]) {
		print("smmLoop leg2: not in unrestricted aftercore yet.", "red");
		return false;
	}
	if (dry || smmDIsDryRun() || !cfg.enabled || !smmDSettingBool("runner")) {
		print("smmLoop leg2 [DRY RUN]: would run 'smmPrefs apply' and 'smmdaily run' under epoch " + smmDEpoch() + ".", "blue");
		return true;
	}
	cli_execute("smmPrefs apply");
	if (!smmDTGarboReturnStashIfNeeded("loop.leg2")) return false;
	smmLoopRunDailySelector("");
	return smmDStopRun == "" && smmDGet(kSmmDHaltKindKey) == "";
}

void smmLoopCommand(string rawArgs) {
	string args = smmLoopTrim(rawArgs);
	string verb = args;
	string rest = "";
	int sp = index_of(args, " ");
	if (sp > 0) {
		verb = substring(args, 0, sp);
		rest = smmLoopTrim(substring(args, sp + 1));
	}
	switch (to_lower_case(verb)) {
	case "":
	case "status":
	case "check":
		smmLoopPrintStatus();
		break;
	case "plan":
	case "dry":
		smmLoopPrintStatus();
		if (rest == "" || rest == "leg1") smmLoopRunLeg1(true);
		if (rest == "" || rest == "ascend") smmLoopRunAscend(true);
		if (rest == "" || rest == "path") smmLoopRunPath(true);
		if (rest == "" || rest == "leg2") smmLoopRunLeg2(true);
		break;
	case "run":
		if (rest == "leg1") { smmLoopRunLeg1(false); break; }
		if (rest == "ascend") { smmLoopRunAscend(false); break; }
		if (rest == "path") { smmLoopRunPath(false); break; }
		if (rest == "leg2") { smmLoopRunLeg2(false); break; }
		if (rest != "") abort("Use smmloop status | check | plan | dry [stage] | run [leg1|ascend|path|leg2]");
		string stage = smmLoopStageNow();
		if (stage == "leg1-aftercore") {
			if (!smmLoopRunLeg1(false)) return;
			if (!smmLoopRunAscend(false)) return;
			if (!smmLoopRunPath(false)) return;
			smmLoopRunLeg2(false);
		} else if (stage == "in-run") {
			if (!smmLoopRunPath(false)) return;
			smmLoopRunLeg2(false);
		} else {
			smmLoopRunLeg2(false);
		}
		break;
	default:
		abort("Use smmloop status | check | plan | dry [stage] | run [leg1|ascend|path|leg2]");
	}
}
