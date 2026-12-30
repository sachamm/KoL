// Offline test for the familiar side of dressup()'s outfit cache (scripts/smmAutomation.ash).
// Run by tests/smmdaily-tests.sh in a logged-out KoLmafia.
import <smmAutomation.ash>

int checks = 0;
int failed = 0;

void expect(string what, string got, string want) {
	checks++;
	if (got != want) {
		failed++;
		print("FAIL " + what + ": Expected " + want + ", got " + got, "red");
	}
}

void main() {
 expect("logged-out Lucky planning cannot request access or prices",smmLuckyDestination($location[Noob Cave]).to_string(),"none");
	boolean [location] accessible;
	accessible[$location[The Oasis]]=true; accessible[$location[Noob Cave]]=true;
	expect("the ordinary fallback can farm Oasis drops",smmRedirectFallback($location[none],accessible).to_string(),"The Oasis");
	accessible[$location[The Dire Warren]]=true;
	expect("a reachable configured all-combat zone takes priority",smmRedirectFallback($location[The Dire Warren],accessible).to_string(),"The Dire Warren");
	accessible[$location[The Dire Warren]]=false;
	expect("a locked configured zone is skipped",smmRedirectFallback($location[The Dire Warren],accessible).to_string(),"The Oasis");
	accessible[$location[The Smut Orc Logging Camp]]=true;
	expect("a fallback cannot overwrite a Smut Orc noncombat",smmRedirectFallback($location[The Smut Orc Logging Camp],accessible).to_string(),"The Oasis");
	accessible[$location[The Briny Deeps]]=true;
	expect("fallback selection does not demand underwater preparation",smmRedirectFallback($location[The Briny Deeps],accessible).to_string(),"The Oasis");
	accessible[$location[The Oasis]]=false;
	expect("a locked desert falls back to Noob Cave",smmRedirectFallback($location[none],accessible).to_string(),"Noob Cave");
	accessible[$location[Noob Cave]]=false;
	expect("no reachable carrier returns none for the caller to refuse",smmRedirectFallback($location[none],accessible).to_string(),"none");
	expect("a redirected unrelated foe does not require the blur drop cap",smmTargetDropReady($monster[fluffy bunny],$monster[blur],0,234).to_string(),"true");
	expect("the actual blur cannot fight below its requested cap",smmTargetDropReady($monster[blur],$monster[blur],233,234).to_string(),"false");
	expect("the exact drop-cap boundary passes",smmTargetDropReady($monster[blur],$monster[blur],234,234).to_string(),"true");
	expect("a shard and one pair of gas cans can play the orrery",shadowOrreryStocked(1,2).to_string(),"true");
	expect("a shard and one gas can cannot",shadowOrreryStocked(1,1).to_string(),"false");
	expect("gas cans without a shard are not enough",shadowOrreryStocked(0,10).to_string(),"false");
	expect("no forced noncombat, no orrery",shadowOrreryMayCome(false,"entity","shadow orrery").to_string(),"false");
	expect("an orrery entity quest with a forced noncombat",shadowOrreryMayCome(true,"entity","shadow orrery").to_string(),"true");
	expect("another entity cannot be the orrery",shadowOrreryMayCome(true,"entity","shadow scythe").to_string(),"false");
	expect("an artifact quest brings no boss",shadowOrreryMayCome(true,"artifact","").to_string(),"false");
	expect("an entity quest with no target yet is treated as possible",shadowOrreryMayCome(true,"entity","").to_string(),"true");
	expect("no Rufus quest, no boss",shadowOrreryMayCome(true,"","").to_string(),"false");
	expect("a pending forced noncombat is due",shadowRiftNoncombatDue(true,"5").to_string(),"true");
	expect("the natural noncombat at 0 is due",shadowRiftNoncombatDue(false,"0").to_string(),"true");
	expect("the natural noncombat counting down is not due",shadowRiftNoncombatDue(false,"3").to_string(),"false");
	expect("an unset counter is not due",shadowRiftNoncombatDue(false,"").to_string(),"false");
	expect("the target match ignores case",shadowOrreryMayCome(true,"entity","Shadow Orrery").to_string(),"true");
	expect("an items quest brings no boss",shadowOrreryMayCome(true,"items","").to_string(),"false");
	expect("existing callers have no invented drop requirement",smmTargetDropReady($monster[blur],$monster[none],0,234).to_string(),"true");
	expect("a disabled drop threshold preserves ordinary targeting",smmTargetDropReady($monster[blur],$monster[blur],0,0).to_string(),"true");
	expect("no familiar has no default equipment",smmNamedFamiliarEquipment($familiar[none]).to_string(),"none");
	expect("a missing familiar cannot trigger equipment acquisition",smmNamedFamiliarEquipment($familiar[Patriotic Eagle]).to_string(),"none");
	int [item] ppGear;
	expect("absent pickpocket gear is never requested",maxStringForPickpocketGear("item",ppGear),"item");
	ppGear[$item[mime army infiltration glove]]=1; ppGear[$item[tiny black hole]]=1;
	expect("glove preserves the off-hand when ordinary item farming",maxStringForPickpocketGear("item",ppGear),"item, equip mime army infiltration glove");
	expect("noncombat outfits can preserve their accessory slots",maxStringForPickpocketGear("-combat",ppGear),"-combat, equip tiny black hole");
	expect("occupied hands can use an eligible glove",maxStringForPickpocketGear("-combat, equip 25-meat staff",ppGear),"-combat, equip 25-meat staff, equip mime army infiltration glove");
	expect("two-handed weapons prevent an incompatible black hole",maxStringForPickpocketGear("-combat, equip 25-meat staff, -equip mime army infiltration glove",ppGear),"-combat, equip 25-meat staff, -equip mime army infiltration glove");
	expect("pickpocket gear respects explicit exclusions",maxStringForPickpocketGear("-equip mime army infiltration glove, -equip tiny black hole",ppGear),"-equip mime army infiltration glove, -equip tiny black hole");
	boolean [string] used;
	expect("an unused cane reward remains eligible",smmCandyCaneRewardAvailable($location[Madness Bakery],used).to_string(),"true");
	used["_candyCaneSwordMadnessBakery"]=true;
	expect("a collected daily cane reward no longer occupies the weapon slot",smmCandyCaneRewardAvailable($location[Madness Bakery],used).to_string(),"false");
	expect("a different cane reward is independent",smmCandyCaneRewardAvailable($location[The Haunted Library],used).to_string(),"true");
	used["candyCaneSwordDailyDungeon"]=true;
	expect("the once-per-ascension dungeon cane use also exhausts its opportunity",smmCandyCaneRewardAvailable($location[The Daily Dungeon],used).to_string(),"false");
	boolean [string] access;
	expect("unopened day passes do not imply airport currency access",smmAirportCurrencyAvailable(access).to_string(),"false");
	access["_sleazeAirportToday"]=true;
	expect("a used day pass enables the ring's airport currencies",smmAirportCurrencyAvailable(access).to_string(),"true");
	clear(access); access["stenchAirportAlways"]=true;
	expect("permanent airport access also enables currency drops",smmAirportCurrencyAvailable(access).to_string(),"true");
	expect("required gear is appended to a compatible outfit",smmRequireLocationGear($location[Inside the Palindome],"meat",$item[Talisman o' Namsilat]),"meat, equip Talisman o' Namsilat");
	expect("already requested mandatory gear is not duplicated",smmRequireLocationGear($location[Inside the Palindome],"equip Talisman o' Namsilat",$item[Talisman o' Namsilat]),"equip Talisman o' Namsilat");
	expect("an excluded required item conflicts",canEquipWithMaxString("-equip Talisman o' Namsilat",$item[Talisman o' Namsilat]).to_string(),"false");
	expect("a filled required hat slot conflicts",canEquipWithMaxString("equip seal-skull helmet",$item[aerated diving helmet]).to_string(),"false");
	expect("a one-handed required weapon can share hands",canEquipWithMaxString("equip industrial fire extinguisher",$item[seal-clubbing club]).to_string(),"true");
	expect("a two-handed weapon needs both hands",canEquipWithMaxString("equip industrial fire extinguisher",$item[25-meat staff]).to_string(),"false");
	// Baseball Diamond is an off-hand (#767). The first string is what stopped the 2026-12-28 run.
	string glass="mainstat, equip cursed magnifying glass, equip June cleaver";
	string cleaver="mainstat, equip June cleaver";
	string staff="mainstat, equip 25-meat staff";
	location oasis=$location[The Oasis];
	item diamond=$item[Baseball Diamond];
	expect("the magnifying glass and a cleaver leave no hand for the Diamond",canEquipWithMaxString(glass,diamond).to_string(),"false");
	expect("so dressup does not ask for it",smmBaseballMaxString(glass,"mainstat",oasis,true,0,0,1,false,true,false),glass);
	expect("a worn Diamond is excluded instead",smmBaseballMaxString(glass,"mainstat",oasis,true,0,0,1,true,true,false),glass+", -equip Baseball Diamond");
	expect("a one-handed weapon leaves the off-hand to the Diamond",smmBaseballMaxString(cleaver,"mainstat",oasis,true,0,0,1,false,true,false),cleaver+", equip Baseball Diamond");
	expect("the Diamond then fills the off-hand for later tweaks",wantsToEquip(cleaver+", equip Baseball Diamond",$slot[off-hand]).to_string(),"true");
	string rings="mainstat, equip mafia thumb ring, equip lucky gold ring, equip Everfull Dart Holster";
	expect("three accessories do not block it",smmBaseballMaxString(rings,"mainstat",oasis,true,0,0,1,false,true,false),rings+", equip Baseball Diamond");
	expect("a two-handed weapon refuses it",smmBaseballMaxString(staff,"mainstat",oasis,true,0,0,1,false,true,false),staff);
	string dual=cleaver+", equip seal-clubbing club";
	expect("two one-handed weapons refuse it",smmBaseballMaxString(dual,"mainstat",oasis,true,0,0,1,false,true,false),dual);
	expect("disabled recruitment never asks for it",smmBaseballMaxString(cleaver,"mainstat",oasis,false,0,0,1,false,true,true),cleaver);
	expect("nor excludes it",smmBaseballMaxString(cleaver,"mainstat",oasis,false,9,0,1,true,true,true),cleaver);
	expect("a full roster keeps it off until the innings are played",smmBaseballMaxString(cleaver,"mainstat",oasis,true,9,0,1,false,true,true),cleaver+", -equip Baseball Diamond");
	expect("reserved late slots keep it off for ordinary fights",smmBaseballMaxString(cleaver,"mainstat",oasis,true,5,0,1,false,true,false),cleaver+", -equip Baseball Diamond");
	expect("a priority target may take a late slot",smmBaseballMaxString(cleaver,"mainstat",oasis,true,5,0,1,false,true,true),cleaver+", equip Baseball Diamond");
	expect("three innings played stop recruiting",smmBaseballMaxString(cleaver,"mainstat",oasis,true,0,3,1,false,true,true),cleaver);
	expect("a Diamond in the codpiece is not asked for",smmBaseballMaxString(cleaver,"mainstat",oasis,true,0,0,0,false,true,true),cleaver);
	expect("a caller's exclusion stands",smmBaseballMaxString(cleaver+", -equip Baseball Diamond","mainstat",oasis,true,0,0,1,false,true,true),cleaver+", -equip Baseball Diamond");
	expect("a caller's request is not repeated",smmBaseballMaxString(cleaver+", equip Baseball Diamond","mainstat",oasis,true,0,0,1,false,true,true),cleaver+", equip Baseball Diamond");
	expect("unrelated On the Trail does not suppress the requested tracker",smmShouldTrackTarget($monster[blur],$monster[plaid ghost],true,1).to_string(),"true");
	expect("the desired olfaction releases the tracker",smmShouldTrackTarget($monster[blur],$monster[blur],true,4).to_string(),"false");
	expect("other sufficient tracking releases the tracker",smmShouldTrackTarget($monster[blur],$monster[none],false,4).to_string(),"false");
	expect("an unknown target never selects a speculative tracker",smmShouldTrackTarget($monster[none],$monster[none],false,0).to_string(),"false");
	expect("no requested targeting skill adds no macro command",smmTargetSkillScript($skill[none]),"");
	expect("a targeting skill becomes a cast command",smmTargetSkillScript($skill[Use the Force]),"skill Use the Force;");
	expect("target scripts accept numeric saber IDs",smmTargetScriptUsesSkill("skill "+to_int($skill[Use the Force])+";",$skill[Use the Force]).to_string(),"true");
	expect("a hasskill condition is not a cast",smmTargetScriptUsesSkill("if hasskill Use the Force;attack;endif;",$skill[Use the Force]).to_string(),"false");
	expect("targeting scripts budget all listed skill casts",smmTargetScriptMPCost("pickpocket;skill Saucestorm;skill Saucegeyser;").to_string(),(mp_cost($skill[Saucestorm])+mp_cost($skill[Saucegeyser])).to_string());
	expect("a named skill in an abort message is not a cast",smmTargetScriptUsesSkill("abort Use the Force;",$skill[Use the Force]).to_string(),"false");
	expect("existing Thingfinder turns plus two casts",smmBuffReachableDuration(100,50,2,20).to_string(),"90");
	expect("existing Synthesis plus one spleen",smmBuffReachableDuration(60,40,1,30).to_string(),"60");
	expect("existing Frosty plus one wish",smmBuffReachableDuration(80,40,1,30).to_string(),"70");
	expect("no casts do not erase existing duration",smmBuffReachableDuration(100,40,0,20).to_string(),"40");
	expect("enough active duration never asks for more",smmBuffReachableDuration(30,40,5,20).to_string(),"30");
	expect("negative available resources grant no extra buff",smmBuffReachableDuration(100,40,-1,20).to_string(),"40");
	string [int] latte=smmLatteIngredients(" INK, carrot,ink, ,not-a-latte ","cajun");
	expect("latte preferences preserve order and deduplicate",count(latte)+":"+latte[0]+":"+latte[1],"2:ink:carrot");
	expect("latte preference empty uses defaults",smmLatteIngredients("","carrot,cajun")[1],"cajun");
	expect("latte preference none disables list",count(smmLatteIngredients("none","carrot")).to_string(),"0");
	expect("empty extra latte list stays empty",count(smmLatteIngredients("","")).to_string(),"0");
	familiar bat = $familiar[cookbookbat];
	familiar jill = $familiar[Jill-of-All-Trades];

	// the "default" selector gives one max string for many familiars
	expect("same familiar as cached", dressupCacheFamiliarAction("mainstat, equip tiny stillsuit", bat, bat), kDressupCacheRestoreFamiliar);
	expect("default choice moved on since the cache", dressupCacheFamiliarAction("mainstat, equip tiny stillsuit", bat, jill), kDressupCacheStale);
	expect("selector none, cached none", dressupCacheFamiliarAction("mainstat", $familiar[none], $familiar[none]), kDressupCacheRestoreFamiliar);
	expect("selector none, cached with a familiar", dressupCacheFamiliarAction("mainstat", bat, $familiar[none]), kDressupCacheStale);

	// an empty selector, or the caller's own -familiar: whatever is out stays out
	expect("-familiar, another familiar out", dressupCacheFamiliarAction("mainstat, -familiar", bat, jill), kDressupCacheLeaveFamiliar);
	expect("-familiar, same familiar out", dressupCacheFamiliarAction("mainstat, -familiar", bat, bat), kDressupCacheLeaveFamiliar);

	// the maximizer chose the familiar, so its choice comes back with the outfit
	expect("switch, another familiar out", dressupCacheFamiliarAction("-combat, switch Disgeist", $familiar[Disgeist], bat), kDressupCacheRestoreFamiliar);

	// CyberRealm: every +RAM item we own, but not over what the max string already wants
	int [item] ram;
	ram[$item[cybervisor]] = 1;
	ram[$item[datastick]] = 2;
	expect("ram gear, empty max string", maxStringForCyberRealmGear("", ram), "equip cybervisor, equip datastick");
	expect("ram gear, after the selector", maxStringForCyberRealmGear("meat", ram), "meat, equip cybervisor, equip datastick");
	expect("ram gear, hat already chosen", maxStringForCyberRealmGear("meat, equip Dolph Bossin's Crimbo hat", ram), "meat, equip Dolph Bossin's Crimbo hat, equip datastick");
	expect("ram gear, -equip respected", maxStringForCyberRealmGear("meat, -equip datastick", ram), "meat, -equip datastick, equip cybervisor");
	expect("ram gear, accessories full", maxStringForCyberRealmGear("equip mafia thumb ring, equip Lil' Doctor&trade; bag, equip Everfull Dart Holster", ram),
		"equip mafia thumb ring, equip Lil' Doctor&trade; bag, equip Everfull Dart Holster, equip cybervisor");
	// the skill gear: one weapon, first in Sacha's order, and the malware injector in the off-hand
	ram[$item[geofencing rapier]] = 1;
	ram[$item[brute force hammer]] = 1;
	ram[$item[malware injector]] = 1;
	expect("skill gear", maxStringForCyberRealmGear("meat", ram), "meat, equip cybervisor, equip datastick, equip brute force hammer, equip malware injector");
	ram[$item[encrypted shuriken]] = 1;
	expect("skill gear, shuriken first", maxStringForCyberRealmGear("meat", ram), "meat, equip cybervisor, equip datastick, equip encrypted shuriken, equip malware injector");
	expect("skill gear, weapon already chosen", maxStringForCyberRealmGear("meat, equip June cleaver", ram), "meat, equip June cleaver, equip cybervisor, equip datastick, equip malware injector");
	int [item] none;
	expect("ram gear, none owned", maxStringForCyberRealmGear("meat", none), "meat");
	expect("cyberzone owns nothing logged out", maxStringForLocation($location[Cyberzone 2], "meat"), "meat");
	expect("ram scan finds nothing logged out", count(ownedCyberRealmGear()).to_string(), "0");

	expect("worn breathing gear alone is required in the underwater outfit",smmSeaNeedsBreathingGear(0,"-combat").to_string(),"true");
	expect("a breathing effect keeps the maximizer free",smmSeaNeedsBreathingGear(12,"-combat").to_string(),"false");
	expect("a Mer-kin outfit's mask breathes",smmSeaNeedsBreathingGear(0,"item, outfit Mer-kin Scholar's Vestments").to_string(),"false");
	boolean [item] noneSet;
	boolean [item] mask = {$item[crappy Mer-kin mask]: true};
	boolean [item] tankAndMask = {$item[old SCUBA tank]: true, $item[crappy Mer-kin mask]: true};
	boolean [item] elfTank = {$item[Elf Guard SCUBA tank]: true};
	expect("a worn Mer-kin mask is kept rather than aborting",smmSeaBreathingGear(mask,mask,tankAndMask,false).to_string(),"crappy Mer-kin mask");
	expect("worn gear wins over owned gear higher on the list",smmSeaBreathingGear(mask,tankAndMask,tankAndMask,false).to_string(),"crappy Mer-kin mask");
	expect("an owned Elf Guard SCUBA tank is accepted",smmSeaBreathingGear(noneSet,elfTank,elfTank,false).to_string(),"Elf Guard SCUBA tank");
	expect("gear that does not fit the outfit is skipped",smmSeaBreathingGear(noneSet,tankAndMask,mask,false).to_string(),"crappy Mer-kin mask");
	expect("no owned breathing gear gives none",smmSeaBreathingGear(noneSet,noneSet,tankAndMask,false).to_string(),"none");
	boolean [item] crown = {$item[The Crown of Ed the Undying]: true};
	expect("a worn fish-mode Crown of Ed is kept as the only breathing item",smmSeaBreathingGear(crown,crown,crown,true).to_string(),"The Crown of Ed the Undying");
	expect("a Crown of Ed in another mode does not count",smmSeaBreathingGear(crown,crown,crown,false).to_string(),"none");
	expect("a fish-mode Crown that conflicts with the outfit is not required",smmSeaBreathingGear(crown,crown,noneSet,true).to_string(),"none");
	expect("other worn gear still comes before an owned fish-mode Crown",smmSeaBreathingGear(mask,crown,tankAndMask,true).to_string(),"crappy Mer-kin mask");
	// Free vote redirect & dressup exclude Everfull Dart Holster while _voteFreeFights < 3 (#271)
	string freeVoteRedirect0 = smmVoteRedirectMaxString("", 0);
	expect("first free vote redirect equips I Voted sticker", wantsToEquip(freeVoteRedirect0, $item[&quot;I Voted!&quot; sticker]).to_string(), "true");
	expect("first free vote redirect excludes Everfull Dart Holster", wantsToNotEquip(freeVoteRedirect0, $item[Everfull Dart Holster]).to_string(), "true");
	expect("first free vote redirect excludes mafia thumb ring", wantsToNotEquip(freeVoteRedirect0, $item[mafia thumb ring]).to_string(), "true");
	string freeVoteRedirect2 = smmVoteRedirectMaxString("-equip makeshift garbage shirt", 2);
	expect("third free vote redirect (_voteFreeFights == 2) excludes Everfull Dart Holster", wantsToNotEquip(freeVoteRedirect2, $item[Everfull Dart Holster]).to_string(), "true");
	expect("third free vote redirect preserves base exclusions", wantsToNotEquip(freeVoteRedirect2, $item[makeshift garbage shirt]).to_string(), "true");
	string paidVoteRedirect3 = smmVoteRedirectMaxString("", 3);
	expect("paid vote redirect (_voteFreeFights == 3) still equips I Voted sticker", wantsToEquip(paidVoteRedirect3, $item[&quot;I Voted!&quot; sticker]).to_string(), "true");
	expect("paid vote redirect (_voteFreeFights == 3) allows Everfull Dart Holster", wantsToNotEquip(paidVoteRedirect3, $item[Everfull Dart Holster]).to_string(), "false");
	string freeVoteNoDup = smmVoteRedirectMaxString("-equip Everfull Dart Holster", 1);
	expect("already-excluded holster is not duplicated in free vote redirect", count(split_string(freeVoteNoDup, "-equip Everfull Dart Holster")).to_string(), "2");
	string freeVoteExplicit = smmVoteRedirectMaxString("equip Everfull Dart Holster", 0);
	expect("explicit caller holster request is respected", wantsToNotEquip(freeVoteExplicit, $item[Everfull Dart Holster]).to_string(), "false");
	string directFreeVote = smmFreeVoteExcludeGear("equip \"i voted!\" sticker", 0);
	expect("direct free vote dressup excludes mafia thumb ring", wantsToNotEquip(directFreeVote, $item[mafia thumb ring]).to_string(), "true");
	expect("direct free vote dressup excludes Everfull Dart Holster", wantsToNotEquip(directFreeVote, $item[Everfull Dart Holster]).to_string(), "true");
	expect("direct free vote dressup excludes bat wings", wantsToNotEquip(directFreeVote, $item[bat wings]).to_string(), "true");
	expect("direct paid vote dressup (_voteFreeFights == 3) keeps maxString unchanged", smmFreeVoteExcludeGear("equip \"i voted!\" sticker", 3), "equip \"i voted!\" sticker");
	expect("free vote redirect excludes bat wings", wantsToNotEquip(freeVoteRedirect0, $item[bat wings]).to_string(), "true");
	expect("paid vote redirect (_voteFreeFights == 3) allows bat wings", wantsToNotEquip(paidVoteRedirect3, $item[bat wings]).to_string(), "false");
	string freeVoteBatExplicit = smmVoteRedirectMaxString("equip bat wings", 0);
	expect("explicit caller bat wings request is respected in free vote redirect", wantsToNotEquip(freeVoteBatExplicit, $item[bat wings]).to_string(), "false");
	string freeVoteBatNoDup = smmVoteRedirectMaxString("-equip bat wings", 1);
	expect("already-excluded bat wings is not duplicated in free vote redirect", count(split_string(freeVoteBatNoDup, "-equip bat wings")).to_string(), "2");
	// Bat Wings free flaps (#725): 1 / (2 + used) for 0..4, 0 thereafter
	expect("bat wings flap chance at 0 used is 0.5", to_string(smmBatWingsFlapChance(0), "%.4f"), "0.5000");
	expect("bat wings flap chance at 1 used is 1/3", to_string(smmBatWingsFlapChance(1), "%.4f"), "0.3333");
	expect("bat wings flap chance at 4 used is 1/6", to_string(smmBatWingsFlapChance(4), "%.4f"), "0.1667");
	expect("bat wings flap chance at 5 used is 0", to_string(smmBatWingsFlapChance(5), "%.4f"), "0.0000");
	expect("bat wings flap chance at negative used is 0", to_string(smmBatWingsFlapChance(-1), "%.4f"), "0.0000");
	expect("bat wings equipped on eligible paid fight when < 5 flaps used", smmShouldEquipBatWings("item", false, true, true, 0).to_string(), "true");
	expect("bat wings equipped through 4th flap", smmShouldEquipBatWings("meat", false, true, true, 4).to_string(), "true");
	expect("bat wings skipped once all 5 flaps are used", smmShouldEquipBatWings("item", false, true, true, 5).to_string(), "false");
	expect("bat wings skipped in ronin", smmShouldEquipBatWings("item", true, true, true, 0).to_string(), "false");
	expect("bat wings skipped when unowned", smmShouldEquipBatWings("item", false, false, true, 0).to_string(), "false");
	expect("bat wings skipped when unequippable", smmShouldEquipBatWings("item", false, true, false, 0).to_string(), "false");
	expect("bat wings respects occupied back slot (vampyric cloake)", smmShouldEquipBatWings("item, equip vampyric cloake", false, true, true, 0).to_string(), "false");
	expect("bat wings respects underwater SCUBA back slot", smmShouldEquipBatWings("item, equip old SCUBA tank", false, true, true, 0).to_string(), "false");
	expect("bat wings respects explicit -equip bat wings", smmShouldEquipBatWings("item, -equip bat wings", false, true, true, 0).to_string(), "false");
	expect("bat wings skipped when clownosity is requested", smmShouldEquipBatWings("4 clownosity, -50 combat", false, true, true, 0).to_string(), "false");
	// Optional steps must not stop the day (#446).
	expect("a due vote monster with a sticker is dressed for",smmVoteMonsterDue(12,1,false,1).to_string(),"true");
	expect("no sticker (no vote today) means no vote-monster outfit",smmVoteMonsterDue(12,1,false,0).to_string(),"false");
	expect("a vote monster already fought this turn is not due",smmVoteMonsterDue(12,12,false,1).to_string(),"false");
	expect("an off-cycle turn has no vote monster",smmVoteMonsterDue(13,1,false,1).to_string(),"false");
	expect("ronin still has no vote-monster outfit",smmVoteMonsterDue(12,1,true,1).to_string(),"false");
	expect("logged out, the unowned sticker is never demanded",voteMonsterNext().to_string(),"false");
	expect("a house call with its item in hand redirects to its zone",smmDoctorBagRedirect($item[seal tooth],1,1,$location[Noob Cave]).to_string(),"Noob Cave");
	expect("a house call without its item falls back",smmDoctorBagRedirect($item[seal tooth],0,1,$location[Noob Cave]).to_string(),"none");
	expect("a house call with no recorded zone falls back",smmDoctorBagRedirect($item[seal tooth],1,1,$location[none]).to_string(),"none");
	expect("a house call with no recorded item falls back",smmDoctorBagRedirect($item[none],0,1,$location[Noob Cave]).to_string(),"none");
	expect("a failed optional buff command reports false",smmTryBuffCommand("equip zzzznotanitem").to_string(),"false");
	// Logged out, "hatter 28" fails; uncaptured, that aborted buffForItemDrop and this test with it.
	// The check is that the call returns at all. Never run it logged in: it spends real buffs.
	if (my_name() == "") {
		buffForItemDrop(1, $location[Noob Cave], false);
		expect("buffForItemDrop survives failing optional buff commands","returned","returned");
	}
	// The fallback after a failed maximize() empties the body slots only (#776): never the
	// Eternity Codpiece's gem slots, the familiar's slot or another container slot.
	// Every slot KoLmafia knows is "worn" here, so a slot is left out only by choice.
	item [slot] allWorn;
	foreach s in $slots[] allWorn[s] = $item[seal tooth];
	boolean [slot] cleared = dressupSlotsToUnequip(allWorn);
	foreach s in $slots[hat, back, shirt, weapon, off-hand, pants, acc1, acc2, acc3]
		expect("the maximize fallback empties " + s, (cleared contains s).to_string(), "true");
	expect("the maximize fallback empties nine slots and no more", count(cleared).to_string(), "9");
	foreach s in $slots[codpiece1, codpiece2, codpiece3, codpiece4, codpiece5, familiar, sticker1, sticker2, sticker3,
			folder1, folder2, folder3, folder4, folder5, card-sleeve, bootskin, bootspur] {
		expect(s + " is one of the slots offered to the fallback", (allWorn contains s).to_string(), "true");
		expect("the maximize fallback leaves " + s, (cleared contains s).to_string(), "false");
	}
	item [slot] bare;
	expect("nothing worn, nothing to unequip", count(dressupSlotsToUnequip(bare)).to_string(), "0");
	bare[$slot[acc2]] = $item[seal tooth];
	bare[$slot[codpiece1]] = $item[seal tooth];
	boolean [slot] one = dressupSlotsToUnequip(bare);
	expect("only an occupied body slot is unequipped", count(one) + ":" + (one contains $slot[acc2]).to_string(), "1:true");
	if (failed == 0)
		print("PASS smmDressupTest: " + checks + " checks");
	else
		print("FAILED smmDressupTest: " + failed + " of " + checks);
}
