// Offline tests for scripts/smmLoopCore.ash (#797).
import <smmLoopCore.ash>

int loopChecks = 0;
int loopFails = 0;

void lcheck(boolean cond, string msg) {
	loopChecks += 1;
	if (!cond) {
		loopFails += 1;
		print("FAIL smmLoopTest: " + msg, "red");
	}
}

void main() {
	// 1. Config resolution defaults for smol and cs
	SmmLoopConfig smol = smmLoopResolveConfig("smol", "", "", "", "", "", "", "", 0, 0, true, true, true);
	lcheck(smol.targetPath == to_path("A Shrunken Adventurer am I") && smol.targetPath.id == 49
		&& smol.script == "loopsmol" && smol.targetClass == $class[Seal Clubber]
		&& smol.moon == "Vole" && smol.moonId == 3 && smol.lifestyleId == 2
		&& smol.astralDeli == $item[astral six-pack] && smol.astralPet == $item[astral belt]
		&& smol.eudora == "New-You",
		"smol config resolves path id 49, loopsmol, Seal Clubber, Vole, softcore, astral belt");

	SmmLoopConfig cs = smmLoopResolveConfig("cs", "", "", "", "", "", "", "", 0, 0, true, true, true);
	lcheck(cs.targetPath == to_path("Community Service") && cs.targetPath.id == 25
		&& cs.script == "instant" && cs.targetClass == $class[Seal Clubber]
		&& cs.moon == "Blender" && cs.moonId == 8 && cs.astralPet == $item[astral statuette],
		"cs config resolves path id 25, instant, Seal Clubber, Blender, astral statuette");

	// 2. Moon, lifestyle, and gender helpers
	lcheck(smmLoopMoonId("Mongoose") == 1 && smmLoopMoonId("Vole") == 3 && smmLoopMoonId("Blender") == 8
		&& smmLoopMoonId("Packrat") == 9 && smmLoopMoonId("bogus") == 0,
		"moon sign IDs match KoL Valhalla 1..9");
	lcheck(smmLoopLifestyleId("casual") == 1 && smmLoopLifestyleId("softcore") == 2
		&& smmLoopLifestyleId("hardcore") == 3 && smmLoopLifestyleId("bogus") == 0,
		"lifestyle IDs match KoL Valhalla 1..3");
	lcheck(smmLoopGenderId("male") == 1 && smmLoopGenderId("female") == 2 && smmLoopGenderId("") == 2,
		"gender defaults to female (2) unless male (1) is requested");
	lcheck(smmLoopValidAstralDeli($item[astral six-pack]) && smmLoopValidAstralDeli($item[carton of astral energy drinks])
		&& smmLoopValidAstralDeli($item[none]) && !smmLoopValidAstralDeli($item[toast]),
		"astral deli validation");
	lcheck(smmLoopValidAstralPet($item[astral belt]) && smmLoopValidAstralPet($item[astral statuette])
		&& smmLoopValidAstralPet($item[none]) && !smmLoopValidAstralPet($item[seal tooth]),
		"astral pet validation");

	// 3. Stage detection across leg1 -> in-run -> leg2 (including real smmDEpoch/smmGameDate parity & mid-path rollover)
	lcheck(smmLoopStageFrom(true, $path[none], 231, "", "20270102", "2771003") == "leg1-aftercore",
		"fresh day in aftercore starts at leg1-aftercore");
	lcheck(smmLoopStageFrom(true, $path[none], 231, "20270102:231:2771003", "20270102", "2771003") == "leg1-aftercore",
		"same ascension number remains leg1-aftercore");
	lcheck(smmLoopStageFrom(false, to_path("A Shrunken Adventurer am I"), 232, "20270102:231:2771003", "20270102", "2771003") == "in-run",
		"unliberated path run reports in-run");
	lcheck(smmLoopStageFrom(true, $path[none], 232, "20270102:231:2771003", "20270102", "2771003") == "leg2-aftercore",
		"liberated higher ascension on same day reports leg2-aftercore");
	lcheck(smmLoopStageFrom(true, $path[none], 232, "20270101:231:2771003", "20270102", "2771003") == "leg1-aftercore",
		"next calendar day (or rollover mid-path) resets to leg1-aftercore");
	lcheck(smmLoopStageFrom(true, $path[none], my_ascensions() + 1, smmDEpoch(), smmGameDate(), my_id()) == "leg2-aftercore",
		"stage detection agrees with real smmDEpoch() and smmGameDate() format");

	// 3b. Exact skill-name parsing in smm.loop.permSkills (rejects fuzzy typos)
	skill [int] exactPerms = smmLoopParsePermPriority("Steely-Eyed Squint|Clobb|Sing");
	lcheck(count(exactPerms) == 2 && exactPerms[0] == $skill[Steely-Eyed Squint] && exactPerms[1] == $skill[Sing],
		"smmLoopParsePermPriority accepts exact skill names and rejects fuzzy partial typos");

	// 4. Script install detection and required prep stock
	string [int] gits = {"Kasekopf-loopsmol-release", "loathers-garbage-collector-release"};
	lcheck(smmLoopScriptInstalledFrom("loopsmol", gits, false)
		&& !smmLoopScriptInstalledFrom("instant", gits, false)
		&& smmLoopScriptInstalledFrom("instant", gits, true),
		"detects loopsmol from git_list and respects file presence");
	string [int] csGits = {"Pantocyclus-instantsccs-release"};
	lcheck(smmLoopScriptInstalledFrom("instant", csGits, false),
		"matches instant command against instantsccs git project");
	string [int] smolReq = smmLoopRequiredStockNames("smol");
	string [int] csReq = smmLoopRequiredStockNames("cs");
	int [string] stockSome = {"Pizza of Legend": 1, "borrowed time": 2};
	lcheck(count(smolReq) == 1 && count(smmLoopMissingStockFrom(smolReq, stockSome)) == 0,
		"smol stock satisfied when Pizza of Legend is owned");
	lcheck(count(csReq) == 5 && count(smmLoopMissingStockFrom(csReq, stockSome)) == 3,
		"cs stock reports exact missing legend food / Dinsey ticket");

	// 5. Karma perm selection and shortfall counting
	skill s1 = $skill[Steely-Eyed Squint];
	skill s2 = $skill[Clobber];
	skill s3 = $skill[Sing];
	skill [int] prio = {s1, s2, s3};
	boolean [skill] known = {s1: true, s2: true, s3: true};
	boolean [skill] permed = {s2: false}; // s2 already SC permed
	skill [int] picked = smmLoopSelectPermsFrom(prio, known, permed, 200, 0, 100);
	lcheck(count(picked) == 2 && picked[0] == s1 && picked[1] == s3
		&& smmLoopUnaffordablePermCount(prio, known, permed, 200, 0, 100) == 0,
		"selects unpermed known skills in priority order within karma");
	skill [int] pickedTight = smmLoopSelectPermsFrom(prio, known, permed, 150, 0, 100);
	lcheck(count(pickedTight) == 1 && pickedTight[0] == s1
		&& smmLoopUnaffordablePermCount(prio, known, permed, 150, 0, 100) == 1,
		"reports unaffordable checklist skills when banked karma is short");
	skill [int] pickedHc = smmLoopSelectPermsFrom(prio, known, permed, 300, 0, 200);
	lcheck(count(pickedHc) == 2 && pickedHc[0] == s1 && pickedHc[1] == s2
		&& smmLoopUnaffordablePermCount(prio, known, permed, 300, 0, 200) == 1,
		"hardcore perm costs 200 fresh and 100 to upgrade SC perm");

	// 6. Pre-ascension safety blockers
	string [int] noMiss;
	lcheck(count(smmLoopAscendBlockers(smol, true, true, $path[none], "leg1-aftercore", false, true, false, false, 0, true, noMiss, 0)) == 0,
		"fully ready config has zero ascension blockers");
	SmmLoopConfig disabled = smmLoopResolveConfig("smol", "", "", "", "", "", "", "", 0, 0, false, false, true);
	string [int] bAll = smmLoopAscendBlockers(disabled, false, false, to_path("Community Service"), "leg2-aftercore", true, false, true, true, 12, false, smolReq, 2);
	lcheck(count(bAll) >= 12,
		"all safety/auth failures surface concrete blockers (got " + count(bAll) + ")");
	string [int] bStash = smmLoopAscendBlockers(smol, true, true, $path[none], "leg1-aftercore", false, true, true, false, 0, true, noMiss, 0);
	lcheck(count(bStash) == 1 && contains_text(bStash[0], "clan stash"),
		"outstanding clan stash loan blocks ascension");
	string [int] bAdv = smmLoopAscendBlockers(smol, true, true, $path[none], "leg1-aftercore", false, true, false, false, 5, true, noMiss, 0);
	lcheck(count(bAdv) == 1 && contains_text(bAdv[0], "5 adventures"),
		"remaining adventures above maxWastedAdv block ascension");
	string [int] bActive = smmLoopAscendBlockers(smol, true, true, $path[none], "leg1-aftercore", true, true, false, false, 0, true, noMiss, 0);
	lcheck(count(bActive) == 1 && contains_text(bActive[0], "smm.daily.active"),
		"active smmdaily run lock blocks ascension");
	string [int] bLeg2 = smmLoopAscendBlockers(smol, true, true, $path[none], "leg2-aftercore", false, true, false, false, 0, true, noMiss, 0);
	lcheck(count(bLeg2) == 1 && contains_text(bLeg2[0], "leg2-aftercore"),
		"already-ascended leg2-aftercore stage blocks accidental second ascension");

	// 7. Valhalla URL sequence
	string [int] urls = smmLoopValhallaUrls(smol, picked, 2);
	lcheck(count(urls) == 6
		&& urls[0] == "afterlife.php?action=pearlygates"
		&& urls[1] == "afterlife.php?action=buydeli&whichitem=" + $item[astral six-pack].to_int()
		&& urls[2] == "afterlife.php?action=buyarmory&whichitem=" + $item[astral belt].to_int()
		&& urls[3] == "afterlife.php?action=scperm&whichskill=" + s1.to_int()
		&& urls[4] == "afterlife.php?action=scperm&whichskill=" + s3.to_int()
		&& contains_text(urls[5], "whichsign=3")
		&& contains_text(urls[5], "whichclass=1")
		&& contains_text(urls[5], "whichpath=49")
		&& contains_text(urls[5], "asctype=2"),
		"Valhalla URLs match exact deli, armory, scperm, and reincarnate parameters");

	if (loopFails == 0) print("PASS smmLoopTest: " + loopChecks + " checks");
	else print("FAILED smmLoopTest: " + loopFails + " of " + loopChecks + " checks", "red");
}
