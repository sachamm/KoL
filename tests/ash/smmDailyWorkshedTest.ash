// The workshed visit scheduler (workshed plan 4.1 to 4.3 and 9, issue #611):
// the safe return, the evening install, interrupted visits, walk-away
// choices, failure reporting, the stop rule and the visit ledger, against a
// stand-in for the game. Also the keeper list of #647.
import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string what) { checks += 1; if (!ok) { failures += 1; print("FAIL: " + what, "red"); } }

item train = $item[model train set];
item taker = $item[TakerSpace letter of Marque];
item asdon = $item[Asdon Martin keyfob (on ring)];
item cabinet = $item[cold medicine cabinet];
item cube = $item[diabolic pizza cube];
item choir = $item[Hell's Bell Choir];

// --- the stand-in for the game ------------------------------------------------
int fxWorkshed;
boolean fxUsed;
string fxToday;
boolean fxFight;
int fxChoice;
boolean fxCanWalk;
int fxTurns;
string [string] fxProps;
int [int] fxCopies;
boolean fxInstallRefuse;
boolean fxInstallUnconfirmed; // installs, but reports false
boolean fxDelivered;
boolean fxCollectFails;
int fxCollectChoice;
boolean fxCollectHasExit2;
boolean fxCollectDelivered;
boolean fxCollectStuck;
boolean fxDrunk;
string fxOffers;    // the cabinet's offers, item ids; "" when no consult is ready
string fxTakeFails; // why taking one fails
string fxSupplies;
boolean fxNoDelivery; // the flag is set, but no supplies come
string fxCraft;
int [int] fxPrice;
string fxAsdonDue;
string fxAsdonLoad;
string fxBells;          // the Choir's bells in the game
boolean fxStatusBlind;   // the game's status leaves the bells out
boolean fxPageBlind;     // so does the workshed page
boolean fxSilenceStuck;  // hellsbells none does not change the bells
boolean fxChoirStuck;    // choice 1643 cannot be left
boolean fxHarvestAborts;
int fxWanted;
string fxAsdonResult;
string [int] fxCalls;
string [int] fxSaid;

string fxIo(string op, string arg) {
	fxCalls[count(fxCalls)] = op + (arg == "" ? "" : ":" + arg);
	switch (op) {
		case "workshed": return fxWorkshed.to_string();
		case "used": return fxUsed.to_string();
		case "today": return fxToday;
		case "get": return (fxProps contains arg) ? fxProps[arg] : "";
		case "set": {
			int at = index_of(arg, "=");
			fxProps[substring(arg, 0, at)] = substring(arg, at + 1);
			return "true";
		}
		case "fight": return fxFight.to_string();
		case "choice": return fxChoice.to_string();
		case "canWalk": return fxCanWalk.to_string();
		case "main": if (fxCanWalk) fxChoice = 0; return "true";
		case "turns": return fxTurns.to_string();
		case "copies": return ((fxCopies contains arg.to_int()) ? fxCopies[arg.to_int()] : 0).to_string();
		case "install": {
			if (fxInstallRefuse || fxUsed || fxChoice != 0 || fxFight) return "false";
			fxWorkshed = arg.to_int(); fxUsed = true;
			return (!fxInstallUnconfirmed).to_string();
		}
		case "status": if (!fxStatusBlind) fxProps["hellsBellChoirBells"] = fxBells; return "true";
		case "choirPage": if (!fxPageBlind) fxProps["hellsBellChoirBells"] = fxBells; fxChoice = 1643; return "true";
		case "choirSilence": {
			fxChoice = 1643; if (fxChoirStuck) fxCanWalk = false;
			if (!fxSilenceStuck) fxBells = substring(fxBells, 0, 4) + "000";
			fxProps["hellsBellChoirBells"] = substring(fxBells, 0, 4) + "000"; // KoLmafia writes what it sent
			return (!fxSilenceStuck).to_string();
		}
		case "choirWanted": return fxWanted.to_string();
		case "delivered": if (fxHarvestAborts) return (1 / fxWanted).to_string(); return fxDelivered.to_string();
		case "collect": {
			if (fxCollectFails) return "false";
			if (fxCollectDelivered) {
				fxDelivered = true;
				if (!fxNoDelivery) {
					string out;
					foreach i, n in smmTakerNumbers(fxSupplies) out += (i == 0 ? "" : ",") + (n + (i < 4 ? 3 : 1));
					fxSupplies = out;
				}
			}
			if (fxCollectChoice != 0) {
				fxChoice = fxCollectChoice;
				string action = smmWorkshedTakerChoiceAction(fxChoice, fxCollectHasExit2, fxCanWalk);
				if (action == "choice2") {
					fxCalls[count(fxCalls)] = "takerChoice:2";
					if (!fxCollectStuck) fxChoice = 0;
				} else if (action == "walk") {
					fxCalls[count(fxCalls)] = "takerMain";
					if (!fxCollectStuck && fxCanWalk) fxChoice = 0;
				} else {
					return "false";
				}
			}
			return (fxChoice == 0 && fxDelivered).to_string();
		}
		case "drunk": return fxDrunk.to_string();
		case "worth": return (fxChoice != 0 ? 0 : 1) * to_int(0.9 * ((fxPrice contains arg.to_int()) ? fxPrice[arg.to_int()] : 0)) + "|9";
		case "cabinet": if (fxProps[kSmmWorkshedLockProp] != "") return "ready=false;offers="; if (fxOffers != "") fxChoice = 1455; return "ready=" + (fxOffers != "") + ";offers=" + (fxOffers == "unread" ? "" : fxOffers) + ";consults=0;next=0;env=iiii;mus=3;mys=2;mox=1;damage=";
		case "take": fxChoice = 1455; return fxTakeFails == "" ? arg : "failed: " + fxTakeFails;
		case "supplies": return fxSupplies;
		case "craft": return fxCraft;
		case "say": fxSaid[count(fxSaid)] = arg; return "true";
		case "asdon": return arg == "due" ? fxAsdonDue : arg == "result" ? fxAsdonResult : fxAsdonLoad;
	}
	abort("fxIo: unknown operation " + op);
	return "";
}

boolean called(string prefix) { foreach i, c in fxCalls if (c.starts_with(prefix)) return true; return false; }
int calls(string prefix) { int n = 0; foreach i, c in fxCalls if (c.starts_with(prefix)) n += 1; return n; }
boolean said(string text) { foreach i, s in fxSaid if (s.contains_text(text)) return true; return false; }

void emptyLedger() { SmmWorkshedVisit [int] none; map_to_file(none, smmWorkshedLedgerFile); }
SmmWorkshedVisit lastRow() {
	SmmWorkshedVisit [int] rows = smmWorkshedLedger();
	SmmWorkshedVisit last; int at = -1;
	foreach i, r in rows if (i > at) { at = i; last = r; }
	return last;
}
int rowCount() { return count(smmWorkshedLedger()); }

// A fresh account: the train set in, today's change unused, everything held.
void fresh(string today) {
	clear(fxProps); clear(fxCopies); clear(fxCalls); clear(fxSaid); clear(fxPrice);
	fxProps["smm.workshed.target"] = "model train set";
	fxWorkshed = train.to_int(); fxUsed = false; fxToday = today; fxFight = false; fxChoice = 0; fxCanWalk = true;
	fxTurns = 1000; fxInstallRefuse = false; fxInstallUnconfirmed = false; fxDelivered = false; fxCollectFails = false;
	fxCollectChoice = 1537; fxCollectHasExit2 = false; fxCollectDelivered = true; fxCollectStuck = false;
	fxDrunk = true; fxOffers = ""; fxTakeFails = ""; fxSupplies = "0,0,0,0,0,0"; fxNoDelivery = false; fxCraft = $item[anchor bomb].to_int() + ":1:9000|";
	fxAsdonDue = "not due"; fxAsdonLoad = ""; fxAsdonResult = "";
	foreach it in $items[TakerSpace letter of Marque, Asdon Martin keyfob (on ring), cold medicine cabinet, diabolic pizza cube] fxCopies[it.to_int()] = 1;
	fxPrice[$item[anchor bomb].to_int()] = 10000;
	fxPrice[$item[Extrovermectin].to_int()] = 10000;
	fxBells = "1001000"; fxStatusBlind = false; fxPageBlind = false; fxSilenceStuck = false; fxChoirStuck = false; fxHarvestAborts = false; fxWanted = 0;
	emptyLedger();
	SmmWorkshedReading [int] noReadings; map_to_file(noReadings, smmWorkshedReadingsFile);
}
// Rollover: a new game day, a new change, nothing open in the game.
void rollover(string today) {
	fxToday = today; fxUsed = false; fxDelivered = false; fxFight = false; fxChoice = 0;
	clear(fxCalls); clear(fxSaid);
}

// --- pure rules ---------------------------------------------------------------
void testKeeperAndVisitors() {
	check(!(kSmmWorkshedAllowed contains $item[portable Mayo Clinic]), "#647: the unowned portable Mayo Clinic is off the keeper list");
	check(count(kSmmWorkshedAllowed) == 5 && (kSmmWorkshedAllowed contains train) && (kSmmWorkshedAllowed contains taker) && (kSmmWorkshedAllowed contains asdon)
		&& (kSmmWorkshedAllowed contains cabinet) && (kSmmWorkshedAllowed contains cube), "#647: the keeper list is the five owned worksheds other than the Choir");
	check(!(kSmmWorkshedAllowed contains $item[Hell's Bell Choir]), "#647: the Choir is never on the keeper list");
	string src = file_to_buffer("scripts/smmWorksheds.ash").to_string();
	src = src.replace_string("\r\n", "\n");
	check(src.contains_text("foreach it in kSmmWorkshedAllowed\n        owned[it]=smmWorkshedOwnedCopies(item_amount(it),closet_amount(it),storage_amount(it),can_interact())>0;"),
		"#647: the values-file owned map counts every allowed workshed, storage included");

	check(smmWorkshedKeeperFrom("model train set") == train && smmWorkshedKeeperFrom(" model train set ") == train, "the keeper is smm.workshed.target");
	check(smmWorkshedKeeperFrom("") == train, "a blank target means the plan's keeper, the model train set");
	check(smmWorkshedKeeperFrom("keep") == $item[none] && smmWorkshedKeeperFrom("None") == $item[none] && smmWorkshedKeeperFrom("seal tooth") == $item[none], "keep, none or a non-workshed target has no keeper");
	check(smmWorkshedKeeperFrom("portable Mayo Clinic") == $item[none], "#647: the Mayo Clinic cannot be the keeper");
	check(smmWorkshedFallbackFrom(taker, "", taker.to_int().to_string()) == train && smmWorkshedFallbackFrom(taker, "", "") == taker
		&& smmWorkshedFallbackFrom(asdon, "", "") == train && smmWorkshedFallbackFrom(taker, "keep", taker.to_int().to_string()) == taker
		&& smmWorkshedFallbackFrom(cabinet, "", taker.to_int().to_string()) == cabinet, "the stage 3 backstop returns a scheduled visitor even with a blank target");

	check(smmWorkshedIsVisitorFrom(taker, train, true, 0) && smmWorkshedIsVisitorFrom(cube, train, true, 0), "with the target named, any other allowed workshed is a visitor");
	check(!smmWorkshedIsVisitorFrom(taker, train, false, 0) && smmWorkshedIsVisitorFrom(asdon, train, false, 0), "with it blank, only the Asdon (the legacy fallback) is returned");
	check(smmWorkshedIsVisitorFrom(taker, train, false, taker.to_int()), "a scheduled visitor is always returned");
	check(!smmWorkshedIsVisitorFrom(train, train, true, 0) && !smmWorkshedIsVisitorFrom($item[none], train, true, 0)
		&& !smmWorkshedIsVisitorFrom(taker, $item[none], true, 0),
		"the keeper, an empty shed and a missing keeper are never returned");
	check(smmWorkshedIsVisitorFrom(choir, train, false, 0) && smmWorkshedIsVisitorFrom(choir, train, true, 0), "#647: an installed Choir is always a visitor");

	check(smmWorkshedReturnActionFrom(true, false) == "return" && smmWorkshedReturnActionFrom(true, true) == "tonight" && smmWorkshedReturnActionFrom(false, false) == "none",
		"a used change means tonight's visitor, not a missed return");

	check(smmWorkshedChoice(1455) && smmWorkshedChoice(1485) && smmWorkshedChoice(1537) && smmWorkshedChoice(1643) && !smmWorkshedChoice(1324),
		"the workshed choices walked away from are the cabinet's, the train set's, the TakerSpace's and the Choir's");
	check(smmDWalkAwayChoice(1455) && smmDWalkAwayChoice(1485) && smmDWalkAwayChoice(1537) && smmDWalkAwayChoice(1643),
		"smmdaily walks away from the same four");

	SmmWorkshedOpen o = smmWorkshedOpenFrom("11702|20261225|installed");
	check(o.visitor == 11702 && o.day == "20261225" && o.step == "installed", "the open visit is read back");
	check(smmWorkshedOpenFrom("").visitor == 0 && smmWorkshedOpenFrom("x|20261225|installed").visitor == 0 && smmWorkshedOpenFrom("1|2026|installed").visitor == 0,
		"a malformed open visit is no visit");
	check(smmWorkshedDaysBetween("20261231", "20270101") == 1 && smmWorkshedDaysBetween("20261225", "20261225") == 0 && smmWorkshedDaysBetween("x", "20261225") == -1, "days between");
}

void testGates() {
	check(smmWorkshedEveningGateFrom(false, train, train, "20261225", "20261225", 3600, false) == "", "the evening gate passes");
	check(smmWorkshedEveningGateFrom(true, train, train, "20261225", "20261225", 3600, false).contains_text("change"), "a used change: no visit");
	check(smmWorkshedEveningGateFrom(false, taker, train, "20261225", "20261225", 3600, false).contains_text("keeper"), "the keeper must be in");
	check(smmWorkshedEveningGateFrom(false, train, train, "20261224", "20261225", 3600, false).contains_text("game day"), "a run that crossed rollover installs nothing");
	check(smmWorkshedEveningGateFrom(false, train, train, "20261225", "20261225", 899, false).contains_text("15 minutes")
		&& smmWorkshedEveningGateFrom(false, train, train, "20261225", "20261225", 900, false) == "", "15 minutes before rollover");
	check(smmWorkshedEveningGateFrom(false, train, train, "20261225", "20261225", 3600, true).contains_text("fight"), "no fight or choice open");
	check(smmWorkshedEveningGateFrom(false, train, $item[none], "20261225", "20261225", 3600, false).contains_text("keeper"), "no keeper: no visit");

	check(smmDWVModeFrom("") == "off" && smmDWVModeFrom("ACT") == "act" && smmDWVModeFrom("report") == "report" && smmDWVModeFrom("actt") == "report", "a typo is report, never act");
	check(smmDSettings["workshedVisit"].fallback == "off", "visits ship off");
	check(smmDWVNightReadyFrom(false, true, true).contains_text("nightcap") && smmDWVNightReadyFrom(true, true, false).contains_text("goodnight")
		&& smmDWVNightReadyFrom(true, true, true) == "" && smmDWVNightReadyFrom(true, false, false) == "", "after the nightcap and goodnight");
	check(smmDWVReadyFrom("off", "", false, "", "20261225", "20261225", 3600, false).contains_text("off"), "off waits");
	check(smmDWVReadyFrom("act", "the nightcap is not in yet", false, "", "20261225", "20261225", 3600, false).contains_text("nightcap"), "waits for the nightcap");
	check(smmDWVReadyFrom("act", "", false, "today's workshed change is used", "20261225", "20261225", 3600, false).contains_text("change"), "the gate decides an install");
	check(smmDWVReadyFrom("act", "", true, "today's workshed change is used", "20261225", "20261225", 3600, false) == "",
		"an interrupted visit is finished although today's change is spent");
	check(smmDWVReadyFrom("act", "", true, "", "20261225", "20261225", 600, false).contains_text("15 minutes")
		&& smmDWVReadyFrom("act", "", true, "", "20261224", "20261225", 3600, false).contains_text("game day")
		&& smmDWVReadyFrom("act", "", true, "", "20261225", "20261225", 3600, true).contains_text("fight"),
		"finishing keeps the same time and encounter checks");
	SmmWorkshedOpen o = new SmmWorkshedOpen(taker.to_int(), "20261225", "installed");
	check(smmDWVNeedsFinishFrom(o, "20261225") && !smmDWVNeedsFinishFrom(o, "20261226"), "an unfinished visit is finished on its own day only");
	o.step = "harvested";
	check(!smmDWVNeedsFinishFrom(o, "20261225") && smmDWVVisitedTodayFrom(o, "20261225") && !smmDWVVisitedTodayFrom(o, "20261226"), "a harvested visit is today's visit");
}

void testStopRuleAndPick() {
	SmmWorkshedVisit [int] rows;
	check(smmWorkshedStopFrom(rows, "20261230", "") == "", "no lost day, no stop");
	rows[0] = new SmmWorkshedVisit("20261225", taker.to_int(), "lost", "", "", 0, 0, -1, "");
	check(smmWorkshedStopFrom(rows, "20261230", "") == "asdon", "one lost day in 14 stops visits other than the Asdon");
	rows[1] = new SmmWorkshedVisit("20261228", cabinet.to_int(), "lost", "", "", 0, 0, -1, "");
	check(smmWorkshedStopFrom(rows, "20261230", "") == "all", "two stop all visits");
	check(smmWorkshedStopFrom(rows, "20270108", "") == "asdon" && smmWorkshedStopFrom(rows, "20270111", "") == "", "a lost day counts for 14 days");
	check(smmWorkshedStopFrom(rows, "20261230", "20261225") == "asdon" && smmWorkshedStopFrom(rows, "20261230", "20261228") == "", "a cleared cause stops counting");
	check(smmWorkshedStopFrom(rows, "20261230", " 20261228 ") == "", "the clearing day is trimmed");
	check(smmWorkshedStopFrom(rows, "20261230", "2026122x") == "all" && smmWorkshedStopFrom(rows, "20261230", "yesterday") == "all", "a malformed clearing day clears nothing");
	rows[2] = new SmmWorkshedVisit("20261229", taker.to_int(), "returned", "", "", 20000, 0, 10, "20261230");
	check(smmWorkshedStopFrom(rows, "20261230", "20261228") == "", "returned visits are not lost days");

	boolean [item] have; int [item] measured; float [item] mean;
	have[asdon] = true; have[cabinet] = true; have[taker] = true; have[cube] = true;
	check(smmWorkshedPickVisitorFrom("", "", have, measured, mean, $item[none]).visitor == asdon, "the Asdon first when its load is due");
	check(smmWorkshedPickVisitorFrom("asdon", "", have, measured, mean, $item[none]).visitor == asdon, "one lost day still allows the Asdon");
	check(smmWorkshedPickVisitorFrom("all", "", have, measured, mean, $item[none]).visitor == $item[none], "two lost days stop it too");
	check(smmWorkshedPickVisitorFrom("", "not due", have, measured, mean, $item[none]).visitor == cabinet, "then a cabinet visit to read its offers");
	check(smmWorkshedPickVisitorFrom("asdon", "not due", have, measured, mean, $item[none]).visitor == $item[none], "one lost day stops the others");
	measured[cabinet] = 1; mean[cabinet] = 18000;
	check(smmWorkshedPickVisitorFrom("", "not due", have, measured, mean, $item[none]).visitor == taker, "then a TakerSpace visit");
	measured[taker] = 1; mean[taker] = 22000;
	check(smmWorkshedPickVisitorFrom("", "not due", have, measured, mean, $item[none]).visitor == taker, "then the better measured one");
	mean[taker] = 9000; mean[cabinet] = 8000;
	SmmWorkshedChoiceOf floor = smmWorkshedPickVisitorFrom("", "not due", have, measured, mean, $item[none]);
	check(floor.visitor == $item[none] && floor.why.contains_text("10000"), "none when nothing clears 10,000");
	have[cabinet] = false; measured[cabinet] = 0;
	mean[taker] = 22000;
	check(smmWorkshedPickVisitorFrom("", "not due", have, measured, mean, $item[none]).visitor == taker, "an unheld visitor is skipped");
	check(smmWorkshedPickVisitorFrom("", "not due", have, measured, mean, cube).visitor == cube, "a forced visitor");
	check(smmWorkshedPickVisitorFrom("", "not due", have, measured, mean, asdon).visitor == $item[none], "a forced Asdon still needs its load to be due");
	check(smmWorkshedPickVisitorFrom("asdon", "not due", have, measured, mean, cube).visitor == $item[none], "the stop rule binds a forced visitor");
	check(smmWorkshedForcedFrom("auto", train) == $item[none] && smmWorkshedForcedFrom("", train) == $item[none] && smmWorkshedForcedFrom("model train set", train) == $item[none]
		&& smmWorkshedForcedFrom("seal tooth", train) == $item[none] && smmWorkshedForcedFrom(" TakerSpace letter of Marque ", train) == taker, "forced visitor names");
}

// --- the safe return ----------------------------------------------------------
void testReturn() {
	// a scheduled TakerSpace visit, the morning after
	fresh("20261225");
	check(smmWorkshedVisitInstall(taker, "test").starts_with("visited"), "the evening install");
	check(fxWorkshed == taker.to_int() && fxDelivered, "the visitor is in and its first delivery collected");
	check(fxProps[kSmmWorkshedLockProp] == taker.to_int().to_string(), "the scheduled visitor is guarded for KoLUtils");
	check(smmWorkshedOpenNow().step == "harvested", "the open visit is harvested");
	SmmWorkshedVisit row = lastRow();
	check(row.status == "open" && row.visitor == taker.to_int() && row.day == "20261225" && row.products.contains_text("TakerSpace delivery") && row.value == 9000,
		"the ledger records the install and the first harvest");
	check(smmWorkshedReturn("test").starts_with("left"), "the same evening the visitor is tonight's");

	rollover("20261226");
	fxTurns = 1003;
	check(smmWorkshedReturn("run start") == "returned", "the morning return");
	check(fxWorkshed == train.to_int() && fxUsed && fxDelivered, "the keeper is back and the second delivery was collected");
	check(!called("asdon") && !called("buy"), "the return neither drives nor buys");
	check(fxProps[kSmmWorkshedLockProp] == "" && fxProps[kSmmWorkshedOpenProp] == "", "the guard and the open visit are cleared");
	row = lastRow();
	check(row.status == "returned" && row.returnDay == "20261226" && row.returnTurns == 1003 && row.installTurns == 1000 && row.value == 18000,
		"the ledger closes the visit: two deliveries, three turns from install to return");
	check(smmWorkshedReturn("test") == "", "a second return has nothing to do");
	check(rowCount() == 1, "one ledger row per visit");

	// the Asdon, left in by hand: put back without driving
	fresh("20261225");
	fxWorkshed = asdon.to_int();
	check(smmWorkshedReturn("workshed") == "returned" && fxWorkshed == train.to_int(), "the Asdon is put back");
	check(!called("asdon") && !called("collect") && !called("cabinet"), "nothing is driven or harvested for the Asdon");
	check(rowCount() == 0, "a visitor installed by hand writes no ledger row");

	// a blank target leaves a TakerSpace installed by hand, as before
	fresh("20261225");
	fxProps["smm.workshed.target"] = "";
	fxWorkshed = taker.to_int();
	check(smmWorkshedReturn("test") == "" && fxWorkshed == taker.to_int(), "a blank target keeps the legacy Asdon-only fallback");
	fxProps["smm.workshed.target"] = "keep";
	fxWorkshed = asdon.to_int();
	check(smmWorkshedReturn("test") == "" && fxWorkshed == asdon.to_int(), "keep: nothing is put back");

	// blank target, open visit lost, guard still set: the scheduled visitor is returned
	fresh("20261225");
	fxProps["smm.workshed.target"] = "";
	fxWorkshed = taker.to_int();
	fxProps[kSmmWorkshedLockProp] = taker.to_int().to_string();
	check(smmWorkshedReturn("test") == "returned" && fxWorkshed == train.to_int() && fxProps[kSmmWorkshedLockProp] == "", "the guard alone marks a scheduled visitor, and is cleared by its return");

	// an open workshed choice is walked away from first
	fresh("20261225");
	fxWorkshed = taker.to_int(); fxChoice = 1537;
	check(smmWorkshedReturn("test") == "returned" && called("main") && fxChoice == 0, "the TakerSpace choice is left by loading the main page");
	fresh("20261225");
	fxWorkshed = taker.to_int(); fxChoice = 1537; fxCanWalk = false;
	string r = smmWorkshedReturn("test");
	check(r.starts_with("failed") && fxWorkshed == taker.to_int() && !called("install") && !called("main"), "a choice the game will not let go of stops the return softly");
	fresh("20261225");
	fxWorkshed = taker.to_int(); fxChoice = 1324;
	check(smmWorkshedReturn("test").starts_with("failed") && !called("main"), "another choice is not walked away from");
	fresh("20261225");
	fxWorkshed = taker.to_int(); fxFight = true;
	check(smmWorkshedReturn("test").starts_with("failed") && !called("install"), "a fight stops the return softly");

	// the harvest fails: the keeper goes in anyway
	fresh("20261225");
	fxWorkshed = taker.to_int(); fxCollectFails = true;
	r = smmWorkshedReturn("test");
	check(r == "returned" && fxWorkshed == train.to_int() && said("not collected"), "a failed harvest does not stop the keeper's install");

	// the install fails: a scheduled visitor stays guarded, its visit stays open
	fresh("20261225");
	smmWorkshedVisitInstall(cabinet, "test");
	rollover("20261226");
	fxInstallRefuse = true;
	r = smmWorkshedReturn("run start");
	check(r.starts_with("failed") && fxWorkshed == cabinet.to_int(), "a refused keeper install is a failure");
	check(fxProps[kSmmWorkshedLockProp] == cabinet.to_int().to_string() && smmWorkshedOpenNow().visitor == cabinet.to_int(), "the visitor stays guarded and its visit open");
	row = lastRow();
	check(row.status == "open" && row.steps.contains_text("return failed"), "the ledger records the failed return");
	fxInstallRefuse = false;
	check(smmWorkshedReturn("workshed") == "returned" && lastRow().status == "returned", "the backstop's return closes it");

	// the keeper is already back (by hand): the open visit is closed
	fresh("20261225");
	smmWorkshedVisitInstall(taker, "test");
	rollover("20261226");
	fxWorkshed = train.to_int(); fxUsed = true;
	check(smmWorkshedReturn("test") == "" && lastRow().status == "partial" && lastRow().returnDay == "20261226" && lastRow().returnTurns == 1000 && fxProps[kSmmWorkshedOpenProp] == "",
		"a visit returned by hand is closed as partial: its morning harvest was not seen");
	check(smmWorkshedPickVisitor(train, "TakerSpace letter of Marque", "").visitor == taker && lastRow().value == 9000, "its half value is kept in the ledger, but is no measurement");

	// a visit that never reached its evening harvest is not a measurement
	fresh("20261225");
	fxProps[kSmmWorkshedOpenProp] = smmWorkshedOpenText(taker.to_int(), "20261225", "installing");
	rollover("20261226");
	check(smmWorkshedReturn("test") == "" && lastRow().status == "failed" && lastRow().steps.contains_text("not confirmed") && fxProps[kSmmWorkshedOpenProp] == "",
		"an unconfirmed install with the keeper still in is closed as failed");
	fresh("20261225");
	fxWorkshed = taker.to_int(); fxUsed = true;
	fxProps[kSmmWorkshedOpenProp] = smmWorkshedOpenText(taker.to_int(), "20261225", "installed");
	fxProps[kSmmWorkshedLockProp] = taker.to_int().to_string();
	rollover("20261226");
	fxWorkshed = train.to_int(); fxUsed = true;
	check(smmWorkshedReturn("test") == "" && lastRow().status == "partial" && lastRow().steps.contains_text("no evening harvest"), "a visit put back by hand before its harvest is partial");
	fresh("20261225");
	fxWorkshed = taker.to_int(); fxUsed = true;
	fxProps[kSmmWorkshedOpenProp] = smmWorkshedOpenText(taker.to_int(), "20261225", "installed");
	fxProps[kSmmWorkshedLockProp] = taker.to_int().to_string();
	rollover("20261226");
	check(smmWorkshedReturn("run start") == "returned" && lastRow().status == "partial" && lastRow().returnDay == "20261226" && lastRow().returnTurns == 1000 && fxWorkshed == train.to_int(), "an interrupted visit is returned, but recorded as partial");
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == cabinet && smmWorkshedPickVisitor(train, "", "").why.contains_text("first cabinet"),
		"a partial visit does not count as a measurement");

	// the keeper went in although the install reported false
	fresh("20261225");
	smmWorkshedVisitInstall(taker, "test");
	rollover("20261226");
	fxInstallUnconfirmed = true;
	check(smmWorkshedReturn("run start") == "returned" && lastRow().status == "returned" && fxProps[kSmmWorkshedLockProp] == "", "an unconfirmed keeper install that is in counts as returned");
}

void testCabinet() {
	fresh("20261225");
	fxOffers = "10816,10819,10829,10833,10824"; // equipment, food, Extrovermectin, anti-freeze cream, wine
	check(smmWorkshedVisitInstall(cabinet, "test").starts_with("visited"), "a cabinet visit");
	SmmWorkshedVisit row = lastRow();
	check(row.products.contains_text($item[Extrovermectin] + " (offers: ice crown 0, frozen tofu pop 0, ") && row.value == 9000, "the consult and all its offers are recorded: " + row.products + " = " + row.value);
	int lockClears = 0;
	foreach i, c in fxCalls if (c == "set:" + kSmmWorkshedLockProp + "=") lockClears += 1;
	SmmWorkshedReading reading = smmWorkshedReadings()[0];
	check(reading.half == "evening" && reading.drunk && reading.turns == 1000 && reading.taken == "10829" && smmWorkshedField(reading.state, "offers") == "10816,10819,10829,10833,10824"
		&& smmWorkshedField(reading.state, "mus") == "3", "all five offers and what decides them are kept in the readings file");
	check(fxChoice == 0, "the cabinet's choice is left");
	check(smmWorkshedField(smmWorkshedCabinetLook(), "offers") == fxOffers && fxProps[kSmmWorkshedLockProp] == cabinet.to_int().to_string(), "a look by hand lifts the guard of a scheduled visit and puts it back");
	fxChoice = 0;
	check(called("take:10829") && calls("worth") == 4, "the offer worth most is taken; equipment, gone at rollover, is not priced");
	check(lockClears >= 1, "the KoLUtils guard is lifted for the scheduler's own consult");
	rollover("20261226");
	fxOffers = "";
	check(smmWorkshedReturn("test") == "returned", "the morning return without a ready consult");
	check(lastRow().products.contains_text("no cabinet consult was ready") && lastRow().status == "returned", "a consult that was not ready is recorded, not a failure");
	fresh("20261225");
	fxOffers = "10829,10828"; fxTakeFails = "it was not counted";
	smmWorkshedVisitInstall(cabinet, "test");
	check(lastRow().steps.contains_text("consult failed: it was not counted") && said("not counted") && lastRow().value == 0, "a ready consult that was not taken is a reported problem");
	check(fxChoice == 0, "and its choice is left all the same");
	fresh("20261225");
	fxOffers = "unread";
	smmWorkshedVisitInstall(cabinet, "test");
	check(lastRow().steps.contains_text("offers were not read") && !called("take") && fxChoice == 0, "a due consult whose screen was not read takes nothing");
	check(smmWorkshedScheduledId() == cabinet.to_int().to_string(), "the scheduled visitor is known");
	fxProps[kSmmWorkshedLockProp] = "";
	check(smmWorkshedScheduledId() == cabinet.to_int().to_string(), "from the open visit too, when an abort lost the guard");
}

// The TakerSpace's two halves (#613), and the comparison.
void testTaker() {
	fresh("20261225");
	fxSupplies = "3,4,2,0,0,0";
	smmWorkshedVisitInstall(taker, "test");
	SmmWorkshedReading r = smmWorkshedReadings()[0];
	check(r.half == "evening" && r.taken == "11706:1" && smmWorkshedField(r.state, "before") == "3,4,2,0,0,0" && smmWorkshedField(r.state, "delivered") == "6,7,5,3,1,1",
		"the supplies before and after the delivery and the crafts are kept: " + r.state);
	check(lastRow().products.contains_text("TakerSpace delivery, 1 anchor bomb") && lastRow().value == 9000, "only what was made has a value");
	rollover("20261226");
	fxDelivered = true; // the route collected it already
	fxCraft = "11706:1:9000,11705:2:500|";
	check(smmWorkshedReturn("test") == "returned" && calls("craft") == 1 && !called("collect"), "supplies left are crafted although the delivery was collected before");
	check(lastRow().value == 19000 && smmWorkshedReadings()[1].half == "morning", "both halves are added");
	check(smmWorkshedCompare().contains_text("the cabinet is not measured"), "one measured visitor decides nothing");

	fresh("20261225");
	fxCraft = "|made 0 of 1 anchor bomb";
	smmWorkshedVisitInstall(taker, "test");
	check(lastRow().value == 0 && said("TakerSpace craft: made 0 of 1") && smmWorkshedOpenNow().step == "harvested", "a failed craft is a warning, has no value and does not stop the visit");
	fresh("20261225");
	fxCollectFails = true;
	smmWorkshedVisitInstall(taker, "test");
	check(!called("craft") && said("not collected"), "without a delivery nothing is crafted");

	// #808: TakerSpace choice 1537 exit decision and collection flow
	check(smmWorkshedTakerChoiceAction(1537, false, true) == "walk", "#808: choice 1537 without option 2 walks away via main.php");
	check(smmWorkshedTakerChoiceAction(1537, true, true) == "choice2", "#808: choice 1537 with option 2 uses run_choice(2)");
	check(smmWorkshedTakerChoiceAction(1537, true, false) == "choice2", "#808: choice 1537 with option 2 uses run_choice(2) even if walk-away is false");
	check(smmWorkshedTakerChoiceAction(1537, false, false) == "", "#808: choice 1537 without option 2 refuses when walk-away is disallowed");
	check(smmWorkshedTakerChoiceAction(1455, false, true) == "" && smmWorkshedTakerChoiceAction(1455, true, true) == ""
		&& smmWorkshedTakerChoiceAction(1324, false, true) == "" && smmWorkshedTakerChoiceAction(1324, true, true) == ""
		&& smmWorkshedTakerChoiceAction(0, false, true) == "",
		"#808: unexpected choices are refused");

	// Evening visit + morning return walking away from choice 1537 (no option 2)
	fresh("20270101");
	fxCollectChoice = 1537; fxCollectHasExit2 = false; fxCanWalk = true;
	check(smmWorkshedVisitInstall(taker, "workshed.visit").starts_with("visited"), "#808: evening TakerSpace visit succeeds when walking away from choice 1537");
	check(called("takerMain") && !called("takerChoice:2") && fxChoice == 0 && fxDelivered && calls("craft") == 1 && lastRow().value == 9000 && !said("not collected"),
		"#808: evening walk-away clears choice 1537, confirms delivery, and runs crafting");
	rollover("20270102");
	fxCollectChoice = 1537; fxCollectHasExit2 = false; fxCanWalk = true;
	check(smmWorkshedReturn("run start") == "returned", "#808: morning return succeeds when walking away from choice 1537");
	check(called("takerMain") && !called("takerChoice:2") && fxChoice == 0 && fxDelivered && calls("craft") == 1
		&& fxWorkshed == train.to_int() && lastRow().status == "returned" && lastRow().value == 18000 && !said("not collected"),
		"#808: morning walk-away clears choice 1537, runs crafting, and returns keeper");

	// Choice 1537 with option 2 present takes run_choice(2)
	fresh("20270101");
	fxCollectChoice = 1537; fxCollectHasExit2 = true; fxCanWalk = true;
	check(smmWorkshedVisitInstall(taker, "workshed.visit").starts_with("visited"), "#808: evening visit succeeds via option 2 when present");
	check(called("takerChoice:2") && !called("takerMain") && fxChoice == 0 && fxDelivered && calls("craft") == 1 && lastRow().value == 9000,
		"#808: option 2 clears choice 1537 without walking away and runs crafting");

	// Choice 1537 without option 2 when walk-away is disallowed refuses
	fresh("20270101");
	fxCollectChoice = 1537; fxCollectHasExit2 = false; fxCanWalk = false;
	smmWorkshedVisitInstall(taker, "workshed.visit");
	check(!called("takerMain") && !called("takerChoice:2") && !called("craft") && said("not collected") && lastRow().value == 0,
		"#808: choice 1537 without option 2 and canWalk=false refuses and skips crafting");

	// Unexpected choice opened during TakerSpace collection is refused and untouched
	fresh("20270101");
	fxCollectChoice = 1324; fxCollectHasExit2 = true; fxCanWalk = true;
	smmWorkshedVisitInstall(taker, "workshed.visit");
	check(!called("takerMain") && !called("takerChoice:2") && !called("craft") && fxChoice == 1324 && said("not collected") && lastRow().value == 0,
		"#808: unexpected choice on TakerSpace visit is refused without walking away or crafting");

	// Delivery confirmation requires _takerSpaceSuppliesDelivered and !handling_choice()
	fresh("20270101");
	fxCollectChoice = 1537; fxCollectHasExit2 = false; fxCanWalk = true; fxCollectDelivered = false;
	smmWorkshedVisitInstall(taker, "workshed.visit");
	check(called("takerMain") && fxChoice == 0 && !fxDelivered && !called("craft") && said("not collected") && lastRow().value == 0,
		"#808: walk-away alone without _takerSpaceSuppliesDelivered fails collection and skips crafting");
	fresh("20270101");
	fxCollectChoice = 1537; fxCollectHasExit2 = false; fxCanWalk = true; fxCollectStuck = true;
	smmWorkshedVisitInstall(taker, "workshed.visit");
	check(called("takerMain") && !called("craft") && said("not collected") && lastRow().value == 0,
		"#808: choice still open after walk-away fails collection and skips crafting");

	// a cost noted by hand and missed train fights lower the measured net
	fresh("20261225");
	smmWorkshedVisitInstall(taker, "test");
	rollover("20261226"); fxTurns = 1010;
	smmWorkshedReturn("test");
	SmmWorkshedReading cost = new SmmWorkshedReading("20261225", taker.to_int(), "cost", 1010, true, "meat=6000;why=test", "");
	smmWorkshedReadingAdd(cost);
	fxCopies[cabinet.to_int()] = 0;
	SmmWorkshedChoiceOf pick = smmWorkshedPickVisitor(train, "auto", "");
	check(pick.visitor == $item[none] && pick.why.contains_text("at 9550"), "the visitor is chosen by net: 18,000 less 10 train fights and 6,000: " + pick.why);
}

// --- the evening install and interrupted visits --------------------------------
void testEvening() {
	fresh("20261225");
	fxInstallRefuse = true;
	string r = smmWorkshedVisitInstall(taker, "test");
	check(r.starts_with("failed") && fxWorkshed == train.to_int() && lastRow().status == "failed" && fxProps[kSmmWorkshedOpenProp] == "",
		"a refused install: no visit today, the ledger says why");

	fresh("20261225");
	fxInstallUnconfirmed = true;
	r = smmWorkshedVisitInstall(taker, "test");
	check(r.starts_with("visited") && smmWorkshedOpenNow().step == "harvested", "an install that went in but was not confirmed cleanly is finished as installed");

	// the run stopped after the install, before the harvest
	fresh("20261225");
	fxWorkshed = taker.to_int(); fxUsed = true;
	fxProps[kSmmWorkshedOpenProp] = smmWorkshedOpenText(taker.to_int(), "20261225", "installed");
	fxProps[kSmmWorkshedLockProp] = taker.to_int().to_string();
	SmmWorkshedVisit [int] rows;
	rows[0] = new SmmWorkshedVisit("20261225", taker.to_int(), "open", "installing (test)", "", 0, 1000, -1, "");
	map_to_file(rows, smmWorkshedLedgerFile);
	r = smmWorkshedVisitFinish("workshed.visit");
	check(r.starts_with("visited") && fxDelivered && smmWorkshedOpenNow().step == "harvested" && !called("install"), "a later run finishes the interrupted visit without a change");
	check(rowCount() == 1 && lastRow().products.contains_text("TakerSpace delivery"), "into the same ledger row");
	check(smmWorkshedVisitFinish("workshed.visit") == "", "a finished visit is not finished twice");

	// the run stopped between writing the open visit and the install
	fresh("20261225");
	fxProps[kSmmWorkshedOpenProp] = smmWorkshedOpenText(taker.to_int(), "20261225", "installing");
	r = smmWorkshedVisitFinish("workshed.visit");
	check(r.starts_with("failed") && fxProps[kSmmWorkshedOpenProp] == "" && lastRow().status == "failed", "an install that never happened is closed as failed");

	// an interrupted visit from yesterday is the morning return's
	fresh("20261225");
	fxWorkshed = taker.to_int(); fxUsed = true;
	fxProps[kSmmWorkshedOpenProp] = smmWorkshedOpenText(taker.to_int(), "20261225", "installed");
	rollover("20261226");
	check(smmWorkshedVisitFinish("workshed.visit") == "" && !called("collect"), "yesterday's unfinished visit is left to the return");

	// the Asdon's evening step is its load (#612's hook)
	fresh("20261225");
	fxAsdonLoad = "";
	r = smmWorkshedVisitInstall(asdon, "test");
	check(r.starts_with("visited") && called("asdon:load") && lastRow().products.contains_text("Asdon load"), "the Asdon visit runs its load");
	fresh("20261225");
	fxAsdonLoad = "fuel ran short"; fxAsdonResult = "2000|+30 turns";
	r = smmWorkshedVisitInstall(asdon, "test");
	check(smmWorkshedOpenNow().step == "harvested" && lastRow().steps.contains_text("fuel ran short") && said("fuel ran short"),
		"a failed load is a ledger note and a warning, and the visit goes on to its return");
	check(lastRow().value == 2000 && lastRow().products.contains_text("+30 turns"), "a load that stopped part way still records what it added");
	check(fxProps[kSmmWorkshedLockProp] == asdon.to_int().to_string(), "the loaded Asdon is guarded afterwards");

	// with no #612 hook the Asdon is never chosen
	string savedIo = smmWorkshedTestIo;
	string savedHook = smmWorkshedAsdonHook;
	check(savedHook == "smmALHook", "smmdaily imports the Asdon loader");
	smmWorkshedAsdonHook = "";
	smmWorkshedTestIo = "";
	check(smmWorkshedIo("asdon", "due").contains_text("#612"), "without its loader the Asdon load is never due");
	smmWorkshedAsdonHook = savedHook;
	smmWorkshedTestIo = savedIo;

	// the choice of visitor reads the ledger
	fresh("20261225");
	SmmWorkshedChoiceOf pick = smmWorkshedPickVisitor(train, "auto", "");
	check(pick.visitor == cabinet, "auto picks the cabinet first");
	pick = smmWorkshedPickVisitor(train, "TakerSpace letter of Marqe", "");
	check(pick.visitor == $item[none] && pick.why.contains_text("not an allowed visitor: TakerSpace letter of Marqe"), "a misspelt forced visitor is reported, never replaced by auto");
	pick = smmWorkshedPickVisitor(train, "model train set", "");
	check(pick.visitor == $item[none] && pick.why.contains_text("not an allowed visitor"), "the keeper cannot be forced as a visitor");
	check(smmWorkshedPickVisitor(train, " Auto ", "").visitor == cabinet, "auto in any case");
	smmWorkshedVisitInstall(cabinet, "test");
	rollover("20261226"); smmWorkshedReturn("test");
	rollover("20261227");
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == taker, "then the TakerSpace");
	fxCopies[taker.to_int()] = 0;
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == $item[none], "a measured cabinet below the floor is not visited again");
	fxAsdonDue = "";
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == asdon, "a due Asdon load comes first");
}

