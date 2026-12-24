// An armed spike or Avalanche needs a fight, so its carrier must not be
// redirected to a noncombat (#562). The harness extracts the actual production
// realAdvLocation into this import.
import <smmRedirectCastUnderTest.ash>

int checks;
int failures;
location rift = $location[Shadow Rift (The 8-Bit Realm)];
location sot = $location[A Mob of Zeppelin Protesters];

// The state of 2026-12-22, line 61859: a Sot's parcel waiting and a cleaver encounter due.
void fresh(string armedKey) {
	clear(fixturePrefs);
	fixturePrefs["_sotParcelReturned"] = "false";
	fixturePrefs["_sotParcelLocation"] = sot.to_string();
	fixturePrefs["_juneCleaverFightsLeft"] = "0";
	fixturePrefs[kSpikolodonNextCombatKey] = "false";
	fixturePrefs[kAvalancheNextCombatKey] = "false";
	if (armedKey != "") fixturePrefs[armedKey] = "true";
	fixtureLucky = false; fixtureRonin = false; fixtureGoblin = false; fixtureVote = false; fixturePervert = 0;
	fixtureDressed = $location[none]; fixtureSelector = "";
}

void goes(location want, string why) {
	checks += 2;
	location planned = realAdvLocation(rift, false);
	if (planned != want || fixtureDressed != $location[none]) { failures += 1; print("FAIL: " + why + " (planned): got " + planned); }
	location actual = realAdvLocation(rift, true);
	if (actual != want || fixtureDressed != (want == rift ? $location[none] : want)) { failures += 1; print("FAIL: " + why + ": got " + actual + ", dressed for " + fixtureDressed); }
}

void main() {
	// nothing armed: every redirect as before
	fresh(""); goes(sot, "a due cleaver encounter goes to the Sot's zone");
	fresh(""); fixturePrefs["_juneCleaverFightsLeft"] = "3"; goes(rift, "no redirect before the cleaver is due");
	fresh(""); fixturePrefs["_sotParcelReturned"] = "true"; goes(rift, "no redirect once the parcel is returned");
	fresh(""); fixtureLucky = true; goes($location[The Oasis], "Lucky! goes to its best zone, before the cleaver");
	fresh(""); fixtureGoblin = true; goes(sot, "the cleaver still comes before a sausage goblin");
	fresh(""); fixtureRonin = true; goes(rift, "no redirect in ronin");
	fresh(""); fixturePrefs[kForcedNcPendingKey] = "spikolodon"; fixturePrefs["noncombatForcers"] = "spikolodon";
	goes(rift, "no redirect while a forced noncombat is pending");

	foreach key in $strings[_smm.kSpikolodonNextCombat, _smm.kAvalancheNextCombat] {
		fresh(key); goes(rift, key + ": the carrier is not redirected to the Sot's zone");
		fresh(key); fixtureLucky = true; goes(rift, key + ": nor to a Lucky! adventure");
		fresh(key); fixtureLucky = true; fixtureGoblin = true; goes(rift, key + ": a wanderer zone cannot spend Lucky! either");
		// real fights carry the cast (sausage goblins on 2026-12-19, 22 and 23)
		fresh(key); fixtureGoblin = true; goes($location[Noob Cave], key + ": a sausage goblin still carries the cast");
		fresh(key); fixtureVote = true; fixturePrefs["_voteMonster"] = "angry ghost"; goes($location[Noob Cave], key + ": so does a vote monster");
		fresh(key); fixturePrefs["cursedMagnifyingGlassCount"] = "13"; fixturePrefs["_voidFreeFights"] = "0"; goes($location[Noob Cave], key + ": so does a void monster");
		fresh(key); fixturePervert = 19; goes($location[The Smut Orc Logging Camp], key + ": so does the smut orc pervert");
		// cast done: the encounter that was held is taken on the next turn
		fresh(key); goes(rift, key + ": held while armed");
		fixturePrefs[key] = "false"; goes(sot, key + ": taken once the cast is done");
	}
	if (failures == 0) print("PASS smmRedirectCastTest: " + checks + " checks");
	else print("FAILED smmRedirectCastTest: " + failures + " of " + checks);
}
