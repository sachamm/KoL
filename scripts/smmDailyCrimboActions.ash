// The turn log: "date|turnsPlayed|pos" -> the turn.
// Original 11 fields remain in their exact positional order for backward
// compatibility with existing smm-crimbo26-turns.txt rows; new fields are
// appended at the end (#370).
record SmmDCLTurn {
	string kind;     // fight, freekill, vein, pile, mound, tower, tub, sober, skip
	string pos;
	string room;
	string element;
	string monster;
	string items;    // name:count,name:count
	int meat;
	string familiar;
	int itemDrop;
	int hpBefore;
	int hpAfter;
	float distance;
	string poiType;
	int elemRes;
	string freeKillSource;
	float expectedEV;
	float realizedValue;
	int need;         // #392 5.3: the resistance the page asked for (0: none named)
	float yieldHalf;  // modelled gems / 2 (the distance model's requirement)
	string outcome;   // collected | resistance_short | confirmed_spent | unsafe | unknown | dead
	string tool;      // plan v5 2.3 (#471): the vein tool wielded for a vein ("" none, or a row from before)
	string seenAge;   // plan v5 2.1 (#471): a Giant Vein's first-seen age in game days ("" unknown)
};

// V1 TSV. The embedded turn has the exact legacy column order, so a result
// can be recovered even if the process died before writing the turn file.
record SmmDCLVisit {
	int version;
	string state;
	string legacyKey;
	string phase;
	string source;
	string pos;
	int turnBefore;
	int advBefore;
	int turns;
	int adventures;
	string effectName;
	int durationBefore;
	int durationAfter;
	float unitPrice;
	string model;
	float expected;
	float alternative;
	SmmDCLTurn row;
};

string smmDCLActionFile(string player) { return "smm-crimbo26-actions-" + player + ".txt"; }

// Reject an intervening edit even under the exclusive run lock.
string [string] smmDCLLoadedWire;

// file_to_map pads truncated records and collapses repeated keys. Check
// the entire V1 wire format before interpreting a result or writing a turn.
boolean smmDCLReadActions(string file, SmmDCLVisit [string] rows) {
	clear(rows);
	string wire = file_to_buffer(file).to_string();
	smmDCLLoadedWire[file] = wire;
	if (wire == "") return true;
	boolean [string] seen;
	foreach i, line in split_string(wire, "\\r?\\n") {
		string [int] cells = split_string(line + "!", "\\t");
		if (count(cells) != 40 || cells[0] == "" || (seen contains cells[0])) return false;
		seen[cells[0]] = true;
	}
	return count(seen) > 0 && file_to_map(file, rows) && count(rows) == count(seen);
}

boolean smmDCLResultValid(string kind, string outcome) {
	if (kind == "tower") return outcome == "collected" || outcome == "failed" || outcome == "unknown";
	if (kind == "skip") return outcome == "unknown" || outcome == "confirmed_spent"
		|| outcome == "resistance_short" || outcome == "unsafe";
	if (kind == "failed") return outcome == "failed";
	if (kind == "banish") return outcome == "banished";
	return outcome == "collected" && (kind == "fight" || kind == "freekill" || kind == "vein" || kind == "pile");
}

// No network, settings or clock reads. Never reuse an ambiguous request.
string smmDCLRecoverFrom(string id, SmmDCLVisit a, SmmDCLTurn [string] log) {
	if (a.version != 1 || !create_matcher("^[0-9]{8}:[0-9]+:[0-9]+\\|[1-9][0-9]*$", id).find()
		|| a.pos == "" || a.phase == "" || a.source == "") return "corrupt";
	if (a.state == "intent") return "uncertain";
	if (a.state != "result" && a.state != "complete") return "corrupt";
	string base = substring(id, 0, index_of(id, "|")) + "|" + (a.turnBefore + a.turns) + "|" + a.pos;
	if (!smmDCLResultValid(a.row.kind, a.row.outcome) || a.row.pos != a.pos || a.turns < 0 || a.turnBefore < 0
		|| (a.legacyKey != base && !(a.legacyKey.starts_with(base + "|")
		&& create_matcher("^(?:[2-9]|[1-9][0-9]+)$", substring(a.legacyKey, length(base)+1)).find()))) return "corrupt";
	if (!(log contains a.legacyKey)) return a.state == "result" ? "restore" : "missing";
	if (to_json(log[a.legacyKey]) != to_json(a.row)) return "conflict";
	return a.state == "result" ? "finish" : "ok";
}

// On restart a parseable prefix must never replace a complete backup.
boolean smmDCLHasHistory(string file, SmmDCLTurn [string] log) {
	string backup = file + ".prev.txt";
	SmmDCLTurn [string] prior;
	if (!file_to_map(backup, prior)) return length(file_to_buffer(backup)) == 0;
	foreach key, row in prior if (!(log contains key) || to_json(log[key]) != to_json(row)) return false;
	return true;
}

// Preserve one verified generation for manual reconciliation. Never replay
// the backup automatically: the newer request might have reached the server.
boolean smmDCLBackup(string file) {
	buffer prior = file_to_buffer(file);
	if ((smmDCLLoadedWire contains file) && smmDCLLoadedWire[file] != prior.to_string()) return false;
	if (length(prior) == 0) return true;
	string backup = file + ".prev.txt";
	return buffer_to_file(prior, backup) && file_to_buffer(backup).to_string() == prior.to_string();
}

boolean smmDCLPersistActions(string file, SmmDCLVisit [string] rows, string id) {
	if (!smmDCLBackup(file) || !map_to_file(rows, file)) return false;
	SmmDCLVisit [string] saved;
	return smmDCLReadActions(file, saved) && count(saved) == count(rows) && (saved contains id)
		&& to_json(saved[id]) == to_json(rows[id]);
}

boolean smmDCLPersistTurn(string file, SmmDCLTurn [string] log, string key, SmmDCLTurn row) {
	if ((smmDCLLoadedWire contains file) && smmDCLLoadedWire[file] != file_to_buffer(file).to_string()) return false;
	if (log contains key) return to_json(row) == to_json(log[key]);
	log[key] = row;
	if (!smmDCLBackup(file) || !map_to_file(log, file)) { remove log[key]; return false; }
	smmDCLLoadedWire[file] = file_to_buffer(file).to_string();
	SmmDCLTurn [string] saved;
	return file_to_map(file, saved) && count(saved) == count(log) && (saved contains key)
		&& to_json(saved[key]) == to_json(row);
}

boolean smmDCLCommitResult(string file, string turnFile, SmmDCLVisit [string] actions,
		string id, SmmDCLTurn [string] log) {
	SmmDCLVisit a = actions[id];
	string recovery = smmDCLRecoverFrom(id, a, log);
	if (recovery == "ok") return true;
	if (recovery != "finish" && recovery != "restore") return false;
	if (!smmDCLPersistTurn(turnFile, log, a.legacyKey, a.row)) return false;
	a.state = "complete";
	actions[id] = a;
	if (smmDCLPersistActions(file, actions, id)) return true;
	actions[id].state = "result";
	return false;
}
