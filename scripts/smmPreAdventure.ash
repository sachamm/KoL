import <smmUtils.ash>
import <smmDailyGate.ash>
import <smmChoir.ash>
string __smmPreAdventure_version = "0.1";



void main() {
	smmDRequireActiveDay();
	// Hell's Bell Choir with its demon bells on (#647): nothing adventures but the armed block
	string choir = smmChoirAdventureProblem(get_property("nextAdventure").to_location());
	if (choir != "") abort(choir);
	preAdventureChecks();
	// KoLmafia sets nextAdventure for a zone and clears it before item fights.
	// This hook is also the entry point for plain native adventures after manual outfit setup.
	location loc = get_property("nextAdventure").to_location();
	if (get_property("smm.nativeItemFoe") != "")
		smmDPrepareMonster(get_property("smm.nativeItemFoe").to_int().to_monster(), get_property("smm.nativeItemMP").to_int());
	else smmDCombatPrepare(loc);
	// For the Asdon payment check (#612, tools/asdon-payment-check.cjs): the
	// bonus the next tourist pays at. garbo clears this hook, so its fights have none.
	if (loc == $location[Barf Mountain])
		logprint("smmAsdon bonus " + meat_drop_modifier() + " observantly " + have_effect($effect[Driving Observantly]));
}



