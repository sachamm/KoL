// Expected aborts (#647): with Hell's Bell Choir installed and its demon bells
// on, neither garbo (scenario garbo) nor the IoTM route (route) starts. An
// abort inside the locket block (block, #646) still silences the bells and puts
// the train set back.
import <smmDailyTasks.ash>
import <smmDailyChoir.ash>

string [string] props;
int shed = 12397;
string blockShedIo(string op, string arg) {
	switch (op) {
		case "workshed": return shed.to_string();
		case "used": case "fight": return "false";
		case "today": return "20261226";
		case "choice": case "turns": return "0";
		case "get": return (props contains arg) ? props[arg] : "";
		case "set": { int at = index_of(arg, "="); props[substring(arg, 0, at)] = substring(arg, at + 1); return "true"; }
		case "status": props[kSmmChoirBellsProp] = props["game"]; return "true";
		case "choirSilence": props["game"] = "1001000"; return "true";
		case "install": shed = arg.to_int(); return "true";
	}
	return "true";
}
string blockIo(string op, string arg) {
	switch (op) {
		case "adventures": return "200";
		case "hp": case "maxhp": return "50000";
		case "wearslocket": case "haslocket": return "true";
		case "familiar": return "Cat Burglar";
		case "locket": return "1|";
		case "pause": return arg.to_int() == 12453 ? "all" : "buy";
		case "bells": props["game"] = "1001010"; return "true";
		case "adventure": abort("combat aborted by the script");
		case "autoattack": case "ml": case "mcd": case "amount": case "itemdrop": return "0";
	}
	return "";
}
void blockAbort() {
	smmWorkshedTestIo = "blockShedIo"; smmChoirBlockTestIo = "blockIo";
	smmWorkshedLedgerFile = "smm-workshed-visits-aborttest.txt"; smmChoirFightsFile = "smm-choir-fights-aborttest.txt";
	SmmWorkshedVisit [int] none; map_to_file(none, smmWorkshedLedgerFile);
	SmmChoirFight [int] noFights; map_to_file(noFights, smmChoirFightsFile);
	props = {"game": "1001000", "smm.workshed.target": "model train set", "customCombatScript": "unrestricted", "battleAction": "custom combat script", "betweenBattleScript": "smmPreAdventure.ash",
		"smm.IR.keepItem.12453": "99", "smm.IR.keepItem.12397": "1"};
	props[kSmmChoirMorningProp] = "20261226";
	foreach it in kSmmChoirAccessories props["smm.IR.keepItem." + it.to_int()] = "0";
	try { print("UNSAFE_CHOIR_RETURNED " + smmChoirBlock(false)); }
	finally {
		SmmChoirFight [int] rows; file_to_map(smmChoirFightsFile, rows);
		// a morning without a counted demon closes as partial
		string ledger; foreach i, visit in smmWorkshedLedger() ledger += visit.status;
		if (count(rows) != 1 || ledger != "partial") print("UNSAFE_CHOIR_UNRECORDED fights=" + count(rows) + " ledger=" + ledger);
		print("CHOIR_BLOCK_ABORT shed=" + shed + " bells=" + props["game"] + " morning=[" + props[kSmmChoirMorningProp] + "] unconfirmed=[" + props[kSmmChoirUnconfirmedProp] + "]");
	}
}

string abortIo(string op, string arg) {
	if (op == "workshed") return $item[Hell's Bell Choir].to_int().to_string();
	if (op == "get" && arg == kSmmChoirBellsProp) return "1001011";
	return "";
}

void main(string scenario) {
	smmDTestMode = true;
	if (scenario == "block") { blockAbort(); return; }
	smmDJournalOverride = "smm-daily-test-choirabort.txt";
	clear(smmDTestProps);
	smmDJournalLoaded = true;
	smmDJournalWrite();
	smmWorkshedTestIo = "abortIo";
	smmChoirTestState = "true|1001011|||20261225";
	try {
		if (scenario == "garbo") {
			boolean started = smmDTGarboRunFor("garbo", "ash print(\"UNSAFE_CHOIR_START\")", false, 0);
		} else {
			SmmRPPlan plan; plan.valid = true;
			smmIRRunPlan(plan);
		}
		print("UNSAFE_CHOIR_RETURNED");
	} finally {
		print("CHOIR_ABORT_KIND " + scenario + " [" + smmDGet("_smm.daily.haltKind") + "]");
	}
}
