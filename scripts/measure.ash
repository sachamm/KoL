// measure: what the measured choosers know, and how to learn the rest (#155).
//   measure            status of every value a chooser needs
//   measure scan [n]   add the last n days' session logs to the ledger (30)
// Both only read the game's logs and prices: no turns, no Meat, no changes to
// the character. See docs/measured-values.md.
import <smmMeasure.ash>

void measureLine(string name, SmmMeasureStats stats, int now) {
	if (stats.n == 0) { print(name + ": no uses recorded."); return; }
	print(name + ": " + stats.n + " uses, " + round(stats.mean) + " Meat each (95% range " + round(stats.low) + " to " + round(stats.high)
		+ "), newest " + ((now - stats.newest) / 86400) + " days old. " + (stats.enough ? "Enough." : "Not enough yet."), stats.enough ? "green" : "black");
	if (stats.buffs != "") print("&nbsp;&nbsp;also gave, not valued: " + stats.buffs, "gray");
	if (stats.unpriced != "") print("&nbsp;&nbsp;counted as 0, no price known: " + stats.unpriced, "gray");
}

void measureStatus() {
	int now = now_to_int() / 1000;
	SmmMeasureUse [string] rows = smmMeasureLoad();
	print("Measured uses in data/" + smmMeasureFile() + ": " + count(rows) + ". Rows count for 30 days.", "blue");
	string [string] names = {"mobius": "M&ouml;bius", "mayam": "Mayam"};
	foreach kind, name in names {
		boolean [string] options;
		foreach key, use in rows if (use.kind == kind) options[use.option] = true;
		if (count(options) == 0) print(name + ": no uses recorded. `measure scan` reads them from past session logs.");
		foreach option in options measureLine(name + ", " + option, smmMeasureStatsFor(rows, kind, option, "", now, 30, 0), now);
	}
	print("Settled without a measurement (reasons in docs/measured-values.md): workshed, Fiesta Exit, Monodent wave, Monodent lightning, Club 'Em Into Next Week.", "gray");
}

void measureScan(int days) {
	if (my_id().to_int() < 1) abort("Log in first: the logs and the ledger belong to a player.");
	int now = now_to_int() / 1000;
	SmmMeasureUse [string] uses;
	// One log at a time, so only one is ever in memory.
	int today = date_to_timestamp("yyyyMMdd", smmGameDate());
	for back from 0 to days - 1 {
		string day = timestamp_to_date(today + 43200000 - back * 86400000, "yyyyMMdd");
		foreach i, log in session_logs(my_name(), day, 0)
			foreach key, use in smmMeasureParse(log, day, smmMeasureDayTime(day, now)) uses[key] = use;
	}
	int added = smmMeasureAdd(uses, now);
	if (added < 0) abort("The ledger was not changed.");
	print("measure: found " + count(uses) + " uses in " + days + " days of logs, " + added + " of them new.", "blue");
}

void main(string command) {
	string [int] words = command.to_lower_case().split_string("\\s+");
	try {
		switch (words[0]) {
		case "":
		case "status": measureStatus(); break;
		case "scan": {
			int days = count(words) > 1 ? words[1].to_int() : 30;
			if (days < 1 || days > kSmmMeasureKeepDays) abort("Use measure scan <1-" + kSmmMeasureKeepDays + ">.");
			measureScan(days);
			measureStatus();
			break;
		}
		default: abort("Use measure status | measure scan [days].");
		}
	} finally { smmPricegunFlush(); }
}