// --- before garbo -------------------------------------------------------------
void testBeforeGarbo() {
	fresh("20261225");
	check(smmWorkshedBeforeGarbo() == "", "no warning with the keeper in");
	fxWorkshed = taker.to_int();
	check(smmWorkshedBeforeGarbo().contains_text("no train income") && rowCount() == 0, "a warning, but no lost day, for a visitor installed by hand");
	fresh("20261225");
	smmWorkshedVisitInstall(taker, "test");
	rollover("20261226");
	fxUsed = true; // the return was missed and something else spent today's change
	string warn = smmWorkshedBeforeGarbo();
	check(warn.contains_text("lost day"), "a scheduled visitor left in at garbo is a lost day");
	smmWorkshedBeforeGarbo();
	int lost = 0;
	foreach i, r in smmWorkshedLedger() if (r.status == "lost") lost += 1;
	check(lost == 1, "recorded once a day");
	check(smmWorkshedStopFrom(smmWorkshedLedger(), "20261226", "") == "asdon", "and the stop rule counts it");
}

// --- smmdaily -----------------------------------------------------------------
void testDaily() {
	check(smmDTaskIndex contains "workshed.visit", "the evening task is registered");
	SmmDTask t = smmDTasks[smmDTaskIndex["workshed.visit"]];
	check(t.phase == 7 && t.nobuy && !t.spends_turns && t.ready_fn == "smmDWVReady" && t.done_fn == "" && t.repeatable, "in the closing phase, buying nothing");
	check(smmDTaskIndex["workshed.visit"] > smmDTaskIndex["goodnight"] && smmDTaskIndex["workshed.visit"] < smmDTaskIndex["close.spend"], "after goodnight, before the closing buys");
	SmmDTask s = smmDTasks[smmDTaskIndex["workshed.surplus"]];
	check(s.phase == 7 && s.nobuy && s.repeatable && s.ready_fn == "smmDWVSurplusReady" && smmDTaskIndex["workshed.surplus"] < smmDTaskIndex["close.spend"], "the surplus lister runs in the close and buys nothing");
	check(smmDSettings["workshedSurplus"].fallback == "off" && smmDWVSurplusReady() != "", "and ships off");
	check(smmDHookRunStart == "smmDTRunStart", "the run-start hook runs the return");

	// report mode prints the visitor and changes nothing
	fresh("20261225");
	smmDTestProps["smm.daily.workshedVisit"] = "report";
	smmDWV();
	check(fxWorkshed == train.to_int() && !called("install"), "report installs nothing");
	check(!smmDWVDone() && smmDTaskProblem == "", "and is neither a visit nor a task problem");
	smmDTestProps["smm.daily.workshedVisit"] = "act";
	smmDWV();
	check(fxWorkshed == cabinet.to_int() && smmDWVDone() && smmDWVReady() != "", "act installs the chosen visitor and the task is not ready again tonight");
	smmDTestProps["smm.daily.workshedVisit"] = "";

	// the run-start return, on the runner (anywhere else a run is dry)
	smmDTestProps["smm.daily.runner"] = "true";
	rollover("20261226");
	smmDWVRunStart();
	check(fxWorkshed == train.to_int(), "the run start puts the keeper back");
	fresh("20261225");
	fxWorkshed = taker.to_int();
	smmDTestProps["smm.daily.task.workshed"] = "off";
	smmDWVRunStart();
	check(fxWorkshed == taker.to_int(), "the workshed task's off also turns off the run-start return");
	smmDTestProps["smm.daily.task.workshed"] = "dry";
	smmDWVRunStart();
	check(fxWorkshed == taker.to_int() && !called("install"), "and so does its dry");
	smmDTestProps["smm.daily.task.workshed"] = "";
	smmDTestProps["smm.daily.runner"] = "false";
	smmDWVRunStart();
	check(fxWorkshed == taker.to_int() && !called("install"), "a dry run leaves the visitor in");
	smmDTestProps["smm.daily.runner"] = "true";
	smmDWVRunStart();
	check(fxWorkshed == train.to_int(), "the runner's run puts it back");

	// no evening visit when nothing would put the keeper back
	fresh("20261225");
	smmDTestProps["smm.daily.workshedVisit"] = "act";
	foreach mode in $strings[off, dry] {
		smmDTestProps["smm.daily.task.workshed"] = mode;
		check(smmDWVReady().contains_text("the workshed task is " + mode), "no visit while the workshed task is " + mode);
	}
	fxProps[kSmmWorkshedOpenProp] = smmWorkshedOpenText(taker.to_int(), "20261225", "installed");
	check(!smmDWVReady().contains_text("the workshed task is"), "but a visit already begun may finish");
	smmDTestProps["smm.daily.task.workshed"] = "";
	fxProps[kSmmWorkshedOpenProp] = "";
	check(!smmDWVReady().contains_text("the workshed task is"), "and with the task on it does not object");
	smmDTestProps["smm.daily.workshedVisit"] = "";

	// walking away from a workshed choice before the run starts
	smmDTestInEncounter = true; smmDTestChoice = 1537; smmDTestCanWalk = true; clear(smmDTestChoiceTaken);
	check(smmDLeaveKnownChoice("test") && smmDTestChoiceTaken[0] == 0, "the TakerSpace choice is walked away from");
	smmDTestInEncounter = true; smmDTestChoice = 1455; smmDTestCanWalk = false; clear(smmDTestChoiceTaken);
	check(!smmDLeaveKnownChoice("test") && count(smmDTestChoiceTaken) == 0, "not when the game does not allow it");
	smmDTestInEncounter = true; smmDTestChoice = 1643; smmDTestCanWalk = true; clear(smmDTestChoiceTaken);
	check(smmDLeaveKnownChoice("test") && smmDTestChoiceTaken[0] == 0, "the Choir's choice is walked away from (#647)");
	smmDTestInEncounter = false; smmDTestCanWalk = true;
	remove smmDTestProps["smm.daily.runner"];
}

