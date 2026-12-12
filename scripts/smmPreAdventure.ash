import <smmUtils.ash>
import <smmDailyGate.ash>
string __smmPreAdventure_version = "0.1";



void main() {
	smmDRequireActiveDay();
	preAdventureChecks();
	// KoLmafia sets nextAdventure for a zone and clears it before item fights.
	// This hook is also the entry point for plain native adventures after manual outfit setup.
	location loc = get_property("nextAdventure").to_location();
	if (loc == $location[none] && get_property("smm.nativeItemFoe") != "")
		smmDPrepareMonster(get_property("smm.nativeItemFoe").to_int().to_monster(), get_property("smm.nativeItemMP").to_int());
	else smmDCombatPrepare(loc);
}



