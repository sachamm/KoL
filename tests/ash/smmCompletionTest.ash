// Offline tests for the pure parts of scripts/smmCompletion.ash.
import <smmDailyTasks.ash>
import <smmIotmItems.ash>

int checks = 0;
int failures = 0;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL " + what, "red");
	}
}

// One skill of skillz.php as the game shows it, trimmed; player id and hash removed.
string heartRow(int id, string word, string kind) {
	return "<div class=\"skill " + kind + " \" rel=\"" + id + "\"><table><tr><td><a href=\"runskillz.php?action=Skillz&whichskill=" + id
		+ "&targetplayer=0&pwd=x&quantity=1\"><img alt=\"Heartstone: " + word + "\" title=\"Heartstone: " + word + "\" /></a></td><td><b>Heartstone: " + word + "</b></td></tr></table></div>";
}

void main() {
 check(smmCTattooCurrencyRecipe($item[seal tooth])=="","an item without a native seller has no invented currency recipe and never calls sell_cost(none)");
 check(smmCTattooCurrencyRecipe($item[super-heated leaf])=="11111 inflammable leaves","non-coinmaster leaf crafting retains its explicit input recipe");
 string [item] nativeRecipes;
 foreach kit, image in smmTattooKits() nativeRecipes[kit]=smmCTattooCurrencyRecipe(kit);
 check(count(nativeRecipes)==10,"reporting completes for all ten native kits, including missing sellers, without a native null-pointer abort");
	smmDTestMode = true;
 string [string] outfitImages={"Example outfit":"example.gif","No tattoo":"-","No image":"","None":"none.gif","":"unnamed.gif"};
 check(count(smmTattooOutfits(outfitImages))==1 && smmTattooOutfits(outfitImages)["Example outfit"]=="example","only named outfits with a real image give a tattoo");
 string [string] noImages;
 check(smmTattooOutfitsProblem(smmTattooOutfits(noImages))!="","an empty outfit map is unreadable, not nothing missing (#689)");
 check(smmTattooOutfitsProblem(smmTattooOutfits())=="" && count(smmTattooOutfits())>150,"KoLmafia's own outfit functions fill the map (#689)");
 int unnamedOutfits;
 foreach id, name in all_normal_outfits() if (!(smmTattooOutfits() contains name)) unnamedOutfits+=1;
 check(unnamedOutfits==0,"every normal outfit has its tattoo in the map");
 check(smmTattooOutfits()["FantasyRealm Warrior's Outfit"]=="frtat1" && smmTattooOutfits()["Guzzlr Uniform"]=="guzzlrtat","installed native data includes IoTM outfit tattoos");
 SmmIRWork outfitWork; outfitWork.kind="tattoo.outfit"; outfitWork.parameters="Guzzlr Uniform"; outfitWork.counter="guzzlrtat";
 check(!smmIROutfitTattooDispatch(outfitWork),"logged-out outfit claim refuses before any request");
 // #598: the outfits whose tattoos wait for the finished Artist quest
 string [string] claimImages={"Scorched Skeleton Suit":"sskeltat","Governor's Daughter's Fancy Finery":"govtat","Hellish Leathers":"cenotat"};
 int [string] claimPieces={"Scorched Skeleton Suit":3,"Governor's Daughter's Fancy Finery":3,"Hellish Leathers":4};
 foreach name, image in claimImages {
  check(smmTattooOutfits()[name]==image,name+" gives the tattoo "+image);
  check(count(outfit_pieces(name))==claimPieces[name],name+" has "+claimPieces[name]+" pieces");
  check(!smmTattooOutfitOwned(name),name+" is not claimable without its pieces");
 }
 // #689: the Cenobite Tattoo is claimed once its four pieces are held
 string [string] allOutfits=smmTattooOutfits();
 boolean [string] unlockedNone;
 int [item] cenobite;
 check(count(smmTattooClaims(allOutfits,unlockedNone,cenobite))==0,"no pieces held: no outfit tattoo to claim");
 foreach i, it in outfit_pieces("Hellish Leathers") {
  check(!(smmTattooClaims(allOutfits,unlockedNone,cenobite) contains "Hellish Leathers"),"the Cenobite Tattoo waits for all four pieces: "+count(cenobite)+" held");
  cenobite[it]=1;
 }
 check(count(cenobite)==4 && smmTattooClaims(allOutfits,unlockedNone,cenobite)["Hellish Leathers"]=="cenotat" && count(smmTattooClaims(allOutfits,unlockedNone,cenobite))==1,"four pieces held: only the Cenobite Tattoo is claimed");
 check(count(smmTattooClaims(allOutfits,$strings[cenotat],cenobite))==0,"an unlocked tattoo is not claimed again");
 string town="place.php?whichplace=town_wrong";
 check(smmIRArtistUrl("<a href='"+town+"&action=townwrong_artist_quest'>")==town+"&action=townwrong_artist_quest","the Artist's link is read from the map");
 check(smmIRArtistUrl("<a href='"+town+"&action=townwrong_artist_noquest'>")==town+"&action=townwrong_artist_noquest","whichever of the two the map shows");
 check(smmIRArtistUrl("")==town+"&action=townwrong_artist_quest","and KoLmafia's own link for a finished quest when the map shows neither");
 SmmTrophySnapshot trophy=smmTrophyParse("Trophies <td><img src=\"https://images.kingdomofloathing.com/otherimages/trophies/a.gif\"><td>A trophy< input name=public17 checked >",
  "Trophy Hut <a href='trophy.php?action=buytrophy&whichtrophy=18'>buy</a><input name=whichtrophy value=19>");
 check(trophy.ownedValid && trophy.owned[17]=="A trophy" && count(trophy.owned)==1,"owned trophy IDs and names follow native page records");
 check(trophy.hutValid && trophy.available[18] && trophy.available[19] && count(trophy.available)==2,"Hut links and forms supply claimable IDs without assuming ownership");
 trophy=smmTrophyParse("Please log in","Please log in");
 check(!trophy.ownedValid && !trophy.hutValid && count(trophy.owned)==0 && count(trophy.available)==0,"unreadable trophy pages infer no eligibility");
	string tattooPage="<b>Change Your Tattoo:</b><img src='otherimages/sigils/current.gif'>"
		+"These are the tattoos you have unlocked:<img src=\"https://images.kingdomofloathing.com/otherimages/sigils/one.gif\">"
		+"<img src='/otherimages/sigils/two.gif'><img src=otherimages/sigils/one.gif>"
		+"<img src='otherimages/itemimages/three.gif'>";
	check(smmCTattooPageValid(tattooPage),"the inspected live tattoo page headings identify a valid list");
	boolean [string] tattoos=smmCTattoos(tattooPage);
	check(count(tattoos)==2 && tattoos["one"] && tattoos["two"],"quoted and unquoted tattoo images are deduplicated");
	check(!(tattoos contains "current") && !(tattoos contains "three"),"current tattoo and unrelated artwork are excluded");
	check(!smmCTattooPageValid("Please log in") && count(smmCTattoos("Please log in"))==0,"login failures are unknown, not an empty owned collection");
	check(!smmCTattooPageValid("These are the tattoos you have unlocked:"),"partial pages are not trusted");
	check(smmCTattooPageValid("Change Your Tattoo: These are the tattoos you have unlocked:")
		&& count(smmCTattoos("Change Your Tattoo: These are the tattoos you have unlocked:"))==0,"a valid empty list is readable");
	string [item] kits=smmTattooKits();
	check(count(kits)==10 && kits[$item[FantasyRealm tattoo kit]]=="frtat" && kits[$item[Spacegate Initiative tattoo unit]]=="sgtat","known consumable kits map to tattoo sigils rather than their item artwork");
	check(kits[$item[jolly roger tattoo kit]]=="tstat" && kits[$item[super-heated leaf]]=="al_tat" && kits[$item[virtual cybertattoo]]=="cybertat","workshed leaf and cyber permanent unlock identifiers are explicit");
	check(!smmTattooMissing($item[FantasyRealm tattoo kit],"Please log in"),"an unreadable tattoo page cannot authorize a kit purchase");
	check(!smmTattooMissing($item[seal tooth],tattooPage),"an unmapped usable item cannot be consumed as a tattoo kit");
	string ownedTattoo="Change Your Tattoo: These are the tattoos you have unlocked:<img src='otherimages/sigils/frtat.gif'>";
	check(!smmTattooMissing($item[FantasyRealm tattoo kit],ownedTattoo) && smmTattooMissing($item[Spacegate Initiative tattoo unit],ownedTattoo),"only an actually missing mapped tattoo can create a new goal");
	SmmIRWork tattooWork; tattooWork.kind="tattoo.unlock"; tattooWork.product=$item[FantasyRealm tattoo kit]; tattooWork.counter="owned";
	tattooWork.parameters=smmIRTattooCostKey(tattooWork.product,tattooWork.counter);
	check(!smmIRTattooDispatch(tattooWork),"logged-out acquisition refuses before reading pages or using a kit");
	check(smmIRTattooTakerCosts()["taker.rum"]==6 && smmIRTattooTakerCosts()["taker.gold"]==6 && smmIRTattooTakerCosts()["taker.anchor"]==1,"the tattoo declares all shared TakerSpace inputs");
	check(smmIRTattooPhysicalCosts($item[super-heated leaf],"leaves")[$item[inflammable leaf]]==11111,"the one-time leaf unlock retains its full leaf opportunity cost");

	// tattoo kits against the unlocked sigils
	boolean [string] noneRead;
	check(count(smmCMissingTattoos(noneRead))==0,"nothing read: no tattoo is called missing");
	boolean [string] some = $strings[frtat, sgtat, unrelated];
	boolean [item] missingKits = smmCMissingTattoos(some);
	check(!(missingKits contains $item[FantasyRealm tattoo kit]) && !(missingKits contains $item[Spacegate Initiative tattoo unit]),"unlocked sigils are not missing");
	check(missingKits contains $item[Red Roger tattoo kit] && count(missingKits)==count(kSmmCTattooKits)-2,"every other kit is missing");
	foreach kit, entry in kSmmCTattooKits check(kit != $item[none] && entry.sigil != "","kit " + kit + " has a sigil");
	foreach kit, image in smmTattooKits() if (kSmmCTattooKits contains kit)
		check(kSmmCTattooKits[kit].sigil==image,"discovery and execution agree on the tattoo sigil for "+kit);
	string [int] shops; shops[0]="FantasyRealm Rubee Store for 10,000 Rubee (have 3)";
	check(smmCTattooCost($item[FantasyRealm tattoo kit],1,25000,shops)=="one held: use it; mall about 25,000 Meat; FantasyRealm Rubee Store for 10,000 Rubee (have 3)","cost lists held, mall, then shops");
	string [int] noShops;
	check(smmCTattooCost($item[bear tattoo],0,0,noShops)=="no known source","no route says so");
	check(count(smmCTattooShops($item[FantasyRealm tattoo kit]))>=1 && count(smmCTattooShops($item[jolly roger tattoo kit]))==1,"shop rows come from coinmaster data or the kit's own source");

	// the skills report (#574)
	check(smmCSkillCopies(0,0,0,0)=="" && smmCSkillCopies(1,0,2,0)=="3 (inventory 1, storage 2)" && smmCSkillCopies(0,1,0,1)=="2 (closet 1, display 1)","copies held say where they are");
	boolean [skill, item] teachers = smmCSkillTeachers();
	check(teachers[$skill[OVERCLOCK(10)], $item[OVERCLOCK(10) rom chip]],"native data names the item that teaches a skill");
	check((teachers[$skill[Stealth Mistletoe]] contains $item[A Crimbo Carol, Ch. 5]) && (teachers[$skill[Stealth Mistletoe]] contains $item[A Crimbo Carol, Ch. 5 (used)]),"a reusable book and its used copy both teach the skill");
	boolean [skill] permable;
	foreach s in $skills[] if (s.permable) permable[s] = true;
	check(count(permable) > 400 && !$skill[Liver of Steel].permable,"KoLmafia marks which skills can be permanent");
	foreach s in kSmmCSkillGone check(s != $skill[none] && s.permable,"the no-longer-obtainable table names a permable skill: " + s);

	// nothing missing: counts only, no skill lines
	string [item] noCopies;
	SmmCSkills sorted = smmCSortSkills(permable, permable, teachers, noCopies);
	check(smmCSkillReport(sorted, teachers, noCopies).to_string() == "skills.known\t" + count(permable) + "\nskills.permanent\t" + count(permable) + "\tsoftcore only 0\nskills.missing\t0\nskills.unobtainable\t0\nskills.notpermanent\t0\n","an account with nothing missing writes the counts and no skill lines");

	// one of each kind
	boolean [skill] haveSkills;
	boolean [skill] permed;
	foreach s in permable {
		if ($skills[OVERCLOCK(10), Stealth Mistletoe, Clobber, Unaccompanied Miner, Torso Awareness] contains s) continue;
		haveSkills[s] = true;
		if (s != $skill[Lunch Break]) permed[s] = s != $skill[Powers of Observatiogn];
	}
	permed[$skill[Torso Awareness]] = true;
	haveSkills[$skill[Liver of Steel]] = true;
	string [item] copies;
	copies[$item[A Crimbo Carol, Ch. 5 (used)]] = smmCSkillCopies(0,0,1,0);
	sorted = smmCSortSkills(haveSkills, permed, teachers, copies);
	string lines = smmCSkillReport(sorted, teachers, copies).to_string();
	int permableCount = count(permable);
	check(lines.starts_with("skills.known\t" + (permableCount - 4) + "\nskills.permanent\t" + (permableCount - 5) + "\tsoftcore only 1\nskills.missing\t3\nskills.unobtainable\t1\nskills.notpermanent\t1\n"),"the counts come first: a permanent skill counts as known, a non-permable one is left out");
	check(lines.contains_text("\nskill.missing\t" + $skill[OVERCLOCK(10)].to_int() + "\tOVERCLOCK(10)\tOVERCLOCK(10) rom chip: 0\n"),"a missing skill's line has its id, name, teaching item and copies held");
	check(lines.contains_text("\nskill.missing\t" + $skill[Stealth Mistletoe].to_int() + "\tStealth Mistletoe\tA Crimbo Carol, Ch. 5: 0 | A Crimbo Carol, Ch. 5 (used): 1 (storage 1)\n"),"a used copy that can be read again is counted");
	check(lines.contains_text("\nskill.missing\t" + $skill[Clobber].to_int() + "\tClobber\t\n"),"a skill no item teaches has an empty last field");
	check(lines.contains_text("\nskill.unobtainable\t" + $skill[Unaccompanied Miner].to_int() + "\tUnaccompanied Miner\tEllsbury's journal") && !lines.contains_text("skill.missing\t" + $skill[Unaccompanied Miner].to_int() + "\t"),"a skill that can no longer be obtained is listed apart");
	check(lines.contains_text("\nskill.notpermanent\t" + $skill[Lunch Break].to_int() + "\tLunch Break\n"),"a known skill that isn't permanent has its own line");
	check(!lines.contains_text("Liver of Steel") && !lines.contains_text("Torso Awareness"),"non-permable and permanent skills get no line");
	copies[$item[Ellsbury's journal (used)]] = smmCSkillCopies(1,0,0,0);
	sorted = smmCSortSkills(haveSkills, permed, teachers, copies);
	check(count(sorted.gone)==0 && (sorted.missing contains $skill[Unaccompanied Miner]),"a held copy makes an unobtainable skill learnable");
	check(smmCReadSkills().to_string()=="skills.unread\n","logged out, nothing is called missing");

	// the New-You Club row (#581)
	SmmCNewYou club = smmCNewYouRow("", true);
	check(club.state.starts_with("done: ") && club.state.contains_text("no message total recorded yet") && club.next == "", "no message read yet: done on the session logs, and it says so");
	club = smmCNewYouRow("", false);
	check(club.next.starts_with("Incredible Self-Esteem is not known"), "a missing Self-Esteem is named with where it comes from");
	club = smmCNewYouRow("30", true);
	check(club.state == "30 VIP points, all 5 levels reached" && club.next == "", "30 points is done");
	club = smmCNewYouRow("29", true);
	check(club.state == "29 VIP points, level 4 of 5" && club.next.starts_with("level 5 at 30 points: a custom title"), "29 points still has a level to go");
	club = smmCNewYouRow("14", false);
	check(club.state == "14 VIP points, level 3 of 5" && club.next.starts_with("level 4 at 21 points: the Incredible Self-Esteem skill") && club.next.contains_text("done at 30"), "a level's own threshold counts as reached, and the next level is named");
	club = smmCNewYouRow("0", true);
	check(club.state == "0 VIP points, level 0 of 5" && club.next.starts_with("level 1 at 1 point"), "a recorded zero is a reading, not a blank");
	foreach bad in $strings[abc, -5, 12 of 30] check(smmCNewYouRow(bad, true).state.starts_with("done: "), "an unreadable total is not taken as points: " + bad);
	check(!$skill[Incredible Self-Esteem].permable, "Self-Esteem can't be made permanent, so the skills report leaves it to this row");

	// what a pen pal sends in aftercore
	item [int] penPal = iotmItems()[$item[My Own Pen Pal kit]];
	boolean [item] gifts;
	foreach i, it in penPal if (it != $item[none]) gifts[it] = true;
	check(count(penPal) == 22 && count(gifts) == 22 && (gifts contains $item[Pok&euml;mann figurine: Vermouth]) && (gifts contains $item[Ultracolor&trade; shirt]), "My Own Pen Pal kit lists its 22 aftercore products: " + count(gifts));

	// what the locket lacks
	boolean [monster] none;
	boolean [monster] all = smmCMissing(none);
	check(count(all) > 1000, "an empty locket lacks every copyable monster: " + count(all));
	check(!(all contains $monster[none]), "no monster is not a target");
	foreach foe in all {
		check(foe.copyable && !foe.boss, foe + " is copyable and not a boss");
		break;
	}
	boolean [monster] have;
	have[$monster[fluffy bunny]] = true;
	check(all contains $monster[fluffy bunny], "the fluffy bunny is copyable");
	check(!(smmCMissing(have) contains $monster[fluffy bunny]) && count(smmCMissing(have)) == count(all) - 1, "a held monster is no longer missing");
	check(!(all contains $monster[Naughty Sorceress]), "bosses are left out");

	// zone score
	float [monster] rates;
	rates[$monster[fluffy bunny]] = 50.0;
	rates[$monster[Knob Goblin Embezzler]] = 25.0;
	rates[$monster[none]] = 25.0;
	boolean [monster] missing;
	missing[$monster[fluffy bunny]] = true;
	check(smmCZoneScore(rates, missing) == 0.5, "the score is the chance of meeting a missing monster");
	missing[$monster[none]] = true;
	check(smmCZoneScore(rates, missing) == 0.5, "a noncombat never scores");
	rates[$monster[fluffy bunny]] = 0.0;
	check(smmCZoneScore(rates, missing) == 0.0, "a monster that cannot appear does not score");
	boolean [monster] nothing;
	check(smmCZoneScore(rates, nothing) == 0.0, "a zone with nothing missing scores nothing");

	// zones the sweep stays out of
	string skip = smmDSetting("completionSkipZones");
	check(smmCSkipReason("The Haunted Pantry", "Manor0", "Manor", "indoor", 100.0, false, false, skip, "") == "", "an all-combat zone is allowed");
	check(smmCSkipReason("The Haunted Pantry", "Manor0", "Manor", "indoor", 85.0, false, false, skip, "") != "", "a zone with noncombats is refused by default");
	check(smmCSkipReason("The Haunted Pantry", "Manor0", "Manor", "indoor", 85.0, false, true, skip, "") == "", "and allowed when the setting says so");
	check(smmCSkipReason("The Briny Deeps", "The Sea", "The Sea", "underwater", 100.0, false, true, skip, "") != "", "underwater needs Fishy");
	check(smmCSkipReason("The Nemesis' Lair", "Volcano", "Island", "underground", 100.0, false, true, skip, "") != "", "the Nemesis' Lair is skipped (2026-12-01 stop)");
	check(smmCSkipReason("The Fungal Nethers", "Nemesis Cave", "Island", "underground", 100.0, false, true, skip, "") != "", "the Nemesis cave is skipped");
	check(smmCSkipReason("The Briny Deeps", "The Sea", "The Sea", "underwater", 100.0, true, true, skip, "") == "", "underwater with Fishy is allowed");
	check(smmCSkipReason("Through the Spacegate", "Spacegate", "Mountain", "outdoor", 100.0, false, true, skip, "") != "", "Spacegate belongs to its own grind");
	check(smmCSkipReason("Hobopolis Town Square", "Hobopolis", "Clan Basement", "indoor", 100.0, false, true, skip, "") != "", "clan dungeons are refused");
	check(smmCSkipReason("The Slime Tube", "Clan Basement", "Clan Basement", "indoor", 100.0, false, true, skip, "") != "", "a zone refused by its group");
	check(smmCSkipReason("Noob Cave", "Mountain", "Mountain", "indoor", 100.0, false, true, skip, "Noob Cave|The Dire Warren") != "", "a zone that refused to start is not tried again");
	check(smmCSkipReason("The Feeding Chamber", "Orchard", "IsleWar", "indoor", 100.0, false, true, skip, "") != "", "the orchard chambers use up glands");
	foreach group in $strings[Astral, Shape of Mole, Rabbit Hole, Suburbs, Wormwood, Spaaace, Deep Machine Tunnels] {
		check(smmCAccessEffect(group) != "", group + " is gated on its access effect");
		check(to_effect(smmCAccessEffect(group)) != $effect[none], group + " names a real effect");
	}
	check(smmCAccessEffect("Manor0") == "", "an ordinary zone group has no access effect");
	check(smmCZoneSkip($location[Domed City of Ronaldus]) != "", "Spaaace is refused without Transpondent");
	check(smmCZoneSkip($location[The Clumsiness Grove]) != "", "the Suburbs are refused without Dis Abled");
	check(smmCListed("a|B|c", "b") && !smmCListed("a|b", "") && !smmCListed("", "a"), "list matching ignores case and empty names");

	// the turn budget
	check(smmCTurnsLeft(20, 0, 200, 40) == 20, "the daily cap limits the sweep");
	check(smmCTurnsLeft(20, 15, 200, 40) == 5, "turns already spent count");
	check(smmCTurnsLeft(20, 0, 45, 40) == 5, "adventures kept for garbo are not spent");
	check(smmCTurnsLeft(20, 0, 30, 40) == 0 && smmCTurnsLeft(20, 25, 200, 40) == 0, "never negative");
	check(smmCTurnsLeft(0, 0, 200, 40) == 0, "a cap of 0 turns the sweep off");

	// the settings and the task list
	check(smmDSettingInt("completionTurns") == 100 && !smmDSettingBool("completionNoncombatZones"), "defaults: 100 turns, all-combat zones only");
	check(smmDPhaseNames[4] == "completion" && kSmmDPhaseGarbo == 5, "completion is its own phase, before garbo");
	check((smmDTaskIndex contains "completion.read") && (smmDTaskIndex contains "completion.locket"), "both tasks are registered");
	check((smmDTaskIndex contains "completion.leprecondo") && (smmDTaskIndex contains "completion.heartstone"), "so are the Leprecondo and Heartstone tasks");
	check(smmDTaskIndex["completion.read"] < smmDTaskIndex["completion.leprecondo"] && smmDTaskIndex["completion.leprecondo"] < smmDTaskIndex["completion.heartstone"]
		&& smmDTaskIndex["completion.heartstone"] < smmDTaskIndex["completion.locket"], "the finite jobs come before the open-ended locket sweep");
	foreach id in $strings[completion.leprecondo, completion.heartstone] {
		SmmDTask t = smmDTasks[smmDTaskIndex[id]];
		check(t.spends_turns && !t.museum && t.phase == 4 && t.ready_fn != "", id + " spends completion turns behind a readiness test");
	}
	// sea maps: best first, only what Big Brother sells and the sand dollars cover
	check(smmCSeaMapFlag($item[map to the Marinara Trench])=="mapToTheMarinaraTrenchPurchased" && smmCSeaMapFlag($item[seal tooth])=="", "only known sea maps name a permanent unlock flag");
	check(smmCSeaMapConfirmed(true,50,60,10),"a virtual map succeeds from its unlock flag and exact payment without a physical item gain");
	check(!smmCSeaMapConfirmed(false,50,60,10),"currency spent without the permanent unlock is not success");
	check(!smmCSeaMapConfirmed(true,50,60,60),"an existing unlock with no payment does not book a new purchase");
	check(!smmCSeaMapConfirmed(true,50,60,9) && !smmCSeaMapConfirmed(true,50,60,11),"overpayment and partial payment both fail the purchase boundary");
	check(!smmCSeaMapConfirmed(true,0,60,60) && !smmCSeaMapConfirmed(true,50,40,0),"invalid prices and insufficient starting currency cannot confirm a purchase");
	int mapTurns=total_turns_played(); int mapMeat=my_meat();
	smmDCompletionSeaMaps();
	check(total_turns_played()==mapTurns && my_meat()==mapMeat,"logged-out map execution stops before native buying");
	int [item] seaPrice = {$item[map to the Marinara Trench]: 50, $item[map to the Dive Bar]: 50, $item[map to Madness Reef]: 50, $item[map to Anemone Mine]: 50, $item[map to the Skate Park]: 25};
	boolean [string] seaBought = {"mapToAnemoneMinePurchased": true};
	check(smmCNextSeaMap(seaBought, seaPrice, 60) == $item[map to the Marinara Trench], "the Marinara Trench map comes first");
	check(smmCNextSeaMap(seaBought, seaPrice, 30) == $item[map to the Skate Park], "with 30 sand dollars only the Skate Park map fits");
	check(smmCNextSeaMap(seaBought, seaPrice, 10) == $item[none], "10 sand dollars buy nothing");
	seaPrice[$item[map to the Marinara Trench]] = 0;
	check(smmCNextSeaMap(seaBought, seaPrice, 60) == $item[map to the Dive Bar], "a map Big Brother does not sell is passed over");
	seaBought = {"mapToAnemoneMinePurchased": true, "mapToTheDiveBarPurchased": true, "mapToMadnessReefPurchased": true, "mapToTheSkateParkPurchased": true};
	check(smmCNextSeaMap(seaBought, seaPrice, 500) == $item[none], "nothing left that is sold");
	foreach i, pair in split_string(kSmmCSeaMaps, "\\|") check(to_item(split_string(pair, ":")[0]) != $item[none], pair + " names a real item");
	SmmDTask seaMaps = smmDTasks[smmDTaskIndex["completion.seamaps"]];
	check((smmDTaskIndex contains "completion.seamaps") && !seaMaps.spends_turns && seaMaps.ready_fn != "" && smmDTaskIndex["completion.seamaps"] < smmDTaskIndex["completion.leprecondo"], "the sea maps task spends no turns and comes before the sweeps");
	check(smmDCompletionSeaMapsReady() != "", "logged out, Big Brother is not reachable");
	check(smmDSettingInt("completionLeprecondoTurns") == 6 && smmDSettingInt("completionHeartstoneTurns") == 8, "defaults: 6 Leprecondo and 8 Heartstone turns inside the 100");
	check(smmDCompletionLeprecondoReady() != "" && smmDCompletionHeartstoneReady() != "", "without the items neither task is ready");
	SmmDTask read = smmDTasks[smmDTaskIndex["completion.read"]];
	SmmDTask locket = smmDTasks[smmDTaskIndex["completion.locket"]];
	check(!read.spends_turns && locket.spends_turns && !locket.museum, "only the sweep spends turns, outside the Museum cap");
	check(read.phase == 4 && locket.phase == 4 && smmDTaskIndex["completion.locket"] < smmDTaskIndex["forced.nc"] && smmDTaskIndex["completion.locket"] > smmDTaskIndex["route.paid"], "they run after the grinds and before garbo");
	smmDTestProps["smm.daily.completionTurns"] = "0";
	check(smmDSettingInt("completionTurns") == 0, "the cap is a setting");
	check(!smmCItemCounts($item[li'l clown costume]) && !smmCItemCounts($item[li'l robot costume]), "quest items are not completion targets");
	check(smmCItemCounts($item[combat lover's locket]) && !smmCItemCounts($item[none]), "an ordinary item counts, no item does not");
	foreach i, name in split_string(kSmmCPackages, "\\|") check(smmCItemCounts(to_item(name)), name + " is a real, permanent item");
	foreach i, name in split_string(kSmmCPackages, "\\|") check(to_item(name) != $item[none], name + " is an item");

	// Heartstone: the middle letter
	check(smmHMiddleLetter("spooky vampire") == "V", "spaces are left out and the middle letter is upper case");
	check(smmHMiddleLetter("fluffy bunny") == "Y", "an eleven-letter name gives its sixth letter");
	check(smmHMiddleLetter("rat") == "A" && smmHMiddleLetter("a") == "A", "short odd names work");
	check(smmHMiddleLetter("goat") == "" && smmHMiddleLetter("") == "" && smmHMiddleLetter("   ") == "", "an even count or no name gives nothing");
	check(smmHMiddleLetter("War Frat 151st Captain") == "", "a middle digit cannot be stolen");
	check(smmHMiddleLetter("ab'cd") == "", "nor can punctuation");
	check(smmHMiddleLetter("cr\u00eaeps") == "" && smmHMiddleLetter("Black Crayon&trade; Man") == "" && smmHMiddleLetter("C<i>bzzt</i>er") == "",
		"names with accents, entities or markup are left alone, since the game counts bytes");
	check(smmHMiddleLetter($monster[spooky vampire].manuel_name) == "V", "a monster's Manuel name is what is read");

	// Heartstone: which letters to take
	string words = kSmmHWords;
	check(smmHWanted("", words) == "BGSL", "with nothing held, the first letter of every locked word");
	check(smmHWanted("B", words) == "OU", "B continues BOOM, BUDS and BUFF");
	check(smmHWanted("BU", words) == "DF" && smmHWanted("BUD", words) == "S" && smmHWanted("bo", words) == "O", "prefixes narrow the choice, in any case");
	check(smmHWanted("BOOM", words) == "BGSL" && smmHWanted("XQZW", words) == "BGSL", "four held letters are a finished set");
	check(smmHWanted("X", words) == "" && smmHWanted("BX", words) == "", "letters that begin no locked word stop the stealing");
	check(smmHWanted("B", "GONE|STUN") == "" && smmHWanted("", "GONE|STUN") == "GS" && smmHWanted("", "") == "", "only locked words count");
	check(smmHLockedOf("", "") == words && smmHLockedOf("BOOM|LUCK", "BUFF") == "GONE|STUN|BUDS" && smmHLockedOf(words, "") == "", "unlocked and spelled words are no longer locked");
	foreach i, word in split_string(words, "\\|") {
		check(word.length() == 4 && smmHUnlockKey(word).contains_text("heartstone"), word + " has an unlock preference");
	}
	check(smmHUnlockKey("NOPE") == "", "an unknown word has none");
	check(to_skill(kSmmHStealSkill) == $skill[Steal Monster's Heart] && $item[Heartstone] != $item[none], "the skill number is Steal Monster's Heart");
	check(smmHWantsMonster($monster[spooky vampire], "XV") && !smmHWantsMonster($monster[spooky vampire], "BG") && !smmHWantsMonster($monster[spooky vampire], "")
		&& !smmHWantsMonster($monster[none], "V"), "a monster is wanted for its middle letter");
	check(smmHStealMacro($monster[spooky vampire]) == "", "nothing is stolen outside a completionism fight");

	// Heartstone: the spelled record against the skill page (#649). The page is
	// skillz.php with the Heartstone worn, trimmed; player id and hash removed.
	string heartOther = "<html><div class=\"skill  \" rel=\"1007\"><b>Tongue of the Otter</b></div>";
	string heartCast = heartRow(7590, "BUDS", "") + heartRow(7591, "BUFF", "") + heartRow(7589, "LUCK", "");
	string heartFight = heartRow(7586, "BOOM", "combat") + heartRow(7587, "GONE", "combat") + heartRow(7588, "STUN", "combat");
	check(smmHPageWords(heartOther + heartCast + heartFight) == kSmmHWords, "a page with all six skills lists every word");
	check(smmHPageWords(heartOther + heartFight) == "BOOM|GONE|STUN" && smmHPageWords(heartOther) == "" && smmHPageWords("") == "", "only the skills on the page count");
	check(smmHPageTrusted(heartOther + heartFight, "BOOM|GONE") && !smmHPageTrusted(heartOther + heartCast, "BOOM|GONE")
		&& !smmHPageTrusted(heartOther, "") && !smmHPageTrusted("Please log in", "BOOM"), "a page that misses a skill KoLmafia has seen, or shows none, settles nothing");
	check(smmHUnconfirmedOf("BOOM|GONE|STUN", "BOOM|BUFF|BUDS|STUN|GONE|LUCK") == "BUFF|BUDS|LUCK" && smmHUnconfirmedOf(kSmmHWords, "LUCK") == "" && smmHUnconfirmedOf("", "") == "",
		"spelled words without KoLmafia's unlock setting are unconfirmed");
	foreach i, word in split_string(kSmmHWords, "\\|") check(to_skill(smmHSkillId(word)) != $skill[none] && smmHSkillText(word) != "", word + " names a real skill and says what it gives");
	check(to_skill(smmHSkillId("BUDS")).to_string().contains_text("pals") && smmHUnlockKey("BUDS") == "heartstonePalsUnlocked", "BUDS is KoLmafia's Pals skill");

	// The state found on 2026-12-24.
	SmmHRecord heart = new SmmHRecord("LUCK", "BOOM|GONE|STUN", "BOOM|BUFF|BUDS|STUN|GONE|LUCK", "");
	SmmHRecord noted = smmHNoteLetters(heart);
	check(noted.spelled == heart.spelled && smmHUnconfirmedOf(noted.unlocked, noted.spelled) == "BUFF|BUDS|LUCK" && smmHLockedOf(noted.unlocked, noted.spelled) == "",
		"the 2026-12-24 record: three words unconfirmed, and none spelled again meanwhile");
	check(smmCHeartstoneState("", "BUFF|BUDS|LUCK", "LUCK") == "3 of 6 skills unlocked, BUFF|BUDS|LUCK spelled but not confirmed, letters held: 'LUCK'", "the report does not count an unconfirmed word as unlocked");
	foreach i, page in split_string("~" + heartOther + "~" + heartOther + heartCast, "~") {
		SmmHRecord same = smmHSettled(heart, page);
		check(same.spelled == heart.spelled && same.unlocked == heart.unlocked && same.refused == "", "an unreadable or partial page changes neither record (" + i + ")");
		check(smmCHeartstonePageRow("BUFF|BUDS|LUCK", heart.unlocked, page)[1].contains_text("BUFF|BUDS|LUCK stays unconfirmed"), "and the report says so (" + i + ")");
	}
	SmmHRecord allSix = smmHNoteLetters(smmHSettled(heart, heartOther + heartCast + heartFight));
	check(allSix.unlocked == kSmmHWords && allSix.spelled == kSmmHWords && allSix.refused == "", "a page with all six makes both records agree");
	check(smmCHeartstonePageRow("BUFF|BUDS|LUCK", heart.unlocked, heartOther + heartCast + heartFight)[0] == "lists BOOM|GONE|STUN|LUCK|BUDS|BUFF; the spelled record and KoLmafia's settings now agree with it"
		&& smmCHeartstonePageRow("BUFF|BUDS|LUCK", heart.unlocked, heartOther + heartCast + heartFight)[1] == "", "and the report says so in one line");
	check(smmCHeartstoneState("", "", "LUCK") == "6 of 6 skills unlocked, letters held: 'LUCK'", "after which it counts six of six");
	string heartFour = heartOther + heartRow(7590, "BUDS", "") + heartFight;
	SmmHRecord four = smmHNoteLetters(smmHSettled(heart, heartFour));
	check(four.spelled == "BOOM|GONE|STUN|BUDS" && four.unlocked == four.spelled && smmHLockedOf(four.unlocked, four.spelled) == "LUCK|BUFF", "a word the page does not list is locked again, although its letters are still held");
	check(smmCHeartstonePageRow("BUFF|BUDS|LUCK", heart.unlocked, heartFour)[1] == "not listed, so taken off the spelled record: BUFF|LUCK", "the report names the words taken off");
	check(smmHWanted(four.letters, smmHActiveLockedOf(four.letters, four.unlocked, four.spelled)) == "L", "and the first letter of LUCK is wanted next");
	foreach i, held in split_string("L|LU|LUC|LUCK", "\\|") {
		four.letters = held;
		four = smmHNoteLetters(four);
	}
	check(smmHUnconfirmedOf(four.unlocked, four.spelled) == "LUCK" && smmHLockedOf(four.unlocked, four.spelled) == "BUFF", "spelled again, it is recorded again as unconfirmed");
	SmmHRecord fresh = smmHNoteLetters(new SmmHRecord("BOO", "", "", ""));
	check(fresh.spelled == "" && smmHNoteLetters(new SmmHRecord("BOOM", "", "", "")).spelled == "BOOM" && smmHNoteLetters(new SmmHRecord("XQZW", "", "", "")).spelled == "", "only a complete word is noted");
	check(smmCHeartstoneState("LUCK|BUFF", "", "") == "4 of 6 skills unlocked, letters held: ''", "missing words are counted");
	smmCHeartstoneMissingRows("LUCK|BUFF");
	smmCHeartstoneMissingRows("");
	check(smmCHeartstonePage() == "", "logged out, nothing is worn or read");
	float [monster] heartRates;
	heartRates[$monster[spooky vampire]] = 40.0;
	heartRates[$monster[fluffy bunny]] = 35.0;
	heartRates[$monster[none]] = 25.0;
	check(smmCHeartScore(heartRates, "V") == 0.4 && smmCHeartScore(heartRates, "VY") == 0.75 && smmCHeartScore(heartRates, "") == 0.0 && smmCHeartScore(heartRates, "Q") == 0.0,
		"a zone scores the chance of a wanted letter");

	// Leprecondo furniture
	check(count(smmCFurnitureMissing("")) == 27 && count(smmCFurnitureMissing("1,2,3")) == 24, "undiscovered pieces are counted from KoLmafia's list");
	boolean [int] lacking = smmCFurnitureMissing("1,2,3,4,5,6,8,9,11,12,13,14,17,20,21,22,23,25,27");
	check(count(lacking) == 8 && (lacking contains 7) && (lacking contains 24) && !(lacking contains 27), "Tquilla's eight on 2026-11-28");
	check(count(kSmmCFurnitureZone) == 21 && count(kSmmCFurnitureName) == 27, "21 pieces have a zone of their own");
	foreach id, name in kSmmCFurnitureZone check(to_location(name) != $location[none] && to_location(name).to_string() == name, name + " is a zone KoLmafia knows");
	string [int] blocked;
	int [int] tried;
	check(smmCFurniturePick(lacking, blocked, tried) == 7, "with no progress anywhere the lowest number goes first");
	blocked[7] = "underwater without Fishy"; blocked[15] = "the zone is not open"; blocked[16] = "the zone is not open"; blocked[26] = "clan";
	check(smmCFurniturePick(lacking, blocked, tried) == 10, "a piece whose zone is out of reach is passed over");
	tried[24] = 4;
	check(smmCFurniturePick(lacking, blocked, tried) == 24, "turns already spent in a zone are finished first");
	tried[24] = kSmmCFurnitureGiveUp;
	check(smmCFurniturePick(lacking, blocked, tried) == 10, "a piece past the give-up line is left for a look by hand");
	boolean [int] early = smmCFurnitureMissing("7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27");
	check(count(early) == 6 && smmCFurniturePick(early, blocked, tried) == 0, "the six any-zone pieces have no zone to search");
	check(smmCFurnitureBlock(27) != "" && smmCFurnitureBlock(7) != "", "Dreadsylvania and the sea floor with nothing to breathe are out of reach");
	check(smmCFurnitureBlock(26) == "", "the Purple Light District is open to the wet bar search (KoLmafia cannot tell logged out whether the clan opened it; a closed zone refuses the first visit)");
	check(smmCFurnitureUnderwaterBlock(false, 0, false) == "", "a dry zone needs no breathing");
	check(smmCFurnitureUnderwaterBlock(true, 0, true) == "" && smmCFurnitureUnderwaterBlock(true, 5, false) == "" && smmCFurnitureUnderwaterBlock(true, 1, false) != "", "underwater, owned gear or a breathing effect with 2 turns left is enough; Fishy is not needed (2026-12-10)");
	check(smmCFurnitureUnderwaterBlock(true, 0, false) != "", "underwater with no way to breathe is out of reach");
	check(smmCFurnitureClanZone("The Purple Light District") && !smmCFurnitureClanZone("The Ancient Hobo Burial Ground"), "only the wet bar's zone may enter Hobopolis");
	check(smmCSkipListWithout("Spacegate|hobopolis|Dreadsylvania", "Hobopolis") == "Spacegate|Dreadsylvania", "the skip list loses Hobopolis in any letter case and keeps the rest");
	check(smmCSkipReason("The Purple Light District", "Hobopolis", "Clan Basement", "underground", 75.0, false, true, smmCSkipListWithout(smmCSkipListWithout("Hobopolis|Clan Basement|Spacegate", "Hobopolis"), "Clan Basement"), "") == "", "the Purple Light District passes once Hobopolis and its parent, the Clan Basement, are off the list and noncombats are answered");
	check(smmCSkipReason("The Purple Light District", "Hobopolis", "Clan Basement", "underground", 75.0, false, true, smmCSkipListWithout("Hobopolis|Clan Basement", "Hobopolis"), "") != "", "the Clan Basement parent alone still blocks");
	check(smmCPldBlock(true) != "" && smmCPldBlock(false) == "", "Lucky! keeps the sweep out of the Purple Light District");
	check(kSmmCPldChoices[205] == 2 && kSmmCPldChoices[219] == 1 && kSmmCPldChoices[223] == 1 && kSmmCPldChoices[224] == 1, "Purple Light District choices fight hobos and walk away from Chester");
	check(smmCListed(kSmmCPldVan, "Van, Damn") && !smmCListed(kSmmCPldVan, "Getting Clubbed"), "Chester's van stops the piece for the day");

	// toy Cupid bow
	check(smmDSettingBool("completionCupidBow"), "the bow rides by default");
	boolean [int] doneToday = smmCBowDone("12;40, 7");
	check(count(doneToday) == 3 && (doneToday contains 12) && (doneToday contains 40) && (doneToday contains 7), "today's familiars are read whatever separates them");
	check(count(smmCBowDone("")) == 0, "an empty list is no familiars");
	boolean [int] noGear;
	noGear[40] = true; noGear[12] = true; noGear[90] = true;
	boolean [int] nobody;
	check(smmCBowPick(noGear, nobody, 0, 0) == 12, "the lowest id goes first");
	check(smmCBowPick(noGear, nobody, 90, 3) == 90, "a familiar under way is finished first");
	check(smmCBowPick(noGear, nobody, 90, 0) == 12 && smmCBowPick(noGear, nobody, 90, 5) == 12, "no fights counted, or all five, is not under way");
	check(smmCBowPick(noGear, nobody, 55, 3) == 12, "a familiar under way that has its equipment is left");
	check(smmCBowPick(noGear, doneToday, 40, 2) == 90, "a familiar done today waits for tomorrow");
	check(smmCBowPick(nobody, nobody, 0, 0) == 0, "nothing lacking, nobody rides");
	check(familiar_equipment($familiar[Mosquito]) != $item[none], "KoLmafia knows a familiar's own equipment");

	// the daily cap reads an integer count of today's new locket monsters
	smmDSet(kSmmCNewKey, "");
	check(smmCLocketDailyLeft() == 2, "no new monsters yet: two may still come");
	smmDSet(kSmmCNewKey, "1");
	check(smmCLocketDailyLeft() == 1, "one in: one left");
	smmDSet(kSmmCNewKey, "3");
	check(smmCLocketDailyLeft() == 0, "over the cap: none left, never negative");
	smmDSet(kSmmCNewKey, "");
	// completion.fax: candidates, the chat feed and the verdict
	// #166: garbo faxes its own copy target every day (Discard Fax, Faxbot
	// copytarget), so completion.fax runs before it and fights the photocopy at once.
	SmmDTask faxTask = smmDTasks[smmDTaskIndex["completion.fax"]];
	check(faxTask.phase == kSmmDPhaseGarbo && smmDTaskIndex["completion.fax"] < smmDTaskIndex["garbo"], "completion.fax runs in the garbo phase, before garbo takes the fax");
	check(smmDTaskIndex["crimbo.freekills"] < smmDTaskIndex["completion.fax"] && smmDTaskIndex["diet.pregarbo"] < smmDTaskIndex["completion.fax"], "after crimbo.freekills (#370 reachability) and the pre-garbo diet");
	check(smmDTaskIndex["completion.fax"] < smmDTaskIndex["goodnight.adv.fax"], "it comes before the nightly fax fight");
	check(faxTask.spends_turns && faxTask.nobuy && !faxTask.museum && faxTask.need == 0, "its one fight spends a turn, outside the Museum cap, and it never buys");
	check(smmCFaxTurnBlock("", 10000, 4500, 100, 100, false) == "", "turns, budget and HP all there: it may fight");
	check(smmCFaxTurnBlock("today's 100 completion turns are spent", 10000, 4500, 100, 100, false).contains_text("completion turns"), "no completion turn left: no fax");
	check(smmCFaxTurnBlock("", 4000, 4500, 100, 100, false).contains_text("dailyBudget"), "a budget below one turn: no fax");
	check(smmCFaxTurnBlock("", 10000, 4500, 30, 100, false).contains_text("HP") && smmCFaxTurnBlock("", 10000, 4500, 100, 100, true).contains_text("HP"), "low HP or Beaten Up blocks the fight even after an early fetch");
	check(smmDCompletionFaxReady() != "" && smmDAskFaxReady() != "", "without a locket neither the question nor the fax is ready");
	boolean [monster] lacks; lacks[$monster[fluffy bunny]] = true; lacks[$monster[spooky vampire]] = true; lacks[$monster[none]] = true;
	boolean [monster] near; near[$monster[fluffy bunny]] = true;
	monster [int] cands = smmCFaxCandidates(lacks, near);
	check(count(cands) == 1 && cands[0] == $monster[spooky vampire], "a reachable monster is not a fax candidate, and none never is");
	boolean [monster] none2;
	lacks[$monster[fluffy bunny]] = true;
	cands = smmCFaxCandidates(lacks, none2);
	check(count(cands) == 2 && cands[0].to_int() < cands[1].to_int(), "fax candidates come lowest id first");
	// #804: a saved answer can never start a second conversation.
	SmmDTask askFax = smmDTasks[smmDTaskIndex["ask.fax"]];
	check(askFax.phase == 0 && !askFax.spends_turns && askFax.nobuy, "the immediate switch runs before the diet and spends no turn");
	foreach answer in $strings[no, none, spooky vampire] {
		smmDSet(kSmmCFaxAllowedKey, answer);
		check(smmDAskFaxReady().contains_text("already asked"), "no replay of " + answer);
	}
	smmDSet(kSmmCFaxAllowedKey, "");
	foreach mode in $strings[off, dry] {
		smmDSet("smm.daily.task.completion.fax", mode);
		check(smmDAskFaxReady().contains_text("completion.fax"), mode + " fight blocks an early switch");
	}
	smmDSet("smm.daily.task.completion.fax", "");
	smmDSet("smm.daily.completionTurns", "0");
	check(smmDAskFaxReady().contains_text("completionTurns"), "zero completion turns blocks the switch before asking");
	smmDSet("smm.daily.completionTurns", "");
	check(!smmCFaxAsk($monster[spooky vampire]) && smmDGet(kSmmCFaxAllowedKey) == "", "a headless run cannot ask or use the day's decision");

	check(smmCChatKind("TQuilla", "Hi all, may I change it?", "/clan", "Tquilla") == "echo" && smmCChatKind("Lord_Kobel", "x", "/clan", "lord kobel") == "echo", "our own clan line is the echo, whatever the case or underscores");
	check(smmCChatKind("Pal", "sure", "/clan", "Tquilla") == "ok" && smmCChatKind("Pal", "<span style='color:red'>go ahead!</span>", "/clan", "Tquilla") == "ok", "a clear yes, chat effects and all");
	check(smmCChatKind("Pal", "no, I&#39;m using it", "/clan", "Tquilla") == "hold" && smmCChatKind("Pal", "", "/clan", "Tquilla") == "hold", "anything else in clan chat needs a decision");
	check(smmCChatKind("Pal", "ok", "", "Tquilla") == "private" && smmCChatKind("Tquilla", "ok", "", "Tquilla") == "other", "a private message to us needs a decision, even an ok");
	check(smmCChatKind("Pal", "lol", "/hobopolis", "Tquilla") == "other" && smmCChatKind("", "Pal logged on.", "Events", "Tquilla") == "event", "other channels and events are not answers");
	check(smmCChatKind("", "<font color=gray>" + kSmmCChatTest + "</font>", "Events", "Tquilla") == "test", "our own test event is told apart");
	check(smmCChatKind("", "<b>stop</b>", "/clan", "Tquilla") == "unreadable", "a clan line without a sender is unreadable");
	check(smmCChatKind("", "[clan] Pal: hmm", "Events", "Tquilla") == "unreadable", "a clan line KoLmafia could not take apart is unreadable");
	check(smmCFaxDeliveryBlock("on|echo") == "" && smmCFaxObjection("on|event|echo|ok|other") == "" && smmCFaxObjection("on|echo") == "", "silence or clear assent needs no cancellation prompt");
	foreach kind in $strings[hold, private, unreadable] {
		string replies = "on|echo|ok|" + kind;
		check(smmCFaxDeliveryBlock(replies) == "" && smmCFaxObjection(replies) != "", kind + " keeps listening and asks the player");
		check(smmCFaxDeliveryBlock("on|ok|" + kind) != "", "a missing echo still blocks even with " + kind);
	}
	check(smmCChatBlock(true, 9, true) == "", "the hook works and KoL lists us: chat can be read");
	check(smmCChatBlock(false, 9, true).contains_text("smmFaxChat.ash") && smmCChatBlock(true, 0, false).contains_text("no list") && smmCChatBlock(true, 9, false).contains_text("/listen clan"), "each way chat cannot be read says so, and nothing is asked");
	check(!smmCChatAgrees("ok &amp; thanks") && !smmCChatAgrees("&quot;ok&quot;") && smmCChatAgrees("go ahead!") && smmCChatAgrees("No problem") && !smmCChatAgrees("no") && !smmCChatAgrees("nope"), "what counts as a clear ok");
	string heard = smmCChatHeard("on", "Tquilla", "may I?", "/clan", "Tquilla");
	heard = smmCChatHeard(heard, "Pal", "wait a sec", "/clan", "Tquilla");
	heard = smmCChatHeard(heard, "Pal", "please", "/clan", "Tquilla");
	check(heard == "on|echo|hold", "each kind is kept once, without words or names");
	check(smmCChatHeard("", "Pal", "hello", "/clan", "Tquilla") == "", "nothing is noted outside the watch");
	// chatbotScript goes on for the wait only
	smmDSet("chatbotScript", "other.ash");
	smmCChatWatchOn();
	smmCChatWatchOn();
	check(smmDGet("chatbotScript") == "smmFaxChat.ash" && smmDGet(kSmmCHeardKey) == "on" && smmDGet(kSmmCChatWasKey) == "other.ash", "the chat hook goes on, twice over too");
	smmCOnInterrupted("completion.fax", 100, 100);
	check(smmDGet("chatbotScript") == "other.ash" && smmDGet(kSmmCHeardKey) == "" && smmDGet(kSmmCChatWasKey) == "", "a crash's chat hook is turned off by the next run, and the script set before comes back");
	smmCChatWatchOff();
	check(smmDGet("chatbotScript") == "other.ash", "turning the chat hook off twice changes nothing");
	smmDSet("chatbotScript", "");

	// turn-cap accounting, interrupted-attempt reconciliation, and garbo opportunity cost
	check(smmDHookInterrupted == "smmCOnInterrupted", "interrupted-task hook is registered for completionism reconciliation");
	check(smmCModeFromTask("completion.leprecondo") == "leprecondo" && smmCModeFromTask("completion.heartstone") == "heartstone"
		&& smmCModeFromTask("completion.locket") == "locket" && smmCModeFromTask("spacegate") == "", "mode mapping covers only the turn-spending completion tasks");
	check(smmCModeFromTask("completion.fax") == "locket", "the fax fight is reconciled as a locket turn when its task is interrupted (#166)");
	check(smmCModeTurnsKey("leprecondo") == kSmmCFurnitureTurnsKey && smmCModeTurnsKey("heartstone") == kSmmCHeartTurnsKey
		&& smmCModeTurnsKey("locket") == kSmmCLocketTurnsKey && smmCModeTurnsKey("fax") == "", "each turn-spending mode has its own turns key");
	check(smmCChargeDelta(10, 14, 1000, 1005) == 1, "mid-turn abort charges only the 1 uncharged turn without double-charging the 4 already booked");
	check(smmCChargeDelta(10, 14, 1000, 1004) == 0, "fully booked turns charge nothing extra");
	check(smmCChargeDelta(10, 10, 1000, 1000) == 0, "zero-turn free fight or immediate abort charges 0 turns");
	check(smmCChargeDelta(10, 16, 1000, 1004) == 0, "never returns a negative delta");
	check(smmCBoundedChargeDelta(18, 18, 5004, 5055, 1) == 1, "bounded delta caps post-crash turns at the single in-flight adventure (1)");
	check(smmCBoundedChargeDelta(18, 18, 5004, 5055, 2) == 2, "underwater without Fishy bounds in-flight adventure at 2 turns");
	check(smmCBoundedChargeDelta(18, 18, 5004, 5055, 0) == 0, "crash between adventures (maxTurns=0) charges 0 post-crash turns");

	string rawActive = smmCFormatActive(false, "locket", 5000, 14, 0, 1);
	SmmCAttempt parsed = smmCParseActive(rawActive);
	check(parsed.valid && !parsed.settled && parsed.mode == "locket" && parsed.startTurns == 5000 && parsed.phaseUsed == 14 && parsed.modeUsed == 0 && parsed.maxTurns == 1, "active attempt round-trips cleanly");
	SmmCAttempt parsedSettled = smmCParseActive(smmCFormatActive(true, "locket", 5005, 19, 5, 0));
	check(parsedSettled.valid && parsedSettled.settled && parsedSettled.mode == "locket" && parsedSettled.phaseUsed == 19, "settled attempt round-trips cleanly");
	check(!smmCParseActive("").valid && !smmCParseActive("bad|locket|1|2|3|1").valid && !smmCParseActive("active|bad|1|2|3|1").valid && !smmCParseActive("active|locket|x|1|2|1").valid, "malformed active attempts are rejected");

	// Scenario 1: finally ran after ordinary abort/ESC (END missing) + manual turns played before next run
	smmDSet("smm.daily.completionTurns", "100");
	smmDSet(kSmmCTurnsKey, "19");
	smmDSet(kSmmCLocketTurnsKey, "5");
	smmDSet(kSmmCActiveKey, smmCFormatActive(true, "locket", 5005, 19, 5, 0));
	check(smmCReconcileInterrupted("completion.locket", 5000, 5055) == 0, "settled marker suppresses double-charge and ignores post-abort manual turns");
	check(smmDGet(kSmmCTurnsKey).to_int() == 19 && smmDGet(kSmmCLocketTurnsKey).to_int() == 5, "counters stay at 19 total / 5 locket without double-charging");
	check(smmDGet(kSmmCActiveKey) == "", "settled marker is cleared once interrupted BEGIN is closed");

	// Scenario 2: hard crash mid-adv1() + 50 garbo/manual turns played before next run
	smmDSet(kSmmCTurnsKey, "18");
	smmDSet(kSmmCLocketTurnsKey, "4");
	smmDSet(kSmmCActiveKey, smmCFormatActive(false, "locket", 5004, 18, 4, 1));
	check(smmCReconcileInterrupted("completion.locket", 5000, 5055) == 1, "hard crash mid-adv1 charges at most 1 in-flight turn, not 50 post-crash turns");
	check(smmDGet(kSmmCTurnsKey).to_int() == 19 && smmDGet(kSmmCLocketTurnsKey).to_int() == 5, "both phase and locket counters advance by 1 (19 total, 5 locket)");
	check(smmDGet(kSmmCActiveKey) == "", "active attempt marker is cleared after reconciliation");
	check(smmCTurnsLeft(100, smmDGet(kSmmCTurnsKey).to_int(), 200, 40) == 81, "retry sees 81 turns left inside the 100-turn cap");

	// Scenario 3: stale active marker from locket when another mode runs pre-check (task == "")
	smmDSet(kSmmCTurnsKey, "18");
	smmDSet(kSmmCLocketTurnsKey, "4");
	smmDSet(kSmmCHeartTurnsKey, "3");
	smmDSet(kSmmCActiveKey, smmCFormatActive(false, "locket", 5004, 18, 4, 1));
	check(smmCReconcileInterrupted("", 5005, 5005) == 1, "pre-check reconciles stale marker against its own recorded mode (locket)");
	check(smmDGet(kSmmCTurnsKey).to_int() == 19 && smmDGet(kSmmCLocketTurnsKey).to_int() == 5 && smmDGet(kSmmCHeartTurnsKey).to_int() == 3, "locket gets the uncharged turn and heartstone is untouched");

	// Scenario 4: non-completion interrupted task (garbo) with leftover marker leaves completion untouched
	smmDSet(kSmmCTurnsKey, "19");
	smmDSet(kSmmCLocketTurnsKey, "5");
	smmDSet(kSmmCActiveKey, smmCFormatActive(false, "locket", 5004, 18, 4, 1));
	check(smmCReconcileInterrupted("garbo", 6000, 6200) == 0 && smmDGet(kSmmCTurnsKey).to_int() == 19, "non-completion interruption never charges garbo turns to completion");
	smmDSet(kSmmCActiveKey, "");

	// Scenario 5: missing marker (no adv1 started or already reconciled) charges 0 instead of double-charging
	smmDSet(kSmmCTurnsKey, "95");
	smmDSet(kSmmCLocketTurnsKey, "81");
	smmDSet(kSmmCActiveKey, "");
	check(smmCReconcileInterrupted("completion.locket", 6000, 6050) == 0 && smmDGet(kSmmCTurnsKey).to_int() == 95, "missing marker charges 0 so an already-reconciled or pre-adv1 abort cannot double-charge");

	// Scenario 6: zero-turn free fight during interrupted Leprecondo attempt charges 0
	smmDSet(kSmmCTurnsKey, "5");
	smmDSet(kSmmCFurnitureTurnsKey, "5");
	smmDSet(kSmmCActiveKey, smmCFormatActive(false, "leprecondo", 8000, 5, 5, 1));
	check(smmCReconcileInterrupted("completion.leprecondo", 8000, 8000) == 0 && smmDGet(kSmmCTurnsKey).to_int() == 5 && smmDGet(kSmmCFurnitureTurnsKey).to_int() == 5, "zero-turn free fight charges 0 completion turns");

	// Scenario 7: finally settlement skips accounting writes if game day rolled over
	string prevTestEpoch = smmDTestEpoch;
	smmDTestEpoch = "20261212:10:1";
	smmDSet(kSmmCTurnsKey, "0");
	smmDSet(kSmmCLocketTurnsKey, "0");
	smmDSet(kSmmCActiveKey, "");
	check(smmCSettleSweep("locket", "20261211:10:1", 9000, 90, 90, 0, 9000) == 0, "rollover during sweep skips finally accounting writes");
	check(smmDGet(kSmmCTurnsKey).to_int() == 0 && smmDGet(kSmmCLocketTurnsKey).to_int() == 0 && smmDGet(kSmmCActiveKey) == "", "yesterday's 90-turn baseline is never written into today's reset counters");
	smmDTestEpoch = "20261212:10:1";
	check(smmCSettleSweep("locket", "20261212:10:1", 9000, 0, 0, 1, 9001) == 1 && smmDGet(kSmmCTurnsKey).to_int() == 1 && smmCParseActive(smmDGet(kSmmCActiveKey)).settled, "same-epoch finally settles the 1 in-flight turn and writes settled marker");
	smmDTestEpoch = prevTestEpoch;

	// Garbo opportunity cost and daily spending cap impact
	check(smmCTurnValue("4500", "5000") == 4500 && smmCTurnValue("", "4600") == 4600 && smmCTurnValue("", "") == 4500, "turn value prefers smm.TurnValue, then valueOfAdventure, then 4500");
	check(smmCSpendFraction("") == 0.5 && smmCSpendFraction("0.8") == 0.5 && smmCSpendFraction("0.25") == 0.25 && smmCSpendFraction("abc") == 0.5 && smmCSpendFraction("-0.2") == 0.5, "spend fraction defaults to 0.5 on empty or invalid input and caps at 0.5");
	SmmCOpportunityCost dec2 = smmCOpportunityCost(19, 100, 4500, 4592, 0.5);
	check(dec2.forgoneMeat == 85500 && dec2.measuredForgoneMeat == 87248 && dec2.capForgoneMeat == 450000 && dec2.spendCapImpact == 42750 && dec2.measuredSpendCapImpact == 43624, "19-turn cost and 100-turn cap projection match configured and measured Barf values");
	SmmCOpportunityCost fullCap = smmCOpportunityCost(100, 100, 4500, 4592, 0.5);
	check(fullCap.forgoneMeat == 450000 && fullCap.measuredForgoneMeat == 459200 && fullCap.spendCapImpact == 225000, "full 100-turn cap costs 450,000 Meat (459,200 measured) and 225,000 daily spending allowance");
	string taskLine = smmCSweepSummaryLine("locket", 5, 5, 19, 100, 2, 1, 0, 0, 1, smmCOpportunityCost(5, 100, 4500, 4592, 0.5));
	check(taskLine.contains_text("SMM_COMPLETION_TASK task=completion.locket") && taskLine.contains_text("freeFights=2") && taskLine.contains_text("forgoneMeat=22500") && taskLine.contains_text("spendCapImpact=11250"), "structured per-task summary includes turns, free fights and garbo opportunity cost");
	string phaseLine = smmCPhaseSummaryLine(6, 8, 5, 19, 100, 2, dec2);
	check(phaseLine.contains_text("SMM_COMPLETION_SUMMARY leprecondo=6 heartstone=8 locket=5 total=19 cap=100 freeFights=2") && phaseLine.contains_text("measuredForgoneMeat=87248") && phaseLine.contains_text("capForgoneMeat=450000"), "structured phase summary includes per-task split and full-cap projection");

	// Heartstone Tier-1 priority, active Tier-2 prefix preservation, and unlocked steal macro
	check(kSmmHTier1Words == "GONE|LUCK" && kSmmHTier2Words == "BOOM|STUN|BUDS|BUFF", "Heartstone Tier-1 and Tier-2 word partitions are explicit; BOOM costs its turn, so it is Tier-2 (#773)");
	check(!smmHIsTier1Word("BOOM") && smmHIsTier1Word("gone") && smmHIsTier1Word("LUCK") && !smmHIsTier1Word("STUN") && !smmHIsTier1Word("BUDS") && !smmHIsTier1Word("BUFF"), "Tier-1 word predicate distinguishes positive-ROI words from Tier-2");
	check(smmHHasLockedTier1("BOOM|GONE") && smmHHasLockedTier1("LUCK") && !smmHHasLockedTier1("BOOM|STUN|BUDS|BUFF") && !smmHHasLockedTier1(""), "locked Tier-1 detection identifies active Tier-1 priority");
	check(smmHActiveLockedOf("", "", "") == "GONE|LUCK", "with nothing unlocked or held, only Tier-1 words are active");
	check(smmHWanted("", smmHActiveLockedOf("", "", "")) == "GL", "Tier-1 priority never unions BOOM's B or STUN's S ahead of GONE|LUCK");
	check(smmHActiveLockedOf("B", "", "") == "BOOM|STUN|BUDS|BUFF" && smmHWanted("B", smmHActiveLockedOf("B", "", "")) == "OU", "held B continues Tier-2 BOOM, BUDS or BUFF while GONE and LUCK are locked");
	check(smmHActiveLockedOf("BO", "", "") == "BOOM|STUN|BUDS|BUFF" && smmHWanted("BO", smmHActiveLockedOf("BO", "", "")) == "O", "held BO continues BOOM");
	check(smmHActiveLockedOf("BOOM", "", "") == "GONE|LUCK", "four held letters reset to active Tier-1 words");
	check(smmHActiveLockedOf("G", "", "") == "GONE|LUCK" && smmHWanted("G", smmHActiveLockedOf("G", "", "")) == "O", "held G stays on Tier-1 GONE");
	check(smmHActiveLockedOf("", "BOOM", "GONE") == "LUCK" && smmHWanted("", smmHActiveLockedOf("", "BOOM", "GONE")) == "L", "partial Tier-1 unlock keeps remaining Tier-1 words ahead of Tier-2");
	check(smmHActiveLockedOf("ST", "", "") == "BOOM|STUN|BUDS|BUFF" && smmHWanted("ST", smmHActiveLockedOf("ST", "", "")) == "U", "an in-progress Tier-2 prefix (ST) finishes STUN instead of stranding loose letters");
	check(smmHActiveLockedOf("BU", "", "") == "BOOM|STUN|BUDS|BUFF" && smmHWanted("BU", smmHActiveLockedOf("BU", "", "")) == "DF", "an in-progress Tier-2 prefix (BU) finishes BUDS/BUFF, not BOOM");
	check(smmHActiveLockedOf("B", "BOOM", "") == "STUN|BUDS|BUFF" && smmHWanted("B", smmHActiveLockedOf("B", "BOOM", "")) == "U", "held B with BOOM already unlocked finishes Tier-2 BUDS/BUFF instead of stranding B");
	check(smmHActiveLockedOf("X", "", "") == "GONE|LUCK" && smmHWanted("X", smmHActiveLockedOf("X", "", "")) == "", "an unmatchable prefix stops stealing cleanly");
	check(smmHActiveLockedOf("", "GONE|LUCK", "") == "BOOM|STUN|BUDS|BUFF" && smmHWanted("", smmHActiveLockedOf("", "GONE|LUCK", "")) == "BS", "BOOM waits for GONE and LUCK, then is wanted with the other Tier-2 words");
	check(smmHActiveLockedOf("", "BOOM|GONE|LUCK", "") == "STUN|BUDS|BUFF" && smmHWanted("", smmHActiveLockedOf("", "BOOM|GONE|LUCK", "")) == "SB", "once all Tier-1 words are unlocked, Tier-2 words become active");
	check(smmHActiveLockedOf("", "BOOM|GONE", "LUCK|STUN") == "BUDS|BUFF", "spelled Tier-1 and Tier-2 words are excluded from active locked words");
	check(smmHActiveLockedOf("", kSmmHWords, "") == "", "all six words unlocked leaves no active words");

	string stealExpected = "if hasskill " + kSmmHStealSkill + ";skill " + kSmmHStealSkill + ";endif;";
	check(smmHStealMacroFor(true, $monster[spooky vampire], "V") == stealExpected, "equipped Heartstone with wanted monster returns steal macro across all non-garbo combats");
	check(smmHStealMacroFor(true, $monster[spooky vampire], "V", "") == stealExpected, "unset _smm.completion.heartstoneSteal steals without requiring true");
	check(smmHStealMacroFor(true, $monster[spooky vampire], "V", "true") == stealExpected, "explicit true flag steals normally");
	check(smmHStealMacroFor(true, $monster[spooky vampire], "V", "false") == "" && smmHStealMacroFor(true, $monster[spooky vampire], "V", "FALSE") == "", "explicit false flag suppresses Heartstone stealing");
	check(smmHStealMacroFor(false, $monster[spooky vampire], "V", "") == "", "unequipped Heartstone never steals");
	check(smmHStealMacroFor(true, $monster[spooky vampire], "BG", "") == "" && smmHStealMacroFor(true, $monster[none], "V", "") == "", "unwanted or none monster never steals");

	// D3 value-driven completionism allocator: settings, EV helpers, dailyBudget, safe mixed zones, underwater & Cupid Bow guards
	check(smmDSettingInt("completionDailyBudget") == 180000 && smmDSettingInt("completionUnlockValue") == 0
		&& smmDSettingInt("completionLocketValue") == 10000 && smmDSetting("completionSafeMixedZones") == "",
		"D3 settings declare expected defaults");
	smmDSet(kSmmCDailyBudgetKey, "");
	smmDSet(kSmmCUnlockValueKey, "");
	smmDSet(kSmmCLocketValueKey, "");
	smmDSet(kSmmCBudgetSpentKey, "");
	smmDSet("smm.museum.placePrice", "");
	smmDSet("smm.museum.placePriceEstimate", "");
	check(smmCDailyBudgetNow() == 180000 && smmCLocketValueNow() == 10000 && smmCUnlockValueNow() == 50000 && smmCBudgetRemainingNow() == 180000,
		"D3 runtime readers fall back to declared defaults and 50k unlock floor");
	smmDSet(kSmmCDailyBudgetKey, "90000");
	smmDSet(kSmmCBudgetSpentKey, "45000");
	smmDSet(kSmmCLocketValueKey, "15000");
	smmDSet("smm.museum.placePrice", "300000");
	check(smmCDailyBudgetNow() == 90000 && smmCBudgetRemainingNow() == 45000 && smmCLocketValueNow() == 15000 && smmCUnlockValueNow() == 150000,
		"canonical smm.completion.* prefs and placePrice drive live budget and unlock valuation");
	smmDSet(kSmmCUnlockValueKey, "220000");
	check(smmCUnlockValueNow() == 220000, "explicit smm.completion.unlockValue overrides placePrice derivation");

	// Tier-1 & Tier-2 Heartstone NPV and per-letter values
	check(smmCHeartWordNpv30d("GONE", 4500) == 150000 && smmCHeartWordNpv30d("LUCK", 4500) == 480000,
		"Tier-1 30-day NPVs match GONE=150k, LUCK=480k");
	check(smmCHeartWordNpv30d("BOOM", 4500) == 0 && smmCHeartWordNpv30d("STUN", 4500) == 0 && smmCHeartWordNpv30d("NOPE", 4500) == 0, "Tier-2 and unknown words have 0 direct Meat NPV; BOOM saves no turn (#773)");
	check(smmCHeartLetterValue("GONE", 4, 4500, 100000) == 37500.0 && smmCHeartLetterValue("LUCK", 4, 4500, 100000) == 120000.0,
		"Tier-1 per-letter values at 4 letters remaining match 37.5k, 120k");
	check(smmCHeartLetterValue("BOOM", 4, 4500, 100000) == 25000.0 && smmCHeartLetterValue("BOOM", 4, 9000, 100000) == 25000.0, "BOOM is worth its share of unlockValue, whatever a turn is worth");
	check(smmCHeartLetterValue("BOOM", 2, 4500, 100000) == 50000.0 && smmCHeartLetterValue("STUN", 4, 4500, 100000) == 25000.0 && smmCHeartLetterValue("STUN", 2, 4500, 100000) == 50000.0,
		"per-letter values scale inversely with remaining letters and use unlockValue for Tier-2");
	check(smmCHeartMinLetterValue("", "GONE|LUCK", 4500, 100000) == 37500.0, "min Tier-1 letter value with nothing held is GONE's 37.5k");
	check(smmCHeartMinLetterValue("B", smmHActiveLockedOf("B", "", ""), 4500, 90000) == 30000.0, "a held B is valued at unlockValue over the 3 letters left");
	check(smmCHeartMinLetterValue("L", "GONE|LUCK", 4500, 100000) == 160000.0, "holding L narrows min letter value to LUCK (480k/3)");
	check(smmCHeartMinLetterValue("", "BOOM|STUN|BUDS|BUFF", 4500, 100000) == 25000.0 && smmCHeartMinLetterValue("X", "GONE|LUCK", 4500, 100000) == 0.0,
		"Tier-2 min letter value uses unlockValue/4 and unmatchable prefix returns 0");

	// Unlock value clamping
	check(smmCUnlockValue(123456, 0) == 123456 && smmCUnlockValue(0, 0) == 50000 && smmCUnlockValue(0, 60000) == 50000
		&& smmCUnlockValue(0, 400000) == 200000 && smmCUnlockValue(0, 2000000) == 500000,
		"unlock value uses explicit override or clamps 0.5*c* into [50k, 500k]");

	// Tier-1 & Tier-2 Heartstone admission
	check(smmCTier1Admit(0.20, 37500.0, 4500), "Tier-1 Heartstone admits 0.20 * 37.5k = 7500 >= 4500 (exempt from dailyBudget)");
	check(!smmCTier1Admit(0.10, 37500.0, 4500) && !smmCTier1Admit(0.0, 120000.0, 4500) && !smmCTier1Admit(0.5, 0.0, 4500),
		"Tier-1 Heartstone rejects EV below turnValue or zero score/value");
	check(smmCTier2HeartAdmit(0.25, 25000.0, 4500, 4500), "Tier-2 Heartstone admits when EV and remaining dailyBudget cover turnValue");
	check(!smmCTier2HeartAdmit(0.25, 25000.0, 4500, 4499) && !smmCTier2HeartAdmit(0.10, 25000.0, 4500, 180000),
		"Tier-2 Heartstone rejects when dailyBudget is short or EV is below turnValue");
	float boomLetter = smmCHeartMinLetterValue("BO", smmHActiveLockedOf("BO", "", ""), 4500, 100000);
	check(!smmHHasLockedTier1(smmHActiveLockedOf("BO", "", "")) && smmCTier2HeartAdmit(0.10, boomLetter, 4500, 4500) && !smmCTier2HeartAdmit(0.10, boomLetter, 4500, 4499),
		"BOOM's letters are charged to the dailyBudget and stop when it is spent (#773)");

	// Tier-2 Leprecondo admission
	check(smmCLeprecondoAdmit(6, 0, 50000, 4500, 180000), "Leprecondo 1st piece/day admitted when 50k/6 >= 4500 and budget covers turn");
	check(!smmCLeprecondoAdmit(6, 1, 500000, 4500, 180000), "Leprecondo never chases a 2nd piece on the same day (36 encounters)");
	check(!smmCLeprecondoAdmit(6, 0, 50000, 4500, 4499), "Leprecondo stops when remaining dailyBudget is below turnValue");
	check(!smmCLeprecondoAdmit(6, 0, 20000, 4500, 180000), "Leprecondo rejects when unlockValue / encountersLeft < turnValue");
	check(!smmCLeprecondoAdmit(6, 0, 50000, 9000, 180000) && smmCLeprecondoAdmit(5, 0, 50000, 9000, 180000),
		"2-turn underwater cost without Fishy (9000) requires unlockValue / encountersLeft >= 9000");

	// Admission-aware furniture selection: fall back to affordable land pieces when underwater piece fails EV/budget/turns
	boolean [int] seaAndLand;
	seaAndLand[7] = true;
	seaAndLand[10] = true;
	string [int] noBlocks;
	int [int] noTried;
	check(smmCFurniturePickAdmitted(seaAndLand, noBlocks, noTried, false, 6, 0, 50000, 4500, 180000) == 10,
		"when underwater #7 fails EV at 2-turn cost without Fishy, land #10 is selected instead of halting");
	check(smmCFurniturePickAdmitted(seaAndLand, noBlocks, noTried, true, 6, 0, 50000, 4500, 180000) == 7,
		"with Fishy (1-turn cost), underwater #7 passes admission and keeps lowest-id priority");
	check(smmCFurniturePickAdmitted(seaAndLand, noBlocks, noTried, false, 6, 0, 60000, 4500, 4500) == 10,
		"when remaining dailyBudget covers 1 turn but not 2, land #10 is selected over underwater #7");
	check(smmCFurniturePickAdmitted(seaAndLand, noBlocks, noTried, false, 1, 0, 60000, 4500, 180000) == 10,
		"when only 1 Leprecondo turn remains, land #10 is selected over 2-turn underwater #7");
	int [int] triedSea;
	triedSea[7] = 1;
	check(smmCFurniturePickAdmitted(seaAndLand, noBlocks, triedSea, false, 6, 0, 50000, 4500, 180000) == 7,
		"underwater #7 with 1 prior encounter (50k/5 = 10k >= 9k) passes admission and keeps progress priority");
	int [int] encSea;
	encSea[7] = 1;
	int [int] triedSea2;
	triedSea2[7] = 2;
	check(smmCFurniturePickAdmitted(seaAndLand, noBlocks, triedSea2, encSea, false, 6, 0, 40000, 4500, 180000) == 10,
		"underwater #7 after 1 encounter that cost 2 turns counts 5 encounters left, not 4 (40k/5 < 9k), so land #10 is picked");
	check(smmCFurnitureEncountersLeft(0) == 6 && smmCFurnitureEncountersLeft(5) == 1 && smmCFurnitureEncountersLeft(9) == 1,
		"furniture encounters left counts encounters, floored at 1");
	boolean [int] seaOnly;
	seaOnly[7] = true;
	check(smmCFurniturePickAdmitted(seaOnly, noBlocks, noTried, false, 6, 0, 50000, 4500, 180000) == 0,
		"when no reachable furniture piece passes admission, 0 is returned");

	// Tier-3 Locket admission
	check(smmCLocketAdmit(0.50, 10000, 0.0, 0.0, 0, 4500, 180000), "Locket admits 0.50 * 10k = 5000 >= 4500");
	check(!smmCLocketAdmit(0.40, 10000, 0.0, 0.0, 0, 4500, 180000), "Locket rejects 0.40 * 10k = 4000 < 4500");
	check(smmCLocketAdmit(0.40, 10000, 0.05, 33750.0, 0, 4500, 180000), "Heartstone ride-along EV can lift a borderline locket zone above turnValue");
	check(smmCLocketAdmit(0.40, 10000, 0.0, 0.0, 1000, 4500, 180000), "Toy Cupid Bow bonus can lift a borderline locket zone above turnValue");
	check(!smmCLocketAdmit(1.0, 10000, 1.0, 33750.0, 1000, 4500, 4499), "Locket rejects even high-EV zones once dailyBudget is exhausted");

	// Safe mixed-zone whitelist (smm.daily.completionSafeMixedZones)
	check(smmCSkipReason("The Haunted Pantry", "Manor0", "Manor", "indoor", 85.0, false, false, skip, "", "The Haunted Pantry") == "",
		"a zone on completionSafeMixedZones is allowed even when completionNoncombatZones is false");
	check(smmCSkipReason("The Haunted Pantry", "Manor0", "Manor", "indoor", 85.0, false, false, skip, "", "the haunted pantry|Madness Bakery") == "",
		"safe mixed-zone matching is case-insensitive across pipe-separated entries");
	check(smmCSkipReason("The Haunted Pantry", "Manor0", "Manor", "indoor", 85.0, false, false, skip, "", "Madness Bakery") != "",
		"mixed zones not on completionSafeMixedZones remain blocked");
	check(smmCSkipReason("The Briny Deeps", "The Sea", "The Sea", "underwater", 85.0, false, false, skip, "", "The Briny Deeps") != "",
		"underwater without Fishy is still blocked even if on safeMixedZones");
	check(smmCSkipReason("Through the Spacegate", "Spacegate", "Mountain", "outdoor", 85.0, false, false, skip, "", "Through the Spacegate") != "",
		"skipList zones stay blocked even if on safeMixedZones");
	check(smmCSkipReason("Noob Cave", "Mountain", "Mountain", "indoor", 85.0, false, false, skip, "Noob Cave", "Noob Cave") != "",
		"badList zones stay blocked even if on safeMixedZones");

	// The checked zones (#166): the shipped list, their answers and the skip list
	string prevSkip = smmDGet("smm.daily.completionSkipZones");
	foreach name in kSmmCCheckedZones
		check(name.to_location() != $location[none] && name.to_location().to_string() == name, "the checked zone " + name + " is one KoLmafia knows by that name");
	location sewers = $location[A Maze of Sewer Tunnels];
	check(sewers.combat_percent < 100.0 && smmCListed(skip, sewers.zone), "the sewers hold noncombats and their group is on the skip list");
	check(smmCZoneSkip(sewers, true) == "" && smmCZoneSkip(sewers) != "", "the locket sweep may enter a checked zone; the other sweeps may not");
	check(smmCZoneSkip($location[Burnbarrel Blvd.], true) != "" && smmCZoneSkip($location[The Slime Tube], true) != "" && smmCZoneSkip($location[The Roman Forum], true) != "", "zones of the same groups that are not on the list stay out");
	check(smmCZoneSkip($location[The Primordial Stew], true) == "" && smmCZoneSkip($location[Spring Bros. Solenoids], true) == "", "the checked tower zones pass although Twitch is on the skip list");
	check(smmCZoneSkip($location[The F'c'le], true).contains_text("pirate fledges"), "the F'c'le needs the pirate fledges");
	smmDSet("smm.daily.completionSkipZones", "Hobopolis|A Maze of Sewer Tunnels");
	check(smmCZoneSkip(sewers, true) != "", "a checked zone named itself on the skip list stays out");
	smmDSet("smm.daily.completionSkipZones", prevSkip);
	smmDSet(kSmmCBadZonesKey, "A Maze of Sewer Tunnels");
	check(smmCZoneSkip(sewers, true).contains_text("would not start"), "a checked zone that would not start today is left alone");
	smmDSet(kSmmCBadZonesKey, "");
	// A clan dungeon zone KoL refused (#166)
	location pld = $location[The Purple Light District];
	check(smmCClanDungeon(sewers.zone) && smmCClanDungeon(pld.zone) && smmCClanDungeon($location[The Slime Tube].zone) && !smmCClanDungeon($location[The F'c'le].zone), "the sewers and the Purple Light District are clan dungeon zones");
	string crossedPage = "<img src=\"/images/otherimages/clanhall/hobopolis/deeper.gif\">";
	check(smmCClosedCause(sewers, sewers.zone, "", crossedPage, "").contains_text("already crossed") && !smmCClosedCause(pld, pld.zone, "", crossedPage, "").contains_text("no way past"), "the sewers close once crossed, what lies behind them opens then");
	string noWay = smmCClosedCause(pld, pld.zone, "<img src=x/otherimages/a.gif>", "<html>", "");
	check(noWay.contains_text("no way past the sewers") && noWay.ends_with("which show a.gif"), "a page without the way past them may also mean no Hobopolis, so its pictures are named too");
	check(smmCClosedCause(sewers, sewers.zone, "You are not allowed in there.", crossedPage, "").contains_text("does not let"), "the clan's own refusal comes first");
	check(smmCClosedCause(sewers, sewers.zone, "<p>Somebody</p><img src=x/otherimages/a.gif><img src=x/otherimages/a.gif>", "<img src=x/otherimages/b/c.gif>", "").ends_with("which show b/c.gif a.gif"), "an unknown reason names each picture once, Hobopolis first, and no words of the page");
	check(smmCClosedCause(pld, pld.zone, "", "", "").ends_with("no pictures"), "an empty page is no reason");
	// The refusal of 2026-12-25: the pictures it named, and the raid log it did not read
	string sewerMap = "<img src=\"/images/otherimages/hobopolis/backup.gif\"><a href=\"adventure.php?snarfblat=166\"><img src=\"/images/otherimages/hobopolis/sewer1.gif\"></a>";
	string basementPage = "<img src=x/otherimages/clanhall/wholebasement_1x1.gif><img src=x/otherimages/clanhall/whiteboard.gif>";
	string raidOn = "<b>Current Clan Dungeons:</b><p><b>Hobopolis</b><blockquote><b>Miscellaneous</b><blockquote>Somebody (#1) made it through the sewer (1 turn)<br>Somebody (#1) was defeated by  Hodgman, The Hoboverlord (1 turn)</blockquote></blockquote>";
	string raidDone = replace_string(raidOn, "(1 turn)</blockquote>", "(1 turn)<br>Somebody (#1) defeated  Hodgman, The Hoboverlord (1 turn)</blockquote>").to_string();
	check(smmCClosedCause(sewers, sewers.zone, basementPage, sewerMap, raidDone) == kSmmCRaidOver && smmCClosedCause(pld, pld.zone, basementPage, sewerMap, raidDone) == kSmmCRaidOver, "a finished raid closes the sewers and the Purple Light District alike, whatever the map shows");
	string stillOpen = smmCClosedCause(sewers, sewers.zone, basementPage, sewerMap, raidOn);
	check(!smmCRaidOver(raidOn) && stillOpen.contains_text("no defeat of Hodgman") && stillOpen.contains_text(kSmmCNoCause) && stillOpen.ends_with("hobopolis/backup.gif hobopolis/sewer1.gif clanhall/wholebasement_1x1.gif clanhall/whiteboard.gif"), "beaten by Hodgman is not a finished raid; the cause stays unknown and says what was seen");
	check(smmCClosedCause(sewers, sewers.zone, basementPage, sewerMap, "").contains_text("the raid log could not be read"), "a raid log that did not load is not taken for a raid under way");
	check(smmCClosedCause(pld, pld.zone, basementPage, sewerMap, raidOn) == "this character has not crossed the sewers", "the sewers' own map settles the Purple Light District's cause");
	check(smmCClosedCause($location[The Slime Tube], "Clan Basement", basementPage, "", raidDone).contains_text(kSmmCNoCause), "Hodgman's defeat closes Hobopolis only");
	string over = smmCWithClosed(smmCWithClosed(smmCWithClosed("", sewers, "20261225", kSmmCRaidOver), pld, "20261225", kSmmCRaidOver), "The Slime Tube", "20261225", "x");
	check(smmCClosedWhy(over, sewers, "20261225").contains_text("when the raid log shows a new raid") && smmCClosedWhy(over, "The Slime Tube", "20261225").contains_text("after 7 days"), "the reason says what the zone waits for");
	string later = smmCRaidLooked(over, "20270103", raidDone);
	check(smmCClosedWhy(later, sewers, "20270103") != "" && smmCClosedWhy(later, pld, "20270103") != "", "a zone stays closed past the week while the raid is over");
	check(smmCRaidLooked(over, "20261227", raidOn) == "The Slime Tube#20261225#x", "a new raid frees both zones at once and leaves other entries alone");
	check(smmCRaidLooked(over, "20261227", "<html>") == over && smmCClosedWhy(over, sewers, "20270101") == "", "without a readable raid log the zones still end by date");
	check(smmCDaysBetween("20261224", "20261231") == 7 && smmCDaysBetween("20261231", "20270101") == 1 && smmCDaysBetween("20260301", "20260401") == 31 && smmCDaysBetween("", "20261224") == -1, "days are counted over a year's end and a clock change");
	string closedList = smmCWithClosed("", sewers, "20261224", "a|b#c");
	check(closedList == "A Maze of Sewer Tunnels#20261224#a b c", "the reason cannot break the list");
	check(smmCClosedWhy(closedList, sewers, "20261224").contains_text("a b c") && smmCClosedWhy(closedList, sewers, "20261230") != "" && smmCClosedWhy(closedList, sewers, "20261231") == "" && smmCClosedWhy(closedList, sewers, "20261223") == "", "a refused zone is left alone for seven days");
	check(smmCClosedWhy(closedList, pld, "20261224") == "" && smmCClosedWhy("", sewers, "20261224") == "" && smmCClosedWhy("junk|A Maze of Sewer Tunnels", sewers, "20261224") == "", "another zone, an empty list and a broken entry close nothing");
	closedList = smmCWithClosed(closedList, pld, "20261230", "x");
	check(smmCWithClosed(closedList, sewers, "20270102", "y") == "The Purple Light District#20261230#x|A Maze of Sewer Tunnels#20270102#y", "a new refusal replaces the old one");
	check(smmCWithClosed(closedList, pld, "20270110", "z") == "The Purple Light District#20270110#z", "entries that ran out are dropped");
	int gatorBefore = smmCHardness($monsters[sewer gator])[$monster[sewer gator]];
	smmDSet(kSmmCClosedZonesKey, smmCWithClosed(smmCWithClosed("", sewers, today_to_string(), "crossed"), pld, today_to_string(), "not crossed"));
	check(smmCZoneSkip(sewers, true).contains_text("crossed") && smmCZoneSkip(sewers, true, true).contains_text("crossed"), "the sweep and the fax rule both leave a refused zone out");
	check(smmCFurnitureBlock(26).contains_text("not crossed"), "so does the search for the wet bar");
	check(gatorBefore == 1 && smmCHardness($monsters[sewer gator])[$monster[sewer gator]] == 2, "a monster of a refused zone counts as behind a closed one");
	smmDSet(kSmmCClosedZonesKey, "");
	check(!smmCFurnitureBlock(26).contains_text("crossed"), "without the entry the wet bar's zone is free again");
	smmDSet(kSmmCChoiceZonesKey, "Noob Cave|A Maze of Sewer Tunnels");
	check(smmCZoneSkip(sewers, true).contains_text("no answer") && smmCZoneSkip($location[Noob Cave], true).contains_text("no answer"), "a zone left after an unanswered choice is skipped, checked or not");
	smmDSet(kSmmCChoiceZonesKey, "");
	int [int] sewerAnswers = smmCCheckedAnswers("A Maze of Sewer Tunnels");
	check(count(sewerAnswers) == 3 && sewerAnswers[197] == 2 && sewerAnswers[198] == 2 && sewerAnswers[199] == 2, "the sewers' three choices are all answered with a fight");
	check(smmCCheckedAnswers("The F'c'le")[191] == 1 && count(smmCCheckedAnswers("Spring Bros. Solenoids")) == 0 && count(smmCCheckedAnswers("Noob Cave")) == 0, "answers come only from the list");

	// The grimstone mask (#166): what it opens, when it pays, what it must not touch
	location villagee = kSmmCMaskZone.to_location();
	check(villagee.combat_percent == 100.0 && villagee.parent == "Grimstone" && smmCZoneSkip(villagee, true) == "" && smmCCheckedAnswers(kSmmCMaskZone)[844] == 3, "the Villagee is all combat, the sweep may enter it, and the portal's answer is back to the map");
	float [monster] villageRates;
	boolean [monster] villageLacks;
	foreach foe in $monsters[Medieval dung peddler, Medieval leather mug salesman, Medieval mug apprentice, Medieval potter, Medieval strawman debator, Medieval stucco artisan] {
		villageRates[foe] = 100.0 / 6;
		if (foe != $monster[Medieval leather mug salesman]) villageLacks[foe] = true;
	}
	int villagers = 0;
	foreach i, foe in get_monsters(villagee) if (villageRates contains foe) villagers += 1;
	check(villagers == 6 && count(villageLacks) == 5, "KoLmafia lists the same six monsters there");
	SmmCMaskPlan mask = smmCMaskPlan(villageRates, villageLacks, true, 2, 100, 180000, 10000, 4500, 2000);
	check(mask.monsters == 2 && mask.turns == 3 && round(mask.net) == 6750, "five missing, a full day: two monsters in about three turns, worth the mask");
	mask = smmCMaskPlan(villageRates, villageLacks, false, 2, 100, 180000, 10000, 4500, 2000);
	check(mask.monsters == 2 && mask.turns == 4 && mask.net > 0.0, "without the Peridot it still pays");
	check(smmCMaskPlan(villageRates, villageLacks, true, 0, 100, 180000, 10000, 4500, 2000).net == -2000.0, "today's new monsters are in: a mask would be wasted");
	check(smmCMaskPlan(villageRates, villageLacks, true, 2, 0, 180000, 10000, 4500, 2000).monsters == 0, "no turns left: nothing to gain");
	check(smmCMaskPlan(villageRates, villageLacks, true, 2, 100, 6400, 10000, 4500, 2000).monsters == 0 && smmCMaskPlan(villageRates, villageLacks, true, 2, 100, 6500, 10000, 4500, 2000).monsters == 1, "the mask's price comes out of the day's Meat first");
	check(smmCMaskPlan(villageRates, villageLacks, true, 2, 100, 180000, 10000, 4500, 9000).net < 0.0, "a dear mask is not worth it");
	boolean [monster] lastOne;
	lastOne[$monster[Medieval potter]] = true;
	check(smmCMaskPlan(villageRates, lastOne, true, 2, 100, 180000, 10000, 4500, 2000).net == 3500.0 && smmCMaskPlan(villageRates, lastOne, false, 2, 100, 180000, 10000, 4500, 2000).monsters == 0, "one missing monster pays only with the Peridot to pick it");
	boolean [monster] allIn;
	mask = smmCMaskPlan(villageRates, allIn, true, 2, 100, 180000, 10000, 4500, 2000);
	check(mask.monsters == 0 && mask.net < 0.0, "nothing missing there: no mask");

	// Another tale is never replaced
	check(smmCMaskPathBlock("", 0, 0) == "", "no tale: a mask may be used");
	check(smmCMaskPathBlock("gnome", 12, 0).contains_text("12 of 30") && smmCMaskPathBlock("wolf", 27, 0) != "" && smmCMaskPathBlock("gnome", 30, 0) == "", "a tale with turns left blocks a new mask, a finished one does not");
	check(smmCMaskPathBlock("gnome", 30, 8).contains_text("8 crafting materials") && smmCMaskPathBlock("", 0, 1) != "", "materials a new mask would destroy block it too");
	string woods = "<b>The Distant Woods</b><a href=place.php?whichplace=woods&action=woods_smokesignals>";
	check(smmCMaskWoodsBlock("", "") != "" && smmCMaskWoodsBlock("<b>The Mountains</b>", "") != "" && smmCMaskWoodsBlock(woods, "") == "", "a map that could not be read blocks it");
	check(smmCMaskWoodsBlock(woods + "<a href=place.php?whichplace=ioty2014_candy>", "") != "" && smmCMaskWoodsBlock(woods + "<a href=adventure.php?snarfblat=373>", "gnome") != "", "so does a tale on the map that KoLmafia missed");
	check(smmCMaskWoodsBlock(woods + "<a href=place.php?whichplace=ioty2014_rumple>", "") != "" && smmCMaskWoodsBlock(woods + "<a href=place.php?whichplace=ioty2014_rumple>", "gnome") == "", "Rumpelstiltskin's zone stays on the map after its tale: only a known, finished one is passed over");

	// The mask's page: option 4 when it is the page expected, else a way out that keeps the mask
	string [int] tales;
	tales[1] = "Wear the stepmother"; tales[2] = "Wear the wolf"; tales[3] = "Wear the witch"; tales[4] = "Wear the gnome"; tales[5] = "Wear the hare"; tales[6] = "None of them";
	check(smmCMaskOption(829, tales) == 4 && smmCMaskLeave(829, tales) == 6, "the page expected: option 4 opens the gnome's tale, 6 keeps the mask");
	check(smmCMaskOption(830, tales) == 0 && smmCMaskLeave(830, tales) == 0, "another choice number is not trusted, and no option is taken on a guess");
	string [int] moved;
	moved[1] = "Wear the gnome"; moved[4] = "Wear the hare"; moved[6] = "Wear the wolf"; moved[7] = "Walk away";
	check(smmCMaskOption(829, moved) == 0 && smmCMaskLeave(829, moved) == 7, "options in another order: the mask is kept");
	moved[6] = "Something new";
	check(smmCMaskLeave(829, moved) == 7, "an option that says it leaves comes before KoLmafia's number");
	moved[6] = "Wear the wolf";
	remove moved[4]; remove moved[7];
	check(smmCMaskOption(829, moved) == 0 && smmCMaskLeave(829, moved) == 0, "no sure way out: nothing is chosen");
	string [int] unnamed;
	unnamed[4] = "Put it on now"; unnamed[6] = "Put it away";
	check(smmCMaskOption(829, unnamed) == 4 && smmCMaskLeave(829, unnamed) == 6, "wording that names no tale rests on KoLmafia's numbers");

	// The limits checked before anything about the account is read
	smmDSet("smm.daily.completionGrimstoneMask", "false");
	check(smmCMaskBlock(villageLacks, true).contains_text("completionGrimstoneMask is false"), "the setting turns it off");
	smmDSet("smm.daily.completionGrimstoneMask", "");
	check(smmDSettingBool("completionGrimstoneMask"), "and it is on by default");
	check(smmCMaskBlock(allIn, true) == "no monster there is missing", "with the five monsters in, the exemption from the Museum reserve is over");
	smmDSet(kSmmCMasksUsedKey, kSmmCMaskLifetime.to_string());
	check(smmCMaskBlock(villageLacks, true).contains_text("its limit for good"), "at the lifetime cap it stops and says so");
	smmDSet(kSmmCMasksUsedKey, "");
	smmDSet(kSmmCMaskPageKey, "choice 1; 1 x");
	check(smmCMaskBlock(villageLacks, false).contains_text("not recognised"), "a page once not recognised uses no more masks");
	smmDSet(kSmmCMaskPageKey, "");
	smmDSet(kSmmCMaskTriedKey, "true");
	check(smmCMaskBlock(villageLacks, true) == "one was tried today" && smmCMaskBlock(villageLacks, false) != "one was tried today", "one try a day, which says nothing about the days after");
	smmDSet(kSmmCMaskTriedKey, "");
	check(!smmCMaskOpen(allIn) && smmCMaskBlock(villageLacks, true).contains_text("aftercore"), "logged out nothing is opened");

	// Leaving a choice nothing answers
	string [int] stay;
	check(smmCSafeExit(stay) == 0, "no options: nothing to take");
	stay[1] = "Clean the machine"; stay[2] = "Sabotage the machine"; stay[3] = "Leave the machine alone";
	check(smmCSafeExit(stay) == 3, "the option that leaves is taken");
	string [int] exitFirst; exitFirst[1] = "Walk away"; exitFirst[2] = "Open the door";
	check(smmCSafeExit(exitFirst) == 1, "wherever it stands in the list");
	string [int] cage; cage[1] = "Gnaw through the bars"; cage[2] = "Wait for someone to rescue you";
	check(smmCSafeExit(cage) == 2, "waiting beats gnawing through the bars for 10 adventures");
	string [int] toll; toll[1] = "Pay 500 Meat and leave"; toll[2] = "Look around";
	check(smmCSafeExit(toll) == 2, "leaving at a price is not a safe exit");
	string [int] forced; forced[1] = "Fight!";
	check(smmCSafeExit(forced) == 1, "a single option is taken: there is no other way out");
	string [int] costly; costly[1] = "Fight the boss"; costly[2] = "Give them your hat";
	check(smmCSafeExit(costly) == 0, "when every option costs something the run stops, as before");
	check(smmCChoiceAnswered("3", stay) && smmCChoiceAnswered("1&bandersnatch=627", stay), "a set option the page offers is an answer");
	check(!smmCChoiceAnswered("", stay) && !smmCChoiceAnswered("0", stay) && !smmCChoiceAnswered("6", stay), "blank, manual control and an option not offered are not");

	// The hook's decision: nothing outside the sweep, a safe way out inside it
	SmmCChoicePlan plan = smmCPlanChoice(9999, "", "", 0, "", stay);
	check(plan.option == 0 && plan.choiceZone == "" && plan.line == "", "outside the sweep the hook leaves every choice alone");
	plan = smmCPlanChoice(1562, "", "Noob Cave", 0, "", stay);
	check(plan.option == 0 && plan.choiceZone == "", "the Mobius ring's choice is not the hook's");
	plan = smmCPlanChoice(9999, "", "Noob Cave", 0, "2", stay);
	check(plan.option == 0 && plan.choiceZone == "", "a choice KoLmafia can answer is left to it");
	plan = smmCPlanChoice(9999, "", "Noob Cave", 0, "", stay);
	check(plan.option == 3 && plan.choiceZone == "Noob Cave" && plan.line.contains_text("choice 9999 in Noob Cave has no answer; taking option 3"), "a choice nothing answers is left, and its zone skipped from then on");
	plan = smmCPlanChoice(9999, "", "Spring Bros. Solenoids", 0, "", stay);
	check(plan.option == 3 && plan.choiceZone == "", "a checked zone known to let you leave is not skipped for it");
	plan = smmCPlanChoice(9999, "", "Spring Bros. Solenoids", 0, "", costly);
	check(plan.option == 0 && plan.choiceZone == "Spring Bros. Solenoids" && plan.line.contains_text("the run stops here"), "no safe way out: the run stops once, and never again for that zone");
	plan = smmCPlanChoice(211, "", "A Maze of Sewer Tunnels", 0, "0", cage);
	check(plan.option == 2 && plan.choiceZone == "A Maze of Sewer Tunnels", "caught in the sewers: wait, and stay out from then on");
	// The form as KoL sends it (KoLmafia's test_choice_peridot.html), with other ids
	string peridotPage = "<form method=\"post\"><input type=\"hidden\" name=\"option\" value=\"1\" /><input type=\"hidden\" name=\"whichchoice\" value=\"1557\" /><input type=\"hidden\" name=\"bandersnatch\" value=\"626\" /><input type=\"submit\" class=\"button\" value=\"a clingy pirate\" /></form><form method=\"post\"><input type=\"hidden\" name=\"bandersnatch\" value=\"6270\" /></form>";
	plan = smmCPlanChoice(1557, peridotPage, "The F'c'le", 626, "1&bandersnatch=626", stay);
	check(plan.option == 0 && plan.notOffered == "", "a monster the Peridot offers is left to choiceAdventure1557");
	plan = smmCPlanChoice(1557, peridotPage, "The F'c'le", 627, "1&bandersnatch=627", stay);
	check(plan.option == 2 && plan.notOffered == "158#627" && plan.choiceZone == "", "one it does not offer: peace, no turn, remembered for that zone");
	check(smmCWithEntry("158#627", "158#627") == "158#627" && smmCWithEntry("158#627", "166#679") == "158#627|166#679" && smmCWithEntry("", "a") == "a", "the kept lists hold each entry once");

	// The hook goes on for a zone and always gives the old script back
	smmDSet("choiceAdventureScript", "other.ash");
	smmCHookOn(sewers, $monster[sewer gator]);
	check(smmDGet(kSmmCPeridotWantKey) == $monster[sewer gator].to_int().to_string(), "the hook knows the Peridot's monster");
	smmCHookOn(sewers, $monster[none]);
	check(smmDGet("choiceAdventureScript") == kSmmCHookScript && smmDGet(kSmmCSweepZoneKey) == "A Maze of Sewer Tunnels" && smmDGet(kSmmCPeridotWantKey) == "", "the hook goes on for the zone");
	smmCHookOff();
	check(smmDGet("choiceAdventureScript") == "other.ash" && smmDGet(kSmmCSweepZoneKey) == "", "and the script set before comes back");
	smmCHookOff();
	check(smmDGet("choiceAdventureScript") == "other.ash", "turning it off twice changes nothing");
	smmCHookOn(sewers, $monster[none]);
	smmCOnInterrupted("completion.locket", 0, 0);
	check(smmDGet("choiceAdventureScript") == "other.ash", "an interrupted sweep's hook is turned off by the next run");
	smmDSet("choiceAdventureScript", "");

	smmDSet(kSmmCPeridotPeaceKey, "true");
	smmCHookOn(sewers, $monster[sewer gator]);
	check(smmDGet(kSmmCPeridotPeaceKey) == "", "each turn starts without the Peridot's walk-off mark");
	smmCHookOff();

	// Accessories: two of three slots taken by the locket and the Heartstone
	item [slot] full = { $slot[acc1]: $item[Heartstone], $slot[acc2]: $item[Peridot of Peril], $slot[acc3]: $item[combat lover's locket] };
	check(smmCSpareSlot(full, smmCTurnAccessories(false, true, true)) == $slot[acc2], "the fledges take the slot of a Peridot this turn does not use");
	full[$slot[acc2]] = $item[pirate fledges];
	check(smmCSpareSlot(full, smmCTurnAccessories(true, false, true)) == $slot[acc2], "and the Peridot the slot of fledges it does not need");
	check(smmCSpareSlot(full, smmCTurnAccessories(true, true, true)) == $slot[none], "with the Heartstone needed, the F'c'le has no slot for both");
	check(smmCSpareSlot(full, smmCTurnAccessories(true, true, false)) == $slot[acc1], "a Heartstone with every word unlocked gives up its slot there");
	full[$slot[acc1]] = $item[none];
	check(smmCSpareSlot(full, smmCTurnAccessories(true, true, true)) == $slot[acc1], "an empty slot is free, and the locket is never displaced");

	// Zone choice: missing monsters per turn, the Peridot's pick and its limits
	float [monster] sewerRates = { $monster[C. H. U. M.]: 31.7, $monster[giant zombie goldfish]: 31.7, $monster[sewer gator]: 31.7, $monster[none]: 5.0 };
	boolean [monster] sweepLacks;
	sweepLacks[$monster[giant zombie goldfish]] = true;
	sweepLacks[$monster[sewer gator]] = true;
	check(smmCLocketAdmit(smmCSweepScore(sewerRates, sweepLacks, false, 95.0), 10000, 0.0, 0.0, 0, 4500, 180000), "two of three sewer monsters missing: a turn pays without the Peridot");
	check(smmCPeridotPick(sewerRates, sweepLacks) == $monster[sewer gator], "equal rates: the Peridot picks the lowest id");
	sewerRates[$monster[giant zombie goldfish]] = 10.0;
	check(smmCPeridotPick(sewerRates, sweepLacks) == $monster[giant zombie goldfish], "otherwise the one an ordinary turn meets least");
	remove sweepLacks[$monster[sewer gator]];
	check(!smmCLocketAdmit(smmCSweepScore(sewerRates, sweepLacks, false, 95.0), 10000, 0.0, 0.0, 1000, 4500, 180000), "one of three missing does not pay an ordinary turn");
	check(smmCSweepScore(sewerRates, sweepLacks, true, 95.0) == 0.95 && smmCLocketAdmit(0.95, 10000, 0.0, 0.0, 0, 4500, 180000), "with the Peridot it does");
	float [monster] cut = smmCOfferedRates(sewerRates, 166, "158#627|166#" + $monster[giant zombie goldfish].to_int());
	check(!(cut contains $monster[giant zombie goldfish]) && (cut contains $monster[sewer gator]) && smmCSweepScore(cut, sweepLacks, true, 95.0) == 0.0, "a monster the Peridot did not offer no longer draws the sweep to the zone");
	check(count(smmCOfferedRates(sewerRates, 16, "166#681")) == count(sewerRates), "another zone's entry does not count");
	boolean [monster] noFoes;
	check(smmCPeridotPick(sewerRates, noFoes) == $monster[none] && smmCSweepScore(sewerRates, noFoes, true, 95.0) == 0.0, "nothing missing: no pick and no score");
	check(smmCPeridotUsed(166, "158,166") && !smmCPeridotUsed(16, "158,166") && !smmCPeridotUsed(166, ""), "the Peridot works once a zone each day");
	check(!smmCPeridotZone(sewers) && !smmCPeridotReady(sewers), "without a Peridot there is no pick");

	// The fax as the last resort: hardest first, none
	check(smmCZoneHardness("The Cannon Museum", "PastEvents", "Removed", false) == 3 && smmCZoneHardness("The Mall of Loathing, 28 Days Later", "WhiteWed", "PastEvents", false) == 3 && smmCZoneHardness("Easter Island", "Holiday Islands", "Crimbo24", false) == 3, "zones that are gone are hardest");
	check(smmCZoneHardness("Investigating a Plaintive Telegram", "LT&T", "Town", false) == 2, "a closed zone comes next");
	check(smmCZoneHardness("The Primordial Stew", "Twitch", "Town", false) == 1 && smmCZoneHardness("Ye Olde Medievale Villagee", "Rumpelstiltskin's Home For Children", "Grimstone", false) == 1 && smmCZoneHardness("Noob Cave", "Mountain", "Mountain", true) == 1, "a checked, cheap to open or open zone is easiest");
	boolean [monster] wantFax;
	foreach foe in $monsters[sewer gator, zombie apathetic lizardman, buzzard, scary pirate] wantFax[foe] = true;
	int [monster] hard = { $monster[sewer gator]: 1, $monster[zombie apathetic lizardman]: 3, $monster[buzzard]: 2, $monster[scary pirate]: 3 };
	monster [int] ranked = smmCFaxCandidates(wantFax, noFoes, hard);
	check(count(ranked) == 4 && ranked[0] == $monster[zombie apathetic lizardman] && ranked[1] == $monster[scary pirate] && ranked[2] == $monster[buzzard] && ranked[3] == $monster[sewer gator], "the fax goes for the hardest first, then the lowest id");
	boolean [monster] sweepHas;
	foreach foe in wantFax sweepHas[foe] = true;
	check(count(smmCFaxCandidates(wantFax, sweepHas, hard)) == 0, "when the sweep reaches every missing monster there is no fax target");
	// #596: garden.open photographs the rose monsters for free.
	check(count(smmCGardenFoes(true, true)) == 5 && (smmCGardenFoes(true, true) contains $monster[rose garden gnome]), "with the rose and the route on, the fax leaves the five rose monsters alone");
	check(count(smmCGardenFoes(false, true)) == 0 && count(smmCGardenFoes(true, false)) == 0, "without the rose or the route, the fax may still get them");
	int [monster] real = smmCHardness(wantFax);
	check(real[$monster[zombie apathetic lizardman]] == 3 && real[$monster[buzzard]] == 2 && real[$monster[sewer gator]] == 1, "hardness read from KoLmafia's own zone list");
	boolean [monster] nothingMissing;
	check(smmCFaxTarget(nothingMissing) == $monster[none], "nothing missing: no fax target");

	// #648 (workshed plan follow-up 10): the Choir demons and the locket's refusal list
	check(count(kSmmChoirDemons) == 7, "seven Choir demons");
	int demonIds = 0;
	foreach foe in kSmmChoirDemons {
		if (foe.id >= 2547 && foe.id <= 2553) demonIds += 1;
		check(foe.copyable && !foe.boss && (all contains foe), foe + " is copyable, not a boss, and missing from an empty locket");
	}
	check(demonIds == 7, "the demons are KoLmafia's monsters 2547 to 2553");
	boolean demonInZone = false;
	foreach place in $locations[]
		foreach i, foe in get_monsters(place) if (kSmmChoirDemons contains foe) demonInZone = true;
	check(!demonInZone, "no zone in KoLmafia's data holds a Choir demon, so the locket sweep never counts one as reachable");
	check(smmLRMonster("2548") == $monster[vibrating demon] && smmLRMonster(" Vibrating Demon ") == $monster[vibrating demon], "a monster by id or by name, any case");
	check(smmLRMonster("none") == $monster[none] && smmLRMonster("") == $monster[none] && smmLRMonster("vibrating") == $monster[none] && smmLRMonster("no such monster") == $monster[none], "none, nothing, part of a name and unknown names are no monster");
	boolean [monster] demonList = smmLRMonsters(smmLRChoirDemonList());
	boolean sameDemons = count(demonList) == 7;
	foreach foe in kSmmChoirDemons if (!(demonList contains foe)) sameDemons = false;
	check(sameDemons && smmLRChoirDemonList().starts_with("knife-faced demon|vibrating demon|"), "the exclusion default names the seven demons, lowest id first: " + smmLRChoirDemonList());
	check(count(smmLRMonsters("none")) == 0 && count(smmLRMonsters("")) == 0 && count(smmLRMonsters("2548|fluffy bunny|nonsense")) == 2, "none clears a monster list; unknown names add nothing");
	remove smmDTestProps["smm.daily.completionLocketExclude"];
	remove smmDTestProps[kSmmLRKey];
	boolean [monster] excludedNow = smmCExcludedNow();
	check(count(excludedNow) == 7 && (excludedNow contains $monster[vibrating demon]), "unset, the exclusion leaves the seven demons alone until the locket block");
	smmDTestProps["smm.daily.completionLocketExclude"] = "none";
	check(count(smmCExcludedNow()) == 0 && count(smmCLeftAloneNow()) == 0, "none clears the exclusion");
	smmDTestProps["smm.daily.completionLocketExclude"] = "vibrating demon";
	check(count(smmCExcludedNow()) == 1 && (smmCExcludedNow() contains $monster[vibrating demon]), "the exclusion can name fewer monsters");
	remove smmDTestProps["smm.daily.completionLocketExclude"];

	string [monster] refusals = smmLRParse("2548=refused|collector demon=presumed|2550=typo|no such monster=refused||2551|2552=Refused");
	check(count(refusals) == 5 && refusals[$monster[vibrating demon]] == kSmmLRConfirmed && refusals[$monster[collector demon]] == kSmmLRPresumed
		&& refusals[$monster[boozehound demon]] == kSmmLRPresumed && refusals[$monster[abdominous demon]] == kSmmLRPresumed && refusals[$monster[overdressed demon]] == kSmmLRConfirmed,
		"the refusal list: refused is confirmed, any other state or none is presumed, unknown monsters are dropped");
	check(smmLRParse("2548=refused|2548=presumed")[$monster[vibrating demon]] == kSmmLRConfirmed && smmLRParse("2548=presumed|2548=refused")[$monster[vibrating demon]] == kSmmLRConfirmed, "a confirmed entry wins over a presumed one for the same monster");
	check(count(smmLRParse("")) == 0, "an empty list refuses nothing");
	check(smmLRFormat(smmLRParse("2549=presumed|vibrating demon=refused")) == "2548=refused|2549=presumed", "the list is stored by id, lowest first");
	string [monster] noRefusals;
	string [monster] rec = smmLRRecord(noRefusals, $monster[collector demon], false);
	check(smmLRFormat(rec) == "2549=presumed", "the writer marks a presumed refusal");
	rec = smmLRRecord(rec, $monster[collector demon], true);
	check(smmLRFormat(rec) == "2549=refused", "a tested refusal replaces the presumed mark");
	rec = smmLRRecord(rec, $monster[collector demon], false);
	check(smmLRFormat(rec) == "2549=refused" && smmLRFormat(smmLRRecord(rec, $monster[none], true)) == "2549=refused", "a presumed mark never replaces a tested refusal, and none adds nothing");
	check(count(noRefusals) == 0, "recording leaves the list it was given unchanged");
	check(count(smmLRConfirmed(refusals)) == 2 && count(smmLRPresumed(refusals)) == 3, "confirmed and presumed refusals apart");

	boolean [monster] demonsMissing = smmCMissing(none, refusals);
	check(!(demonsMissing contains $monster[vibrating demon]) && !(demonsMissing contains $monster[overdressed demon]) && count(demonsMissing) == count(all) - 2, "a confirmed refusal is left out of the missing monsters for good");
	check((demonsMissing contains $monster[collector demon]) && (demonsMissing contains $monster[boozehound demon]), "a presumed refusal stays missing");
	boolean [monster] onlyBunny; onlyBunny[$monster[fluffy bunny]] = true;
	boolean [monster] skipDemons = smmCLeftAlone(onlyBunny, refusals);
	check(count(skipDemons) == 6 && (skipDemons contains $monster[fluffy bunny]) && (skipDemons contains $monster[collector demon]) && (skipDemons contains $monster[vibrating demon]), "left alone: the excluded monsters and every refusal");
	boolean [monster] workable = smmCWorkable(demonsMissing, skipDemons);
	check(!(workable contains $monster[fluffy bunny]) && !(workable contains $monster[collector demon]) && (workable contains $monster[knife-faced demon]) && count(workable) == count(demonsMissing) - 4, "the sweep's monsters leave out the excluded and the refused");
	float [monster] bunnyZone; bunnyZone[$monster[fluffy bunny]] = 100.0;
	check(smmCZoneScore(bunnyZone, demonsMissing) > 0.0 && smmCZoneScore(bunnyZone, workable) == 0.0, "a zone whose only missing monster is left alone is worth nothing to the sweep or to completion.read's next zone");

	boolean [monster] faxWant;
	foreach foe in $monsters[sewer gator, buzzard, vibrating demon, collector demon] faxWant[foe] = true;
	int [monster] faxHard = { $monster[sewer gator]: 1, $monster[buzzard]: 2, $monster[vibrating demon]: 3, $monster[collector demon]: 3 };
	monster [int] faxOrder = smmCFaxCandidates(faxWant, noFoes, faxHard);
	check(count(faxOrder) == 4 && faxOrder[0] == $monster[vibrating demon], "without the exclusion the fax would take the vibrating demon first, as the hardest");
	boolean [monster] defaultSkip = smmCLeftAlone(smmLRMonsters(smmLRChoirDemonList()), noRefusals);
	faxOrder = smmCFaxCandidates(faxWant, noFoes, faxHard, defaultSkip);
	check(count(faxOrder) == 2 && faxOrder[0] == $monster[buzzard] && faxOrder[1] == $monster[sewer gator], "with the default exclusion the fax (and ask.fax) leaves every Choir demon alone");
	boolean [monster] nobodyExcluded;
	string [monster] collectorPresumed = smmLRParse("2549=presumed");
	faxOrder = smmCFaxCandidates(faxWant, noFoes, faxHard, smmCLeftAlone(nobodyExcluded, collectorPresumed));
	check(count(faxOrder) == 3 && faxOrder[0] == $monster[vibrating demon], "with the exclusion cleared the fax skips a presumed refusal but takes the rest");

	smmDTestProps[kSmmLRKey] = "2548=refused|2549=presumed";
	smmDTestProps["smm.daily.completionLocketExclude"] = "none";
	check(!(smmCMissingNow(none) contains $monster[vibrating demon]) && (smmCMissingNow(none) contains $monster[collector demon]), "the live reader takes the list from smm.completion.locketRefused");
	check(count(smmCLeftAloneNow()) == 2, "with the exclusion cleared only the refusals are left alone");
	remove smmDTestProps[kSmmLRKey];
	remove smmDTestProps["smm.daily.completionLocketExclude"];

	boolean [monster] heldDemons; heldDemons[$monster[knife-faced demon]] = true;
	string reportText = smmCLocketReport(heldDemons, smmCMissing(heldDemons, refusals), refusals).to_string();
	check(reportText.contains_text("presumed.refused\t2549\tcollector demon\t" + kSmmLRPresumedText) && !reportText.contains_text("missing\t2549\t"), "the locket report lists a presumed refusal on a line of its own, with what a test needs");
	check(reportText.contains_text("refused\t2548\tvibrating demon\t") && !reportText.contains_text("missing\t2548\t"), "and a confirmed refusal as refused, not missing");
	check(reportText.contains_text("missing\t2553\tattentive demon\t") && !reportText.contains_text("\t2547\tknife-faced demon"), "an unrefused demon stays a missing line; one held is not listed");
	check(reportText.contains_text("copyable.missing\t" + (count(all) - 3) + "\n"), "the missing count keeps presumed refusals and leaves out the confirmed ones and the held one");
	check(smmCLocketReport(heldDemons, smmCMissing(heldDemons)).to_string().contains_text("missing\t2548\tvibrating demon\t"), "without a refusal list every demon not held is missing");

	boolean [monster] lockedDemons; lockedDemons[$monster[vibrating demon]] = true;
	boolean [monster] ruleZero = smmLRChoirWanted(lockedDemons, collectorPresumed);
	check(count(ruleZero) == 5 && !(ruleZero contains $monster[vibrating demon]) && !(ruleZero contains $monster[collector demon]), "rule 0: demons not in the locket and not on the refusal list, presumed or confirmed");
	boolean [monster] allDemons;
	foreach foe in kSmmChoirDemons allDemons[foe] = true;
	check(count(smmLRChoirWanted(allDemons, noRefusals)) == 0, "rule 0 is closed once every demon is in the locket");

	// Tier-0 Cupid Bow exclusions & underwater Leprecondo readiness
	foreach kind in $strings[fax, locket, spinner, sword, goodnight.adv.fax, goodnight.adv.locket, goodnight.adv.spinner, sword.seed] {
		check(!smmCCupidBowAllowed(kind, false, false) && !smmCCupidBowAllowed(kind, true, true),
			"Cupid Bow never displaces familiars on high-drop fight " + kind);
	}
	check(smmCCupidBowAllowed("vote", false, false) && smmCCupidBowAllowed("daily_dungeon", false, false) && smmCCupidBowAllowed("completion", false, false),
		"Cupid Bow is allowed on compatible low-drop land fights");
	check(!smmCCupidBowAllowed("completion", true, false) && smmCCupidBowAllowed("completion", true, true),
		"Cupid Bow is suppressed underwater unless the familiar breathes underwater");
	check(smmCUnderwaterLeprecondoMissing("") && smmCUnderwaterLeprecondoMissing("7") && smmCUnderwaterLeprecondoMissing("15")
		&& !smmCUnderwaterLeprecondoMissing("7,15"),
		"underwater Leprecondo missing check tracks pieces #7 and #15");
	check(smmCUnderwaterLeprecondoReady(true, true, true)
		&& !smmCUnderwaterLeprecondoReady(false, true, true)
		&& !smmCUnderwaterLeprecondoReady(true, false, true)
		&& !smmCUnderwaterLeprecondoReady(true, true, false),
		"underwater Leprecondo requires a missing sea piece, Fishy, and water breathing");

	// Heartstone steal-enabled predicate and locket ride-along realizability
	check(smmHStealEnabled("") && smmHStealEnabled("true") && !smmHStealEnabled("false") && !smmHStealEnabled("FALSE"),
		"smmHStealEnabled honors explicit false override and allows unset/true");
	check(smmCLocketRideWanted("BGL", true, "") == "BGL" && smmCLocketRideWanted("BGL", true, "true") == "BGL"
		&& smmCLocketRideWanted("BGL", true, "false") == "" && smmCLocketRideWanted("BGL", true, "FALSE") == ""
		&& smmCLocketRideWanted("BGL", false, "true") == "" && smmCLocketRideWanted("", true, "true") == "",
		"locket ride-along Heartstone wanted letters are empty when stealing is disabled or Heartstone is unequipped");
	string disabledRide = smmCLocketRideWanted("BGL", true, "false");
	check(!smmCLocketAdmit(0.40, 10000, disabledRide != "" ? 0.50 : 0.0, 33750.0, 0, 4500, 180000),
		"disabled Heartstone steal cannot lift a below-threshold locket zone into admission");

	// Interrupted-attempt budget persistence & reconciliation (Tier-2/3 chargeable vs Tier-1 exempt)
	string rawBudgetActive = smmCFormatActive(false, "locket", 5004, 18, 4, 1, 18000, true, 4500);
	SmmCAttempt parsedBudget = smmCParseActive(rawBudgetActive);
	check(parsedBudget.valid && !parsedBudget.settled && parsedBudget.budgetSpent == 18000 && parsedBudget.chargeBudget && parsedBudget.turnValue == 4500,
		"9-field active attempt round-trips budget baseline, charge flag, and turn value");
	check(!smmCParseActive("active|locket|5004|18|4|1|18000|maybe|4500").valid && !smmCParseActive("active|locket|5004|18|4|1|x|1|4500").valid,
		"malformed 9-field active attempts are rejected");
	check(smmCBoundedBudgetDelta(18000, 18000, 5004, 5055, 1, true, 4500) == 4500
		&& smmCBoundedBudgetDelta(18000, 18000, 5004, 5055, 2, true, 4500) == 9000
		&& smmCBoundedBudgetDelta(18000, 22500, 5004, 5055, 1, true, 4500) == 0
		&& smmCBoundedBudgetDelta(18000, 18000, 5004, 5055, 1, false, 4500) == 0,
		"bounded budget delta caps at maxTurns*turnValue, avoids double-charging, and exempts non-chargeable Tier-1 turns");

	smmDSet(kSmmCTurnsKey, "18");
	smmDSet(kSmmCLocketTurnsKey, "4");
	smmDSet(kSmmCBudgetSpentKey, "18000");
	smmDSet(kSmmCActiveKey, smmCFormatActive(false, "locket", 5004, 18, 4, 1, 18000, true, 4500));
	check(smmCReconcileInterrupted("completion.locket", 5000, 5055) == 1 && smmDGet(kSmmCBudgetSpentKey).to_int() == 22500,
		"reconciling an interrupted chargeable Tier-3 turn charges 1*turnValue to _smm.completion.budgetSpent");

	smmDSet(kSmmCTurnsKey, "18");
	smmDSet(kSmmCHeartTurnsKey, "4");
	smmDSet(kSmmCBudgetSpentKey, "18000");
	smmDSet(kSmmCActiveKey, smmCFormatActive(false, "heartstone", 5004, 18, 4, 1, 18000, false, 4500));
	check(smmCReconcileInterrupted("completion.heartstone", 5000, 5055) == 1 && smmDGet(kSmmCBudgetSpentKey).to_int() == 18000,
		"reconciling an interrupted exempt Tier-1 Heartstone turn does not charge _smm.completion.budgetSpent");

	string prevBudgetEpoch = smmDTestEpoch;
	smmDTestEpoch = "20261212:10:1";
	smmDSet(kSmmCTurnsKey, "0");
	smmDSet(kSmmCLocketTurnsKey, "0");
	smmDSet(kSmmCBudgetSpentKey, "0");
	smmDSet(kSmmCActiveKey, "");
	check(smmCSettleSweep("locket", "20261211:10:1", 9000, 10, 10, 1, 45000, true, 4500, 9001) == 0 && smmDGet(kSmmCBudgetSpentKey).to_int() == 0,
		"rollover during sweep skips finally budget writes");
	check(smmCSettleSweep("locket", "20261212:10:1", 9000, 0, 0, 1, 0, true, 4500, 9001) == 1 && smmDGet(kSmmCBudgetSpentKey).to_int() == 4500,
		"same-epoch finally settles budgetSpent alongside turns");
	check(smmCReconcileInterrupted("completion.locket", 9000, 9050) == 0 && smmDGet(kSmmCBudgetSpentKey).to_int() == 4500,
		"settled marker after finally budget settlement never double-charges budgetSpent");
	smmDTestEpoch = prevBudgetEpoch;

	// #727: Heartstone BOOM (5 certain kills a day, each for its turn, #766) and post-unlock TAPE heart-stealing
	check(smmHAllUnlocked(kSmmHWords) && !smmHAllUnlocked("BOOM|GONE|STUN|LUCK|BUDS") && !smmHAllUnlocked(""),
		"smmHAllUnlocked requires all 6 unlock prefs confirmed true");
	check(smmHTapeEnabled("") && smmHTapeEnabled("true") && !smmHTapeEnabled("false") && !smmHTapeEnabled("FALSE"),
		"smmHTapeEnabled defaults on and honors explicit false");
	// Unlock priority over TAPE: any locked Tier-1 or Tier-2 word wins even if held letters start TAPE
	check(smmHWantedWithTape("", "BOOM|GONE|STUN|LUCK|BUDS", "", true) == "B",
		"locked Tier-2 BUFF takes priority over TAPE");
	check(smmHWantedWithTape("T", "BOOM|GONE|STUN|LUCK|BUDS", "", true) == "",
		"held T does not steal toward TAPE while any unlock word remains locked");
	check(smmHWantedWithTape("", "BOOM|GONE|STUN|LUCK|BUDS", "BUFF", true) == "",
		"spelled-but-unconfirmed BUFF does not activate TAPE mode");
	// Post-unlock TAPE stealing: all 6 confirmed true
	check(smmHWantedWithTape("", kSmmHWords, "", true) == "T"
		&& smmHWantedWithTape("LUCK", kSmmHWords, "", true) == "T"
		&& smmHWantedWithTape("TAPE", kSmmHWords, "", true) == "T",
		"post-unlock TAPE starts on T from empty, finished LUCK, or repeatable finished TAPE");
	check(smmHWantedWithTape("T", kSmmHWords, "", true) == "A"
		&& smmHWantedWithTape("TA", kSmmHWords, "", true) == "P"
		&& smmHWantedWithTape("ta", kSmmHWords, "", true) == "P"
		&& smmHWantedWithTape("TAP", kSmmHWords, "", true) == "E",
		"post-unlock TAPE advances through T -> A -> P -> E regardless of case");
	check(smmHWantedWithTape("X", kSmmHWords, "", true) == ""
		&& smmHWantedWithTape("TX", kSmmHWords, "", true) == "",
		"non-TAPE loose prefix stops stealing instead of spending steals on junk");
	check(smmHWantedWithTape("", kSmmHWords, "", false) == ""
		&& smmHWantedWithTape("TA", kSmmHWords, "", false) == "",
		"disabling TAPE mode suppresses post-unlock stealing");
	check(smmHStealMacroFor(true, $monster[giant sandworm], smmHWantedWithTape("T", kSmmHWords, "", true), "") == stealExpected,
		"equipped Heartstone steals middle letter A of giant sandworm for TAPE");
	// Heartstone: BOOM gating (unlocked/locked, limit 5, codpiece exclusion, macro ref)
	check(smmHBoomRemaining(false, 0, 1) == 0,
		"locked Heartstone: BOOM reports 0 remaining");
	check(smmHBoomRemaining(true, 0, 0) == 0,
		"Heartstone held in Eternity Codpiece (wearable 0) cannot use BOOM");
	check(smmHBoomRemaining(true, 0, 1) == 5 && smmHBoomRemaining(true, 4, 1) == 1 && smmHBoomRemaining(true, 5, 1) == 0 && smmHBoomRemaining(true, 7, 1) == 0,
		"Heartstone: BOOM enforces the 5/day limit");
	check(smmHSkillMacroRef(to_skill(7586)) == "7586" && smmHSkillMacroRef($skill[Shattering Punch]) == "Shattering Punch",
		"smmHSkillMacroRef uses numeric ID for Heartstone skills and name for standard skills");
	PrioritySkillRecord boomRec = smmHeartstoneBoomRecord(true, 2, 1, false, false, true);
	check(boomRec.theSkill == to_skill(7586) && boomRec.theItem == $item[Heartstone] && boomRec.usesAvailable == 3 && boomRec.isAvailableNow,
		"smmHeartstoneBoomRecord exposes remaining BOOM kills when unlocked and dressable");
	check(!smmHeartstoneBoomRecord(true, 2, 0, false, false, true).isAvailableNow
		&& !smmHeartstoneBoomRecord(true, 2, 1, false, true, true).isAvailableNow
		&& smmHeartstoneBoomRecord(true, 2, 1, true, true, false).isAvailableNow
		&& !smmHeartstoneBoomRecord(false, 0, 1, true, false, true).isAvailableNow,
		"smmHeartstoneBoomRecord respects codpiece exclusion, in-combat worn check, and unlock state");
	check(smmConsultGuaranteedKill($monster[fluffy bunny], to_skill(7586)) && !smmConsultGuaranteedKill($monster[Naughty Sorceress], to_skill(7586)),
		"smmConsultGuaranteedKill recognizes Heartstone: BOOM on normal monsters only");
	// #766: BOOM costs its turn, so it is a certain kill but never a free one.
	boolean boomFree = false; boolean boomCertain = false; int freeSources = 0;
	foreach i, psr in smmFreeKillSkillData() { freeSources += 1; if (psr.theSkill == to_skill(7586)) boomFree = true; }
	foreach i, psr in smmInstaKillSkillData() if (psr.theSkill == to_skill(7586)) boomCertain = true;
	check(!boomFree && boomCertain && count(smmInstaKillSkillData()) == freeSources + 1,
		"the insta-kill table is the free kills plus Heartstone: BOOM");
	check(smmChooseInstaKillSkill().theSkill != to_skill(7586), "a caller that wants a free kill is never handed Heartstone: BOOM");
	string consultSrc = file_to_buffer("scripts/smmConsult.ash").to_string();
	foreach i, fn in string [int] { 0: "int smmInstaKillsAvailable()", 1: "PrioritySkillRecord smmChooseInstaKillSkill()" } {
		int at = consultSrc.index_of(fn);
		check(at > 0 && consultSrc.substring(at, consultSrc.index_of("\n}", at)).contains_text("smmFreeKillSkillData()"), fn + " reads the free kills only");
	}

	// Reset test properties modified by the reconciliation and D3 scenarios.
	smmDSet("smm.daily.completionTurns", "");
	smmDSet(kSmmCTurnsKey, "");
	smmDSet(kSmmCLocketTurnsKey, "");
	smmDSet(kSmmCHeartTurnsKey, "");
	smmDSet(kSmmCFurnitureTurnsKey, "");
	smmDSet(kSmmCActiveKey, "");
	smmDSet(kSmmCDailyBudgetKey, "");
	smmDSet(kSmmCUnlockValueKey, "");
	smmDSet(kSmmCLocketValueKey, "");
	smmDSet(kSmmCBudgetSpentKey, "");
	smmDSet("smm.museum.placePrice", "");
	smmDSet("smm.museum.placePriceEstimate", "");

	if (failures == 0) print("PASS smmCompletionTest: " + checks + " checks", "green");
	else print("FAIL smmCompletionTest: " + failures + " of " + checks + " checks failed", "red");
}