// --- Hell's Bell Choir (#647) ---------------------------------------------------
// The Choir in since yesterday evening, its bells at `bells` in the game.
void choirIn(string bells) {
	fresh("20261226");
	fxWorkshed = choir.to_int(); fxBells = bells;
	fxProps[kSmmWorkshedOpenProp] = smmWorkshedOpenText(choir.to_int(), "20261225", "harvested");
	fxProps[kSmmWorkshedLockProp] = choir.to_int().to_string();
}

void testChoirRules() {
	check(smmChoirSilentFrom("1001000", "") && smmChoirSilentFrom("0000000", "false"), "000 in the demon bells is silent, whatever the left bells");
	check(!smmChoirSilentFrom("1001001", "") && !smmChoirSilentFrom("1001100", ""), "any demon bell is not");
	foreach raw in $strings[unread, 000, 10010000, 100100a] check(!smmChoirSilentFrom(raw, ""), "anything but seven binary digits counts as not silent: " + raw);
	check(!smmChoirSilentFrom("", "") && !smmChoirSilentFrom("1001000", "true"), "so do an empty setting and the unconfirmed mark");
	check(smmChoirProblemFrom(false, "1001111", "true") == "" && smmChoirProblemFrom(true, "1001000", "") == "", "no problem without the Choir installed, or with it silent");
	check(smmChoirProblemFrom(true, "1001001", "") != "" && smmChoirProblemFrom(true, "1001000", "true") != "", "a problem otherwise");
	location noob = $location[Noob Cave]; location barf = $location[Barf Mountain];
	check(smmChoirAdventureFrom(true, "1001001", "", "20261226", "20261226", noob) == "", "the armed morning allows the block's zone");
	check(smmChoirAdventureFrom(true, "1001001", "", "20261226", "20261226", barf) != "" && smmChoirAdventureFrom(true, "1001001", "", "20261226", "20261226", $location[none]) != "", "and no other place");
	check(smmChoirAdventureFrom(true, "1001001", "", "20261227", "20261226", noob) != "" && smmChoirAdventureFrom(true, "1001001", "", "", "", noob) != "", "an unarmed or wrongly armed morning allows none");
	check(smmChoirAdventureFrom(false, "", "", "", "", barf) == "", "and without the Choir nothing is checked");
	check(smmChoirNextDay("20261225") == "20261226" && smmChoirNextDay("20261231") == "20270101" && smmChoirNextDay("20270228") == "20270301"
		&& smmChoirNextDay("20280228") == "20280229" && smmChoirNextDay("x") == "" && smmChoirNextDay("20261301") == "" && smmChoirNextDay("20260230") == "", "the next game day");
	foreach t in $strings[, keep, none, TakerSpace letter of Marque]
		check(smmWorkshedDefaultFallback(choir, t) == train && smmWorkshedFallbackFrom(choir, t, choir.to_int().to_string()) == train, "no target keeps the Choir in: '" + t + "'");
	check(!(kSmmWorkshedAllowed contains choir) && !(kSmmWorkshedVisitorOnly contains $item[boxed Hell's Bell Choir]) && !smmWorkshedVisitorAllowed($item[boxed Hell's Bell Choir]) && smmWorkshedKeeperFrom("Hell's Bell Choir") == $item[none],
		"the Choir is no keeper, and the box is on no list");
}

