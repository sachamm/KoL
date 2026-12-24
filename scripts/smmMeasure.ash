// smmMeasure: one ledger of what a daily resource actually returned each time
// it was used (#155, #173). A row is one observed use: never an estimate.
//
// - Passive rows: smmDTReportSteps() hands the day's session log to
//   smmMeasureRecordLog(), so garbo's uses count too. Re-reading a log is
//   harmless: a use's key is its kind, day and place in that day's log.
// - Direct rows: a supervised `measure ... run` adds its before/after receipt.
//
// Rewards are stored as amounts and priced when read, so a price move never
// makes a row wrong. Effects are listed but never given a Meat value.
// The evidence and verdicts are in docs/measured-values.md.
import <smmForcedNcValues.ash>
import <smmPricegun.ash>

record SmmMeasureUse {
	string kind;    // mobius, mayam, club.backtime or club.across
	string option;  // the choice label, symbols or target used
	string place;   // zone or carrier, when it matters
	string day;     // KoL day, yyyyMMdd
	int at;         // unix seconds; noon of the day for a row read from a log
	int turns;      // paid turns
	int meat;       // Meat gained (negative: lost)
	int mp;         // MP spent
	string items;   // id=quantity,...
	string effects; // id=turns,...
	string source;
	string setup;   // what the character wore, when the value depends on it
};

record SmmMeasureStats {
	int n;
	float mean;  // Meat equivalent of one use, after its turns
	float error; // standard error of the mean
	float low;   // mean less the 95% allowance
	float high;
	int oldest;
	int newest;
	boolean enough;  // enough uses to say which side of zero it is on
	string unpriced; // items without a price: counted as 0
	string buffs;    // effects received: no Meat value given
};

int kSmmMeasureTabs = 12; // the key and 12 fields
int kSmmMeasureKeepDays = 120;
int kSmmMeasureMinUses = 5;
float kSmmMeasureSpread = 2.8; // 95% two-sided t value for five uses; cautious for more

string smmMeasureFileOverride; // offline tests only
boolean smmMeasureTestMode;    // offline tests only: prices come from the map below
float [item] smmMeasureTestPrices;

string smmMeasureFile() {
	return (smmMeasureFileOverride != "" ? smmMeasureFileOverride : "smm-measure-v2-" + my_id()) + ".txt";
}
string smmMeasureBackupFile() {
	string name = smmMeasureFile();
	return name.substring(0, name.length() - 4) + "-backup.txt";
}

string smmMeasureClean(string text) { return replace_all(create_matcher("[\\t\\r\\n]+", text), " "); }

// "12=3,45=1" -> amounts. False when the text is anything else.
boolean smmMeasureAmounts(string text, int [int] out) {
	clear(out);
	if (text == "") return true;
	foreach i, pair in text.split_string(",") {
		matcher entry = create_matcher("^([0-9]+)=(-?[0-9]+)$", pair);
		if (!entry.find()) { clear(out); return false; }
		out[entry.group(1).to_int()] += entry.group(2).to_int();
	}
	return true;
}

string smmMeasurePack(int [int] amounts) {
	string packed;
	foreach id, amount in amounts if (amount != 0) packed += (packed == "" ? "" : ",") + id + "=" + amount;
	return packed;
}

boolean smmMeasureUseValid(string key, SmmMeasureUse row) {
	int [int] parsed;
	return key != "" && key == smmMeasureClean(key) && row.kind != "" && row.kind == smmMeasureClean(row.kind) && row.option != "" && row.source != "" && row.at > 0
		&& create_matcher("^[0-9]{8}$", row.day).find() && row.turns >= 0 && row.mp >= 0
		&& smmMeasureAmounts(row.items, parsed) && smmMeasureAmounts(row.effects, parsed);
}

