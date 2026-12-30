import <smmUtils.ash>
import <smmConfirm.ash>
import <smmCCS.ash>
import <smmConsult.ash>
import <smmDailyGate.ash>
import <smmLucky.ash>
import <smmCodpiece.ash>
import <smmBaseball.ash>

string __smm_automation_version = "0.3";


/*
Automation, with 3 main functions: automated dressing, automated redirection, and monster targeting.

Automated dressing attempts to fill equipment slots with useful items that would not otherwise be equipped
(or, in the case of the broken champagne bottle and possibly others, to ensure items WON'T be equipped unless
explicitly called for). Things that automated dressing might do:
- Equip owned pickpocket-enabling gear outside DB/AT when a zone has pickpocket-only loot
- Wear "i voted!" sticker on the turn the vote monster is due (if it's a free turn OR the property smm.FreeWanderingMonstersOnly is false)
- Wear maple magnet in the places where grinding with it is useful
- Wear the Kramco Sausage-o-Matic if there's a high chance of getting a sausage goblin
- Wear all the best item-dropping items when the broken champagne bottle is called for
- Wear oyster basket on oyster day
- Wear fishing equipment in fishing locations
- Wear mafia thumb ring
- Wear latte lovers member's mug if we're in a location with pending unlocks
- Leave weapon type open unless the caller or a required skill constrains it
- Wear pantogram pants for hilarity
In all cases, will respect "-equip" directives, e.g. -equip pantogram pants; will not overwrite
existing equip directives (including outfits); and will prioritize better items first. The main
function to use for automating outfits is automate_dressup().

Automated redirection attempts to redirect wandering monsters and copies to useful locations with delay.
Places that redirection might go to (in priority order as of 2022-02-16):
- The few prioritized latte lovers member's mug unlock locations (see nextLatteIngredient(), but default is +item,+meat,+fam,+adv in that order)
- Infernal rackets backstage if we don't have the unicorn (have to get the other 1/2 of the Azazel quest manually i think)
- Pagoda quest unlocks (pandamonium slums, inside the palindome)
- Initial zap wand unlock (Enormous Greater-Than Sign)
- Join guild locations if we haven't joined our guild (haunted pantry, sleazy back alley, outskirts of cobb's knob)
- Guild quest locations when they are needed (currently: the unquiet garves, the "fun" house)
- Guzzlr gold quest locations
- 10 turns in The Valley of Rof L'm Fao for A Quest, LOL
- Guzzlr bronze quest locations
- A reachable all-combat land zone (configured fallback, Oasis, then Noob Cave)
In all cases, you have to finish the quest manually at this time. The main function to use
for auto redirection is redirectAdventure() or ra () on the gCLI.

Monster targeting attempts to kill the target monsters a set number of times. It's original purpose
was to finish New You quests, which need this kind of facility, but it turns out to be useful
in Bounty quests, meat farming, and many other uses besides.
- Uses direct targetting mechanisms like Map the Monsters
- Also uses automated dressing to equip banishing items (which was actually the original purpose of automated dressing)
- Uses automated redirection (see above) while targeting.
See targetMob() for more details.

You can get auto dressup without the auto redirection by setting the additionalMaxString argument to the empty string.
Put your entire max string in the selector argument instead. You can get auto redirection without the auto dressup by
putting your entire max string into the additionalMaxString and setting selector to the empty string.

To use the subroutines from this ASH file in the CLI, do this in the CLI:
using smmAutomation.ash;

You can then call any subroutine in this file from the command line. For example:
targetMob (The Haunted Bathroom, claw-foot bathtub, cannelloni cannon, 14, true, true);
NOTE this^ space between the name of the subroutine and the parenthesis is important for some reason

Subroutines without any params can be called without the empty parens (), e.g.:
voteMonsterNext;

To stop using this, do:
get commandLineNamespace
set commandLineNamespace =
(if you have other files that you are "using", the first command will show them -- you'll
have to re-"using" them after resetting the name space)
*/


// -------------------------------------
// DEFINES
// -------------------------------------

boolean kDoIgnoreCost = true;
boolean kDontIgnoreCost = false;
string kRedirectSavedEquipSetKey = "smm.RedirectSavedEquipSet";
string kTargetMobSavedEquipSetKey = "smm.TargetMobEquipSet";


// Comma-separated unlock priorities; an empty preference retains the defaults,
// and "none" disables that list. Only known latte ingredients are accepted.
string smmLatteTrim(string value) { return replace_all(create_matcher("^\\s+|\\s+$",value),""); }
string [int] smmLatteIngredients(string configured, string defaults) {
	string [int] ingredients;
	boolean [string] seen;
	string list=smmLatteTrim(configured)=="" ? defaults : configured;
	if (smmLatteTrim(list).to_lower_case()=="none") return ingredients;
	foreach i, entry in split_string(list,",") {
		string ingredient=smmLatteTrim(entry).to_lower_case();
		if (ingredient=="" || (seen contains ingredient)) continue;
		if (!(kLatteLocations contains ingredient)) {
			print("Ignoring unrecognised latte unlock ingredient: "+ingredient,"orange");
			continue;
		}
		ingredients[count(ingredients)]=ingredient;
		seen[ingredient]=true;
	}
	return ingredients;
}

string [] kDefaultLatteIngredients = smmLatteIngredients(get_property("smm.latte.ingredients"),"carrot,cajun,rawhide");
string [] kDefaultLatteLastRefillIngredients = smmLatteIngredients(get_property("smm.latte.lastRefillIngredients"),"carrot,cajun,guarna");
string [] kExtraLatteIngredients = smmLatteIngredients(get_property("smm.latte.extraIngredients"),"");


// returns true iff the given ingredient is a priority ingredient
boolean isPriorityLatteIngredient(string testIngredient) {
	foreach idx, ingred in kDefaultLatteIngredients {
		if (ingred == testIngredient)
			return true;
	}
	foreach idx, ingred in kDefaultLatteLastRefillIngredients {
		if (ingred == testIngredient)
			return true;
	}
	foreach idx, ingred in kExtraLatteIngredients {
		if (ingred == testIngredient)
			return true;
	}

	return false;
}


// returns true iff the given location is for a priority ingredient that we haven't unlocked
boolean isPriorityLatteLocation(location aLocation) {
	string ingred = latteIngredientForLocation(aLocation);
	return ingred != "" && !isLatteIngredientUnlocked(ingred) && isPriorityLatteIngredient(ingred);
}


// returns the next default latte lovers member's mug ingredient to grind or the empty string if there are no more
string nextLatteIngredient() {
	foreach idx, ingredient in kDefaultLatteIngredients {
		if (!isLatteIngredientUnlocked(ingredient))
			return ingredient;
	}
	foreach idx, ingredient in kDefaultLatteLastRefillIngredients {
		if (!isLatteIngredientUnlocked(ingredient))
			return ingredient;
	}
	foreach idx, ingredient in kExtraLatteIngredients {
		if (!isLatteIngredientUnlocked(ingredient))
			return ingredient;
	}

	return "";
}



// -------------------------------------
// DRESSING
// -------------------------------------


// selects a familiar based on the given selector and adds a string appropriate for
// "maximize" to dress the familiar in the best equipment to the existingMaxString and returns that
//
// will read smm.ChooseFamiliarOverride and smm.ChooseFamiliarOverrideEquipString and use those if set
// aLocation: the expected location we will adventure in (might be none, in which case monster should be specified)
// aMonster: the expected monster we will fight (might be none, in which case location should be specified)
monster smmTrackerTarget=$monster[none];

boolean smmShouldTrackTarget(monster target,monster olfacted,boolean onTrail,int queueCopies) {
	return target!=$monster[none] && queueCopies<4 && (!onTrail || target!=olfacted);
}

item smmNamedFamiliarEquipment(familiar fam) {
	if (fam==$familiar[none] || !have_familiar(fam)) return $item[none];
	item current=familiar_equipped_equipment(fam);
	if (current!=$item[none] && can_equip(fam,current)) return current;
	item normal=familiar_equipment(fam);
	return normal!=$item[none] && have_item(normal) && can_equip(fam,normal) ? normal : $item[none];
}

