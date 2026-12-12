import <smmUtils.ash>
import <smmDailyGate.ash>
string __smmPreAdventure_version = "0.1";



void main() {
	smmDRequireActiveDay();
	preAdventureChecks();
	// KoLmafia sets nextAdventure for a zone and clears it before item fights.
	// This hook is also the entry point for plain native adventures after manual outfit setup.
	smmDCombatPrepare(get_property("nextAdventure").to_location());
}