// Strict: a cut-off or misshapen file is refused, not read as zeros.
boolean smmMeasureRead(string fileName, SmmMeasureUse [string] out) {
	clear(out);
	string raw = file_to_buffer(fileName).to_string();
	if (raw == "" || !raw.ends_with("\n")) return false;
	int expected;
	foreach i, line in raw.split_string("\n") {
		if (line == "" || line == "\r") continue;
		if (line.length() - line.replace_string("\t", "").length() != kSmmMeasureTabs) return false;
		expected += 1;
	}
	if (!file_to_map(fileName, out) || count(out) != expected) { clear(out); return false; }
	foreach key, row in out if (!smmMeasureUseValid(key, row)) { clear(out); return false; }
	return true;
}

// The copies that hold something unreadable; "" when none does.
string smmMeasureDamaged() {
	SmmMeasureUse [string] rows; string damaged;
	foreach i, fileName in string [int] {smmMeasureFile(), smmMeasureBackupFile()}
		if (file_to_buffer(fileName).length() > 0 && !smmMeasureRead(fileName, rows)) damaged += (damaged == "" ? "" : " and ") + fileName;
	return damaged;
}

// Both copies together: a write cut short between them loses nothing.
SmmMeasureUse [string] smmMeasureLoad() {
	SmmMeasureUse [string] rows;
	SmmMeasureUse [string] other;
	smmMeasureRead(smmMeasureBackupFile(), rows);
	if (smmMeasureRead(smmMeasureFile(), other)) foreach key, row in other rows[key] = row;
	return rows;
}

boolean smmMeasureWrite(SmmMeasureUse [string] rows, string fileName) {
	SmmMeasureUse [string] check;
	return map_to_file(rows, fileName) && smmMeasureRead(fileName, check) && count(check) == count(rows);
}

// Adds uses the ledger does not hold yet and drops rows past kSmmMeasureKeepDays.
// Returns how many were new, or -1 when the ledger could not be saved.
int smmMeasureAdd(SmmMeasureUse [string] fresh, int now) {
	SmmMeasureUse [string] primary;
	SmmMeasureUse [string] backup;
	boolean primaryOk = smmMeasureRead(smmMeasureFile(), primary);
	boolean backupOk = smmMeasureRead(smmMeasureBackupFile(), backup);
	string damaged = primaryOk || backupOk ? "" : smmMeasureDamaged();
	if (damaged != "") {
		print("measure: " + damaged + " cannot be read; nothing was overwritten.", "orange");
		return -1;
	}
	SmmMeasureUse [string] rows = smmMeasureLoad();
	int added;
	foreach key, use in fresh {
		use.option = smmMeasureClean(use.option);
		use.place = smmMeasureClean(use.place);
		use.source = smmMeasureClean(use.source);
		use.setup = smmMeasureClean(use.setup);
		if (rows contains key || !smmMeasureUseValid(key, use) || now - use.at > kSmmMeasureKeepDays * 86400) continue;
		rows[key] = use;
		added += 1;
	}
	if (added == 0) return 0;
	SmmMeasureUse [string] kept;
	foreach key, row in rows if (now - row.at <= kSmmMeasureKeepDays * 86400) kept[key] = row;
	// The primary is only written over once the backup holds everything.
	if (!smmMeasureWrite(kept, smmMeasureBackupFile()) || !smmMeasureWrite(kept, smmMeasureFile())) {
		print("measure: could not save " + smmMeasureFile() + ".", "orange");
		return -1;
	}
	return added;
}

// ---------------------------------------------------------------------------
// Session log

// Rewards named in one block of a session log.
void smmMeasureRewards(string block, SmmMeasureUse use) {
	int [int] items;
	int [int] effects;
	foreach i, raw in block.split_string("\n") {
		string line = raw.ends_with("\r") ? raw.substring(0, raw.length() - 1) : raw;
		matcher gain = create_matcher("^You (gain|lose) ([0-9,]+) Meat\\.?$", line);
		if (gain.find()) {
			int amount = gain.group(2).to_int();
			use.meat += gain.group(1) == "gain" ? amount : -amount;
			continue;
		}
		matcher buff = create_matcher("^You acquire an effect: (.+) \\(([0-9]+)\\)$", line);
		if (buff.find()) {
			effect got = buff.group(1).to_effect();
			if (got != $effect[none]) effects[got.to_int()] += buff.group(2).to_int();
			continue;
		}
		matcher one = create_matcher("^You acquire an item: (.+)$", line);
		if (one.find()) {
			item got = one.group(1).to_item();
			if (got != $item[none]) items[got.to_int()] += 1;
			continue;
		}
		matcher several = create_matcher("^You acquire (.+) \\(([0-9]+)\\)$", line);
		if (several.find()) {
			int quantity = several.group(2).to_int();
			item got = to_item(several.group(1), quantity);
			if (got != $item[none]) items[got.to_int()] += quantity;
		}
	}
	use.items = smmMeasurePack(items);
	use.effects = smmMeasurePack(effects);
}

