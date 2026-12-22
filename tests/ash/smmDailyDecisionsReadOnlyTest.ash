// 'smmdaily decisions' is read-only (#401 P3). Every preference is snapshotted
// before and after the real command; tests/smmdaily-tests.sh runs this alone
// in its own KoLmafia and then lists every file written after the marker this
// writes (data/zz_decisions_ro_marker.txt). Logged out: no game action.

string [string] smmRoSnapshot() {
	string [string] snap;
	foreach name in get_all_properties("", true) snap["global " + name] = get_property(name, true);
	foreach name in get_all_properties("", false) snap["user " + name] = get_property(name, false);
	return snap;
}

void main() {
	string [string] before = smmRoSnapshot();
	string [int] marker;
	marker[0] = "decisions read-only marker";
	if (!map_to_file(marker, "zz_decisions_ro_marker.txt")) abort("could not write the marker file");
	wait(1); // a later write has a later modification time than the marker
	boolean ran = cli_execute("smmdaily decisions");
	string [string] after = smmRoSnapshot();
	int changed = 0;
	foreach name, value in before {
		if (!(after contains name)) { changed += 1; print("CHANGED: " + name + " was removed", "red"); }
		else if (after[name] != value) { changed += 1; print("CHANGED: " + name, "red"); }
	}
	foreach name in after if (!(before contains name)) { changed += 1; print("CHANGED: " + name + " was added", "red"); }
	if (ran && changed == 0) print("PASS smmDailyDecisionsReadOnlyTest: " + count(before) + " preferences unchanged");
	else print("FAILED smmDailyDecisionsReadOnlyTest: command " + (ran ? "ran" : "failed") + ", " + changed + " preferences changed", "red");
}