void testChoirSilence() {
	choirIn("1001011");
	check(smmWorkshedChoirSilence() == "" && fxBells == "1001000" && fxProps[kSmmChoirBellsProp] == "1001000" && fxChoice == 0, "the bells are silenced, confirmed and the choice left");
	check(calls("status") == 2 && calls("choirPage") == 0 && calls("choirSilence") == 1, "with a status refresh before and after, and no page read");
	choirIn("1001011");
	fxStatusBlind = true; fxProps[kSmmChoirBellsProp] = "";
	check(smmWorkshedChoirSilence() == "" && calls("choirPage") == 2 && fxChoice == 0, "a status without the bells falls back to the workshed page");
	choirIn("1001011");
	fxSilenceStuck = true;
	check(smmWorkshedChoirSilence().contains_text("1001011") && fxProps[kSmmChoirUnconfirmedProp] == "true" && calls("choirSilence") == 2, "bells that stay on are tried twice, then marked");
	check(!smmChoirSilentFrom(fxProps[kSmmChoirBellsProp], fxProps[kSmmChoirUnconfirmedProp]), "and read as not silent");
	fxSilenceStuck = false;
	check(smmWorkshedChoirSilence() == "" && fxProps[kSmmChoirUnconfirmedProp] == "", "a later confirmation clears the mark");
	choirIn("1001011");
	fxStatusBlind = true; fxPageBlind = true; fxProps[kSmmChoirBellsProp] = "1001011";
	check(smmWorkshedChoirSilence() != "" && fxProps[kSmmChoirBellsProp] == "1001011" && fxProps[kSmmChoirUnconfirmedProp] == "true" && calls("choirSilence") == 1, "bells that cannot be read back are not believed; the first value returns");
	choirIn("1001011");
	fxChoirStuck = true;
	check(smmWorkshedChoirSilence().contains_text("could not be left") && fxProps[kSmmChoirUnconfirmedProp] == "true", "a choice that cannot be left is a failure");
	choirIn("1001011");
	fxFight = true;
	check(smmWorkshedChoirSilence() != "" && !called("choirSilence") && fxProps[kSmmChoirUnconfirmedProp] == "true", "nothing is sent in a fight");
}