// The text from `from` to the next blank line or command echo ("> ...").
string smmMeasureBlock(string log, int start) {
	string part = log.substring(start, min(log.length(), start + 4000));
	matcher end = create_matcher("\\n(\\r?\\n|> )", part);
	return end.find() ? part.substring(0, end.start()) : part;
}

// Every Mobius choice and Mayam combination in one day's log. Logs pass 100 MB,
// so this jumps between fixed strings instead of splitting the log into lines.
SmmMeasureUse [string] smmMeasureParse(string log, string day, int at) {
	SmmMeasureUse [string] uses;
	string mark = "Took choice 1562/";
	int seen;
	int pos = log.index_of(mark);
	while (pos >= 0) {
		// Only at the start of a line: a chat or an echoed command can quote it.
		boolean ownLine = pos == 0 || log.char_at(pos - 1) == "\n";
		string block = ownLine ? smmMeasureBlock(log, pos) : "";
		matcher taken = create_matcher("^Took choice 1562/[0-9]+: ([^\\r\\n]+)", block);
		if (ownLine) seen += 1;
		if (taken.find() && taken.group(1) != "unknown") {
			SmmMeasureUse use;
			use.kind = "mobius"; use.option = taken.group(1); use.day = day; use.at = at; use.source = "session log";
			smmMeasureRewards(block, use);
			uses["mobius." + day + "." + seen] = use;
		}
		pos = log.index_of(mark, pos + mark.length());
	}
	mark = "Preference _mayamSymbolsUsed changed from ";
	seen = 0;
	pos = log.index_of(mark);
	while (pos >= 0) {
		matcher change = create_matcher("changed from ([^\\r\\n]*) to ([^\\r\\n]*)", smmMeasureBlock(log, pos));
		int start = log.last_index_of("Took choice 1527/1:", pos);
		if (change.find() && start >= 0 && pos - start < 4000) {
			string before = "," + change.group(1) + ",";
			string added; int symbols;
			foreach i, symbol in change.group(2).split_string(",") if (symbol != "" && !before.contains_text("," + symbol + ",")) {
				added += (added == "" ? "" : ",") + symbol;
				symbols += 1;
			}
			if (symbols == 4) {
				seen += 1;
				SmmMeasureUse use;
				use.kind = "mayam"; use.option = added; use.day = day; use.at = at; use.source = "session log";
				smmMeasureRewards(log.substring(start, pos), use);
				uses["mayam." + day + "." + seen] = use;
			}
		}
		pos = log.index_of(mark, pos + mark.length());
	}
	return uses;
}

// Noon of the KoL day, never later than now: a log line carries no time.
int smmMeasureDayTime(string day, int now) {
	return min(now, date_to_timestamp("yyyyMMdd", day) / 1000 + 43200);
}

// Every use in the logs of `days` days ending with `today`, one log in memory
// at a time. A count of 0 asks session_logs for that day only; 1 would add the
// day after it (RuntimeLibrary.session_logs; smmMeasureTest checks it).
SmmMeasureUse [string] smmMeasureScan(string player, string today, int days, int now) {
	SmmMeasureUse [string] uses;
	int noon = date_to_timestamp("yyyyMMdd", today) + 43200000;
	for back from 0 to days - 1 {
		string day = timestamp_to_date(noon - back * 86400000, "yyyyMMdd");
		foreach i, log in session_logs(player, day, 0)
			foreach key, use in smmMeasureParse(log, day, smmMeasureDayTime(day, now)) uses[key] = use;
	}
	return uses;
}