string chooseFamiliar(string selector, location aLocation, monster aMonster, string existingMaxString) {
	string rval = existingMaxString;

	// DO NOTHING if we specify -familiar
	if (existingMaxString.contains_text("-familiar"))
		return rval;

	// OVERRIDE from properties
	string overrideString = get_property("smm.ChooseFamiliarOverride");
	if (overrideString != "") {
		// A typo would take the familiar off for every fight: refuse it loudly.
		familiar override = to_familiar(overrideString);
		if (override == $familiar[none] || !have_familiar(override))
			print("smm.ChooseFamiliarOverride = \"" + overrideString + "\" is not a familiar you have; ignoring it.", "red");
		else {
			if (!use_familiar(override)) print("chooseFamiliar: could not take out " + override + ".", "orange");
			return maxStringAppend(rval, get_property("smm.ChooseFamiliarOverrideEquipString"));
		}
	}

	// TRACKER
	// Configure the tracker with the current target at dressing time, including
	// when a redirect or an earlier olfaction changed the desired familiar.
	matcher selectorMatcher = create_matcher(" \\[.*\\]", selector);
	string famSelector = replace_first(selectorMatcher, "");
	if (contains_text(selector, "[tracker]")) {
		monster target=aMonster==$monster[none] ? smmTrackerTarget : aMonster;
		if (have_familiar($familiar[Red-nosed Snapper]) && target.phylum!=$phylum[none] && smmShouldTrackTarget(target,
			get_property("olfactedMonster").to_monster(),have_effect($effect[On the Trail])>0,
			target==$monster[none] ? 0 : monsterQueueCopies(target))) {
			assert(current_round()==0 && !handling_choice(),"Cannot prepare a tracker inside an encounter");
			assert(use_familiar($familiar[Red-nosed Snapper]),"Could not select the Red-nosed Snapper");
			if (snapperGuideMeToPhylum()!=target.phylum) setRedNosedSnapperGuideMe(target.phylum);
			assert(snapperGuideMeToPhylum()==target.phylum && !handling_choice(),"Could not confirm the requested tracker phylum");
			return rval;
		}
		// Once the intended target is tracked, use the ordinary selector.
	}

	// if the selector is empty, do nothing WRT familiars
	if (famSelector == "") {
		return maxStringAppend(rval, "-familiar");

	// NO familiar
	} else if (contains_text(famSelector, "none")) {
		use_familiar($familiar[none]);
		return rval;
	}

	familiar familiarFromSelector = famSelector.to_familiar();
	boolean hasFamEE = existingMaxString.wantsToEquip($slot[familiar]); // familiar equipped equipment specified in the existingMaxString
	item defaultFamEE = $item[tiny stillsuit];
	item famEEToEquip;

	// ITEM
	if (contains_text(famSelector, "item")) {
		if (!hasFamEE && have_item($item[li'l ninja costume])) {
			use_familiar($familiar[Trick-or-Treating Tot]);
			// rval = maxStringAppend(rval, "switch Trick-or-Treating Tot"); // if we use_familiar we don't need to switch
			famEEToEquip = $item[li'l ninja costume];
		} else {
			use_familiar($familiar[Cat Burglar]);
			// rval = maxStringAppend(rval, "switch Cat Burglar"); // if we use_familiar we don't need to switch
			if (!hasFamEE)
				famEEToEquip = $item[burglar/sleep mask]; // adds a charge 50% of the time
		}

	// MEAT
	} else if (contains_text(famSelector, "meat")) {
		if (!hasFamEE && have_item($item[li'l pirate costume])) {
			use_familiar($familiar[Trick-or-Treating Tot]);
			// rval = maxStringAppend(rval, "switch Trick-or-Treating Tot"); // if we use_familiar we don't need to switch
			famEEToEquip = $item[li'l pirate costume];
		} else {
			use_familiar($familiar[Hobo Monkey]);
			// rval = maxStringAppend(rval, "switch Hobo Monkey"); // if we use_familiar we don't need to switch
			// famEEToEquip = $item[tiny bindle]; // minimal effect and the maximizer will maximize it
		}

	// -COMBAT
	} else if (contains_text(famSelector, "-combat")) {
		// use_familiar($familiar[Disgeist]); don't actually switch, since we might not actually use the fam if the effect is too low (e.g. when -combat is less than -25, further reduction is less effective)
		rval = maxStringAppend(rval, "switch Disgeist");
		if (have_familiar($familiar[Peace Turkey])) rval=maxStringAppend(rval,"switch Peace Turkey");
		// famEEToEquip = $item[smoke ball]; // might not be available (disappaears at the end of day), also might not be effective

	// +COMBAT
	} else if (contains_text(famSelector, "+combat")) {
		// use_familiar($familiar[Jumpsuited Hound Dog]); don't actually switch, since we might not actually use the fam if the effect is too low (e.g. when +combat is over +25, further reduction is less effective)
		rval = maxStringAppend(rval, "switch Jumpsuited Hound Dog");
		// famEEToEquip = $item[blue suede shoes]; // might not be effective

	// NONCOMBAT -- fams that are useful in a non-combat #left hand man
	} else if (contains_text(famSelector, "noncombat")) {
		use_familiar($familiar[Left-Hand Man]);
		assert(equip($slot[familiar], $item[KoL Con 13 snowglobe]), "Failed to equip Left-Hand Man with KoL Con 13 snowglobe");
		rval = maxStringAppend(rval, "-familiar"); // have to do Left-Hand Man manually
		// famEEToEquip = $item[KoL Con 13 snowglobe]; // have to do Left-Hand Man equipment manually

	// FIGHT -- best default combat familiar
	} else if (contains_text(famSelector, "fight")) {
		use_familiar($familiar[Vampire Vintner]);
		rval = maxStringAppend(rval, "switch Vampire Vintner");
		// famEEToEquip = $item[French-Transylvanian Dictionary]; // minimal effect

	// MONSTER LEVEL
	} else if (contains_text(famSelector, "ml")) {
		// use_familiar($familiar[Purse Rat]); // maximizer will maximize it so we don't need to switch manually
		rval = maxStringAppend(rval, "switch Purse Rat");
		// famEEToEquip = $item[tiny cell phone]; // maxmimizer will maximize it

	// INIT
	} else if (contains_text(famSelector, "init")) {
		// use_familiar($familiar[Cute Meteor]); // maximizer will maximize it so we don't need to switch manually
		rval = maxStringAppend(rval, "switch Cute Meteor");
		// famEEToEquip = $item[meteor shower cap]; // maxmimizer will maximize it

	// PREVENT ATTACKS
	} else if (contains_text(famSelector, "prevent")) {
		if (have_item($item[God Lobster's Robe])) {
			use_familiar($familiar[God Lobster]);
			// rval = maxStringAppend(rval, "switch God Lobster"); // if we use_familiar we don't need to switch
			famEEToEquip = $item[God Lobster's Robe];
		} else {
			use_familiar($familiar[Levitating Potato]);
			// rval = maxStringAppend(rval, "switch Levitating Potato"); // if we use_familiar we don't need to switch
			// famEEToEquip = $item[many-eyed glasses]; // minimal effect
		}

	// ROBORTENDER -- custom for robortender because we want to specify the "bartend" switch setting
	} else if (contains_text(famSelector, "robortender")) {
 		use_familiar($familiar[robortender]);
 		doseRobortender();
		// rval = maxStringAppend(rval, "switch Robortender"); // if we use_familiar we don't need to switch
		famEEToEquip = $item[toggle switch (Bartend)];

	// POCKET PROFESSOR -- selecting an outfit must not consume the Friars'
	// daily blessing. The actual copying worker prepares it before the fights.
	} else if (contains_text(famSelector, "pocket professor")) {
 		use_familiar($familiar[Pocket Professor]);
		// rval = maxStringAppend(rval, "switch Pocket Professor"); // if we use_familiar we don't need to switch
		famEEToEquip = $item[Pocket Professor memory chip];

	// SHORTER-ORDER COOK -- make sure our previous familiar can use XP, since shorter-order cook gives the last fam 1 xp #short-order #short order #shortorder
	} else if (contains_text(famSelector, "shorter-order cook")) {
		if (my_familiar() != $familiar[Shorter-Order Cook]) {
			// the familiar before the shorter-order cook needs to be able to use XP in some way
			print("Shorter-order Cook selected, ensuring previous familiar is set to Pocket Professor for the free fam XP", "green");
			if (my_familiar() != $familiar[Pocket Professor])
		 		use_familiar($familiar[Pocket Professor]);
	 		use_familiar($familiar[Shorter-Order Cook]);
		}
		// rval = maxStringAppend(rval, "switch Shorter-order Cook"); // if we use_familiar we don't need to switch
		famEEToEquip = $item[blue plate]; // reduces the frequency of Shorter-Order Cook item drops from every 11 adv to every 9 adv

	// ANY FAMILIAR NAME
	} else if (familiarFromSelector != $familiar[none]) {
		use_familiar(familiarFromSelector);
		// rval = maxStringAppend(rval, "switch " + familiarFromSelector); // if we use_familiar we don't need to switch
		if (!hasFamEE) famEEToEquip=smmNamedFamiliarEquipment(familiarFromSelector);

	// DEFAULT, will match anything else but expected to use selector = "default" by convention
	} else {
		float roboChance = roboDropChanceForLocation(aLocation, false);

		// make sure screech is available
		if ("screechCombats".get_property().to_int() > 0) {
			use_familiar($familiar[Patriotic Eagle]);

		// Robortender if we haven't exhausted the RoboDrops (lowest drop chance after 10 drops) and the location gives good drops
		} else if (roboChance > 0.25
		  && (aLocation != $location[none] && roboEconomicsForLocation(aLocation, false) > kTurnValue * roboChance)) {
			use_familiar($familiar[robortender]);
			doseRobortender();
			famEEToEquip = $item[toggle switch (Bartend)];

		// Cat Burglar if we're close enough to a heist
		} else if (!hasFamEE && (baseCombatsToNextCatBurglarHeist() <= 20.0 || progressToNextCatBurglarHeist() / baseCombatsToNextCatBurglarHeist() > kPersueFamiliarIfOver)) {
			use_familiar($familiar[Cat Burglar]);
			print("selecting default familiar Cat Burglar", "green");
			famEEToEquip = $item[burglar/sleep mask]; // adds a charge 50% of the time

		// Garbage Fire if we're close enough to a drop
		} else if (get_property("garbageFireProgress").to_float() / 30.0 > kPersueFamiliarIfOver) {
			use_familiar($familiar[Garbage Fire]);

		// Optimistic Candle if we're close enough to a drop
		} else if (to_float(get_property("optimisticCandleProgress")) / 30.0 > kPersueFamiliarIfOver) {
			use_familiar($familiar[Optimistic Candle]);

		// Cookbootbat if we haven't dropped the recipe
		} else if (!"_cookbookbatRecipeDrops".get_property().to_boolean()) {
			use_familiar($familiar[cookbookbat]);

		} else if ("_mapToACandyRichBlockDrops".get_property().to_int() < 1) {
			use_familiar($familiar[Jill-of-All-Trades]);

		} else if ("_grubbyWoolDrops".get_property().to_int() < 1) {
			use_familiar($familiar[Hobo in Sheep's Clothing]);

		} else {
			use_familiar($familiar[cookbookbat]);
		}

		// default familiar equipment for default familiars
		if (!wantsToEquip(existingMaxString, $slot[familiar]) && !wantsToEquip(rval, $slot[familiar]) && (!isUnderwaterLocation(aLocation) || canMyFamiliarBreatheWater()))
			famEEToEquip = defaultFamEE;
	}

	if (!hasFamEE && isUnderwaterLocation(aLocation) && !canMyFamiliarBreatheWater()) {
		hasFamEE = true;
		famEEToEquip=$item[none]; // breathing gear replaces an ordinary default
		if (have_item($item[das boot]))
			rval = maxStringAppend(rval, "equip das boot");
		else
			rval = maxStringAppend(rval, "equip little bitty bathysphere");
	}

	assert(! (hasFamEE && famEEToEquip != $item[none]), "we want to equip famEE " + famEEToEquip + " but the calling function already specified something to equip!");
	if (famEEToEquip != $item[none] && have_item(famEEToEquip))
		rval = maxStringAppend(rval, "equip " + famEEToEquip);

	return rval;
}



record SmmMapWaitState {
	int choice;
	int decision;
	boolean decisionAvailable;
	boolean fight;
	boolean mapping;
	boolean canAdventure;
	boolean beaten;
};
SmmMapWaitState smmMapTestState;
string smmMapTestAction; // callback and state require the engine's offline test mode
string smmMapFailure;

SmmMapWaitState readMapWaitState() {
	if (smmDTestMode) return smmMapTestState;
	SmmMapWaitState state;
	state.choice = handling_choice() ? last_choice() : 0;
	state.fight = current_round() > 0;
	state.mapping = get_property("mappingMonsters").to_boolean();
	state.canAdventure = my_adventures() > 0;
	state.beaten = isBeatenUp();
	if (state.choice >= 1467 && state.choice <= 1475) {
		string configured = get_property("choiceAdventure" + state.choice);
		state.decision = configured.is_integer() ? configured.to_int() : 0;
		string [int] options = available_choice_options();
		state.decisionAvailable = options contains state.decision;
	}
	return state;
}

string smmMapHold(string why) {
	smmMapFailure = why;
	print("mapping held: " + why + "; no further mapping action was sent", "orange");
	return "";
}

// A native multi-turn adventure calls the hook in a separate interpreter on
// each turn. Scope standalone preparation to this request and restore on exit.
string smmNativePrepContext(location loc) {
	string prior = get_property("smm.nativeAdventurePrep");
	// With a custom hook, retain the caller's bounded preparation before entry.
	string hook = get_property("betweenBattleScript").to_lower_case();
	if (!hook.ends_with("smmpreadventure.ash") && !hook.ends_with("smmpreadventure")) smmDCombatPrepare(loc);
	set_property("smm.nativeAdventurePrep", smmDCleanupRequested ? "cleanup" : "prepare");
	smmDCleanupRequested = false;
	return prior;
}
boolean smmAdventure(int turns, location loc, string combat) {
	if (turns <= 0) return adventure(turns, loc, combat);
	string prior = smmNativePrepContext(loc);
	try { return adventure(turns, loc, combat); }
	finally { set_property("smm.nativeAdventurePrep", prior); }
}
boolean smmAdv1(location loc, int cost, string combat) {
	string prior = smmNativePrepContext(loc);
	try { return adv1(loc, cost, combat); }
	finally { set_property("smm.nativeAdventurePrep", prior); }
}

// Raw requests bypass KoLmafia's between-battle hook. Run the checks that can
// change equipment before calculating HP in the final outfit.
string smmZoneRequest(location where, string url, int fightMP, int minHp) {
	preAdventureChecks();
	logEquipment(true);
	smmDCombatPrepare(where, minHp);
	smmDRequireZoneFightMP(where);
	smmDRequireFightMP(fightMP);
	return visit_url(url, false, false);
}
string smmZoneRequest(location where, string url, int fightMP) { return smmZoneRequest(where, url, fightMP, 0); }
string smmZoneRequest(location where, string url) { return smmZoneRequest(where, url, 0, 0); }
string smmZoneRequest(location where, int fightMP, int minHp) { return smmZoneRequest(where, to_url(where), fightMP, minHp); }
string smmZoneRequest(location where, int fightMP) { return smmZoneRequest(where, to_url(where), fightMP, 0); }
string smmZoneRequest(location where) { return smmZoneRequest(where, to_url(where), 0, 0); }

string smmMapAction(string action, int decision, location where) {
	smmDRequireActiveDay();
	string page;
	if (smmDTestMode) {
		if (smmMapTestAction == "") abort("mapping test callback is required");
		page = call string smmMapTestAction(action, decision, where);
	} else if (action == "choice") page = run_choice(decision);
	else if (action == "combat") page = run_combat();
	else if (action == "adventure") page = smmZoneRequest(where);
	else abort("unknown mapping action");
	smmDRequireActiveDay();
	return page;
}

// A known single-step interruption, using the user's configured and currently
// offered decision. Unknown choices and unavailable skip options stay open.
boolean smmMapIsLightsOut(int choice) { return choice >= 890 && choice <= 903; }

boolean smmMapRecoverInterrupt() {
	SmmMapWaitState state = readMapWaitState();
	// Lights Out (choices 890-903) comes every 37 turns in the Spookyraven
	// rooms and takes precedence over a pending map (2026-11-30 9 PM run,
	// Haunted Storage Room). KoLmafia answers it from lightsOutAutomation, so
	// run_choice(-1) lets it decide; with automation off it stays open and holds.
	if (state.mapping && smmMapIsLightsOut(state.choice)) {
		int before = state.choice;
		smmMapAction("choice", -1, $location[none]);
		SmmMapWaitState after = readMapWaitState();
		if (after.choice == before) {
			smmMapHold("Lights Out choice " + before + " remained open (is lightsOutAutomation 0?)");
			return false;
		}
		if (after.beaten || after.fight || (!after.mapping && after.choice != 1435)) {
			smmMapHold("the Lights Out choice " + before + " did not leave a ready active map");
			return false;
		}
		print("mapping: resolved Lights Out choice " + before + " with KoLmafia's lightsOutAutomation", "blue");
		return true;
	}
	if (!state.mapping || state.choice < 1467 || state.choice > 1475 || state.decision <= 0 || !state.decisionAvailable) {
		smmMapHold("choice " + state.choice + " is not a configured, available June Cleaver or Lights Out interruption of an active map");
		return false;
	}
	int before = state.choice;
	int decision = state.decision;
	string page = smmMapAction("choice", decision, $location[none]);
	if (readMapWaitState().choice == before) {
		smmMapHold("choice " + before + " remained open after its configured decision");
		return false;
	}
	SmmMapWaitState after = readMapWaitState();
	if (after.beaten || after.fight || (!after.mapping && after.choice != 1435)) {
		smmMapHold("the interruption did not leave a ready active map");
		return false;
	}
	print("mapping: resolved June Cleaver choice " + before + " with configured option " + decision, "blue");
	return true;
}

boolean smmMapAvailable(boolean active, int used) { return active || (used >= 0 && used < 3); }

string smmAwaitMapChoice(location where, string page) {
	smmMapFailure = "";
	for transition from 0 upto 8 {
		SmmMapWaitState state = readMapWaitState();
		if (state.beaten) return smmMapHold("Beaten Up after an interruption");
		if (state.choice == 1435 && page.contains_text("Leading Yourself Right to Them")) return page;
		if (transition == 8) return smmMapHold("eight encounter transitions did not reach the mapping choice");
		if (!state.mapping) return smmMapHold("the pending map is no longer active");
		if (state.choice != 0) {
			if (!smmMapRecoverInterrupt()) return "";
			page = "";
		} else if (state.fight) {
			page = smmMapAction("combat", 0, where);
			if (readMapWaitState().fight) return smmMapHold("the interrupting combat did not finish");
		} else if (state.canAdventure) page = smmMapAction("adventure", 0, where);
		else return smmMapHold("no adventures remain to reach the mapping choice");
	}
	return smmMapHold("eight encounter transitions did not reach the mapping choice");
}

string runMapChoice(string aPage, monster aMonster) {
	assert(aPage.contains_text("Leading Yourself Right to Them"), "runMapChoice: we aren't in the map choice adventure");

	aPage = visit_url("/choice.php?forceoption=0&option=1&pwd&whichchoice=1435&heyscriptswhatsupwinkwink=" + to_int(aMonster), true, false); // use post, not encoded

	aPage = visit_url("/main.php"); // get to the fight
	assert(aPage.contains_text("fight.php"), "runMapChoice: didn't get to a fight after the map choice");

	return aPage;
}



string weapon_maximizer_string() {
	if (my_class().primestat == $stat[moxie])
		return "-melee";
	else if (my_class().primestat == $stat[muscle])
		return "+melee";
	else
		return "";
}



// returns true if getting a wandering monster would be bad (currently because the wandering
// monster would consume a use of the broken champagne bottle)
boolean wanderingMonstersBad(string maxString) {
	return wantsToEquip(maxString, $item[broken champagne bottle]);
}


// Free vote fights (the first three a day) cost no turn, so exclude turn-saving
// gear that would waste charges, Bullseye's Everything Looks Red cooldown, or
// a back slot without saving a turn. Paid vote fights (_voteFreeFights >= 3) keep them.
string smmFreeVoteExcludeGear(string maxString, int voteFreeFights) {
	string rval = maxString;
	if (voteFreeFights >= 3) return rval;
	if (!wantsToEquip(rval, $item[mafia thumb ring]) && !wantsToNotEquip(rval, $item[mafia thumb ring]))
		rval = maxStringAppend(rval, "-equip mafia thumb ring");
	if (!wantsToEquip(rval, $item[Everfull Dart Holster]) && !wantsToNotEquip(rval, $item[Everfull Dart Holster]))
		rval = maxStringAppend(rval, "-equip Everfull Dart Holster");
	if (!wantsToEquip(rval, $item[bat wings]) && !wantsToNotEquip(rval, $item[bat wings]))
		rval = maxStringAppend(rval, "-equip bat wings");
	return rval;
}

string smmVoteRedirectMaxString(string baseMaxString, int voteFreeFights) {
	string rval = maxStringAppend(baseMaxString,
		"-equip broken champagne bottle, -equip mafia thumb ring, -equip aerogel attache case, -equip pantogram pants, equip \"I Voted!\" sticker, -equip Kramco Sausage-o-Matic&trade;, -equip cursed magnifying glass, -equip June Cleaver");
	return smmFreeVoteExcludeGear(rval, voteFreeFights);
}

// The sticker is only handed out by voting, so a day without a vote has no
// vote monster to dress for. Demanding an unowned sticker made the maximizer
// fail and dressup abort on every rerun until the turn count moved (#446).
boolean smmVoteMonsterDue(int turnsPlayed, int lastVoteMonsterTurn, boolean ronin, int stickers) {
	return turnsPlayed % 11 == 1 && lastVoteMonsterTurn != turnsPlayed && !ronin && stickers > 0;
}

boolean voteMonsterNext() {
	return smmVoteMonsterDue(total_turns_played(), to_int(get_property("lastVoteMonsterTurn")), inRonin(),
		available_amount($item[&quot;I Voted!&quot; sticker]));
}


// returns true if the current vote monster is useful to get (i.e. has non-tradable items OR is worth more than the turn value)
// AND our outfit allows wandering monsters AND the dressup max string isn't -equip'ing the i voted sticker
boolean wantVoteMonster() {
	monster voteMonster = get_property("_voteMonster").to_monster();
	int freeVoteFightsDone = get_property("_voteFreeFights").to_int();
	string dressupMaxString = get_property(kDressupMaxStringKey);

	return (freeVoteFightsDone < 3 || !freeWanderingMonstersOnly())
			&& (freeVoteFightsDone < 3
				|| voteMonster == $monster[terrible mutant] || voteMonster == $monster[annoyed snake] || voteMonster == $monster[slime blob]
				|| monsterTotalMeatValue(voteMonster, false, item_drop_modifier(), meat_drop_modifier()) > kTurnValue)
			&& (!wanderingMonstersBad(dressupMaxString))
	;
}



void setDefaultMoodForLocation(location advLocation) {
	switch (advLocation) {
		case $location[Infernal Rackets Backstage]:
		case $location[Lair of the Ninja Snowmen]:
			if (!inRonin())
				setCurrentMood("-combat");
			break;

		case $location[The Overgrown Lot]:
		case $location[The Sleazy Back Alley]:
		case $location[The Black Forest]:
		case $location[The eXtreme Slope]:
		case $location[The Haunted Gallery]:
		case $location[The Hidden Temple]:
		case $location[Whitey's Grove]:
			if (!inRonin())
				setCurrentMood("+combat");
			break;

		case $location[The Enormous Greater-Than Sign]:
			if (get_property("lastPlusSignUnlock").to_int() < my_ascensions() && !have_item($item[plus sign]))
				setCurrentMood("-combat");
			else
				setCurrentMood("+combat");
			break;

		case $location[Madness Bakery]:
			if (questStage("questM25Armorer") == 1 || questStage("questM25Armorer") == 2)
				setCurrentMood("-combat");
			else
				setCurrentMood("+combat");
			break;

		case $location[The Obligatory Pirate's Cove]:
		case $location[Barrrney's Barrr]:
		case $location[The F'c'le]:
			if (!have_outfit("Swashbuckling Getup") && available_amount($item[pirate fledges]) == 0)
				setCurrentMood("-combat"); // get outfit -- Obligatory Pirate's Cove only
			else
				setCurrentMood("+combat");
			break;

		case $location[The Haunted Bathroom]:
			if (!inRonin() && !get_property("guyMadeOfBeesDefeated").to_boolean())
				setCurrentMood("-combat");
			else
				setCurrentMood("+combat");
			break;

		case $location[The Skeleton Store]:
			if (!inRonin() && !get_property("skeletonStoreAvailable").to_boolean())
				setCurrentMood("-combat");
			else
				setCurrentMood("+combat");
			break;

		case $location[The "Fun" House]:
			// this is actually a superlikely, NOT a NC
// 			if (get_property("questG04Nemesis") == "step5" && $location[The "Fun" House].turns_spent >= 10)
// 				setCurrentMood("-combat");
			break;
	}
}



// gear contains only owned, wearable candidates. Preserve caller constraints.
string maxStringForPickpocketGear(string maxString, int [item] gear) {
	matcher minusCombatMatcher=create_matcher("-[0-9.]*? ?combat",maxString);
	if (gear[$item[mime army infiltration glove]]>0 && canEquipWithMaxString(maxString,$item[mime army infiltration glove])
		&& (!find(minusCombatMatcher) || wantsToEquip(maxString,$slot[off-hand])))
		return maxStringAppendIfPossibleToEquip(maxString,$item[mime army infiltration glove]);
	if (gear[$item[tiny black hole]]>0 && canEquipWithMaxString(maxString,$item[tiny black hole]))
		return maxStringAppendIfPossibleToEquip(maxString,$item[tiny black hole]);
	return maxString;
}

string dressForPickpocket(location advLocation, string existingMaxString) {
	if (my_class()==$class[Disco Bandit] || my_class()==$class[Accordion Thief] || !isPPOnlyUseful(advLocation)) return existingMaxString;
	int [item] gear;
	foreach candidate in $items[mime army infiltration glove,tiny black hole]
		if (have_item(candidate) && can_equip(candidate)) gear[candidate]=1;
	return maxStringForPickpocketGear(existingMaxString,gear);
}


string storedDressupMaxString() {
	return get_property(kDressupMaxStringKey);
}



// CYBERREALM: RAM is the CyberRealm's combat resource, so in Cyberzones 1-3 we wear every +RAM item we own,
// plus the CyberRealm gear whose combat skills we want there (Sacha's list, in order of preference).
// The three weapons share the weapon slot, so only the first one we own is worn.
item [int] kCyberRealmSkillGear = {
	$item[encrypted shuriken],
	$item[brute force hammer],
	$item[geofencing rapier],
	$item[malware injector],
};

// Every equippable +RAM item, and every item in kCyberRealmSkillGear, that we have, with how many
// (available_amount, so the closet etc. count too). Scans mafia's item data for RAM, so new +RAM gear
// is picked up without a code change.
int [item] ownedCyberRealmGear() {
	int [item] rval;
	boolean [item] wanted;
	foreach i, it in kCyberRealmSkillGear wanted[it] = true;
	foreach it in $items[] {
		if (it.to_slot() == $slot[none] || (numeric_modifier(it, "RAM") <= 0 && !(wanted contains it))) continue;
		int amount = available_amount(it);
		if (amount > 0 && can_equip(it)) rval[it] = amount;
	}
	return rval;
}

// Where an item stands in line for its slot: +RAM gear by RAM first, then kCyberRealmSkillGear in list order.
int cyberRealmGearRank(item it) {
	int ram = numeric_modifier(it, "RAM").to_int();
	if (ram > 0) return 1000 * ram;
	foreach i, listed in kCyberRealmSkillGear
		if (listed == it) return 100 - i;
	return 0;
}

// true if maxString already equips a weapon
boolean hasWeaponEquip(string maxString) {
	matcher m = create_matcher("(?<!-)equip\\s+([^,]+)", expandOutfits(maxString));
	while (find(m))
		if (to_item(strip(group(m, 1), "' \"")).to_slot() == $slot[weapon]) return true;
	return false;
}

// Appends "equip X" for the gear in owned to maxString: the best ranked item in each slot, and accessories while
// fewer than three are equipped. Each item once: the maximizer's "equip" is a set, so a second "equip datastick"
// would not put on a second one. Slots the max string already fills, and items it -equips, are left alone.
// Pure apart from item data, so it can be tested logged out.
string maxStringForCyberRealmGear(string maxString, int [item] owned) {
	item [int] candidates;
	foreach it in owned
		if (owned[it] > 0 && !wantsToNotEquip(maxString, it)) candidates[count(candidates)] = it;
	sort candidates by -cyberRealmGearRank(value);

	boolean [slot] filled;
	foreach i, it in candidates {
		slot s = it.to_slot();
		if (s == $slot[acc1] || s == $slot[acc2] || s == $slot[acc3]) {
			if (count_accessories(maxString) < 3 && !wantsToEquip(maxString, it))
				maxString = maxStringAppend(maxString, "equip " + it);
			continue;
		}
		if (filled[s] || wantsToEquip(maxString, s)) continue;
		// wantsToEquip counts a second weapon as going in the off-hand; we only wear one
		if (s == $slot[weapon] && hasWeaponEquip(maxString)) continue;
		if (s == $slot[off-hand] && countHandsUsed(maxString) >= 2) continue;
		if (s == $slot[weapon] && weapon_hands(it) > 1 && wantsToEquip(maxString, $slot[off-hand])) continue;
		maxString = maxStringAppend(maxString, "equip " + it);
		filled[s] = true;
	}
	return maxString;
}



// Appends to given maxString a maximizer string that will enable adventuring in the given location and returns it.
// Most locations will require nothing. Prototypical example is the pirate fledges required for adventuring in the Obligatory Pirate Cove.
string smmRequireLocationGear(location zone,string maxString,item required) {
	assert(canEquipWithMaxString(maxString,required),"Location "+zone+" requires "+required+", which conflicts with the requested outfit: "+maxString);
	return maxStringAppendIfPossibleToEquip(maxString,required);
}

string smmRequireLocationOutfit(location zone,string maxString,string outfitName) {
	foreach i, required in outfit_pieces(outfitName)
		maxString=smmRequireLocationGear(zone,maxString,required);
	return maxString;
}

// Underwater, breathing must survive the maximizer. An effect keeps it; worn
// gear does not, because the maximizer may swap it out, so without an effect
// the outfit must require breathing gear. A Mer-kin outfit's mask breathes.
boolean smmSeaNeedsBreathingGear(int breathingEffectTurns, string maxString) {
	return breathingEffectTurns <= 0 && !maxString.to_lower_case().contains_text("outfit mer-kin");
}

// Equipment that lets the character breathe underwater, in preference order.
// The Crown of Ed the Undying breathes only in its fish mode (edPiece=fish,
// KoLmafia modifiers.txt), so it counts only then.
item [] kSmmSeaBreathingGear = {
	$item[old SCUBA tank], $item[aerated diving helmet], $item[Elf Guard SCUBA tank],
	$item[oxygenated eggnog helmet], $item[crappy Mer-kin mask], $item[Mer-kin scholar mask],
	$item[Mer-kin gladiator mask], $item[The Crown of Ed the Undying]
};

// The breathing item to require: one already worn if it fits the outfit, else
// the first owned one that fits; $item[none] when nothing owned fits.
item smmSeaBreathingGear(boolean [item] worn, boolean [item] owned, boolean [item] fits, boolean crownFish) {
	foreach i, it in kSmmSeaBreathingGear {
		if (it == $item[The Crown of Ed the Undying] && !crownFish) continue;
		if (worn contains it && fits contains it) return it;
	}
	foreach i, it in kSmmSeaBreathingGear {
		if (it == $item[The Crown of Ed the Undying] && !crownFish) continue;
		if (owned contains it && fits contains it) return it;
	}
	return $item[none];
}

item smmSeaBreathingGear(string maxString) {
	boolean [item] worn; boolean [item] owned; boolean [item] fits;
	foreach i, it in kSmmSeaBreathingGear {
		if (equipped_amount(it) > 0) worn[it] = true;
		if (have_item(it)) owned[it] = true;
		if (canEquipWithMaxString(maxString, it)) fits[it] = true;
	}
	return smmSeaBreathingGear(worn, owned, fits, get_property("edPiece") == "fish");
}

string maxStringForLocation(location advLocation, string maxString) { // #dressForLocation
	switch (advLocation) {
		// PIRATES
		case $location[The Obligatory Pirate's Cove]:
			maxString = maxStringAppend(maxString, "+10 combat");
			break;
		case $location[Barrrney's Barrr]:
		case $location[The F'c'le]:
			maxString = maxStringAppend(maxString, "+10 combat");
			// we need the outfit/accessory so drop through to the next block
		case $location[The Poop Deck]: // has O Cap'm, My Cap'm so no +combat
		case $location[Belowdecks]: // 100% combat
			if (have_item($item[pirate fledges]) && canEquipWithMaxString(maxString,$item[pirate fledges]))
				maxString = smmRequireLocationGear(advLocation,maxString,$item[pirate fledges]);
			else if (have_outfit("Swashbuckling Getup"))
				maxString = smmRequireLocationOutfit(advLocation,maxString,"Swashbuckling Getup");
			else
				abort("can't dress for location: " + advLocation);
			break;


		case $location[The Overgrown Lot]:
		case $location[The eXtreme Slope]:
			if (!inRonin())
				maxString = maxStringAppend(maxString, "+combat");
			break;

		case $location[The Black Forest]:
		case $location[The Hidden Temple]:
			if (!inRonin())
				maxString = maxStringAppend(maxString, "+10 combat");
			break;

		case $location[Madness Bakery]:
			if (!inRonin())
				maxString = maxStringAppend(maxString, "+20 combat");
			break;

		// PALINDOME
		case $location[Inside the Palindome]:
			if (have_item($item[Talisman o' Namsilat]))
				maxString = smmRequireLocationGear(advLocation,maxString,$item[Talisman o' Namsilat]);
			else
				abort("can't dress for location: " + advLocation);
			break;

		// AZAZEL
		case $location[Infernal Rackets Backstage]:
			if ( !(get_property("questM10Azazel") == "finished" || have_item($item[Azazel's unicorn])))
				maxString = maxStringAppend(maxString, "-10 combat");
			break;

		// GUY MADE OF BEES
		case $location[The Haunted Bathroom]:
			if (!inRonin() && !get_property("guyMadeOfBeesDefeated").to_boolean())
				maxString = smmRequireLocationGear(advLocation,maxStringAppend(maxString,"-10 combat"),$item[industrial fire extinguisher]);
			else
				maxString = maxStringAppend(maxString, "+50 combat 20 min");
			break;

		// SKELETON STORE
		case $location[The Skeleton Store]:
			if (!inRonin() && !get_property("skeletonStoreAvailable").to_boolean())
				maxString = maxStringAppend(maxString, "-10 combat");
			else
				maxString = maxStringAppend(maxString, "+50 combat 20 min");
			break;

		// THE SLEAZY BACK ALLEY
		case $location[The Sleazy Back Alley]:
			if (!inRonin())
				maxString = maxStringAppend(maxString, "+50 combat 20 min");
			break;

		// GUILD -- fun house funhouse
		case $location[The "Fun" House]:
			if (get_property("questG04Nemesis") == "step5" && $location[The "Fun" House].turns_spent >= 6)
				// this assumes clown wig and clown whip are possible
				maxString = maxStringAppend(maxString, "4 clownosity, -50 combat"); // careful: too much -combat might overwhelm clownosity -- NEED the "4" in "4 clownosity" see https://wiki.kolmafia.us/index.php/Modifier_Maximizer
			break;

		// LAIR OF THE NINJA SNOWMEN
		case $location[Lair of the Ninja Snowmen]:
			if (!inRonin())
				maxString = maxStringAppend(maxString, "-10 combat");
			break;

		// 8-BIT REALM
		case $location[8-Bit Realm]:
		case $location[The Fungus Plains]:
		case $location[Vanya's Castle]:
		case $location[Megalo-City]:
		case $location[Hero's Field]:
		case $location[Shadow Rift (The 8-Bit Realm)]:
			if (have_item($item[continuum transfunctioner]))
				maxString = smmRequireLocationGear(advLocation,maxString,$item[continuum transfunctioner]);
			else
				abort("can't dress for location: " + advLocation);
			break;

		// CYBERREALM: wear all our +RAM gear and the CyberRealm skill gear
		case $location[Cyberzone 1]:
		case $location[Cyberzone 2]:
		case $location[Cyberzone 3]:
			maxString = maxStringForCyberRealmGear(maxString, ownedCyberRealmGear());
			break;

		case $location[The Dive Bar]:
		case $location[Madness Reef]:
		case $location[The Marinara Trench]:
		case $location[The Skate Park]:
		case $location[The Briny Deeps]:
		case $location[The Brinier Deepers]:
		case $location[The Briniest Deepests]:
		case $location[The Wreck of the Edgar Fitzsimmons]:
		case $location[An Octopus's Garden]:
		case $location[Anemone Mine]:
		case $location[The Coral Corral]:
		case $location[The Mer-kin Outpost]:
		case $location[Mer-kin Gymnasium]:
		case $location[Mer-kin Elementary School]:
		case $location[Mer-kin Colosseum]:
		case $location[Mer-kin Library]:
		case $location[The Caliginous Abyss]:
			if (smmSeaNeedsBreathingGear(breatheWaterEffectTurns(), maxString)) {
				item gear = smmSeaBreathingGear(maxString);
				if (gear == $item[none]) abort("can't dress for underwater location with owned compatible gear: "+advLocation);
				maxString = smmRequireLocationGear(advLocation,maxString,gear);
			}
			break;
	}

	return maxString;
}


// returns a maximizer string that will enable olfacting
string dressForOlfaction(location advLocation, monster target) {
	string rval;
	string maxString = storedDressupMaxString();

	if (!hasBeenOfferedLatte(target) && !get_property("_latteCopyUsed").to_boolean()
		&& !wantsToNotEquip(maxString, $item[latte lovers member's mug])
		&& !wantsToEquip(maxString, $slot[off-hand])) {
		print("EQUIPPING latte lovers member's mug for olfaction");
		rval = rval.maxStringAppend("equip latte lovers member's mug");
	}

	return rval;
}



boolean smmCandyCaneRewardAvailable(location zone, boolean [string] used) {
	string [location] flags={
		$location[Madness Bakery]:"_candyCaneSwordMadnessBakery",
		$location[The Sleazy Back Alley]:"_candyCaneSwordBackAlley",
		$location[The Overgrown Lot]:"_candyCaneSwordOvergrownLot",
		$location[The Haunted Bedroom]:"_candyCaneSwordHauntedBedroom",
		$location[The Haunted Library]:"_candyCaneSwordHauntedLibrary",
		$location[The Spooky Forest]:"_candyCaneSwordSpookyForest",
		$location[The Daily Dungeon]:"candyCaneSwordDailyDungeon",
		$location[South of the Border]:"_candyCaneSwordSouthOfTheBorder",
		$location[Inside the Palindome]:"_candyCaneSwordPalindome"
	};
	return !(flags contains zone) || !used[flags[zone]];
}

boolean smmCandyCaneRewardAvailable(location zone) {
	boolean [string] used;
	foreach name in $strings[_candyCaneSwordMadnessBakery,_candyCaneSwordBackAlley,_candyCaneSwordOvergrownLot,_candyCaneSwordHauntedBedroom,_candyCaneSwordHauntedLibrary,_candyCaneSwordSpookyForest,candyCaneSwordDailyDungeon,_candyCaneSwordSouthOfTheBorder,_candyCaneSwordPalindome]
		used[name]=get_property(name).to_boolean();
	return smmCandyCaneRewardAvailable(zone,used);
}

boolean smmAirportCurrencyAvailable(boolean [string] access) {
	foreach airport in $strings[cold,hot,sleaze,spooky,stench]
		if (access[airport+"AirportAlways"] || access["_"+airport+"AirportToday"]) return true;
	return false;
}

boolean smmAirportCurrencyAvailable() {
	boolean [string] access;
	foreach airport in $strings[cold,hot,sleaze,spooky,stench] {
		access[airport+"AirportAlways"]=get_property(airport+"AirportAlways").to_boolean();
		access["_"+airport+"AirportToday"]=get_property("_"+airport+"AirportToday").to_boolean();
	}
	return smmAirportCurrencyAvailable(access);
}

// Bat Wings free flaps: wearing bat wings in the back slot during paid combats
// grants up to 5 free fight conversions/day with 1 / (2 + used) chance
// (50% down to 16.7%, worth 750-2,250 Meat/fight at 4,500 VOA; #725).
float smmBatWingsFlapChance(int used) {
	return (used >= 0 && used < 5) ? (1.0 / (2.0 + used)) : 0.0;
}

boolean smmShouldEquipBatWings(string maxString, boolean inRoninNow, boolean hasWings, boolean canEquipWings, int used) {
	return !inRoninNow && hasWings && canEquipWings && smmBatWingsFlapChance(used) > 0.0
		&& !wantsToEquip(maxString, $slot[back])
		&& !wantsToNotEquip(maxString, $item[bat wings])
		&& !maxString.contains_text("clownosity");
}

// BASEBALL DIAMOND -- recruit a 9-monster lineup on compatible low-displacement combats (#726).
// It is an off-hand, so it needs one left free by everything maxString already asks for (#767).
// Returns maxString with the Diamond required, excluded, or left to the maximizer. wearable and
// worn leave out a copy held in the Eternity Codpiece.
string smmBaseballMaxString(string maxString, string selector, location advLocation, boolean recruit,
	int teamCount, int innings, int wearable, boolean worn, boolean canEquip, boolean zoneHasPriorityTarget) {
	item diamond = $item[Baseball Diamond];
	if (!recruit || wantsToEquip(maxString, diamond) || wantsToNotEquip(maxString, diamond)) return maxString;
	if (canEquipWithMaxString(maxString, diamond)
		&& smmBaseballDressupAllowed(selector, maxString, advLocation, teamCount, innings, wearable, canEquip, zoneHasPriorityTarget))
		return maxStringAppend(maxString, "equip Baseball Diamond");
	else if (smmBaseballShouldExcludeInDressup(teamCount, innings, worn, wearable, false))
		return maxStringAppend(maxString, "-equip Baseball Diamond");
	return maxString;
}

// Build the automated outfit while respecting caller-specified gear.
// A blank additionalMaxString disables redirection, not automated equipment.
string maximizerStringForDressup(location advLocation, string selector, string additionalMaxString) {
	assert(selector != "", "maximizerStringForDressup: blank selector");

	// TRACKER SELECTOR
	// remove the "[tracker]" bit if it is present
	matcher selectorMatcher = create_matcher(" \\[.*\\]", selector);
	selector = replace_first(selectorMatcher, "");
	string maxString = maxStringAppend(selector, additionalMaxString);

	// LOCATION-SPECIFIC items that we need to adventure at the location (e.g. pirate fledges)
	maxString = maxStringForLocation(advLocation, maxString);

	// IN RONIN
	if (inRonin()) {
	}

	// CLASS-SPECIFIC
	if (my_class() == $class[Turtle Tamer])
		maxString = maxStringAppend(maxString, "-equip fiberglass foil"); // has a bad habit of killing things before we get into combat, which means we can't do things like yellow ray

	boolean highChanceOfSausageGoblin = (chanceOfSausageGoblinNextTurn() > 0.20 && to_int(get_property("_sausageFights")) < kSausagesToGet) || chanceOfSausageGoblinNextTurn() > 0.50;
	boolean lowChanceOfSausageGoblin = (chanceOfSausageGoblinNextTurn() > 0.10 && to_int(get_property("_sausageFights")) < kSausagesToGet) || chanceOfSausageGoblinNextTurn() > 0.25;

	// PRIORITY LATTE LOVERS MEMBER'S MUG unlocks -- we're probably getting redirected for a wandering monster to a priority latte unlock location, so better make sure we equip it!
	if (isPriorityLatteLocation(advLocation) && countHandsUsed(maxString) < 2
		&& !wantsToEquip(maxString, $slot[off-hand])
		&& !wantsToNotEquip(maxString, $item[latte lovers member's mug])) {
		maxString = maxStringAppend(maxString, "equip latte lovers member's mug");
	}

	// FRANKEN STEIN -- not useful
// 	if (countHandsUsed(maxString) < 2 && !wantsToEquip(maxString, $slot[off-hand]) && !wantsToNotEquip(maxString, $item[Franken Stein ])) {
// 		maxString = maxStringAppend(maxString, "equip Franken Stein");
// 	}

	// SAUSAGE GOBLINS (HIGH CHANCE), the kramco gets priority in the off-hand when we're likely to get a sausage goblin
	if (!inRonin() && highChanceOfSausageGoblin && countHandsUsed(maxString) < 2 && !wanderingMonstersBad(maxString)
		&& !wantsToEquip(maxString, $slot[off-hand]) && !wantsToEquip(maxString, $item[backup camera]) // if we're backing up to another monster, we don't want any chance of a sausage goblin
		&& !wantsToNotEquip(maxString, $item[Kramco Sausage-o-Matic&trade;])) {
		print("wants to equip offhand: " + wantsToEquip(maxString, $slot[off-hand]));
		maxString = maxStringAppend(maxString, "equip Kramco Sausage-o-Matic&trade;");
	}

	// LATHE MAPLE MAGNET
	if (have_item($item[maple magnet]) && countHandsUsed(maxString) < 2
		&& (advLocation == $location[Dreadsylvanian Woods] || advLocation == $location[The Smut Orc Logging Camp] || advLocation == $location[The Purple Light District] || advLocation == $location[The Mouldering Mansion] || advLocation == $location[The Stately Pleasure Dome] || advLocation == $location[The Rogue Windmill] || advLocation == $location[The Jungles of Ancient Loathing] || advLocation == $location[The Dripping Trees])
		&& !wantsToEquip(maxString, $slot[off-hand]) && !wantsToNotEquip(maxString, $item[maple magnet]))
		maxString = maxStringAppend(maxString, "equip maple magnet");

	// CURSED MAGNIFYING GLASS
	if (get_property("cursedMagnifyingGlassCount").to_int() < 13 && get_property("_voidFreeFights").to_int() < 5
		&& countHandsUsed(maxString) < 2 && !wantsToEquip(maxString, $slot[off-hand])
		&& !wantsToNotEquip(maxString, $item[cursed magnifying glass]))
		maxString = maxStringAppend(maxString, "equip cursed magnifying glass");

	// JUNE CLEAVER -- if we can skip the Cleaver-dreams, we should go for them and get high-value ones
	if (!inRonin() && (get_property("_juneCleaverEncounters").to_int() < 5 || "_juneCleaverSkips".get_property().to_int() < 5)
		&& !maxString.contains_text("clownosity") // we need the weapon slot for clownosity
		&& !wantsToEquip(maxString, $slot[weapon]) && !wantsToNotEquip(maxString, $item[June cleaver]))
		maxString = maxStringAppend(maxString, "equip June cleaver");

	// DESIGNER SWEATPANTS
	item guzItem = to_item(get_property("guzzlrQuestBooze"));
	location guzLoc = to_location(get_property("guzzlrQuestLocation"));
	if ((advLocation != guzLoc || !have_item(guzItem)) // don't equip sweatpants if we're about to do a Guzzlr quest location (in which case we want Guzzlr pants)
		&& (get_property("sweat").to_int() < 75 && get_property("_sweatOutSomeBoozeUsed").to_int() < 3)
		&& !wantsToEquip(maxString, $slot[pants]) && !wantsToNotEquip(maxString, $item[designer sweatpants]))
		maxString = maxStringAppend(maxString, "equip designer sweatpants");

	// PICKPOCKET-ENDABLING ITEM
	maxString = dressForPickpocket(advLocation, maxString);

	// JURASSIC PARKA if we're casting Launch spikolodon spikes
	if (kSpikolodonNextCombatKey.get_property().to_boolean())
		maxString = maxStringAppend(maxString, "equip Jurassic Parka");
	// McHUGELARGE LEFT SKI if we're casting McHugeLarge Avalanche
	if (kAvalancheNextCombatKey.get_property().to_boolean())
		maxString = maxStringAppend(maxString, "equip McHugeLarge left ski");

	// VOTE MONSTER
	// equip the i voted sticker if we can get a free fight, or if we are in aftercore
	// if we're not in aftercore and we don't have any more free fights, ensure we aren't
	// wearing the sticker if it might trigger a wandering monster
	int freeVoteFightsDone = get_property("_voteFreeFights").to_int();
	if (voteMonsterNext() && wantVoteMonster()
		&& count_accessories(maxString) < 3 && !wantsToNotEquip(maxString, $item[&quot;I Voted!&quot; sticker])) {
		maxString = maxStringAppend(maxString, "equip \"i voted!\" sticker");
		// no point in the thumb ring or dart holster if it is a free fight
		maxString = smmFreeVoteExcludeGear(maxString, freeVoteFightsDone);
	}

	// GARBAGE TOTE ITEMS: BROKEN CHAMPAGNE BOTTLE will try to equip all sorts of +item things when we equip the broken champagne bottle
	if (!wantsToEquip(maxString, $item[broken champagne bottle]) && !wantsToNotEquip(maxString, $item[broken champagne bottle])) // do not switch to another tote item! we have champagne charges leftover from yesterday
		maxString = maxStringAppend(maxString, "-equip broken champagne bottle");
	if (!isToteSwitchSafe() && !wantsToEquip(maxString, $item[wad of used tape]) && !wantsToNotEquip(maxString, $item[wad of used tape])) // do not switch to another tote item! we have champagne charges leftover from yesterday
		maxString = maxStringAppend(maxString, "-equip wad of used tape");
	if (!isToteSwitchSafe() && !wantsToEquip(maxString, $item[makeshift garbage shirt]) && !wantsToNotEquip(maxString, $item[makeshift garbage shirt])) // do not switch to another tote item! we have champagne charges leftover from yesterday
		maxString = maxStringAppend(maxString, "-equip makeshift garbage shirt");

	if (wantsToEquip(maxString, $item[broken champagne bottle])) { // if we're equipping the champagne bottle, equip all the +item stuff
		int champagneChargesAvailable = to_int(get_property("garbageChampagneCharge"));
		int otoscopeChargesAvailable = 3 - to_int(get_property("_otoscopeUsed"));
		int cloakChargesAvailable = 10 - to_int(get_property("_vampyreCloakeFormUses"));

		if (available_amount($item[broken champagne bottle]) == 0 || (champagneChargesAvailable == 0 && !to_boolean(get_property("_garbageItemChanged")))) {
			cli_execute("tote 2");
			champagneChargesAvailable = to_int(get_property("garbageChampagneCharge"));
		}
		if (otoscopeChargesAvailable > 0 && count_accessories(maxString) < 3) {
			maxString += ", equip Lil' Doctor&trade; bag";
		}
		if (cloakChargesAvailable > 0 && !wantsToEquip(maxString, $slot[back])) {
			maxString += ", equip vampyric cloake";
		}
	}

	// BAT WINGS -- up to 5 free fight conversions/day on paid combats (1 / (2 + used) chance; #725)
	if (smmShouldEquipBatWings(maxString, inRonin(), have_item($item[bat wings]), can_equip($item[bat wings]),
		get_property("_batWingsFreeFights").to_int()))
		maxString = maxStringAppend(maxString, "equip bat wings");

	// OYSTER DAY
	if (!inRonin() && isOysterDay()) {
		if (!wantsToEquip(maxString, $slot[off-hand]) && !wantsToNotEquip(maxString, $item[oyster basket]) && countHandsUsed(maxString) < 2)
			maxString = maxStringAppend(maxString, "equip oyster basket");
	}

	// GUZZLR items if we're in a Guzzlr quest location
	if (!inRonin()) {
		if (advLocation == guzLoc && have_item(guzItem)) {
			if (count_accessories(maxString) < 3 && !wantsToNotEquip(maxString, $item[Guzzlr shoes]))
				maxString = maxStringAppend(maxString, "equip Guzzlr shoes");
			if (!wantsToEquip(maxString, $slot[pants]) && !wantsToNotEquip(maxString, $item[Guzzlr pants]))
				maxString = maxStringAppend(maxString, "equip Guzzlr pants");
			// gives extra stats
// 			if (guzzlrQuestTurns(true) <= 1 + pocketProfessorLecturesAvailable() && !wantsToEquip(maxString, $slot[hat]) && !wantsToNotEquip(maxString, $item[Guzzlr hat]))
// 				maxString = maxStringAppend(maxString, "equip Guzzlr hat");
		} else if (onGuzzlrQuest() && advLocation == guzLoc && !have_item(guzItem)) {
			print("******** WARNING: wanted to dress for Guzzlr delivery but we don't have the delivery item ***************", "red");
			printGuzzlrQuest();
		}
	}

	// MAFIA THUMB RING if we have room and the item, equip the thumb ring when +item is at least +900% (since the item it replaces is at least +50% item vs +5% adv)
	// this assumes we're grinding and not adventuring in PirateRealm, for example
	if (count_accessories(maxString) < 3 && have_item($item[mafia thumb ring])
		&& !wantsToNotEquip(maxString, $item[mafia thumb ring]) && can_equip($item[mafia thumb ring])
		&& ((selector.contains_text("item") && item_drop_modifier() >= 900)
			|| (selector.contains_text("meat") && meat_drop_modifier() >= 900)
			|| (!selector.contains_text("item") && !selector.contains_text("meat"))))
		maxString = maxStringAppend(maxString, "equip mafia thumb ring");


	// DOLPHINS -- NB: doesn't have to be underwater
	if (get_property("dolphinItem") != "" && get_property("dolphinItem").to_item().cheapest_price() >= kTurnValue / 2
		&& !maxString.contains_text("clownosity") // we need the hat slot for clownosity
		&& !wantsToEquip(maxString, $slot[hat])
		&& !wantsToNotEquip(maxString, $item[Dolph Bossin's Crimbo hat]))
		maxString = maxStringAppend(maxString, "equip Dolph Bossin's Crimbo hat");

	// COMBAT LOVERS LOCKET -- at this point, anything without reminiscences is more likely to be uncopyable
// 	if (!inRonin() && count_accessories(maxString) < 3 && !wanderingMonstersBad(maxString)
// 			&& !wantsToEquip(maxString, $slot[off-hand])
// 			&& !wantsToNotEquip(maxString, $item[combat lover's locket])
// 			&& count(cllLocalNoReminiscence(advLocation)) > 0) {
// 		maxString = maxStringAppend(maxString, "equip combat lover's locket");
// 	}

	// EVERFULL DART HOLSTER
	if (count_accessories(maxString) < 3 && have_item($item[Everfull Dart Holster])
		&& !wantsToNotEquip(maxString, $item[Everfull Dart Holster]) && can_equip($item[Everfull Dart Holster])
		&& (have_effect($effect[Everything Looks Red]) == 0
		  || ("_dartsLeft".get_property().to_int() >= 3 && (selector.contains_text("meat") || selector.contains_text("item")))))
		maxString = maxStringAppend(maxString, "equip Everfull Dart Holster");

	// Airport access permits the ring's currency drops even outside those zones.
	if (!inRonin() && smmAirportCurrencyAvailable() && have_item($item[lucky gold ring])
		&& can_equip($item[lucky gold ring]) && canEquipWithMaxString(maxString,$item[lucky gold ring]))
		maxString = maxStringAppendIfPossibleToEquip(maxString,$item[lucky gold ring]);

	// AEROGEL ATTACHE CASE if we restarted mafia, the aerogelAttacheCaseItemDrops count will be off so just don't equip if we've restarted
	if (!inRonin() && !haveRestartedMafia() && aerogelAttacheCaseItemDrops() < 4
		&& !wantsToEquip(maxString, $slot[off-hand]) && !wantsToNotEquip(maxString, $item[aerogel attache case])
		&& countHandsUsed(maxString) < 2 && have_effect($effect[Fishy]) == 0)
		maxString = maxStringAppend(maxString, "equip aerogel attache case");

	// PANTOGRAM PANTS equip for occasional hilarity
	if (!wantsToEquip(maxString, $slot[pants]) && !wantsToNotEquip(maxString, $item[pantogram pants])
		&& !maxString.contains_text("clownosity") // we need the pants slot for clownosity
		&& get_property("_pantogramModifier").contains_text("Drops Items"))
		maxString = maxStringAppend(maxString, "equip pantogram pants");

	// JUNE CLEAVER -- still get 3 gains per adv on the 6th dream (2 gains on the 7th and beyond), but low value
	if (!inRonin() && get_property("_juneCleaverEncounters").to_int() < 7
		&& get_property("_juneCleaverSkips").to_int() >= 5 // if we have skips, would be caught above and already equipped
		&& !maxString.contains_text("clownosity") // we need the weapon slot for clownosity
		&& !wantsToEquip(maxString, $slot[weapon]) && !wantsToNotEquip(maxString, $item[June cleaver]))
		maxString = maxStringAppend(maxString, "equip June cleaver");

	// LIL' DOCTOR™ BAG -- if we don't have the LDB quest, wear the LDB
	if (count_accessories(maxString) < 3
			&& !wantsToNotEquip(maxString, $item[Lil' Doctor&trade; bag])
			&& questStage("questDoctorBag") <= -1) {
		maxString = maxStringAppend(maxString, "equip Lil' Doctor&trade; bag");
	}

	// BASEBALL DIAMOND
	boolean baseballRecruit = !inRonin() && get_property("smm.IR.baseballRecruit") != "false";
	int baseballTeamCnt = smmBaseballTeamCount(get_property("baseballTeam"));
	maxString = smmBaseballMaxString(maxString, selector, advLocation, baseballRecruit,
		baseballTeamCnt, get_property("_baseballInnings").to_int(),
		smmWearableAmount($item[Baseball Diamond]), smmWornAmount($item[Baseball Diamond]) > 0,
		can_equip($item[Baseball Diamond]),
		// only the late slots ask for a priority target
		baseballRecruit && baseballTeamCnt >= kSmmBaseballLateSlotStart && baseballTeamCnt < kSmmBaseballTeamSize
			&& smmBaseballZoneHasPriorityTarget(advLocation, item_drop_modifier(), meat_drop_modifier(), smmBaseballTargetMinValue()));

	// FISHING
	if (!inRonin() && vipLoungeAvailable() && isFloundryLocation(advLocation)) {
		if (!wantsToEquip(maxString, $slot[pants]) && !wantsToNotEquip(maxString, $item[government-issued slacks]))
			maxString = maxStringAppend(maxString, "equip government-issued slacks");
		if (!wantsToEquip(maxString, $slot[hat]) && !wantsToNotEquip(maxString, $item[fishin' hat]))
			maxString = maxStringAppend(maxString, "equip fishin' hat");
	}

	// KoL Con 13 snowglobe
	if (!inRonin()
		&& !wantsToEquip(maxString, $slot[off-hand]) && !wantsToNotEquip(maxString, $item[KoL Con 13 snowglobe]) && countHandsUsed(maxString) < 2)
		maxString = maxStringAppend(maxString, "equip KoL Con snowglobe");

	// RANDOM LATTE LOVERS MEMBER'S MUG unlocks
	if (!isLatteLocationUnlocked(advLocation) && countHandsUsed(maxString) < 2
		&& !wantsToEquip(maxString, $slot[off-hand])
		&& !wantsToNotEquip(maxString, $item[latte lovers member's mug])) {
		maxString = maxStringAppend(maxString, "equip latte lovers member's mug");
	}

    // CANDY CANE SWORD CANE adds options to many NCs -- mostly low value crap drops, but if we don't have anything in the weapon slot, equip in some locations
    if (!inRonin() && smmCandyCaneRewardAvailable(advLocation) && !wantsToEquip(maxString, $slot[weapon]) && !wantsToNotEquip(maxString, $item[Candy cane sword cane])
        && (advLocation == $location[Madness Bakery] || advLocation == $location[The Sleazy Back Alley] || advLocation == $location[The Overgrown Lot]
            || advLocation == $location[The Haunted Bedroom] || advLocation == $location[The Haunted Library] || advLocation == $location[The Spooky Forest]
            || advLocation == $location[The Daily Dungeon] || advLocation == $location[South of the Border] || advLocation == $location[The Penultimate Fantasy Airship]
            || advLocation == $location[The Castle in the Clouds in the Sky (Basement)] || advLocation == $location[A Mob of Zeppelin Protesters] || advLocation == $location[Inside the Palindome]
            || advLocation == $location[The eXtreme Slope]))
        maxString = maxStringAppend(maxString, "equip Candy cane sword cane");

	// SAUSAGE GOBLINS (LOW CHANCE) if we don't have anything in the off-hand, equip the kramco if we have a 20% chance of a sausage goblin
	if (!inRonin() && lowChanceOfSausageGoblin && countHandsUsed(maxString) < 2 && !wanderingMonstersBad(maxString)
		&& !wantsToEquip(maxString, $slot[off-hand]) && !wantsToEquip(maxString, $item[backup camera]) // if we're backing up to another monster, we don't want any chance of a sausage goblin
		&& !wantsToNotEquip(maxString, $item[Kramco Sausage-o-Matic&trade;])) {
		maxString = maxStringAppend(maxString, "equip Kramco Sausage-o-Matic&trade;");
	}

	// FAMILIAR SCRAPBOOK -- default off-hand item???? -- right now just if the familiar needs xp
	if (!inRonin()
		&& (my_familiar() == $familiar[Pocket Professor]
			|| my_familiar() == $familiar[Grey Goose]
			|| (my_familiar() != $familiar[Trick-or-Treating Tot]
				&& my_familiar() != $familiar[XO Skeleton]
				&& my_familiar() != $familiar[Robortender])
			&& my_familiar_weight() < 20)
		&& !wantsToEquip(maxString, $slot[off-hand]) && !wantsToNotEquip(maxString, $item[familiar scrapbook]) && countHandsUsed(maxString) < 2)
		maxString = maxStringAppend(maxString, "equip familiar scrapbook");

	// LATTE LOVER'S MEMBER'S MUG -- Gulp Latte: free mp regen, low value
	if (!"_latteDrinkUsed".get_property().to_boolean() && my_mp() * 2 <= my_maxmp() && countHandsUsed(maxString) < 2
	    && !wantsToEquip(maxString, $slot[off-hand]) && !wantsToNotEquip(maxString, $item[latte lovers member's mug])) {
		maxString = maxStringAppend(maxString, "equip latte lovers member's mug");
	}


	return maxString;
}


string kDressupOutfitPrefixKey = "_smm.DressupTmp: ";

// What dressup() does with the familiar when it finds a cached outfit for its max string.
// The cache is keyed on the max string alone, and the same max string can go with different
// familiars: the "default" selector picks by drop progress, "item" and "meat" pick by what we
// own, and an empty selector or "-familiar" leaves whichever familiar is out. So the familiar
// saved with the cache is only right when it is still the one chooseFamiliar() wants.
// Restoring it blindly put the old familiar back on every other dressup(), and chooseFamiliar()
// swapped it out again on the next one.
string kDressupCacheLeaveFamiliar = "leave";     // restore the gear, don't touch the familiar or its equipment
string kDressupCacheRestoreFamiliar = "restore"; // restore the gear, the familiar and its equipment
string kDressupCacheStale = "stale";             // cached with another familiar: maximize again

// maxString: the full max string, after chooseFamiliar()
// cachedFamiliar: the familiar saved with the cached outfit
// currentFamiliar: the familiar out now, i.e. after chooseFamiliar()
string dressupCacheFamiliarAction(string maxString, familiar cachedFamiliar, familiar currentFamiliar) {
	// the maximizer was told to keep its hands off the familiar, so we do too
	if (maxString.contains_text("-familiar"))
		return kDressupCacheLeaveFamiliar;
	// chooseFamiliar() left the choice to the maximizer ("switch Disgeist"), so the familiar it chose last time stands
	if (maxString.contains_text("switch "))
		return kDressupCacheRestoreFamiliar;
	// chooseFamiliar() chose: the cache is good only if it was made with that familiar
	if (cachedFamiliar == currentFamiliar)
		return kDressupCacheRestoreFamiliar;
	return kDressupCacheStale;
}

// The slots dressup() may empty before it tries a failed maximize() again. Named one by one
// rather than taken from $slots[]: that also holds the Eternity Codpiece's gem slots, so
// unequipping "everything" popped all five gems (#776). The familiar's slot and the other
// container slots (stickers, folders, card sleeve, boots) are left alone too.
boolean [slot] kDressupBodySlots = $slots[hat, back, shirt, weapon, off-hand, pants, acc1, acc2, acc3];

// worn: what each slot holds. Returns the body slots that hold something.
boolean [slot] dressupSlotsToUnequip(item [slot] worn) {
	boolean [slot] result;
	foreach s in kDressupBodySlots
		if (worn[s] != $item[none])
			result[s] = true;
	return result;
}

void dressupUnequipBodySlots() {
	item [slot] worn;
	foreach s in kDressupBodySlots
		worn[s] = equipped_item(s);
	foreach s in dressupSlotsToUnequip(worn)
		equip(s, $item[none]);
}

// if selector is empty, doesn't make any changes to the max string (other than the tweak string when dressup(string tweak) calls this)
void dressup(location advLocation, string selector, string familiarSelector, string additionalMaxString) {
    print("dressup: at location: " + advLocation + ", selector: " + selector + ", familiarSelector: " + familiarSelector + ", additionalMaxString: " + additionalMaxString, "blue");

	if (advLocation != $location[none])
		set_location(advLocation);

	string maxString;
	if (selector != "")
		maxString = maximizerStringForDressup(advLocation, selector, additionalMaxString);
	else
		maxString = additionalMaxString;

	maxString = chooseFamiliar(familiarSelector, advLocation, $monster[none], maxString);
	// a gem held in the Eternity Codpiece cannot be worn as its own accessory (smmCodpiece.ash, #642)
	maxString = smmCodpieceExcludeHeld(maxString);

	print("after: at location: " + advLocation + ", max string: " + maxString, "blue");

	// we're not forcing re-maximization and we have the exact maximize string already cached
	string cachedOutfit = kDressupOutfitPrefixKey + maxString;
	string cacheFamiliarAction = kDressupCacheStale;
	if (!get_property(kForceDressupKey).to_boolean() && maxString == get_property(kDressupLastFullMaxStringKey) && haveOutfit(cachedOutfit)) {
		cacheFamiliarAction = dressupCacheFamiliarAction(maxString, get_property(kSavedFamiliarKeyPrefix + cachedOutfit).to_familiar(), my_familiar());
		if (cacheFamiliarAction == kDressupCacheStale)
			print("the cached dressup was made with another familiar, maximizing again", "blue");
	}

	if (cacheFamiliarAction != kDressupCacheStale) {
		print("skipping maximize for same max string, restoring existing dressup instead", "blue");
		restoreOutfit(cacheFamiliarAction == kDressupCacheRestoreFamiliar, cachedOutfit);

	} else {
		saveAndSetProperty("logPreferenceChange", "false"); // try to avoid log spam
		try {
			if (!maximize(maxString, false)) {
				dressupUnequipBodySlots();
				maximize(maxString, false);
			}

			// finally, do a maximize with a close-to-right outfit and see if there's a tweak
			if (!maximize(maxString, false))
				abort("dressup: maximizer failed");

			if (kSpikolodonNextCombatKey.get_property().to_boolean()) {
				assert(equipped_amount($item[Jurassic Parka]) >= 1, "we're not wearing the Jurassic Parka after dressing, but we want to cast Spikes next combat!");
				cli_execute("parka spikolodon");
			}

			// short term cache: if kDressupLastFullMaxStringKey is equal to our current max string, we don't maximize at all
			// could theoretically be bad if we don't change up the outfit in a long time
			set_property(kDressupLastFullMaxStringKey, maxString);
			saveOutfit(kDressupSavedEquipSetKey);

			// long-term cache: if we have the outfit stored here, we dress into the cached outfit as our first maximize
			// (which is then followed up by a maximize to ensure we catch any changes since last time we dressed in this outfit)
			saveOutfit(kDressupOutfitPrefixKey + maxString);

			set_property(kForceDressupKey, "false");
		} finally {
			restoreSavedProperty("logPreferenceChange");
		}
	}

	// ensure any valuable items we took off are stowed safely
	// stow_pvpable_items(); // not useful if we have anything we want to use in combat

    print("dressup: done", "blue");
}

// tweak the automated dressup string and wear it
void dressup(string tweak, boolean replaceExistingTweak) {
	string existingTweak = get_property(kDressupTweakStringKey);
	if (existingTweak != "" && !replaceExistingTweak && (!existingTweak.contains_text(tweak) || tweak == "")) {
		tweak = maxStringAppend(existingTweak, tweak);
	}

	set_property(kDressupTweakStringKey, tweak);
	string locationString = get_property(kDressupLocationKey);
	location theLocation = to_location(locationString);
	string dressupMaxString = get_property(kDressupMaxStringKey);

	if ((locationString == "" || locationString == "none" || theLocation == my_location()) && dressupMaxString != "") {
		dressup(theLocation, get_property(kDressupSelectorKey), get_property(kDressupFamiliarSelectorKey), maxStringAppend(dressupMaxString, tweak));
	} else
		print("wrong location (stored loc: \"" + locationString + "\", my loc: \"" + my_location() + "\") OR no max string, SKIPPING maximize", "orange");
}

void dressup(string tweak) {
	dressup(tweak, true);
}

void dressup() {
	dressup("");
}

// never skip the actual maximize
void forceDressup() {
	set_property(kForceDressupKey, "true");
}


boolean isAutomatingDressup() {
	return get_property(kDressupLocationKey) != "" || get_property(kDressupSelectorKey) != "" || get_property(kDressupFamiliarSelectorKey) != "" || get_property(kDressupMaxStringKey) != "";
}

boolean sameAutomatedDressup(location advLocation, string selector, string familiarSelector, string additionalMaxString) {
	return to_location(get_property(kDressupLocationKey)) == advLocation && get_property(kDressupSelectorKey) == selector && get_property(kDressupFamiliarSelectorKey) == familiarSelector || get_property(kDressupMaxStringKey) == additionalMaxString;
}

void clearAutomateDressup() {
	remove_property(kDressupLocationKey);
	remove_property(kDressupSelectorKey);
	remove_property(kDressupFamiliarSelectorKey);
	remove_property(kDressupMaxStringKey);
	remove_property(kDressupLastFullMaxStringKey);
	remove_property(kDressupTweakStringKey);
}

void clearAllDressupCaches() {
	clearAutomateDressup();

	foreach aProp in get_all_properties("_smm.SavedFamiliar_smm.DressupTmp", false)
		remove_property(aProp);
	foreach aProp in get_all_properties("_smm.SavedFamiliarEquipment_smm.DressupTmp", false)
		remove_property(aProp);
	foreach aProp in get_all_properties("_smm.SavedOutfit_smm.DressupTmp", false)
		remove_property(aProp);
	foreach aProp in get_all_properties(kDressupOutfitPrefixKey, false)
		remove_property(aProp);
}

void backupAutomatedDressup(string backupKey) {
	string backupKeyToUse = backupKey;
	if (!backupKey.starts_with("_"))
		backupKeyToUse = "_" + backupKeyToUse;

	set_property(backupKeyToUse + kDressupLocationKey, get_property(kDressupLocationKey));
	set_property(backupKeyToUse + kDressupSelectorKey, get_property(kDressupSelectorKey));
	set_property(backupKeyToUse + kDressupFamiliarSelectorKey, get_property(kDressupFamiliarSelectorKey));
	set_property(backupKeyToUse + kDressupMaxStringKey, get_property(kDressupMaxStringKey));
	set_property(backupKeyToUse + kDressupTweakStringKey, get_property(kDressupTweakStringKey));
	set_property(backupKeyToUse + kDressupLastFullMaxStringKey, get_property(kDressupLastFullMaxStringKey));

	set_property(backupKeyToUse + kSavedFamiliarKeyPrefix, get_property(kSavedFamiliarKeyPrefix));
	set_property(backupKeyToUse + kSavedFamiliarEquipKeyPrefix, get_property(kSavedFamiliarEquipKeyPrefix));

// 	saveOutfit(backupKeyToUse + "_outfit");
}

void restoreAutomatedDressup(string backupKey) {
	string backupKeyToUse = backupKey;
	if (!backupKey.starts_with("_"))
		backupKeyToUse = "_" + backupKeyToUse;
	set_property(kDressupLocationKey, get_property(backupKeyToUse + kDressupLocationKey));
	set_property(kDressupSelectorKey, get_property(backupKeyToUse + kDressupSelectorKey));
	set_property(kDressupFamiliarSelectorKey, get_property(backupKeyToUse + kDressupFamiliarSelectorKey));
	set_property(kDressupMaxStringKey, get_property(backupKeyToUse + kDressupMaxStringKey));
	set_property(kDressupTweakStringKey, get_property(backupKeyToUse + kDressupTweakStringKey));
	set_property(kDressupLastFullMaxStringKey, get_property(backupKeyToUse + kDressupLastFullMaxStringKey));

	set_property(kSavedFamiliarKeyPrefix, get_property(backupKeyToUse + kSavedFamiliarKeyPrefix));
	set_property(kSavedFamiliarEquipKeyPrefix, get_property(backupKeyToUse + kSavedFamiliarEquipKeyPrefix));

	// we definitely DO NOT want to restoreOutfit here!!!
// 	if (haveOutfit(backupKeyToUse + "_outfit")) {
// 	}
}


string fixupCLArtifacts(string maximizerString) {
	return maximizerString.replace_string("|", ",");
}


// sets up automation for dressing:
// 1. will equip various useful and/or fun items like the pantogram pants
//    will respect any "-equip <item>" that shows up in additionalMaxString, so you can tweak the automation, won't detect categories of items or outfits
//    will not equip any useful/fun items automatically if item_selector is blank, useful to get redirect automation without the fun items taking up valuable slots
// 2. will automatically equip the "i voted!" sticker every 11 turns unless -equip "i voted!" sticker is specified in additionalMaxString
// 3. can be tweaked on the fly using the dressup(string tweak) function, which will add the tweak string as a maximizer string to the original automation
//
// the cli doesn't play well with string params if they have commas in them so use
// pipe "|" instead of commas in additionalMaxString
//
// aLocation is the location to trigger the automation, or none or blank to trigger always -- note that the current location is set to this before the maximize function is called, which may optimize the behaviour of maximize
// item_selector determines the mode that dressup will use, usually corresponds to a maximizer string, such as "item" or "item 234 max"
//     leave blank for no automation in dressup (redirect automation will still occur)
// familiar_selector determines the familiar and will modify the maximizer string to ensure the chosen familiar is either equipped properly or isn't touched, see chooseFamiliar for more info
// additionalMaxString is the catch-all for the rest of the maximizer string -- this will be parsed so that automation will respect not equipping specific items
//
// will append any string in the dressupGlobalTweakString preference/property to the max string
void automate_dressup(location aLocation, string selector, string familiar_selector, string additionalMaxString) {
	clearAutomateDressup(); // clear any previous automated dressup, but don't clear caches
	//if (aLocation != $location[none])
	//	set_location(aLocation);

	string parsed_additionalMaxString = fixupCLArtifacts(additionalMaxString);
	parsed_additionalMaxString = maxStringAppend(parsed_additionalMaxString, get_property("dressupGlobalTweakString"));
	dressup(aLocation, selector, familiar_selector, parsed_additionalMaxString);

	set_property(kDressupLocationKey, to_string(aLocation));
	set_property(kDressupSelectorKey, selector);
	set_property(kDressupFamiliarSelectorKey, familiar_selector);
	set_property(kDressupMaxStringKey, parsed_additionalMaxString);
}



// -------------------------------------
// REDIRECTION
// -------------------------------------

int [location] gLockedLocationWaitWarningTime;

// The character can breathe in an underwater zone: an effect now, or owned
// gear the dressup can require (maxStringForLocation).
boolean smmSotsCanBreathe(int breathingEffectTurns, boolean ownsBreathingGear) {
	return breathingEffectTurns > 0 || ownsBreathingGear;
}

// Sot's parcel zones a redirect may send turns to. The Cyber Realm zones only
// take cyber skills, which smmConsult does not fight with: on 2026-11-30 the
// parcel was in Cyberzone 3 and both deeds and nep died there. Shadow Rift
// turns are free anyway; the ziggurat and shrines are not open in aftercore.
boolean sotsRedirectAllowed(location l) {
	if (l == $location[none] || l == $location[A Massive Ziggurat]
		|| l == $location[An Overgrown Shrine (Northwest)] || l == $location[An Overgrown Shrine (Northeast)]
		|| l == $location[An Overgrown Shrine (Southwest)] || l == $location[An Overgrown Shrine (Southeast)])
		return false;
	string name = l.to_string();
	if (name.contains_text("Shadow Rift") || name.contains_text("Cyberzone")) return false;
	// The parcel zone must still be open. On 2026-12-01 a Daily Dungeon turn
	// was redirected to Domed City of Grimacia after Transpondent ran out; KoL
	// answered "you don't know the transporter frequency" and the run stopped.
	if (l.zone == "Spaaace" && have_effect($effect[Transpondent]) <= 0) return false;
	// An underwater parcel zone needs the character to breathe there. On
	// 2026-12-10 The Dive Bar was refused twice ("without some way of breathing
	// underwater") once Mer-kinny Flavor had run out.
	if (l.environment == "underwater" && !smmDTestMode
		&& !smmSotsCanBreathe(breatheWaterEffectTurns(), smmSeaBreathingGear("") != $item[none])) return false;
	return smmDTestMode || can_adventure(l);
}

// A noncombat the forced.nc task forced (spikes, Avalanche, Fiesta Exit) and
// has not yet used. The value is the noncombatForcers entry the launch added;
// it stops counting as soon as KoLmafia no longer lists that entry. While it
// is pending no turn is redirected: on 2026-11-30 a sausage-goblin redirect
// took the turn meant for a spike's noncombat, and the next spike was refused
// because KoL allows only one pending force.
string kForcedNcPendingKey = "_smm.forcedNC.pending";
boolean forcedNcPending() {
	string pending = get_property(kForcedNcPendingKey);
	return pending != "" && get_property("noncombatForcers").contains_text(pending);
}

// A spike or Avalanche is waiting to be cast in the next fight. A redirect to a
// noncombat would spend that turn without a cast: on 2026-12-22 a June cleaver
// redirect took a paid Rift carrier, and the unconfirmed spike stopped the task
// (#562). Redirects to real fights carry the cast and stay allowed.
boolean forcedNcCastArmed() {
	return get_property(kSpikolodonNextCombatKey).to_boolean() || get_property(kAvalancheNextCombatKey).to_boolean();
}

// returns the location we should go when we do a wandering-monster redirect
// this should be the most important place to burn delay
boolean smmRedirectFallbackAllowed(location zone) {
	// The logging camp reports 100% ordinary combat, but its keepsake event
	// is superlikely and can still be overwritten by an incidental visit.
	return zone!=$location[none] && zone!=$location[The Smut Orc Logging Camp]
		&& zone.combat_percent>=100 && zone.environment!="underwater";
}

location smmRedirectFallback(location preferred,boolean [location] accessible) {
	location [int] candidates={preferred,$location[The Oasis],$location[Noob Cave]};
	foreach i, zone in candidates if (smmRedirectFallbackAllowed(zone) && accessible[zone]) return zone;
	return $location[none];
}

location smmRedirectFallback() {
	string configured=get_property("smm.redirect.fallback");
	location preferred=configured=="" ? $location[none] : configured.to_location();
	boolean [location] accessible;
	location [int] candidates={preferred,$location[The Oasis],$location[Noob Cave]};
	foreach i, zone in candidates if (smmRedirectFallbackAllowed(zone)) accessible[zone]=can_adventure(zone);
	// Without Ultrahydrated the Oasis gives its "Glug, Glug, Glug" noncombat
	// instead of the redirected wanderer, so it only carries one while the
	// effect lasts.
	if (have_effect($effect[Ultrahydrated])==0) accessible[$location[The Oasis]]=false;
	return smmRedirectFallback(preferred,accessible);
}

// The Lil' Doctor bag house call as a redirect target: its zone when the item
// is in hand, else none so the caller falls back to an ordinary zone.
location smmDoctorBagRedirect(item questItem, int held, int needed, location questLocation) {
	if (questItem == $item[none] || questLocation == $location[none] || needed < 1 || held < needed) return $location[none];
	return questLocation;
}

location redirectionDelayLocation() { // #locationfordelay #redirect delay location #redirectdelaylocation
	location rval;
	string reason;
	string ingredient = nextLatteIngredient();
	item guzItem = to_item(get_property("guzzlrQuestBooze"));
	location guzLoc = to_location(get_property("guzzlrQuestLocation"));
	string guzTier = get_property("guzzlrQuestTier");
	location sotsQuestLocation = "_sotParcelReturned".get_property().to_boolean() ? $location[none] : sotsQuestLocation();


    // LUCKY! -- should always be checked first
    if (have_effect($effect[Lucky!]) > 0) {
		reason = "lucky";
		rval = smmLuckyDestination(my_location());


	// LATTE LOVERS MEMBER'S MUG unlocks -- high priority so we can get the +4 rollover adventures
	} else if (ingredient != "") {
		assert(!isLatteIngredientUnlocked(ingredient), "nextLatteIngredient returned an unlocked ingredient");
		reason = "latte ingredient: " + ingredient;
		rval = kLatteLocations[ingredient];


	// AZAZEL we need non-combats, don't do if we finished, have the unicorn or we have all 4 items -- WE WANT NC HERE, SO ONLY BACKUP CAMERA WORKS, NOT JUST DELAY FROM WANDERING MONSTERS
// 	} else if (!(get_property("questM10Azazel") == "finished" || have_item($item[Azazel's unicorn])
// 		|| (have_item($item[comfy pillow]) && have_item($item[giant marshmallow]) && have_item($item[beer-scented teddy bear]) && have_item($item[booze-soaked cherry])) )) {
// 		reason = "Azazel";
// 		rval = $location[infernal rackets backstage];


	// PAGODA -- hey deze map is a superlikely, which is checked for BEFORE wandering monsters, so this makes sense
	} else if (!(have_item($item[Hey Deze map]) || (get_campground() contains $item[pagoda plans]))) {
		reason = "pagoda (Hey Deze map)";
		rval = $location[pandamonium slums];

	// elf farm raffle ticket superlikely
	} else if (have_item($item[Talisman o' Namsilat])
		&& item_amount($item[elf farm raffle ticket]) == 0 && !(get_campground() contains $item[pagoda plans])) {
		reason = "pagoda (elf farm raffle ticket)";
		rval = $location[inside the palindome];


	} else if (get_property("lastPlusSignUnlock").to_int() < my_ascensions() && !have_item($item[plus sign])) {
		reason = "zap wand: looking for plus sign";
		rval = $location[The Enormous Greater-Than Sign];


	// GUILD
	} else if (get_property("questG07Myst") == "started") {
		reason = "guild quest";
		rval = $location[The Haunted Pantry];

	} else if (get_property("questG08Moxie") == "started") {
		reason = "guild quest";
		rval = $location[The Sleazy Back Alley];

	} else if (get_property("questG09Muscle") == "started") {
		reason = "guild quest";
		rval = $location[The Outskirts of Cobb's Knob];


	} else if (get_property("questG04Nemesis") == "started" && $location[The Unquiet Garves].turns_spent < 5) {
		reason = "guild quest";
		rval = $location[The Unquiet Garves];
	} else if (get_property("questG04Nemesis") == "started" && $location[The Unquiet Garves].turns_spent >= 5) {
		print("*** Guild Quest is ready! ***", "red");
		rval = $location[The Unquiet Garves];

	} else if (questStage("questG04Nemesis") == 5) {
		reason = "guild quest";
		rval = $location[The "Fun" House]; // looking for Adventurer, $1.99 -- a superlikely, so we DO NOT need -combat



	// GUZZLR gold or platinum quest -- gold and platinum get precedence, see below for bronze
	} else if (guzItem != $item[none] && guzLoc != $location[none] && (guzTier == "gold" || guzTier == "platinum")) {
		if (isUnlocked(guzLoc)) {
			fullAcquire(guzItem);
			reason = "quzzlr gold or platinum quest";
			rval = guzLoc;
		} else {
			print(guzLoc + " is not yet unlocked, skipping Guzzlr quest!!!!!!!!!!!!!!!!!!", "red");
			reason = "Guzzlr " + guzTier + " quest zone locked";
			waitq(max(0, 10 - gLockedLocationWaitWarningTime[guzLoc]++));
// 			abort(guzLoc + " is not yet unlocked");
		}


	// OLIVER's PLACE
	} else if (sotsRedirectAllowed(sotsQuestLocation)
		// these locations will get done automatically elsewhere
		&& (sotsQuestLocation != $location[The Neverending Party] || ("_neverendingPartyFreeTurns".get_property().to_int() >= 9 && !"_neverendingPartyToday".get_property().to_boolean()))
	) {
		reason = "Milky-Eyed Sot's quest";
		rval = sotsQuestLocation;


	// for the A Quest, LOL quest
	} else if ($location[The Valley of Rof L'm Fao].turns_spent < 10) {
		reason = "A Quest, LOL quest";
		rval = $location[The Valley of Rof L'm Fao];


	// UNTINKER
	} else if (get_property("questM01Untinker") == "started") {
		reason = "untinker";
		rval = $location[The Degrassi Knoll Garage];


	// GUY MADE OF BEES #guy made of bee pollen -- NEEDS BACKUP CAMERA ONLY!!
// 	} else if (rval == $location[none] && !get_property("guyMadeOfBeesDefeated").to_boolean()) {
// 		reason = "Guy Made of Bee Pollen";
// 		rval = $location[The Haunted Bathroom];


	// GUZZLR bronze quest
	} else if (guzItem != $item[none] && guzLoc != $location[none]) {
		if (isUnlocked(guzLoc)) {
			fullAcquire(guzItem);
			reason = "quzzlr bronze quest";
			rval = guzLoc;
		} else {
			// An optional delivery: warn once a day and let the fallback below
			// choose the zone, as the gold and platinum branch does (#446).
			if (!get_property("_smm.GuzzlrLocationLockedWarningDone").to_boolean()) {
				set_property("_smm.GuzzlrLocationLockedWarningDone", "true");
				print(guzLoc + " is not yet unlocked, skipping the bronze Guzzlr quest", "red");
			}
			reason = "Guzzlr bronze quest zone locked";
		}


	// LIL' DOCTOR™ BAG
	} else if (questStage("questDoctorBag") >= 0) {
		item docQuestItem = get_property("doctorBagQuestItem").to_item();
		location docQuestLocation = get_property("doctorBagQuestLocation").to_location();
		int docQuestNumber = 1; // every Lil' Doctor bag house call asks for one item
		if (docQuestItem != $item[none] && docQuestLocation != $location[none])
			fullAcquire(docQuestItem, docQuestNumber);

		// An optional house call: without its item or its zone, the fallback
		// below chooses the zone instead of stopping the day (#446).
		rval = smmDoctorBagRedirect(docQuestItem, item_amount(docQuestItem), docQuestNumber, docQuestLocation);
		if (rval != $location[none])
			reason = "Lil' Doctor bag quest";
		else {
			print("Lil' Doctor bag quest skipped: have " + item_amount(docQuestItem) + " of " + docQuestNumber + " " + docQuestItem + " for " + docQuestLocation, "red");
			reason = "Lil' Doctor bag quest item or zone unavailable";
		}


	// No outstanding delay objective: choose a safe ordinary-combat carrier.
	} else {
		reason = "";
	}

	// DEFAULT also catches a branch above that matched but chose nothing,
	// such as a Guzzlr quest in a zone that is not unlocked yet. Returning
	// none would send the redirect to $location[none] and abort the caller.
	if (rval == $location[none]) {
		rval = smmRedirectFallback();
		assert(rval!=$location[none],"No reachable all-combat land zone is available for redirection");
		reason = (reason == "" ? "" : reason + ", falling back to ") + "reachable all-combat land zone; preserve Smut Orc keepsake progress";
	}

	print("redirectionDelayLocation: redirecting to " + rval + " for reason: " + reason, "orange");
	return rval;
}



string burnNextGodLobster() {
	string rval;

	int glFightsAvailable = 3 - to_int(get_property("_godLobsterFights"));
	if (glFightsAvailable == 0) return "";

	print("burnNextGodLobster, " + glFightsAvailable + " fights available", "green");

	if(!have_item($item[God Lobster's Crown]))
		rval = cli_execute_output("GodLobster regalia");
	else
		rval = cli_execute_output("GodLobster xp");

	return rval;
}



string toString(AdventureRecord advRecord) {
	if (advRecord.locationToUse != $location[none])
		return advRecord.locationToUse.to_string();
	else if (advRecord.itemToUse != $item[none])
		return advRecord.itemToUse.to_string();
	else if (advRecord.skillToUse != $skill[none])
		return advRecord.skillToUse.to_string();
	else
		return advRecord.funcString;
}


string smmAdventureUnavailableReason;
boolean smmAdventureLimitReply(string reply) {
	return reply == "Summon limit exceeded." || reply == "Summon limit exceeded";
}

// A known declined summon is distinct from an ambiguous failed request. Never
// call a combat runner on the previous fight page after this explicit reply.
void smmStartFreeSkillFight(skill source, int fightMP) {
	if (!have_skill(source)) {
		smmAdventureUnavailableReason = source + " is not available to this character";
		return;
	}
	string encounter = get_property("lastEncounter");
	smmDRequireActiveDay();
	monster foe = $monster[none];
	if (source == $skill[Aug. 8th: Cat Day!]) foe = $monster[cat-alien];
	if (source == $skill[Aug. 22nd: Tooth Fairy Day!]) foe = $monster[Tooth Golem];
	smmDPrepareMonster(foe, fightMP);
	string reply = smmRPUseSkill(source);
	smmDRequireActiveDay();
	if (smmAdventureLimitReply(reply) && current_round() == 0 && !handling_choice() && get_property("lastEncounter") == encounter)
		smmAdventureUnavailableReason = source + " reached its summon limit without an encounter";
}

void smmStartFreeSkillFight(skill source) { smmStartFreeSkillFight(source, 0); }

// Item use may invoke the native hook in a fresh interpreter with no zone.
boolean smmUseFightItem(item source, monster foe, int fightMP) {
	smmDPrepareMonster(foe, fightMP);
	string priorFoe = get_property("smm.nativeItemFoe");
	string priorMP = get_property("smm.nativeItemMP");
	try {
		set_property("smm.nativeItemFoe", foe.to_int());
		set_property("smm.nativeItemMP", fightMP);
		return museumSafeUse(1, source);
	} finally {
		set_property("smm.nativeItemFoe", priorFoe);
		set_property("smm.nativeItemMP", priorMP);
	}
}

// adventures at advRecord (a location, item or skill) including all pre-adventure checks but NOT finishing the turn
string getToAdventure(AdventureRecord advRecord) {
    // if we have a function string, call it first, as it might do things like dress up for the adventure
    if (advRecord.funcString != "") {
        string callString = advRecord.funcString;
        print("calling " + callString, "green");
        return call string callString ();

    } else if (advRecord.locationToUse != $location[none]) {
		clear(smmDRedirectMonsters);
		return smmZoneRequest(advRecord.locationToUse);
	}

	else if (advRecord.itemToUse != $item[none]) {
		preAdventureChecks();
		monster foe = $monster[none];
		if (advRecord.itemToUse == $item[photocopied monster]) foe = get_property("photocopyMonster").to_monster();
		if (advRecord.itemToUse == $item[drum machine]) foe = $monster[giant sandworm];
		return smmUseFightItem(advRecord.itemToUse, foe, 0);

	} else if (advRecord.skillToUse != $skill[none]) {
		preAdventureChecks();
		smmDPrepareMonster($monster[none]);
		return smmRPUseSkill(advRecord.skillToUse);
	}

    abort("getToAdventure: invalid AdventureRecord. No function, location, item or skill to use");
    return ""; // unreachable
}



// adventures at advRecord (a location, item or skill) including all pre- and post-adventure stuff
boolean anyAdventure(AdventureRecord advRecord) {
    print("anyAdventure: going to " + toString(advRecord), "green");
	smmAdventureUnavailableReason = "";
	string result = getToAdventure(advRecord);
	if (smmAdventureUnavailableReason != "") {
		print("anyAdventure: no encounter started: " + smmAdventureUnavailableReason, "orange");
		return false;
	}
	if (smmDTestMode) abort("native adventure runner is blocked in offline test mode");
	result += run_turn();
	assert(!postAdventure(), "anyAdventure: goals were satisfied, aborting");
	return true;
}



// fix for shadow locations not working
string [location] bugfixMap = {
	$location[Shadow Rift (The 8-Bit Realm)] : "/place.php?whichplace=8bit&action=8rift_free",
};



// Keep the caller's mood until the entire redirected adventure has finished.
// Consecutive redirects must not replace it with the first redirect's mood.
void saveRedirectMood() {
	if (!haveSavedMood()) saveMood();
}

void restoreRedirectMood() {
	if (!haveSavedMood()) return;
	restoreSavedMood();
	deleteSavedMood();
}

// prep for real location we're going to adventure at
// if we aren't going to redirect, this means doing essentially nothing
// if we ARE going to redirect, dressup and set the state for the redirect
// the redirection location is generally determined by redirectionDelayLocation()
location realAdvLocation(location aLocation, boolean shouldPrep) {
	location actualLocation = aLocation;
	string redirectOutfitSelector = "combat"; // we never want a NC when redirecting, more +combat will be added by maxStringForLocation
	string redirectionMaxString = isToteSwitchSafe() ? "" : "-equip makeshift garbage shirt";
	string redirectFamiliarSelector = "default"; // WE PROBABLY DO NOT WANT DEFAULT FAMILIAR -- the robortender might get equipped due to high value in the redirected-to zone
	if (shouldPrep) clear(smmDRedirectMonsters);


	// REDIRECT
	if (forcedNcPending()) {
		if (shouldPrep) print("advURLWithWanderingMonsterRedirect: not redirecting from " + aLocation + ": a forced noncombat (" + get_property(kForcedNcPendingKey) + ") is pending", "orange");
	} else if (!inRonin()) { // no redirect in ronin, ever
		location sotLoc = "_sotParcelLocation".get_property().to_location();
		boolean castArmed = forcedNcCastArmed();
		if (castArmed && shouldPrep) print("advURLWithWanderingMonsterRedirect: a spike or Avalanche cast is armed for the next fight: no June Cleaver or Lucky! redirect from " + aLocation, "orange");

		// LUCKY! WITH A CAST ARMED -- a Lucky! adventure is not the fight the cast needs, and a wanderer
		// redirect could meet one in its own zone, so stay here and keep Lucky! for a later turn
		if (castArmed && have_effect($effect[Lucky!]) > 0) {
			actualLocation = aLocation;

        // LUCKY!
        } else if (have_effect($effect[Lucky!]) > 0) {
            actualLocation = smmLuckyDestination(aLocation);
            assert(actualLocation!=$location[none],"No reachable supported Lucky destination is available");
			redirectOutfitSelector = "mp regen";
			redirectionMaxString = maxStringAppend(redirectionMaxString, "-equip \"I Voted!\" sticker, -equip Kramco Sausage-o-Matic&trade;, -equip cursed magnifying glass, -equip broken champagne bottle, -equip mafia thumb ring, -equip aerogel attache case, -equip pantogram pants, -equip bat wings");
			print("advURLWithWanderingMonsterRedirect: using " + actualLocation + " for the current Lucky! adventure", "orange");


		// JUNE CLEAVER -- these NC's generally don't advance delay() but they do for the Sot's quest
		} else if (!castArmed && !"_sotParcelReturned".get_property().to_boolean() && "_juneCleaverFightsLeft".get_property().to_int() <= 0
			&& sotsRedirectAllowed(sotLoc)
			&& (sotLoc != $location[The Neverending Party] || "_neverendingPartyFreeTurns".get_property().to_int() >= 9 || "_neverendingPartyToday".get_property().to_boolean())) {
			actualLocation = sotLoc;
			redirectOutfitSelector = "equip June Cleaver"; // cleaver adventures never risk a NC (???????????????)
			redirectionMaxString = maxStringAppend(redirectionMaxString, "-equip \"I Voted!\" sticker, -equip Kramco Sausage-o-Matic&trade;, -equip cursed magnifying glass, -equip broken champagne bottle, -equip mafia thumb ring, -equip aerogel attache case, -equip pantogram pants, -equip bat wings"); // we don't need exp for cleaver adventures, so overwrite this instead of adding to it
			print("advURLWithWanderingMonsterRedirect: redirecting to " + actualLocation + " for a June Cleaver adventure at the Sot's quest", "orange");


		// SAUSAGE GOBLIN guaranteed
		} else if (chanceOfSausageGoblinNextTurn() >= 1.0) {
			actualLocation = redirectionDelayLocation();

			redirectOutfitSelector = "5 item";
			redirectionMaxString = maxStringAppend(redirectionMaxString, "equip Kramco Sausage-o-Matic&trade;, -equip \"I Voted!\" sticker, -equip June Cleaver, -equip cursed magnifying glass, -equip Everfull Dart Holster, -equip broken champagne bottle, -equip mafia thumb ring, -equip aerogel attache case, -equip pantogram pants, -equip bat wings");

            // don't waste the early (higher-chance) space jellyfish uses on a sausage goblin
			if ("_spaceJellyfishDrops".get_property().to_int() >= 2)
				redirectFamiliarSelector = "space jellyfish";
			else
                redirectFamiliarSelector = "default";
			if (shouldPrep) smmDRedirectMonsters[$monster[sausage goblin]] = true;
			print("advURLWithWanderingMonsterRedirect: redirecting to " + actualLocation + " for a sausage goblin", "orange");


		// VOTE MONSTER -- if it's free or valued at more than the turn value
		} else if (voteMonsterNext()) {
			monster voteMonster = get_property("_voteMonster").to_monster();
			if (wantVoteMonster()) {
				actualLocation = redirectionDelayLocation();

				redirectionMaxString = smmVoteRedirectMaxString(redirectionMaxString, get_property("_voteFreeFights").to_int());

				if (voteMonster == $monster[terrible mutant]
					|| voteMonster == $monster[angry ghost]
					|| voteMonster == $monster[government bureaucrat]
					|| voteMonster == $monster[slime blob]) {
					redirectOutfitSelector = "10 item";
					redirectFamiliarSelector = "item";
				} else if (nonCombatChance(actualLocation) == 0.0) {
					redirectOutfitSelector = "exp";
				}

				// VOTE MONSTER OUTFIT -- uncomment one of these 3 options
				if (voteMonster == $monster[terrible mutant])
					redirectionMaxString = maxStringAppend(redirectionMaxString, ""); // equip nothing = get mutant arm
// 				if (voteMonster == $monster[terrible mutant] && available_amount($item[mutant arm]) > 0 && countHandsUsed(redirectionMaxString) < 2) // equip the mutant arm to get the mutant legs
// 					redirectionMaxString = maxStringAppend(redirectionMaxString, "+equip mutant arm"); // equip mutant arm = get mutant leg
// 				if (voteMonster == $monster[terrible mutant] && available_amount($item[mutant legs]) > 0 && !wantsToEquip(redirectionMaxString, $slot[pants])) // equip the mutant legs to get the mutant crown
// 					redirectionMaxString = maxStringAppend(redirectionMaxString, "+equip mutant legs"); // equip mutant leg = get mutant crown

				if (shouldPrep && voteMonster != $monster[none]) smmDRedirectMonsters[voteMonster] = true;
				print("advURLWithWanderingMonsterRedirect: redirecting to " + actualLocation + " for a vote monster: " + voteMonster, "orange");
			} else
				print("advURLWithWanderingMonsterRedirect: SKIPPING redirecting to " + actualLocation + " for a vote monster: " + voteMonster + " -- we don't want it", "red");


		// CURSED MAGNIFYING GLASS -- VOID MONSTER
		} else if (get_property("cursedMagnifyingGlassCount").to_int() >= 13 && get_property("_voidFreeFights").to_int() < 5) {
			actualLocation = redirectionDelayLocation();
			redirectionMaxString = maxStringAppend(redirectionMaxString, "equip cursed magnifying glass, 0.1 exp, -equip Kramco Sausage-o-Matic&trade;, -equip \"I Voted!\" sticker, -equip June Cleaver, -equip Everfull Dart Holster, -equip broken champagne bottle, -equip mafia thumb ring, -equip bat wings");

			if (nonCombatChance(actualLocation) > 0.0)
				redirectionMaxString = maxStringAppend(redirectionMaxString, "-equip aerogel attache case, -equip pantogram pants");
			else
				redirectOutfitSelector = "exp";

			if (shouldPrep) foreach m in $monsters[void guy, void slab, void spider] smmDRedirectMonsters[m] = true;
			print("advURLWithWanderingMonsterRedirect: redirecting to " + actualLocation + " for a VOID monster", "orange");


		// PERVERT -- takes a turn, do last
		} else if (smutOrcPervertProgress() >= 19) {
			actualLocation = $location[The Smut Orc Logging Camp];
			redirectOutfitSelector = "exp";
			redirectionMaxString = maxStringAppend(redirectionMaxString, "-equip cursed magnifying glass, -equip Kramco Sausage-o-Matic&trade;, -equip \"I Voted!\" sticker, -equip June Cleaver, -equip broken champagne bottle");
			print("advURLWithWanderingMonsterRedirect: getting smut orc pervert instead", "orange");
		}
	}

	// DRESSUP -- change outfit if redirecting, but make sure the "current" outfit stays the same
	if (shouldPrep && actualLocation != aLocation) {
		saveRedirectMood();
		setDefaultMoodForLocation(actualLocation);

		// save and restore the automated dressup settings that got us to our current outfit
		backupAutomatedDressup(kRedirectSavedEquipSetKey);

		automate_dressup(actualLocation, redirectOutfitSelector, redirectFamiliarSelector, redirectionMaxString);

		restoreAutomatedDressup(kRedirectSavedEquipSetKey);
		// No healing here: the outfit changes maximum HP again before the
		// fight, so the caller heals once, last (advURLWithWanderingMonsterRedirect).

	} else { // if we redirected last adv, this should dress us in the proper attire
		restoreRedirectMood();

		set_location(aLocation);
		dressup("", false);
	}

	return actualLocation;
}


// true iff the next time we adventure with advURLWithWanderingMonsterRedirect we will redirect
boolean willRedirect(location aLocation) {
	return realAdvLocation(aLocation, false) != aLocation;
}



// Adventure with advURL() (which means doing the same pre-automation that adventure() does, but without the turn automation or post-automation)
// but automatically redirects known wandering monsters to areas with delay
// Useful for when adventuring in an area where burning delay is not useful
// first try: will redirect vote monsters to the smut orc chasm so that we can get smut orc perverts essentially for free
// the adventure itself and post-adv checks have to be done by the caller
// if we redirected, the caller may also have to re-dress -- recommend saving the outfit after dressup() and then restoring after calling this
boolean smmTargetDropReady(monster actual,monster wanted,float available,float minimum) {
	return wanted==$monster[none] || actual!=wanted || minimum<=0 || available>=minimum;
}

// The shadow orrery section of ccs/unrestricted.ccs uses only a shard of
// double-ice and gas cans thrown two at a time. With too few KoLmafia sends an
// empty macro, KoL answers "You're on your own, partner" and the fight stays
// open (2026-12-08: 1 gas can, no shard). Stock before every Rift adventure.
int kShadowOrreryGasCans = 10; // buy target: five "item gas can,gas can" lines
int kShadowOrreryMinGasCans = 2; // playable floor: one line

boolean shadowOrreryStocked(int shards, int gasCans) {
	return shards >= 1 && gasCans >= kShadowOrreryMinGasCans;
}

// The Rift's noncombat is due: a forced one is pending (spike, Avalanche or
// Fiesta Exit), or the natural one, when encountersUntilSRChoice is known and 0.
boolean shadowRiftNoncombatDue(boolean forcedNcIsPending, string encountersUntilChoice) {
	return forcedNcIsPending || (encountersUntilChoice != "" && encountersUntilChoice.to_int() <= 0);
}

// The orrery can come only at that noncombat, on a Rufus entity quest whose
// target is the orrery (or not yet named). No entity quest, no boss.
boolean shadowOrreryMayCome(boolean riftNoncombatDue, string questType, string questTarget) {
	if (!riftNoncombatDue || questType != "entity") return false;
	return questTarget == "" || questTarget.to_lower_case().contains_text("orrery");
}

// bossPossible: the orrery may come next (shadowOrreryMayCome). Then a supply
// below the playable floor stops the run before adventuring; otherwise it warns.
void stockShadowOrreryItems(boolean bossPossible) {
	if (can_interact()) {
		if (item_amount($item[shard of double-ice]) < 1) {
			int shardPrice = mall_price($item[shard of double-ice]);
			if (shardPrice > 0 && shardPrice <= 1000)
				smmSpendGuardedBuy(1, $item[shard of double-ice], 1000, "shadow orrery shard"); // hard cap 1,000 Meat (Sacha, 2026-12-02)
		}
		int gasCansShort = kShadowOrreryGasCans - item_amount($item[gas can]);
		if (gasCansShort > 0) {
			// The lower of 2x the current price (Sacha, 2026-12-02) and the market
			// average plus 10% (smmDailyPurchaseLimit). smmSpendGuardedBuy also
			// enforces the no-buy fence and shared daily allowance before buying.
			int gasCanPrice = mall_price($item[gas can]);
			int gasCanLimit = smmDailyPurchaseLimit(2 * gasCanPrice, smmSpendAveragePrice($item[gas can]));
			if (gasCanLimit <= 0 || gasCanPrice <= 0 || gasCanPrice > gasCanLimit)
				print("stockShadowOrreryItems: no gas cans bought: mall price " + gasCanPrice + ", limit " + gasCanLimit
					+ " (2x price, capped at the average sale price + 10%; 0 means no known average)", "orange");
			else
				if (smmSpendGuardedBuy(gasCansShort, $item[gas can], gasCanLimit, "shadow orrery gas cans") < gasCansShort)
					print("stockShadowOrreryItems: the mall filled only part of " + gasCansShort + " gas cans at up to " + gasCanLimit + " Meat", "orange");
		}
	}
	int shards = item_amount($item[shard of double-ice]);
	int gasCans = item_amount($item[gas can]);
	if (shadowOrreryStocked(shards, gasCans)) return;
	string message = "stockShadowOrreryItems: a shadow orrery needs a shard of double-ice and at least " + kShadowOrreryMinGasCans
		+ " gas cans (have " + shards + " shard, " + gasCans + " gas cans)";
	if (bossPossible && can_interact())
		abort(message + "; a Rufus boss may come next, so stopping before the fight");
	print(message + "; no boss is due, carrying on", "orange");
}

string advURLWithWanderingMonsterRedirect(location aLocation,float minimumItemDrop) {
	preAdventureChecks(); // need this here so any potential maximize before an adv (esp. combat freq) gets the benefit of our mood -- also useful to stop before redressing if there's a trigger

	// REDIRECT LOCATION AND DRESSUP
	location actualLocation = realAdvLocation(aLocation, true);

	// ADVENTURE
	setDefaultMoodForLocation(actualLocation);
	if (actualLocation==aLocation && minimumItemDrop>0)
		assert(item_drop_modifier()>=minimumItemDrop,"Target zone needs at least "+minimumItemDrop+"% item drop after dressing");
	if (actualLocation.to_string().contains_text("Shadow Rift"))
		stockShadowOrreryItems(shadowOrreryMayCome(shadowRiftNoncombatDue(forcedNcPending(), get_property("encountersUntilSRChoice")), get_property("rufusQuestType"), get_property("rufusQuestTarget")));
	if (actualLocation.to_string().contains_text("Shadow Rift") && get_property("rufusQuestType") == "entity"
		&& shadowRiftNoncombatDue(forcedNcPending(), get_property("encountersUntilSRChoice"))) {
		monster boss = get_property("rufusQuestTarget").to_monster();
		if (boss != $monster[none]) smmDRedirectMonsters[boss] = true;
		else foreach candidate in $monsters[shadow cauldron, shadow matrix, shadow orrery, shadow scythe, shadow spire, shadow tongue]
			smmDRedirectMonsters[candidate] = true;
	}
	string aPage;
	try {
		string url = bugfixMap contains actualLocation && have_effect($effect[Shadow Affinity]) > 0
			? bugfixMap[actualLocation] : to_url(actualLocation);
		aPage = smmZoneRequest(actualLocation, url);
	} finally { clear(smmDRedirectMonsters); }

	// moved back to postAdventure()
// 	if (actualLocation == $location[The Smut Orc Logging Camp] && aPage.contains_text("fight.php")) {
// 		setSmutOrcPervertProgress(smutOrcPervertProgress() + 1);
// 		print("setting smutOrcPervertProgress to: " + smutOrcPervertProgress() + ", turns spent in zone: " + $location[The Smut Orc Logging Camp].turns_spent + ", turns in zone for last pervert: " + to_int(get_property(kLastSmutOrcPervertTurnsSpentKey)));
// 	}

	return aPage;

	// the adventure itself and post-adv checks have to be done by the caller
	// if we redirected, the caller will also have to re-dress, which it can do with restoreOutfit(kRedirectSavedEquipSetKey, true);
}

string advURLWithWanderingMonsterRedirect(location aLocation) {
	return advURLWithWanderingMonsterRedirect(aLocation,0);
}



// runs a turn given the page string returned from visit_url or advURLWithWanderingMonsterRedirect
// differs from run_turn in that it handles choices that follow the fight, and prints the page when there's an error
string runTurn(string pageString, string scriptString) {
	string rval;

	// ERROR?
	if (isErrorPage(pageString)) {
		abort(pageString);

	// CHOICE
	} else if (handling_choice() || choice_follows_fight()) {
		rval += run_choice(-1);
		assert(!handling_choice(), "still handling a choice");

	// "NO ACTION" ADVENTURE (?)
	} else if (!contains_text(pageString, "fight.php")) {
		print("********* DETECTED 'no action' ADVENTURE page output follows **********", "red");
		print(pageString);

	// FIGHT
	} else {
        assert(inCombat(), "not in combat");

		print("executing script: " + scriptString, "green");
		rval += smmGateRunCombat(scriptString); // we want to run combat this way so that any relevant CCS will override the default kill script in smmConsult
        // rval += customScriptWithDefaultKill(1, last_monster(), pageString, scriptString); DO NOT DO THIS

        if (inCombat()) {
            abort("still in combat after running script: " + scriptString);
        } else if ("_lastCombatLost".get_property().to_boolean()) {
            abort("lost combat after running script: " + scriptString);
        } else if (choice_follows_fight())
			rval += run_choice(-1);
	}

	return rval;
}

// replicates the full automation of adventure() but with automatic redirect of known wandering monsters to areas with delay
// the redirect is handled by advURLWithWanderingMonsterRedirect(), see that above for specifics of what is getting redirected
// returns true if we adventured in the specified location, false otherwise (redirect or failed adv or incomplete adventure/still in a choice/still in a fight)
// calls runTurnCallback with with page and the given script, with a default of runTurn() above.
string redirectAdventureHelper(location aLocation, string scriptString, string runTurnCallback) {
	assert(aLocation != $location[none], "redirectAdventure(location, string): can't adventure at location none");
	if (runTurnCallback == "") runTurnCallback = "runTurn";
	boolean hadGoals = haveGoals(); // if have goals now and not later, presumably they're completed

	moodExecute(); // need this here so any potential maximize before an adv (esp. combat freq) gets the benefit of our mood

	// we need this for automated dressing (even though we are going to dressup
	// for redirect explicitly)... so this may equip something (e.g. i voted sticker, Kramco sausage grinder, etc.)
	// that we might later remove before adventuring
	dressup("", false);
	saveOutfit(kRedirectSavedEquipSetKey); // the outfit we had on before redirecting

	string pageString, turnResults;
	try {
		// assigns the outer pageString: a shadowing declaration here made a
		// plain noncombat (no fight, no choice) return "", which callers read
		// as an error page
		pageString = advURLWithWanderingMonsterRedirect(aLocation);

		if (aLocation == my_location())
			turnResults = call string runTurnCallback(pageString, scriptString);
		else
			turnResults = call string runTurnCallback(pageString, ""); // if we redirected, use the default script

	} finally {
		// Restore before postAdventure or goal checks can abort, including
		// when this was the last turn and no ordinary adventure follows.
		restoreRedirectMood();
		postAdventure();
		if (hadGoals && !haveGoals())
			abort("redirectAdventureHelper: goals completed!");
		restoreOutfit(kRedirectSavedEquipSetKey); // will usually be the same outfit, unless we redirected
		if (my_location() != aLocation)
			set_location(aLocation); // required because after a redirection, the location setting will be incorrect
	}

	return pageString + turnResults;
}

// replicates the full automation of adventure() but with automatic redirect of known wandering monsters to areas with delay
// the redirect is handled by advURLWithWanderingMonsterRedirect(), see that above for specifics of what is getting redirected
// returns true if we adventured in the specified location at least once, false otherwise
// all adventures count against the number of adventures done, even if they take no turns
boolean redirectAdventure(location aLocation, int turnCount, string scriptString, string runTurnCallback) {
	print("redirectAdventure: base location: " + aLocation + ", turns to adventure: " + turnCount + ", script: " + scriptString, "green");

	assert(aLocation != $location[none], "redirectAdventure(location, string, int): can't adventure at location none");

	if (inRonin()) { // no redirect in ronin, ever
		boolean adventureWasSuccessful = smmAdventure(turnCount, aLocation, "");
		assert(adventureWasSuccessful, "redirectAdventure (in ronin!): failed adventuring in " + aLocation);
		return true;
	}

	int turnsDone = 0;
	while (turnsDone < turnCount && my_adventures() > 0) {
		print("adventure #" + (turnsDone + 1) + " at " + aLocation, "green");
		string adventureResult = redirectAdventureHelper(aLocation, scriptString, runTurnCallback);
		if (isErrorPage(adventureResult)) {
			print(adventureResult, "red");
			return false;
		}
		turnsDone++;
	}

	return true;
}

boolean redirectAdventure(location aLocation, int adventures, string scriptString) {
	return redirectAdventure(aLocation, adventures, scriptString, "");
}

// replicates the full automation of adventure() but with automatic redirect of known wandering monsters to areas with delay
// the redirect is handled by advURLWithWanderingMonsterRedirect(), see that above for specifics of what is getting redirected
boolean redirectAdventure(location aLocation, string scriptString) {
	assert(aLocation != $location[none], "redirectAdventure(location, int): can't adventure at location none");
	return redirectAdventure(aLocation, 1, scriptString);
}

boolean redirectAdventure(location aLocation, int adventures) {
	assert(aLocation != $location[none], "redirectAdventure(location, int): can't adventure at location none");
	return redirectAdventure(aLocation, adventures, "");
}

void ra(location aLocation, int adventures) {
	redirectAdventure(aLocation, adventures);
}



// -------------------------------------
// TARGET MOB
// -------------------------------------

// returns a script for olfacting the given monster
string olfactionScript(monster aMonster) {
	string rval = "";

	if (olfactsAvailable() <= 0)
		print("******* we wanted to olfact " + aMonster + ", but we don't have any more uses of Transcendent Olfaction *******", "red");
	else if (combat_skill_available($skill[Transcendent Olfaction])
		&& to_monster(get_property("olfactedMonster")) != aMonster)
		rval += "skill " + to_int($skill[Transcendent Olfaction]) + ";";

	if (my_mp() < mp_cost($skill[Gallapagosian Mating Call]))
		print("******* we wanted to Gallapagosian Mating Call " + aMonster + ", but we don't have enough MP *******", "red");
	else if (have_skill($skill[Gallapagosian Mating Call])
		&& to_monster(get_property("_gallapagosMonster")) != aMonster)
		rval += "skill " + to_int($skill[Gallapagosian Mating Call]) + ";";

	if ("_latteCopyUsed".get_property().to_boolean())
		print("******* we wanted to Offer Latte to Opponent " + aMonster + ", but today's use is already spent *******", "orange");
	else if (equipped_amount($item[latte lovers member's mug]) < 1
		|| !combat_skill_available($skill[Offer Latte to Opponent]))
		print("******* we wanted to Offer Latte to Opponent " + aMonster + ", but we don't have the skill (we are "
			+ (equipped_amount($item[latte lovers member's mug]) >= 1 ? "" : "NOT")
			+ " wielding the latte lover's mug) *******", "orange");
	else if (to_monster(get_property("_latteMonster")) != aMonster)
		rval += "skill " + to_int($skill[Offer Latte to Opponent]) + ";";

	if (!have_skill($skill[Get a Good Whiff of This Guy]))
		print("******* we wanted to Get a Good Whiff of This Guy " + aMonster + ", but we don't have the skill (familiar is "
			+ (my_familiar() == $familiar[Nosy Nose] ? "" : "NOT")
			+ " Nosy Nose) *******", "yellow");
	else if ((to_monster(get_property("nosyNoseMonster")) != aMonster))
		rval += "skill " + to_int($skill[Get a Good Whiff of This Guy]) + ";";

	return rval;
}


// returns true if we fought the main target and won, false otherwise
skill [int] smmTargetScriptSkills(string targetScript) {
	return smmListedMacroSkills(targetScript);
}

int smmTargetScriptMPCost(string targetScript) {
	return smmListedSkillMPCost(targetScript);
}

boolean smmTargetScriptUsesSkill(string targetScript,skill wanted) {
	foreach i, cast in smmTargetScriptSkills(targetScript) if (cast==wanted) return true;
	return false;
}

string smmTargetSkillScript(skill cast) {
	return cast==$skill[none] ? "" : "skill "+cast+";";
}

string targetMobFightHelper(location aLocation, monster [] target_monsters, string scriptToUse, int maxPerTurnCost, boolean optimal, boolean shouldOlfact,monster dropTarget,float minimumItemDrop) {
	string rval;
	string prefightScript;

	// COMBAT at this point we should be in combat
	assert(inCombat(), "targetMobFightHelper: should be in combat, but we aren't");

	 // the max number of non-targets we want unbanished, 1 if we can replace or 0 otherwise
	int maxNonTargetsUnbanished = 0;
// 	if (have_skill($skill[Macrometeorite]) || item_amount($item[fish-oil smoke bomb]) > 0) maxNonTargetsUnbanished = 1;
	if (have_skill($skill[Macrometeorite])) maxNonTargetsUnbanished = 1;
	int unbanishedNonTargets = unbanishedNonTargets(aLocation, target_monsters);

	// REPLACE/BANISH
	// don't replace a wandering monster, drop through to combat processing, remembering that banish / replace may not result in actually getting a target monster
	if (!contains_monster(aLocation, last_monster())) {
		print("looks like we're in combat with a wandering monster", "orange");

	// A forced encounter (for example, a crystal-ball prediction) can still
	// present a monster Mafia considers banished. Rebanishing cannot improve
	// the normal encounter pool; finish it with the default CCS instead.
	} else if (!arrayContains(target_monsters, last_monster()) && is_banished(last_monster())) {
		print("Encountered an already-banished non-target: " + last_monster() + "; using the default CCS.", "orange");

	// we can usefully replace or banish the monster we're in combat with
	} else if (!arrayContains(target_monsters, last_monster())) {

		// REPLACE: if there is exactly 1 unbanished, non-target monster and we get the wrong monster
		print("unbanished non-targets during combat: " + unbanishedNonTargets, "blue");
		PrioritySkillRecord replacer=chooseReplaceMonsterSkill();
		if (replacer.theSkill!=$skill[none] && unbanishedNonTargets == 1) { // replacing among several non-targets need not produce a target
			rval += visit_url("/fight.php?action=steal", true, false); // pickpocket if able
			rval += smmRPUseSkill(replacer.theSkill);
			// drop to FIGHT

		// FREE-RUNAWAY
// 		} else if (unbanishedNonTargets > maxNonTargetsUnbanished && item_amount($item[fish-oil smoke bomb]) > 0) {
// 			visit_url("/fight.php?action=steal", true, false); // pickpocket if able
// 			throw_item($item[fish-oil smoke bomb]);
// 			return false;

		// BANISH
		} else {
			PrioritySkillRecord banisher = banishToUse(aLocation, maxPerTurnCost);

			if (banisher.theSkill != $skill[none]) {
				print("RECOMMENDING BANISHER: " + banisher.theSkill, "green");
				rval += visit_url("/fight.php?action=steal", true, false); // pickpocket if able
				smmRPUseSkill(banisher.theSkill);
				if (banisher.theSkill == $skill[Spring Kick]) // doesn't end combat
				    run_combat(); // or use defaultKill()???
				assert(!inCombat(), "targetMobFightHelper: tried to banish, but we're still in combat");
				return rval;

			// can't replace and can't banish
			} else {
				if (optimal)
					abort("Can't banish OR macro!");
				else
					print("WARNING: Can't banish OR macro!", "orange");
			}
		}

	} else
		print("We should be in combat with a target monster", "green");

	// TARGET MONSTER ONLY: olfact and run custom script
	if (arrayContains(target_monsters, last_monster())) {
		assert(smmTargetDropReady(last_monster(),dropTarget,item_drop_modifier(),minimumItemDrop),
			"Target "+dropTarget+" needs at least "+minimumItemDrop+"% item drop in its actual combat outfit");
		if (target_monsters[0] == last_monster()) {
			// OLFACT
			if (shouldOlfact)
				prefightScript += olfactionScript(last_monster());

			// SKILL TO USE
			if (scriptToUse != "") {
				prefightScript += scriptToUse;
				if (!scriptToUse.ends_with(";"))
					prefightScript += ";";
			}
		}
		// Preserve a setup failure before the default CCS can kill the monster.
		set_property("lastMacroError", "");
		executeScript(prefightScript);
		assert(get_property("lastMacroError") == "",
			"targetMobFightHelper: combat setup failed: " + get_property("lastMacroError"));
		
		// special case if the skill is Use the Force, which drops us into a choice adventure
		if (smmTargetScriptUsesSkill(scriptToUse,$skill[Use the Force]) && (handling_choice() || choice_follows_fight())) {
			rval += visit_url("/main.php", false, false);
			assert(handling_choice() && last_choice()==1387,"targetMobFightHelper: expected the saber's reward choice");
			return rval + run_choice(3);
		} else if (choice_follows_fight())
			print("WARNING: choice follows, script used: " + scriptToUse + "!", "red");


	// NON-TARGET MONSTER -- despite possible redirection/banishment, we're in combat with the wrong monster
	} else
		print("WARNING: combat with non-target monster!!!", "orange");

	// FIGHT
	rval += run_combat();
	assert(!inCombat(), "targetMobFightHelper: still in combat after run_combat");

	return rval;
}

string targetMobFightHelper(location aLocation,monster [] targets,string script,int maxCost,boolean optimal,boolean olfact) {
	return targetMobFightHelper(aLocation,targets,script,maxCost,optimal,olfact,$monster[none],0);
}

// Adventure multiple times in aLocation, banishing monsters that aren't in the given array. Uses the automate_dressup mechanism to equip the banishing equipment (which won't work if we're not using the outfit automator)
// Will use Macrometeorite iff all unbanished normal (non-wandering) mobs we could get are in the target array (in other words, iff using macro will "guarantee" a target mob, assuming we don't get a wandering mob)
// Will olfact the first monster in the array (index #0) iff "kills" > 1
// Will kill "kills" monsters. This may take more than "kills" adventures if wandering monsters appear (or if "optimal" is false).
// If "kills" is 0, will only do a single turn not matter what (i.e. will not follow choices or anything else) and will return false if the combat wasn't with the target mob.
// Returns true otherwise.
// Will follow choice adventures if a default is available (even if "kills" is 0). Will abort if we get a choice adventure and no default is available.
// Will abort if optimal is true and can't banish or macro the wrong monster
// Otherwise will continue and do the best it can with olfactions.
// If maxPerTurnCost is less than the cost of fueling, will fuel up and use the Asdon Martin banish first -- see banishToUse() for details.
boolean targetMob(location aLocation, monster [] target_monsters, string targetScript, int kills, boolean optimal, int maxPerTurnCost,monster dropTarget,float minimumItemDrop) {
	minimumItemDrop=dropTarget==$monster[none] ? 0 : max(0,minimumItemDrop);
// 	if (have_effect($effect[On the Trail]) > 0 && !isOlfacted(target_monsters)) {
// 		if (user_confirm("We're about to target mob: " + target_monsters[0] + " while we're olfacting " + get_property("olfactedMonster") + ". Uneffect On the Trail and continue?", 60000, true))
// 			uneffect($effect[On the Trail]);
// 		else
// 			abort("targetMob: user aborted");
// 	}
	assert(count(target_monsters) > 0, "targeting nobody?? target_monsters has no elements");
	monster priorTrackerTarget=smmTrackerTarget;
	smmTrackerTarget=target_monsters[0];
	try {
	if (!isAutomatingDressup()
		&& !smmConfirm("We're targetting a mob but we have no automated dressup set up, therefore we can't auto-banish... continue?", true))
		abort("targetMob: targetting mob but not automated dressup (user aborted)");

	print("targetMob: going to " + aLocation + " and targeting mob: " + target_monsters[0] + " (" + count(target_monsters) + " total targets) " + kills + " times, optimal: " + optimal + ", maxPerTurnCost: " + maxPerTurnCost, "green");

	string aPage;
	int kStartingKills = kills;
	if (kills == 0) kills = 1; // need 1 to get into the loop, we'll detect kStartingKills and break out below

	boolean hadGoals = haveGoals(); // if we have goals now and not later, presumably they're completed
	int noActionInARow = 0; // number of "no action" adv in a row we've had -- more than 3 in a row means we're probably on a new type of error page instead

	while (kills > 0) {
		preAdventureChecks(); // need this here so any potential maximize before an adv (esp. combat freq) gets the benefit of our mood -- also useful to stop before redressing if there's a trigger

		 // the max number of non-targets we want unbanished, 1 if we can replace or 0 otherwise
		int maxNonTargetsUnbanished = 0;
		PrioritySkillRecord replacer=chooseReplaceMonsterSkill();
		if (replacer.theSkill!=$skill[none] || (canFreeRunaway(maxPerTurnCost) && monsterQueueCopies(target_monsters[0]) >= 4))
			maxNonTargetsUnbanished = 1;

		// BANISH equip a banishing item if we're going to banish
		string tweakItem = "";
		if (unbanishedNonTargets(aLocation, target_monsters) > maxNonTargetsUnbanished) {
			PrioritySkillRecord equip_banish = banishToUse(aLocation, maxPerTurnCost);
			if (equip_banish.theSkill == $skill[none])
				print("NO RECOMMENDED BANISHER!!", "orange");
			else
				print("RECOMMENDING BANISHER: " + equip_banish.theSkill, "green");
			if (equip_banish.theItem != $item[none]) {
				print("EQUIPPING: " + equip_banish.theItem, "blue");
				tweakItem = "+equip " + equip_banish.theItem;
			}
		} else if (monsterQueueCopies(target_monsters[0]) < 4) { // if the queue is full of the monster we're after, don't bother with olfacting
			// if we're not going to banish, maybe equip to olfact?
			tweakItem = dressForOlfaction(aLocation, target_monsters[0]);
		}
		if (unbanishedNonTargets(aLocation,target_monsters)==1 && replacer.theItem!=$item[none])
			tweakItem=maxStringAppend(tweakItem,"equip "+replacer.theItem);
		dressup(tweakItem, false);
		saveOutfit(kTargetMobSavedEquipSetKey);

		smmRestoreMP(mp_cost($skill[Gallapagosian Mating Call]) + smmTargetScriptMPCost(targetScript));

		int unbanishedNonTargets = unbanishedNonTargets(aLocation, target_monsters);
		print("targetMob: unbanished non-targets before combat: " + unbanishedNonTargets, "blue");
		boolean tracking=my_familiar()==$familiar[Red-nosed Snapper]
			&& get_property(kDressupFamiliarSelectorKey).contains_text("[tracker]");
		try {
			boolean chainedFight = false;

			// DIRECT TARGET map the monsters, time-spinner
			if (get_property("mappingMonsters").to_boolean() || (!tracking
				&& monsterQueueCopies(target_monsters[0]) == 1 //  no extra copies in the queue
				&& unbanishedNonTargets >= 1)) {

				if (smmMapAvailable(get_property("mappingMonsters").to_boolean(), get_property("_monstersMapped").to_int())) {
					print("targetMob: mapping (map the monsters) target monster: " + target_monsters[0], "green");
					if (!to_boolean(get_property("mappingMonsters"))) {
						smmDRequireActiveDay();
						if (!smmRPUseSkill(1, $skill[Map the Monsters]))
							abort("tried to cast map the monsters but it didn't work!");
						smmDRequireActiveDay();
					}
					assert(smmTargetDropReady(target_monsters[0],dropTarget,item_drop_modifier(),minimumItemDrop),"Mapped target lacks its required item drop");
					aPage = smmMapAction("adventure", 0, aLocation);
					aPage = smmAwaitMapChoice(aLocation, aPage);
					if (aPage == "") return false;
					runMapChoice(aPage, target_monsters[0]);
					chainedFight = true;

				// save time-spinners for hitting high-value Recent Fight
				// } else if (to_int(get_property("_timeSpinnerMinutesUsed")) <= 7) {
				// 	print("targetMob: traveling back in time (time-spinner) to fight target monster: " + target_monsters[0], "green");
				// 	string spinResult = timespinnerFight(target_monsters[0]);
				// 	if (spinResult != "")
				// 		chainedFight = true;

				} else
					print("targetMob: would like to direct target: " + target_monsters[0] + " but no direct mapper available", "orange");
			}

			// DO THE ADVENTURE
			if (!chainedFight && !choice_follows_fight()) {
				aPage = advURLWithWanderingMonsterRedirect(aLocation,minimumItemDrop);
			} else
				aPage = visit_url("/main.php", false, false); // get to the chained fight or the choice that follows the last fight

			// ERROR?
			if (isErrorPage(aPage)) {
				print(aPage, "red");
				abort("error page at adventure location: " + aLocation);
			}

			// DID WE GET TO A CHOICE OR CHAINED CHOICE?
			if (handling_choice() || choice_follows_fight()) {
				run_choice(-1);
				if (kStartingKills == 0)
					return false;
				continue;
			}

			// "NO ACTION" ADVENTURE (?)
			if (!contains_text(aPage, "fight.php")) {
				print("---------------- detected 'no action' adventure -------------------", "orange");
				noActionInARow++;
				if (kStartingKills == 0 || noActionInARow >= 3)
					return false;
				continue;
			} else
				noActionInARow = 0;

			// FIGHT
			boolean shouldOlfact = kStartingKills > 1;
			boolean targetKilled = true;
			if (inCombat()) {
				aPage += targetMobFightHelper(aLocation, target_monsters, targetScript, maxPerTurnCost, optimal, shouldOlfact,dropTarget,minimumItemDrop);
				targetKilled = isWinPage(aPage) && arrayContains(target_monsters,last_monster());
			} else if (aPage.contains_text("fight.php") && !isBeatenUp()) // presumably we were in combat and killed it or were killed by it already
				targetKilled = arrayContains(target_monsters, last_monster());

			assert(!inCombat(), "targetMob: we should have killed/been killed by the encountered monster at this point");

			// CHOICE FOLLOWS FIGHT
			if (choice_follows_fight()) {
				print("targetMob: choice follows fight!", "blue");
				run_choice(-1);
			}

			if (isWinPage(aPage)) {
				if (kStartingKills == 0)
					return true;
				if (targetKilled)
    				kills--;
			} else {
				if (kStartingKills == 0)
					return false;
			}

		} finally {
			postAdventure(); // have to run manually, since we're ultimately using visit_url
			if (hadGoals && !haveGoals())
				abort("targetMob: Goals completed!");

			print("");
			if (kStartingKills < 2 && kills == 0)
				print("targetMob: got 'em", "blue");
			else if (kStartingKills < 2)
				print("targetMob: that wasn't the target", "blue");
			else
				print("targetMob: kills remaining: " + kills, "blue");
			print("");

			restoreOutfit(kTargetMobSavedEquipSetKey); // will usually be the same outfit, unless we redirected
			ensure_not_beaten_up();
			// if we redirected, want to make sure we end up in the right location so dressup will trigger
			if (my_location() != aLocation)
				set_location(aLocation);
		}
	}

	return kills == 0;
	} finally {
		smmTrackerTarget=priorTrackerTarget;
	}
}

boolean targetMob(location zone,monster [] targets,string script,int kills,boolean optimal,int maxCost) {
	return targetMob(zone,targets,script,kills,optimal,maxCost,$monster[none],0);
}

boolean targetMob(location aLocation, monster [] target_monsters, skill skillToUse, int kills, boolean optimal, int maxPerTurnCost) {
	return targetMob(aLocation,target_monsters,smmTargetSkillScript(skillToUse),kills,optimal,maxPerTurnCost);
}

// shorthand for use in the CLI
boolean tm(location aLocation, monster target_monster, skill skillToUse, int kills, boolean optimal, int maxPerTurnCost) {
	monster [] monsterArray = {target_monster};
	return targetMob(aLocation, monsterArray, skillToUse, kills, optimal, maxPerTurnCost);
}



// Adventures at aLocation exactly once with advURLWithWanderingMonsterRedirect, banishing non-wandering monsters encountered
// if they don't appear in the given array of target monsters.
// Differs from targetMob in that it only adventures once no matter what happens. (targetMob will follow choice adv even when "kills" is 0)
// Also does not olfact or direct target as targetMob does and requires a script that kills the monster (or an empty script to run the default CCS)
// DOES follow chained non-combats but DOES NOT follow chained combats.
// Uses banishers according to banishToUse().
// scriptToUse is the script to use against monsters in the targetMonsters array -- wandering monsters use the script in the CCS
// Returns the page returned by adventuring.
// if the script passed in doesn't kill the monster, will return true while still in combat (since we know it is a target monster)
string adv1TargetingMobs(location aLocation, monster [] targetMonsters, int maxPerTurnCost, boolean shouldOlfact, string scriptToUse) {
	string page;
	print("adv1TargetingMobs: going to " + aLocation + " and targeting mob: " + targetMonsters[0] + " (" + count(targetMonsters) + " total targets), maxPerTurnCost: " + maxPerTurnCost + ", olfact: " + shouldOlfact + ", script: " + scriptToUse, "green");

	assert(my_adventures() > 0, "adv1TargetingMobs: Out of adventures");
	assert(!in_multi_fight(), "adv1TargetingMobs: we're trying to adventure but we're still in combat (multi-fight)");
	assert(!inCombat(), "adv1TargetingMobs: trying to adventure while already in combat");
	assert(!handling_choice(), "adv1TargetingMobs: trying to adventure while in a choice");
	assert(!choice_follows_fight(), "adv1TargetingMobs: trying to adventure while about to be in a choice (choice follows fight)");

	check_counters(kAbortOnCounter);

	int maxNonTargetsUnbanished = 0;
	PrioritySkillRecord replacer=chooseReplaceMonsterSkill();
	if (replacer.theSkill!=$skill[none]) maxNonTargetsUnbanished = 1;
	boolean banishingPhylum = (my_familiar() == $familiar[Patriotic Eagle] && "screechCombats".get_property().to_int() == 0 && !"banishedPhyla".get_property().contains_text("Patriotic Screech"));

	// EQUIP BANISH ITEM if we're going to banish
	string tweakItem = "";
	if (unbanishedNonTargets(aLocation, targetMonsters) > maxNonTargetsUnbanished) {
		PrioritySkillRecord equip_banish = banishToUse(aLocation, maxPerTurnCost);
		if (equip_banish.theSkill == $skill[none])
			print("NO RECOMMENDED BANISHER!!", "orange");
		else
			print("RECOMMENDING BANISHER: " + equip_banish.theSkill, "green");
		if (equip_banish.theItem != $item[none]) {
			print("EQUIPPING: " + equip_banish.theItem, "blue");
			tweakItem = "+equip " + equip_banish.theItem;
		}
	} else // if we're not going to banish, maybe equip to olfact?
		tweakItem = dressForOlfaction(aLocation, targetMonsters[0]);
	if (unbanishedNonTargets(aLocation,targetMonsters)==1 && replacer.theItem!=$item[none])
		tweakItem=maxStringAppend(tweakItem,"equip "+replacer.theItem);

	dressup(tweakItem, false);
	saveOutfit(kRedirectSavedEquipSetKey);

	try {
		page = advURLWithWanderingMonsterRedirect(aLocation);

		// list of "if"s to cover all the different kinds of things that could have happened
		if (isChoicePage(page)) { // choice
			return page  + run_choice(-1);

		// "NO ACTION" adventure -- things like exposition pages -- generally take no adventures, but there will be no chain after it either way(???)
		} else if (!contains_text(page, "fight.php")) {
			return page;

		// WANDERING MONSTER
		} else if (!contains_monster(aLocation, last_monster())) {
			print("wandering monster", "blue");
			page += run_combat(); // uses the DEFAULT CCS

		} else { // COMBAT
			if (inCombat()) {
                page += targetMobFightHelper(aLocation, targetMonsters,  scriptToUse, maxPerTurnCost, true, shouldOlfact);
			} // else: presumably we were in combat and killed it already? it may have killed us
			assert(!inCombat(), "targetMob: we should have killed/been killed by the encountered monster at this point");

			// CHOICE FOLLOWS FIGHT
			if (choice_follows_fight()) {
				run_choice(-1);
			}
		}

        return page;

	} finally {
		// A failed combat must retain its original error. Post-adventure
		// bookkeeping and outfit restoration require combat to be over.
		if (!inCombat()) {
			postAdventure(); // have to run manually, since we're using visit_url

			restoreOutfit(kRedirectSavedEquipSetKey);
			if (my_location() != aLocation) { // restore location after redirection
				set_location(aLocation);
			}
		}
	}
}

void adv1TargetingMob(location aLocation, monster targetMonster, int maxPerTurnCost, boolean shouldOlfact, string scriptToUse) {
	monster [] monsterArray = {targetMonster};
	adv1TargetingMobs(aLocation, monsterArray, maxPerTurnCost, shouldOlfact, scriptToUse);
}



boolean smmSynthesisWithinCost(int missing,int spleen,float candyCost,float spleenValue,int ceiling) {
	return missing>0 && spleen>0 && ceiling>0 && candyCost>=0 && spleenValue>=0
		&& candyCost+spleenValue<=min(30,missing)*to_float(ceiling);
}

// Only physical, unreserved candy is consumed. This never sources ingredients
// implicitly or buys a replacement for protected collection stock.
boolean smmSynthesizeWithinCost(effect buff,int targetTurns,int ceiling) {
	if (have_effect(buff)>=max(0,targetTurns)) return true;
	if (my_id()<1 || current_round()>0 || handling_choice() || ceiling<1 || !have_skill($skill[Sweet Synthesis])) return false;
	string owner=get_property("smmPlanner.owner"); if(owner=="") owner="legacy";
	while (have_effect(buff)<targetTurns) {
		int spleen=smmRPSpendable("organ.spleen",owner,smmRPLiveResources(),smmRPReservations());
		if (spleen<1) return false;
		item [int] pair=sweet_synthesis_pair(buff,1); // native available-candy and blacklist policy
		if (count(pair)!=2 || sweet_synthesis_result(pair[0],pair[1])!=buff) return false;
		int [item] inputs; inputs[pair[0]]+=1; inputs[pair[1]]+=1;
		float cost;
		foreach it, quantity in inputs {
			if (!it.tradeable || item_amount(it)-smmMuseumKeep(it)<quantity
				|| smmMuseumOwnedCopies(it)-smmMuseumReservedCopies(it)<quantity) return false;
			int price=mall_price(it);
			if (price<1 || price>=100000000) return false;
			cost+=price*to_float(quantity);
		}
		float spleenValue=max(0,get_property("smm.synthesis.spleenValue").to_float());
		if (!smmSynthesisWithinCost(targetTurns-have_effect(buff),spleen,cost,spleenValue,ceiling)) return false;
		int [item] before; foreach it in inputs before[it]=item_amount(it);
		int duration=have_effect(buff); int used=my_spleen_use(); int meat=my_meat(); int mp=my_mp(); int turns=total_turns_played(); int adventures=my_adventures();
		string [string] saved;
		foreach i, key in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|autoSatisfyWithStash|autoSatisfyWithStorage|autoSatisfyWithCloset|autoSatisfyWithShop","\\|") saved[key]=get_property(key);
		boolean cast;
		try {
			foreach key in saved set_property(key,false);
			cast=sweet_synthesis(1,pair[0],pair[1]);
		} finally { foreach key, value in saved set_property(key,value); }
		boolean confirmed=cast && have_effect(buff)>=duration+30 && my_spleen_use()==used+1 && my_meat()==meat && my_mp()==mp
			&& total_turns_played()==turns && my_adventures()==adventures && current_round()==0 && !handling_choice();
		foreach it, quantity in inputs if (before[it]-item_amount(it)!=quantity) confirmed=false;
		if (!confirmed) abort("Budgeted synthesis outcome was not confirmed; ingredient sourcing settings restored. Inspect the session before retrying.");
	}
	return true;
}

// Use a daily reusable item only if a copy is already in inventory, so an
// unowned or vaulted copy is never bought (#293). The item is used once a day
// and never consumed, so the Museum guard is never asked to spend a copy
// either. KoLmafia marks the portable steam unit single-use ("usable"), so
// museumSafeUse took each use as spending the protected Display Case copy, and
// with the purchase adapter attached (nep) it bought a "replacement" first:
// about 1,000,000 Meat on each of 2026-12-18 to 12-21 (#168). A native use with
// the copy in inventory acquires nothing. smmRPMayConsume stays as the same
// planner-reservation gate museumSafeUse applied (no organ or MP pool here).
string smmOwnedDailyUseHook; // offline tests replace the native use
boolean smmUseOwnedDailyItem(item it, boolean alreadyUsed, int inInventory) {
	if (it == $item[none] || alreadyUsed || inInventory < 1 || !smmRPMayConsume(1, it)) return false;
	if (smmOwnedDailyUseHook != "") return call boolean smmOwnedDailyUseHook(it);
	return use(1, it);
}
boolean smmUseOwnedDailyItem(item it, boolean alreadyUsed) {
	return smmUseOwnedDailyItem(it, alreadyUsed, item_amount(it));
}

// burn all buffs to maximize meat drop
void buffForMeatDrop(int turnsToBuffFor, int maxSynthesisCostPerTurn) {
	setCurrentMood("meat");

	boolean unused = setBoombox("meat");
	unused = cli_execute("hatter Daylight Shavings Helmet"); // +40 meat
	unused = cli_execute("concert winklered"); // +40 meat
	briefcase_if_needed($effect[A View to Some Meat], turnsToBuffFor);

	newAcquire($item[thin black candle], 3, 288);
	unused = cli_execute("summon meat"); // +100% Meat

	if (my_class() == $class[Pastamancer] && my_thrall() != $thrall[Lasagmbie] && have_skill($skill[Bind Lasagmbie]) && !smmRPUseSkill(1, $skill[Bind Lasagmbie]))
		print("buffForMeatDrop: could not cast Bind Lasagmbie; continuing", "orange");

	if (isAsdonWorkshed())
		fueled_asdonmartin("observantly", turnsToBuffFor);

	smmUseOwnedDailyItem($item[lodestone], "_lodestoneUsed".get_property().to_boolean());

	if ("_monkeyPawWishesUsed".get_property().to_int() < 4) // save the Monkey Point for olfacting
		cli_execute_if_needed("monkeypaw effect Frosty", $effect[Frosty], smmGateBuffTurns("monkey.wishes", turnsToBuffFor, have_effect($effect[Frosty]), 30));

	// Aug 7
	if (!"_aug7Cast".get_property().to_boolean() && have_skill($skill[Aug. 7th: Lighthouse Day!]) && !smmRPUseSkill(1, $skill[Aug. 7th: Lighthouse Day!]))
		print("buffForMeatDrop: could not cast Aug. 7th: Lighthouse Day!; continuing", "orange");

	// SPLEEN -- Sweet Synthesis
	if (maxSynthesisCostPerTurn>0 && !smmSynthesizeWithinCost($effect[Synthesis: Greed],turnsToBuffFor,maxSynthesisCostPerTurn))
		print("Synthesis: Greed stopped at its cost, physical candy or unreserved spleen boundary.","orange");
}

void buffForMeatDrop(int turnsToBuffFor, boolean useSweetSynthesis) {
	// Compatibility callers must still supply an explicit economic ceiling.
	int ceiling=useSweetSynthesis ? max(0,get_property("smm.meat.synthesisCostPerTurn").to_int()) : 0;
	buffForMeatDrop(turnsToBuffFor,ceiling);
}

void buffForMeatDrop(int turnsToBuffFor) {
	buffForMeatDrop(turnsToBuffFor, false);
}



int smmBuffReachableDuration(int wanted,int active,int uses,int duration) {
	return max(0,min(wanted,max(0,active)+max(0,uses)*max(0,duration)));
}

// Cast an optional buff skill up to minimumNumberOfTurns without aborting when
// MP, owned restores, or planner holds refuse the cast (issue #291).
// Skills with no associated effect (to_effect == $effect[none]) cast once with
// no active-effect idempotence check; callers should guard daily/once-off ones.
boolean smmTrySkillBuffOwned(skill buff, int minimumNumberOfTurns, boolean owned) {
	if (buff == $skill[none] || minimumNumberOfTurns <= 0) return true;
	effect theEffect = to_effect(buff);
	if (theEffect != $effect[none] && have_effect(theEffect) >= minimumNumberOfTurns) return true;
	if (!owned || smmRPAllowedSkillUses(buff, 1) < 1) return false;
	if (!uneffectIfNeeded(buff)) {
		print("smmTrySkillBuff: could not clear song space for " + buff + "; continuing", "orange");
		return false;
	}
	while (theEffect == $effect[none] || have_effect(theEffect) < minimumNumberOfTurns) {
		int before = theEffect == $effect[none] ? 0 : have_effect(theEffect);
		if (!smmRPUseSkill(1, buff)) {
			print("smmTrySkillBuff: could not cast " + buff + " (insufficient MP/restores or planner hold); continuing", "orange");
			return false;
		}
		if (theEffect == $effect[none]) return true;
		if (have_effect(theEffect) <= before) {
			print("smmTrySkillBuff: " + buff + " did not increase " + theEffect + "; continuing", "orange");
			return false;
		}
	}
	return true;
}

boolean smmTrySkillBuff(skill buff, int minimumNumberOfTurns) {
	return smmTrySkillBuffOwned(buff, minimumNumberOfTurns, have_skill(buff));
}

boolean smmTrySkillBuff(skill buff) {
	return smmTrySkillBuff(buff, 1);
}

// Run an optional buff command. Capturing the result keeps a failed command
// from aborting the caller; the failure is printed instead.
boolean smmTryBuffCommand(string command) {
	boolean done = cli_execute(command);
	if (!done) print("optional buff command failed: '" + command + "'; continuing", "orange");
	return done;
}

// Its counterpart for a skill, inside the planner holds.
boolean smmTryBuffCast(skill buff) {
	boolean done = smmCast(1, buff);
	if (!done) print("optional buff cast failed: " + buff + "; continuing", "orange");
	return done;
}

void buffForItemDrop(int turnsToBuffFor, location aLocation, boolean useSweetSynthesis) {
	print("buffForItemDrop: " + turnsToBuffFor + ", use sweet Synthesis: " + useSweetSynthesis, "green");
	if (turnsToBuffFor <= 0) return;

	// Every buff here is optional: a clan without the furniture, a missing hat
	// or a stale daily preference must not stop the day (#446).
	if (vipLoungeAvailable() && !to_boolean(get_property("_clanFortuneBuffUsed")))
		smmTryBuffCommand("fortune buff hagnk"); // +50%
	if (!to_boolean(get_property("_daycareSpa")))
		smmTryBuffCommand("daycare mysticality"); // +25%
	if (vipLoungeAvailable() && to_int(get_property("_poolGames")) < 3)
		smmTryBuffCommand("pool 3"); // +10%
	briefcase_if_needed($effect[Items Are Forever], turnsToBuffFor);
	if (!to_boolean(get_property("_favoriteBirdVisited")))
		smmTrySkillBuff($skill[Visit your Favorite Bird]);
	int birdCastsAvailable = max(0, 6 - get_property("_birdsSoughtToday").to_int());
	if (birdCastsAvailable > 0)
		smmTrySkillBuff($skill[Seek Out a Bird], smmBuffReachableDuration(turnsToBuffFor, have_effect($effect[Blessing of the Bird]), birdCastsAvailable, 10));
	if (have_skill($skill[incredible self-esteem]))
		smmTryBuffCast($skill[incredible self-esteem]);

	if ("_monkeyPawWishesUsed".get_property().to_int() < 5)
		cli_execute_if_needed("monkeypaw effect Frosty", $effect[Frosty], smmBuffReachableDuration(turnsToBuffFor,have_effect($effect[Frosty]),smmGateUses("monkey.wishes",5-get_property("_monkeyPawWishesUsed").to_int()),30));

	smmUseOwnedDailyItem($item[portable steam unit], "_portableSteamUnitUsed".get_property().to_boolean());

	if (my_class() == $class[Pastamancer] && my_thrall() != $thrall[Spice Ghost] && have_skill($skill[Bind Spice Ghost]) && !smmRPUseSkill(1, $skill[Bind Spice Ghost]))
		print("buffForItemDrop: could not cast Bind Spice Ghost; continuing", "orange");

	int thingfinderCastsAvailable = 10 - to_int(get_property("_thingfinderCasts"));
	if (my_class() == $class[Accordion Thief] && thingfinderCastsAvailable > 0 && my_level() >= 15)
		smmTrySkillBuff($skill[The Ballad of Richie Thingfinder], smmBuffReachableDuration(turnsToBuffFor,have_effect($effect[The Ballad of Richie Thingfinder]),thingfinderCastsAvailable,20));

	// FOOD: roasted vegetable of Jarlsberg
	consumeIfNeeded($item[roasted vegetable of Jarlsberg], $effect[Wizard Sight], turnsToBuffFor);

	// Aug 7
	if (!"_aug7Cast".get_property().to_boolean() && have_skill($skill[Aug. 7th: Lighthouse Day!]) && !smmRPUseSkill(1, $skill[Aug. 7th: Lighthouse Day!]))
		print("buffForItemDrop: could not cast Aug. 7th: Lighthouse Day!; continuing", "orange");

	// these ones have a cost associated
	if (!to_boolean(get_property("_madTeaParty")))
		smmTryBuffCommand("hatter 28"); // +20%
	if (isAsdonWorkshed())
		safeFueledAsdonMartin($effect[Driving Observantly], turnsToBuffFor);

	// SPLEEN -- Sweet Synthesis
	if (useSweetSynthesis) {
		int availableSpleen = spleen_limit() - my_spleen_use();
		int active=have_effect($effect[Synthesis: Collection]);
		if (availableSpleen < ceil(max(0,turnsToBuffFor-active) / 30.0))
			print("WARNING: wanted to use Sweet Synthesis, but we didn't have enough spleen, will fill as much as we can.", "orange");
		sweetSynthesis($effect[Synthesis: Collection], smmBuffReachableDuration(turnsToBuffFor,active,availableSpleen,30));
	}
}

// wears all the stuff that could help us with drops, not necessarily stuff that just maximizes item drop chance
string maximizeStringForItemDrop() {
	int champagneChargesAvailable = to_int(get_property("garbageChampagneCharge"));
	int otoscopeChargesAvailable = 3 - to_int(get_property("_otoscopeUsed"));
	int cloakChargesAvailable = 10 - to_int(get_property("_vampyreCloakeFormUses"));

	string maxString = "item";
	if (champagneChargesAvailable > 0 || !to_boolean(get_property("_garbageItemChanged"))) {
		maxString += ", +equip broken champagne bottle";
		if (available_amount($item[broken champagne bottle]) == 0 || champagneChargesAvailable == 0)
			cli_execute("tote 2");
	}
	if (otoscopeChargesAvailable > 0) {
		maxString += ", +equip Lil' Doctor&trade; bag";
	}
	if (cloakChargesAvailable > 0) {
		maxString += ", +equip vampyric cloake";
	}

	return maxString;
}


// burn everything to maximize item drop
void maximizeForItemDrop(int turns, location aLocation) {
	buffForItemDrop(turns, aLocation, false);

	string maxString = maximizeStringForItemDrop();
	maxString = chooseFamiliar("item", aLocation, $monster[none], maxString);
	maxString = smmCodpieceExcludeHeld(maxString);

	clearAutomateDressup();
	maximize(maxString, false);
}



string startFreeCombat() {
	assert(freeCombatsAvailable() > 0, "startFreeCombat: no free combats available");
 
	AdventureRecord freeCombat = chooseFreeCombat();
	smmAdventureUnavailableReason = "";
	string page = getToAdventure(freeCombat);
	assert(smmAdventureUnavailableReason == "", "startFreeCombat: unavailable carrier: " + smmAdventureUnavailableReason);
	return page;
}

string freeCombatAdventure(string script) {
	string rval = startFreeCombat();
	rval += customScriptWithDefaultKill(script);
	return rval;
}



// might do a free combat, as some sneak skills are only castable in combat
void sneakNextTurn(int maxCost) {
	assert(canSneak(), "sneakNextTurn: no more sneaks available");

	PriorityRecord sneakSkill = chooseSneakSkill(maxCost);

	// KoLUtils ranks sneaks by what is left, not by who holds it
	assert(smmGateCommand(sneakSkill.cliExecuteString), "sneakNextTurn: '" + sneakSkill.cliExecuteString + "' would spend something held for other work (resources status)");

	if (sneakSkill.maximizeString != "")
		maximize(sneakSkill.maximizeString, false);

	if (sneakSkill.customCombatString != "") { // we need to be in combat to cast the skill
		freeCombatAdventure(sneakSkill.customCombatString);
	} else
		cli_execute(sneakSkill.cliExecuteString);
}



void setDefaultAutomationState() {
	clearAutomateDressup();
}