void testChoirReturn() {
	choirIn("1001011");
	fxProps[kSmmChoirDemonsProp] = "7"; fxProps[kSmmChoirMorningProp] = "20261226";
	check(smmWorkshedReturn("test") == "returned" && fxWorkshed == train.to_int() && fxBells == "1001000", "the Choir is silenced and the train set put back");
	int silenced = -1; int installed = -1;
	foreach i, c in fxCalls { if (c == "choirSilence" && silenced < 0) silenced = i; if (c.starts_with("install")) installed = i; }
	check(silenced >= 0 && silenced < installed, "in that order");
	check(fxProps[kSmmChoirMorningProp] == "" && lastRow().status == "returned" && lastRow().steps.contains_text("7 demons"), "the morning is disarmed and the block recorded");
	choirIn("1001011");
	fxSilenceStuck = true;
	check(smmWorkshedReturn("test") == "returned" && fxWorkshed == train.to_int(), "the Choir goes out even when silencing fails");
	check(lastRow().status == "partial" && lastRow().steps.contains_text("no demon was fought"), "a morning without a demon is no measurement");
	foreach t in $strings[keep, none, TakerSpace letter of Marque] {
		choirIn("1001011");
		fxProps["smm.workshed.target"] = t;
		check(smmWorkshedReturn("test") == "returned" && fxWorkshed == train.to_int(), "target " + t + " does not keep it in");
	}
	choirIn("1001011");
	fxProps[kSmmChoirMorningProp] = "20261226";
	check(smmWorkshedReturn("test").starts_with("left") && fxWorkshed == choir.to_int() && !called("set") && !called("choirSilence"), "an armed morning before the first demon changes nothing");
	choirIn("1001011");
	fxCanWalk = false; fxChoice = 1643;
	check(smmWorkshedReturn("test").starts_with("failed") && fxProps[kSmmChoirUnconfirmedProp] == "true", "a Choir that could not be reached is unconfirmed");
}

