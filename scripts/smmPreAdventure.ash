import <smmUtils.ash>
import <smmDailyGate.ash>
string __smmPreAdventure_version = "0.1";



void main() {
	smmDRequireActiveDay();
	preAdventureChecks();
	// KoLmafia sets nextAdventure for a zone and clears it before item fights.
	if (get_property("smm.daily.active") != "" || get_property("smm.nativeAdventurePrep") != "") smmDCombatPrepare(get_property("nextAdventure").to_location());
}