// The day close calls this. A failure is reported and never stops the day.
void smmMeasureRecordLog(string log, string day) {
	if (log == "" || (my_id().to_int() < 1 && smmMeasureFileOverride == "")) return;
	int now = now_to_int() / 1000;
	int added = smmMeasureAdd(smmMeasureParse(log, day, smmMeasureDayTime(day, now)), now);
	if (added > 0) print("measure: recorded " + added + " new uses (`measure` shows what they are worth).", "blue");
}

// ---------------------------------------------------------------------------
// Values

// What one copy sells for: 90% of Pricegun's average of completed sales, as
// garbo counts it. 0 when the price is unknown.
float smmMeasurePrice(item it) {
	if (smmMeasureTestMode) return smmMeasureTestPrices[it];
	if (it == $item[none]) return 0;
	float average = it.tradeable ? smmPricegunParseAverage(smmPricegunResponse(it), it.to_int()) : 0;
	return max(max(0, autosell_price(it)).to_float(), 0.9 * average);
}

float smmMeasureUseValue(SmmMeasureUse use, float turnValue) {
	int [int] items;
	smmMeasureAmounts(use.items, items);
	float value = use.meat - use.turns * turnValue;
	foreach id, quantity in items value += quantity * smmMeasurePrice(id.to_item());
	return value;
}

boolean smmMeasureMatches(SmmMeasureUse use, string kind, string option, string place, int now, int ageDays) {
	return use.kind == kind && (option == "" || use.option == option) && (place == "" || use.place == place)
		&& smmForcedNcFresh(use.at, now, ageDays, use.source);
}

// "" for option or place means any.
SmmMeasureStats smmMeasureStatsFor(SmmMeasureUse [string] rows, string kind, string option, string place, int now, int ageDays, float turnValue) {
	SmmMeasureStats stats;
	float [int] values;
	float total;
	boolean [string] unpriced;
	boolean [string] buffs;
	foreach key, use in rows if (smmMeasureMatches(use, kind, option, place, now, ageDays)) {
		float value = smmMeasureUseValue(use, turnValue);
		values[count(values)] = value;
		total += value;
		if (stats.oldest == 0 || use.at < stats.oldest) stats.oldest = use.at;
		stats.newest = max(stats.newest, use.at);
		int [int] amounts;
		smmMeasureAmounts(use.items, amounts);
		foreach id in amounts if (smmMeasurePrice(id.to_item()) <= 0) unpriced[id.to_item().to_string()] = true;
		smmMeasureAmounts(use.effects, amounts);
		foreach id, turns in amounts buffs[id.to_effect() + " (" + turns + ")"] = true;
	}
	stats.n = count(values);
	if (stats.n == 0) return stats;
	stats.mean = total / stats.n;
	if (stats.n > 1) {
		float squares;
		foreach i, value in values squares += (value - stats.mean) * (value - stats.mean);
		stats.error = square_root(squares / (stats.n - 1) / stats.n);
	}
	stats.low = stats.mean - kSmmMeasureSpread * stats.error;
	stats.high = stats.mean + kSmmMeasureSpread * stats.error;
	stats.enough = stats.n >= kSmmMeasureMinUses && (stats.low > 0 || stats.high <= 0);
	foreach name in unpriced stats.unpriced += (stats.unpriced == "" ? "" : ", ") + name;
	foreach name in buffs stats.buffs += (stats.buffs == "" ? "" : ", ") + name;
	return stats;
}

// The one reward text every matching use shares; "?" when they differ.
string smmMeasureSame(SmmMeasureUse [string] rows, string kind, string option, int now, int ageDays, string field) {
	string shared; boolean any;
	foreach key, use in rows if (smmMeasureMatches(use, kind, option, "", now, ageDays)) {
		string text = field == "effects" ? use.effects : field == "items" ? use.items : use.turns + "," + use.meat;
		if (any && text != shared) return "?";
		shared = text; any = true;
	}
	return any ? shared : "?";
}
