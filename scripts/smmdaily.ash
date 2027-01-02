script "smmdaily";

// The daily run. See docs/daily-script.md.
//
//   smmdaily plan [phase|task]   what would run now, and why not for the rest
//   smmdaily dry [phase|task]    walk the day without doing anything
//   smmdaily run [phase|task]    run the day, or one phase or task of it
//   smmdaily status              tasks, spending, MP, turns, fence
//   smmdaily decisions           every Crimbo decision the run would take now, without acting
//   smmdaily journal [n]         today's journal (the last n lines)
//   smmdaily retry <task>        let a failed or finished task run again
//   smmdaily book                book today's purchases as operating spend
//   smmdaily audit               price check and unused daily resources
//   smmdaily unfence             take fenced items back out of the closet
//   smmdaily settings            every smm.daily.* setting and its value
//   smmdaily choir [arm today|tomorrow | disarm]   the Hell's Bell Choir block morning (#647)
//   smmdaily choir block [extra] [check]           the locket block itself, before any run (#646)
//   smmdaily choir repeat abdominous|boozehound    a locket fight that tests whether its goods drop without the Choir
//   smmdaily reset               clear the run lock, no-buy fence and grind marker a crashed run left

import <smmDailyTasks.ash>
import <smmDailyDecisions.ash>
import <smmDailyChoir.ash>
import <smmPricegun.ash> // smmPricegunFlush

void smmDailyHeader() {
	print("smmDaily " + smmDEpoch() + ": profile " + smmDSetting("profile") + ", "
		+ (smmDIsDryRun() ? "DRY RUN (" + (smmDSettingBool("runner") ? "smm.daily.dryRun" : "this machine is not the runner") + ")" : "runner")
		+ ", " + my_adventures() + " adventures, MP " + my_mp() + "/" + my_maxmp()
		+ ", Museum grind turns " + smmDMuseumTurnsUsed() + "/" + smmDSettingInt("museumTurns"), "blue");
	foreach i, warning in smmDTSettingWarnings()
		print("&nbsp;&nbsp;warning: " + warning, "orange");
	string problem = smmDPreflight();
	if (problem != "") print("&nbsp;&nbsp;cannot run now: " + problem, "red");
}

void smmDailyCommand(string command) {
	command = replace_all(create_matcher("^\\s+|\\s+$", command), "");
	string verb = command;
	string rest = "";
	int space = command.index_of(" ");
	if (space > 0) {
		verb = command.substring(0, space);
		rest = replace_all(create_matcher("^\\s+", command.substring(space + 1)), "");
	}
	switch (verb.to_lower_case()) {
	case "":
	case "plan":
		smmDailyHeader();
		if (!smmDKnownSelector(rest)) abort("No phase or task is called '" + rest + "'.");
		smmDPrintTasks(rest);
		break;
	case "dry":
		smmDForceDry = true;
		smmDailyHeader();
		smmDRun(rest);
		break;
	case "run":
		smmDailyHeader();
		string acquisition=smmAcquisitionBuyAdapter;
		string crafting=smmAcquisitionCraftAdapter;
		string casting=smmRPCastAdapter;
		try { smmRPCastAdapter="smmSpendLibraryCast"; smmAcquisitionBuyAdapter="smmSpendLibraryBuy"; smmAcquisitionCraftAdapter="smmSpendLibraryCraft"; smmDRun(rest); }
		finally { smmRPCastAdapter=casting; smmAcquisitionBuyAdapter=acquisition; smmAcquisitionCraftAdapter=crafting; }
		break;
	case "status":
		smmDailyHeader();
		smmDPrintTasks("");
		smmSpendReport();
		smmDFenceStatus();
		smmDPrintCapacityLock();
		if (smmDGet("smm.daily.active") != "") print("A run is marked active (" + smmDGet("smm.daily.active") + "). If none is running: smmdaily reset", "orange");
		break;
	case "decisions":
		smmDDecisions();
		break;
	case "journal":
		smmDPrintJournal(rest.to_int());
		break;
	case "retry":
		if (!(smmDTaskIndex contains rest)) abort("No task is called '" + rest + "'. Try smmdaily plan.");
		smmDRetry(rest);
		print("smmDaily: " + rest + " may run again. Daily counters and spending were kept.");
		break;
	case "book":
		smmDBookPurchases();
		smmSpendReport();
		smmDDietReport();
		break;
	case "audit": {
		smmDBookPurchases();
		smmSpendReport();
		smmDDietReport();
		string prevTier = smmPricegunSetContext("audit");
		try { smmDPriceCheck(); }
		finally { smmPricegunSetContext(prevTier); }
		smmDTAudit();
		break;
	}
	case "unfence":
		if (rest == "accept-missing") smmDFenceAcceptMissing();
		else if (rest != "") abort("Use smmdaily unfence [accept-missing]");
		else smmDUnfence();
		break;
	case "fence-status":
		smmDFenceStatus();
		break;
	case "income":
		smmIncomeReport(smmSpendLiquidMeat(), smmDTodaysLog());
		break;
	case "choir":
		if (rest == "block" || rest.starts_with("block ") || rest == "repeat" || rest.starts_with("repeat ")) {
			string choirAcquisition=smmAcquisitionBuyAdapter;
			string choirCrafting=smmAcquisitionCraftAdapter;
			string choirCasting=smmRPCastAdapter;
			// The daily run's buying and crafting adapters refuse everything while no
			// run is active, which is wanted here. Its casting one would too.
			try { smmRPCastAdapter="smmChoirBlockCast"; smmAcquisitionBuyAdapter="smmSpendLibraryBuy"; smmAcquisitionCraftAdapter="smmSpendLibraryCraft"; if (rest.starts_with("block")) smmDChoirBlock(substring(rest, 5)); else smmDChoirRepeat(substring(rest, 6)); }
			finally { smmRPCastAdapter=choirCasting; smmAcquisitionBuyAdapter=choirAcquisition; smmAcquisitionCraftAdapter=choirCrafting; }
			break;
		}
		print("smmDaily: " + smmDWVChoir(rest));
		break;
	case "settings":
		smmDPrintSettings();
		break;
	case "reset":
		if (handling_choice() || current_round() > 0) abort("Resolve the current encounter first.");
		smmDSet("smm.daily.active", "");
		smmDSet("_smm.daily.garboUnguarded", "");
		smmDGarboPrefsRestore();
		smmDTGarboReturnStashIfNeeded("reset");
		smmDResetStaleRunState(); // #420: the no-buy fence and the grind marker a killed run left
		smmDLRunEnd();
		print("smmDaily: cleared the run lock, lifted any no-buy fence a stopped run left, checked clan stash returns and cleared its collection-grind marker. Finished tasks, daily counters and spending were kept.");
		break;
	default:
		abort("Use smmdaily plan | dry | run [phase|task] | status | decisions | journal [n] | retry <task> | book | audit | income | fence-status | unfence [accept-missing] | choir [arm today|tomorrow | disarm | block [extra] [check] | repeat <demon>] | settings | reset");
	}
}

// Every command may ask Pricegun (a run, dry, book, audit): its answers are
// saved for the day even when the command aborts.
void main(string command) {
	try { smmDailyCommand(command); }
	finally { smmPricegunFlush(); }
}
