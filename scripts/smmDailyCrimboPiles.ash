// Crimbo 2026: the shared gem pile list (#411).
//
// https://crimbo26.lib.co.nz/piles.json (a volunteer's site) names the exact
// resistance each gem pile in the Endless Hell Labyrinth needs:
//   {"piles":[{"x":-637,"y":-603,"element":"sleaze","resist":48}, ...]}
// A pile pays twice that many gems: all 1,671 listed piles Tquilla had
// collected by 22 Dec 2026 paid exactly 2 x resist. The distance estimate in
// smmDailyCrimboLabyrinth.ash was up to 24 resistance off; it now serves only
// piles the list does not have.
//
// The site is asked at most once a game day (smmExternalVisit: spaced, never
// retried). The list is kept in data/smm-crimbo26-piles.txt, and the kept copy
// serves when the site is down or answers with something else.

import <smmUtils.ash>
import <smmDailyCore.ash>
import <smmExternal.ash>

string kSmmDCPUrl = "https://crimbo26.lib.co.nz/piles.json";
string kSmmDCPFile = "smm-crimbo26-piles.txt";    // X,Y <tab> resistance
string kSmmDCPDayKey = "_smm.crimbo.pileListDay"; // the game day the site was last asked
string kSmmDCPLastKey = "_smm.crimbo.pileListLast"; // request spacing

int [string] smmDCPList; // position -> the resistance the pile needs
boolean smmDCPLoaded;    // tests fill smmDCPList and set this

// The list in a reply; an entry without whole-number x, y and resist is left out.
int [string] smmDCPParse(string json) {
	int [string] out;
	matcher entry = create_matcher("\\{[^{}]*\\}", json);
	while (entry.find()) {
		string one = entry.group(0);
		matcher x = create_matcher("\"x\"\\s*:\\s*(-?[0-9]{1,4})\\s*[,}]", one);
		matcher y = create_matcher("\"y\"\\s*:\\s*(-?[0-9]{1,4})\\s*[,}]", one);
		matcher resist = create_matcher("\"resist\"\\s*:\\s*([0-9]{1,3})\\s*[,}]", one);
		if (!x.find() || !y.find() || !resist.find()) continue;
		int need = resist.group(1).to_int();
		if (need > 0) out[x.group(1).to_int() + "," + y.group(1).to_int()] = need;
	}
	return out;
}

// Whether a new list may replace the kept one: a reply cut short may not.
boolean smmDCPAccept(int fresh, int kept) {
	return fresh > 0 && fresh * 10 >= kept * 9;
}

void smmDCPLoad() {
	if (smmDCPLoaded) return;
	smmDCPLoaded = true;
	if (!smmDTestMode) file_to_map(kSmmDCPFile, smmDCPList);
}

// Asks the site for today's list, once a game day whatever it answers.
void smmDCPRefresh() {
	string day = smmGameDate();
	if (smmDTestMode || smmDGet(kSmmDCPDayKey) == day) return;
	smmDSet(kSmmDCPDayKey, day);
	smmDCPLoad();
	int [string] fresh = smmDCPParse(smmExternalVisit(kSmmDCPUrl, kSmmDCPLastKey));
	if (!smmDCPAccept(count(fresh), count(smmDCPList))) {
		smmDLog("crimbo.labyrinth", "NOTE", "the shared pile list did not load (" + count(fresh) + " piles in the reply): "
			+ (count(smmDCPList) > 0 ? "using the kept list of " + count(smmDCPList) : "estimating piles from their distance"));
		return;
	}
	smmDCPList = fresh;
	if (!map_to_file(smmDCPList, kSmmDCPFile))
		smmDLog("crimbo.labyrinth", "NOTE", "could not write data/" + kSmmDCPFile);
	smmDLog("crimbo.labyrinth", "NOTE", "shared pile list: " + count(smmDCPList) + " piles");
}

// The resistance the pile at pos needs, 0 when the list does not have it.
int smmDCPNeed(string pos) {
	smmDCPLoad();
	return (smmDCPList contains pos) ? smmDCPList[pos] : 0;
}