void testChoirPick() {
	fresh("20261225");
	fxWanted = 7; fxCopies[choir.to_int()] = 1;
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == cabinet, "unarmed, the Choir is never picked");
	fxProps[kSmmChoirMorningProp] = "20261225";
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == cabinet && smmWorkshedPickVisitor(train, "Hell's Bell Choir", "").visitor == $item[none], "nor when armed for another day, even forced");
	fxProps[kSmmChoirMorningProp] = "20261226";
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == choir && smmWorkshedPickVisitor(train, "Hell's Bell Choir", "").visitor == choir, "armed for tomorrow, the block goes first");
	fxAsdonDue = "";
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == asdon, "but after a due Asdon load");
	fxAsdonDue = "not due"; fxCopies[choir.to_int()] = 0;
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == cabinet, "a Choir that is not held (or still boxed) is not picked");
	fxCopies[choir.to_int()] = 1; fxWanted = 0;
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == cabinet, "nor for a block with no demon wanted");
	fxWanted = 2;
	SmmWorkshedVisit [int] rows;
	rows[0] = new SmmWorkshedVisit("20261201", choir.to_int(), "returned", "", "", 0, 0, 10, "20261202");
	map_to_file(rows, smmWorkshedLedgerFile);
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == choir, "a skipped demon keeps one more block open");
	rows[1] = new SmmWorkshedVisit("20261203", choir.to_int(), "returned", "", "", 0, 0, 10, "20261204");
	map_to_file(rows, smmWorkshedLedgerFile);
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == cabinet, "and a third is Sacha's question");
	rows[2] = new SmmWorkshedVisit("20261205", choir.to_int(), "returned", "", "", 90000, 0, 0, "20261206");
	rows[3] = new SmmWorkshedVisit("20261207", cabinet.to_int(), "returned", "", "", 20000, 0, 0, "20261208");
	rows[4] = new SmmWorkshedVisit("20261209", taker.to_int(), "returned", "", "", 30000, 0, 0, "20261210");
	map_to_file(rows, smmWorkshedLedgerFile);
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == choir, "a measured Choir morning competes on its value");
	fxProps[kSmmChoirMorningProp] = "";
	check(smmWorkshedPickVisitor(train, "auto", "").visitor == taker, "only when armed");
	// the evening install silences straight after
	fresh("20261225");
	fxCopies[choir.to_int()] = 1; fxBells = "1001011";
	check(smmWorkshedVisitInstall(choir, "test").starts_with("visited") && fxBells == "1001000" && fxWorkshed == choir.to_int(), "the evening install silences the Choir");
	check(smmWorkshedVisitInstall($item[boxed Hell's Bell Choir], "test").starts_with("failed"), "the box is never a visitor");
}

int choirTaskRuns;
void choirTask() { choirTaskRuns += 1; }

int choirRunEnds;
void choirRunEnd() { choirRunEnds += 1; }
void testChoirDaily() {
	smmDTestProps["smm.daily.runner"] = "true";
	choirIn("1001011");
	smmDStopRun = "";
	smmDWVRunStart();
	check(fxWorkshed == train.to_int() && smmDStopRun == "", "the run start silences and returns the Choir, and the run goes on");
	choirIn("1001011"); fxUsed = true;
	smmDWVRunStart();
	check(fxWorkshed == choir.to_int() && fxBells == "1001000" && smmDStopRun == "", "with today's change used it is silenced and left in");
	choirIn("1001011");
	smmDTestProps["smm.daily.task.workshed"] = "off";
	smmDWVRunStart();
	check(fxWorkshed == choir.to_int() && fxBells == "1001000" && smmDStopRun == "", "the workshed task's off does not turn off the silencing");
	smmDTestProps["smm.daily.task.workshed"] = "";
	choirIn("1001011"); fxUsed = true; fxSilenceStuck = true;
	smmDWVRunStart();
	check(smmDStopRun.contains_text("not confirmed silent"), "a Choir that will not be silenced stops the run");
	string aborted;
	choirIn("1001000");
	fxProps[kSmmChoirBellsProp] = "1001000";
	aborted = catch { smmDWVBeforeGarbo("garbo"); };
	check(aborted == "", "a silent Choir only warns before garbo");
	choirIn("1001011"); fxProps[kSmmChoirMorningProp] = "20261226";
	smmDStopRun = "";
	smmDWVRunStart();
	check(smmDStopRun == kSmmChoirArmedText && fxWorkshed == choir.to_int() && !called("set") && !called("choirSilence"), "an armed block morning stops the run and changes nothing");

	// an error inside the return is a note, not the end of the run
	fresh("20261225"); fxWorkshed = taker.to_int(); fxHarvestAborts = true;
	smmDStopRun = "";
	aborted = catch { smmDWVRunStart(); };
	check(aborted == "" && smmDStopRun == "" && fxWorkshed == taker.to_int(), "an error inside the return does not stop the run: " + aborted);

	// smmdaily run <task> with the bells on: no task runs
	SmmDTask t = smmDNewTask("t.choir", 9, "a task that must not run");
	t.do_fn = "choirTask"; t.mode_plan = "on"; t.mode_legacy = "on";
	smmDRegister(t);
	string savedStart = smmDHookRunStart; string savedEnd = smmDHookRunEnd;
	smmDHookRunStart = "smmDWVRunStart"; smmDHookRunEnd = "choirRunEnd";
	smmDTestInEncounter = false;
	choirIn("1001011"); fxUsed = true; fxSilenceStuck = true;
	aborted = catch { smmDRun("t.choir"); };
	check(aborted == "" && choirTaskRuns == 0 && smmDGet("_smm.daily.haltKind") == "INVARIANT" && smmDGet("smm.daily.active") == "" && choirRunEnds == 1, "a run with the bells on stops before its first task, and ends cleanly with the run-end hook: " + aborted);
	fresh("20261225");
	aborted = catch { smmDRun("t.choir"); };
	check(aborted == "" && choirTaskRuns == 1, "the same run without the Choir does its task: " + aborted);
	smmDHookRunStart = savedStart; smmDHookRunEnd = savedEnd;
	smmDStopRun = "";

	// the arm and disarm command
	fresh("20261225");
	check(smmDWVChoir("arm tomorrow").contains_text("not armed") && fxProps[kSmmChoirMorningProp] == "", "no arming without an opened Choir");
	fxCopies[choir.to_int()] = 1;
	check(smmDWVChoir("arm today").contains_text("not armed") && fxProps[kSmmChoirMorningProp] == "", "nor for today without it installed");
	check(smmDWVChoir(" Arm Tomorrow ").contains_text("20261226") && fxProps[kSmmChoirMorningProp] == "20261226", "arm tomorrow writes the next game day");
	check(smmDWVChoir("").contains_text("20261226") && smmDWVChoir("arm").starts_with("Use"), "the status and the usage");
	check(smmDWVChoir("disarm").contains_text("disarmed") && fxProps[kSmmChoirMorningProp] == "", "disarm clears it");
	fxWorkshed = choir.to_int();
	check(smmDWVChoir("arm today").contains_text("20261225") && fxProps[kSmmChoirMorningProp] == "20261225", "arm today writes today's game day");
	check(smmDWVChoir("arm today").contains_text("smmdaily stops until then"), "and says what a run does before the block");
	fxProps[kSmmChoirDemonsProp] = "3";
	check(!smmDWVChoir("arm today").contains_text("smmdaily stops until then"), "but not once a demon was fought");
	fxProps[kSmmChoirBellsProp] = "";
	check(smmDWVChoir("").contains_text("bells not read"), "an empty bells setting is said plainly");

	// the checks outside smmdaily's hook
	smmChoirTestState = "true|1001001||20261225|20261225";
	check(!burnOverdrunkSinkRun("test sink", "ash print(\"UNSAFE_CHOIR_SINK\")"), "no overdrunk sink starts with the bells on");
	check(smmChoirAdventureProblem($location[Noob Cave]) == "" && smmChoirAdventureProblem($location[Barf Mountain]) != "", "and an adventure only in the armed block's zone");
	smmChoirTestState = "";
	check(smmChoirProblem() == "", "without the Choir nothing is checked");
	remove smmDTestProps["smm.daily.runner"];
}

// --- the source no longer drives or aborts ----------------------------------------
void testSources() {
	string shed = file_to_buffer("scripts/smmWorksheds.ash").to_string();
	check(!shed.contains_text("fueled_asdonmartin") && !shed.contains_text("asdonTurns"), "no workshed switch drives the Asdon");
	int aborts = 0;
	matcher m = create_matcher("abort\\(", shed);
	while (m.find()) aborts += 1;
	check(aborts == 1 && shed.contains_text("abort(\"smmWorkshedIo: unknown operation \"+op);"), "the only abort is the IO stand-in's programming error: " + aborts);
	string unrestricted = file_to_buffer("scripts/smmUnrestricted.ash").to_string();
	check(!unrestricted.contains_text("assert(smmWorkshedSwitch()"), "smmUnrestricted no longer aborts on a workshed switch");
	string tasks = file_to_buffer("scripts/smmDailyTasks.ash").to_string();
	check(tasks.contains_text("smmDWVBeforeGarbo(task);"), "garbo is warned about a missing keeper");
	check(shed.contains_text("if (get_workshed()==$item[Hell's Bell Choir]) return $item[model train set]; // nor does a values file"), "a values file cannot keep the Choir in");
	check(shed.contains_text("smmWorkshedTakerChoiceAction(last_choice(), (available_choice_options() contains 2), can_walk_from_choice())")
		&& shed.contains_text("if (action == \"choice2\") run_choice(2);")
		&& shed.contains_text("else if (action == \"walk\") visit_url(\"main.php\");")
		&& shed.contains_text("return !handling_choice() && get_property(\"_takerSpaceSuppliesDelivered\").to_boolean();"),
		"#808: smmWorkshedCollectTakerSpace leaves choice 1537 via option 2 or main.php walk-away and confirms delivery");
	string pre = file_to_buffer("scripts/smmPreAdventure.ash").to_string();
	check(pre.index_of("smmChoirAdventureProblem(") > 0 && pre.index_of("smmChoirAdventureProblem(") < pre.index_of("preAdventureChecks()"), "the pre-adventure script checks the Choir first");
}

void main() {
	smmDTestMode = true;
	smmDTestEpoch = "20261225:1:1";
	smmDTestSecondsToRollover = 3600;
	smmWorkshedTestIo = "fxIo";
	smmWorkshedLedgerFile = "smm-workshed-visits-test.txt";
	smmWorkshedReadingsFile = "smm-workshed-readings-test.txt";
	testKeeperAndVisitors();
	testGates();
	testStopRuleAndPick();
	testReturn();
	testCabinet();
	testTaker();
	testEvening();
	testBeforeGarbo();
	testDaily();
	testChoirRules();
	testChoirSilence();
	testChoirReturn();
	testChoirPick();
	testChoirDaily();
	testSources();
	emptyLedger();
	if (failures == 0) print("PASS smmDailyWorkshedTest: " + checks + " checks");
	else print("FAILED smmDailyWorkshedTest: " + failures + " of " + checks);
}
