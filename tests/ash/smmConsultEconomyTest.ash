import <smmConsult.ash>
int checks;
int failures;
void check(boolean ok,string why) {
	checks+=1;
	if (!ok) { failures+=1; print("FAIL: "+why); }
}
void main() {
	monster loopFoe=$monster[fluffy bunny];
	string aborts=setupAborts(loopFoe);
	check(aborts.contains_text("abort missed ") && aborts.contains_text("abort pastround ") && aborts.contains_text("abort hppercentbelow "),"the loop fixture has active miss, round and health guards");
	foreach i,label in $strings[BS, RAK, IaB] {
		string loop=smmConsultLoopMacro(loopFoe,label,3,"attack");
		check(loop=="mark "+label+";if !times 3;"+aborts+"attack;goto "+label+";endif;",label+" repeats every configured abort after its jump target and before its action");
		check(smmConsultLoopMacro(loopFoe,label,0,"attack").starts_with("mark "+label+";if !times 0;"),label+" preserves the no-action exit when no rounds remain");
	}
 check(real_monster_hp("<script>var monsterstats = {\"hp\":\"1,234\",\"def\":\"50\",\"off\":\"60\"};</script>")==1234,"the fight page's monster stats give the real HP");
 check(real_monster_hp("<p>HP: 77, Atk: 10, Def: 5, Type: beast</p>")==77,"the stat block gives the real HP when the script block is missing");
 check(real_monster_hp("no stats here")==77,"a page without stats keeps the last real HP");
 check(smmConsultPageMonsterHP("no stats here")==-1 && smmConsultPageMonsterHP("<p>HP: 12, Atk: 1, Def: 1, Type: beast</p>")==12,"damage parsing reads only what the page says, -1 when it says nothing");
 check(smmConsultPageMonsterHP("<script>var monsterstats = {\"hp\":\"0\",\"def\":\"5\",\"off\":\"6\"};</script>")==0,"a page that shows 0 HP says 0, not nothing");
 check(smmConsultRealHP(-1,0,50)==0 && smmConsultRealHP(-1,-1,50)==50 && smmConsultRealHP(7,0,50)==7,"a 0 HP reading is kept as the last real HP; only no reading at all falls back to KoLmafia's figure");
 // #766: a skill KoL offers once a fight stopped the kill loop on its second round (2026-12-28).
 foreach sk in $skills[Summon Cauldron of Bats, Launch spikolodon spikes, McHugeLarge Avalanche] {
	ActionRecord once; once.skillToUse=sk;
	foreach i,action in string [int] {0:macroForAction(once),1:"skill "+sk.to_int(),2:"skill "+sk.to_lower_case()+";attack"} {
		string sent=smmConsultLoopMacro(loopFoe,"BS",19,action);
		check(!sent.contains_text("goto ") && !sent.contains_text("mark ") && !sent.contains_text("repeat")
			&& sent==aborts+"if hasskill "+sk.to_int()+";"+action+";endif;",sk+" is sent once behind the abort lines, never looped: "+sent);
	}
	check(smmConsultLoopMacro(loopFoe,"ESC",0,macroForAction(once),false)=="",sk+" is not sent with no rounds left");
	check(count(expectedDamageDoneAfterBuffs(sk))==0,sk+" has no damage model, so no plan can count on repeated casts");
 }
 ActionRecord geyser; geyser.skillToUse=$skill[Saucegeyser];
 check(smmConsultLoopMacro(loopFoe,"BS",19,macroForAction(geyser)).contains_text(";goto BS;"),"an ordinary spell still loops");
 // #773: the skill's name is matched as text, never as a pattern.
 check(smmConsultCasts("skill Foo (bar);","Foo (bar)",99999) && smmConsultCasts("attack; SKILL foo (BAR)","Foo (bar)",99999) && !smmConsultCasts("skill Foo bar;","Foo (bar)",99999),"brackets in a skill name match only themselves");
 check(smmConsultCasts("skill A.B+;","A.B+",99999) && !smmConsultCasts("skill AxB;","A.B+",99999) && !smmConsultCasts("skill A.BB;","A.B+",99999),"a dot and a plus in a skill name match only themselves");
 check(smmConsultCasts("skill One|Two;","One|Two",99999) && !smmConsultCasts("skill One;","One|Two",99999) && !smmConsultCasts("skill Two;","One|Two",99999),"a bar in a skill name does not split it");
 check(smmConsultCasts("skill A\\E.B;","A\\E.B",99999) && !smmConsultCasts("skill A\\ExB;","A\\E.B",99999),"a name that holds the quote's own end mark stays quoted");
 check(smmConsultCasts("skill 99999;","Foo (bar)",99999) && !smmConsultCasts("skill 999991;","Foo (bar)",99999) && !smmConsultCasts("skill Foo (bar) two;","Foo (bar)",99999),"the number still matches, and only a whole name or number does");
 check(smmConsultOnceSkillIn("skill Saucegeyser;")==$skill[none] && smmConsultOnceSkillIn("attack;")==$skill[none],"only the once-a-fight skills are held out of loops");
 string consultSrc=file_to_buffer("scripts/smmConsult.ash").to_string();
 int attackAt=consultSrc.index_of("ActionRecord defaultAttack(monster foe, int monsterHP)");
 int attackEnd=consultSrc.index_of("boolean smmConsultDamageSufficient(",attackAt);
 check(attackAt>0 && attackEnd>attackAt && !consultSrc.substring(attackAt,attackEnd).contains_text("$skill[Summon Cauldron of Bats]")
	&& !consultSrc.substring(attackAt,attackEnd).contains_text("$skill[Launch spikolodon spikes]"),"the repeated default attack never picks a once-a-fight skill");
 SmmRPResource [string] batResources;
 batResources["bat.cauldron"]=new SmmRPResource("bats",2,true,"");
 batResources["mp.current"]=new SmmRPResource("MP",100,true,"");
 SmmRPReservation [int] batHolds; batHolds[0]=new SmmRPReservation("bat.cauldron","another.task",1);
 check(smmConsultSpellBudget($skill[Summon Cauldron of Bats],1,100,"consult.test",batResources,batHolds) && !smmConsultSpellBudget($skill[Summon Cauldron of Bats],2,100,"consult.test",batResources,batHolds),"a Cauldron cast obeys another task's native charge hold");
 SmmRPResource [string] resources;
 int castCost=mp_cost($skill[Saucestorm]);
 resources["mp.current"]=new SmmRPResource("MP",castCost*3,true,"");
 SmmRPReservation [int] holds; holds[0]=new SmmRPReservation("mp.current","another.task",castCost);
 check(smmConsultSpellBudget($skill[Saucestorm],2,castCost*3,"consult.test",resources,holds),"the complete two-cast forecast fits alongside another owner's reserve");
 check(!smmConsultSpellBudget($skill[Saucestorm],3,castCost*3,"consult.test",resources,holds),"one affordable cast does not authorize a three-cast kill through a hold");
 check(!smmConsultSpellBudget($skill[Saucestorm],2,castCost,"consult.test",resources,holds),"physical MP still bounds a forecast when no new buying is allowed");
 check(!smmConsultSpellBudget($skill[Saucestorm],1000000,2000000000,"consult.test",resources,holds),"unbounded or overflow-sized kill forecasts refuse");
 check(parseDamagePerAction("no combat stat blocks",100)==0,"missing stat records produce unknown damage without dividing by zero");
	check(smmConsultDamageSufficient(100,1,1,10000),"a final-round lethal blow needs no retaliation budget");
	check(!smmConsultDamageSufficient(100,0,1,0),"even a lethal blow needs one available combat round");
	check(!smmConsultDamageSufficient(100,1,2,0),"a safe two-round kill cannot fit one remaining round");
	check(smmConsultDamageSufficient(101,2,2,50) && !smmConsultDamageSufficient(100,2,2,50),"a multi-round kill must preserve more than half the current HP");
	check(!smmConsultDamageSufficient(1000000000,100,100,1000000000),"observed incoming damage cannot overflow into a sufficient forecast");
	check(!smmConsultDamageSufficient(100,1000000,1000000,0) && !smmConsultDamageSufficient(0,1,1,0),"stalemates and invalid HP do not establish sufficient damage");
	check(smmWeaponHitStat($item[Fourth of May Cosplay Saber],$stat[muscle],10,100,20)==$stat[mysticality],"a saber follows the highest buffed stat even when the class normally attacks with Muscle");
	check(smmWeaponHitStat($item[replica Fourth of May Cosplay Saber],$stat[muscle],10,100,20)==$stat[mysticality],"the replica saber has the same Mysticality behavior");
	check(smmWeaponHitStat($item[Fourth of May Cosplay Saber],$stat[muscle],10,20,100)==$stat[moxie],"a Moxie-buffed saber does not use the class prime stat");
	check(smmWeaponHitStat($item[Fourth of May Cosplay Saber],$stat[moxie],100,20,10)==$stat[muscle],"Muscle remains correct when it is actually highest");
	check(smmWeaponHitStat($item[Fourth of May Cosplay Saber],$stat[muscle],100,100,100)==$stat[moxie],"ties follow the native Moxie-first order");
	check(smmWeaponHitStat($item[Fourth of May Cosplay Saber],$stat[muscle],100,100,10)==$stat[mysticality],"the native Mysticality/Muscle tie is preserved");
	check(smmWeaponHitStat($item[seal-clubbing club],$stat[muscle],10,100,20)==$stat[muscle],"ordinary melee weapons do not inherit saber scaling");
	check(smmWeaponHitStat($item[seal-clubbing club],$stat[moxie],10,100,20)==$stat[moxie],"native alternate hit-stat rules remain available to other weapons");
	ActionRecord kill=new ActionRecord(false,false,$skill[Chest X-Ray]);
	check(expectedRoundsToKill($monster[fluffy bunny],1000000,kill)==1,"a modeled instant kill needs one round regardless of monster HP");
	check(smmConsultGuaranteedKill($monster[fluffy bunny],$skill[Gingerbread Mob Hit]),"instant kills come from the common source table");
	check(!smmConsultGuaranteedKill($monster[Naughty Sorceress],$skill[Free-for-All]),"bosses are not assumed instant-killable");
	check(!smmConsultGuaranteedKill($monster[angry ghost],$skill[Chest X-Ray]),"known non-boss kill immunity is respected");
	check(!smmConsultGuaranteedKill($monster[fluffy bunny],$skill[Darts: Aim for the Bullseye]),"a fallible bullseye is not a guaranteed one-round kill");
	check(!smmConsultGuaranteedKill($monster[fluffy bunny],$skill[Saucegeyser]),"ordinary damage spells keep their damage-based estimate");
	check(!smmPickpocketDropUseful(100,"",0,0),"a guaranteed steal and guaranteed drop give no extra copy");
	check(smmPickpocketDropUseful(100,"p",0,0),"a pickpocket-only item is still worth stealing");
	check(smmPickpocketDropUseful(100,"",-10,0),"negative item drop preserves a useful steal");
	check(smmPickpocketDropUseful(100,"",0,-10),"a fallible steal still gives another chance");
	check(smmPickpocketDropUseful(10,"",900,0),"capped combat drops alone do not cap pickpocket");
	check(!smmPickpocketDropUseful(10,"",900,900),"both chances must be capped to skip");
	check(smmPickpocketDropUseful(0,"",0,0),"unknown rates retain the attempt");
	check(smmPickpocketDropUseful(0,"0",0,0),"unknown type-zero drops retain the attempt");
	check(!smmPickpocketDropUseful(100,"n",0,0),"non-pickpocketable drops do not cause a steal");
	skill [string] targets;
	check(smmDartBuffMacro(true,true,targets,3)=="","a foe with no dartboard receives no invented body-part skills");
	targets["Butt"]=to_skill(7514);
	targets["torso"]=to_skill(7517);
	targets["head"]=to_skill(7513);
	string darts=smmDartBuffMacro(true,true,targets,3);
	check(darts.contains_text("skill 7514;") && darts.contains_text("skill 7517;") && !darts.contains_text("skill 7513;"),"the current dartboard resolves wanted parts to their actual skill IDs");
	check(!smmDartBuffMacro(true,false,targets,3).contains_text("skill 7517;"),"item farming does not spend a dart for Meat");
	check(smmDartBuffMacro(true,true,targets,1)=="","the final dart is reserved");
	remove targets["Butt"];
	check(smmDartBuffMacro(true,false,targets,3)=="","an absent butt is never targeted");
	check(expectedRoundsToKill($monster[fluffy bunny],100,0)==1000000,"no observed damage cannot be treated as one damage per round");
	check(expectedRoundsToKill($monster[fluffy bunny],100,-1)==1000000,"healing the foe is not damage progress");
	check(expectedRoundsToKill($monster[fluffy bunny],0,0)==0,"a defeated foe needs no more actions");
	check(expectedRoundsToKill($monster[fluffy bunny],100,100)==1,"an exact lethal hit is one round");
	check(expectedRoundsToKill($monster[fluffy bunny],101,100)==2,"a barely surviving foe needs another round");
	check(!willKillBeforeTimeout($monster[fluffy bunny],100,0),"a non-damaging action cannot pass the timeout gate");
	check(smmConsultSurvives(1,1,10000),"a lethal first blow does not require surviving another retaliation");
	check(!smmConsultSurvives(100,2,100),"a nonlethal first hit followed by fatal retaliation cannot be survived");
	check(smmConsultSurvives(101,2,100),"surviving the only retaliation with one HP is sufficient");
	check(smmConsultSurvives(1,20,0),"a foe that deals zero damage does not cause division by zero");
	check(!smmConsultSurvives(100,1000000,0),"a non-damaging stalemate is not a demonstrated kill");
	check(!smmConsultSurvives(0,1,0) && !smmConsultSurvives(100,1,-1),"invalid health or incoming damage cannot establish safety");
	check(!smmConsultSurvives(1000000000,100,1000000000),"large incoming damage cannot overflow into a safe forecast");
	check(smmToddlerXPWorthwhile(1,625,50,50,0,100),"a charged XP shirt and high-XP fight can spend exactly the surplus MP");
	check(!smmToddlerXPWorthwhile(0,1000,100,50,0,100),"a discharged shirt cannot justify the daily XP cast");
	check(!smmToddlerXPWorthwhile(1,624,100,50,0,100),"small fights preserve the daily XP cast");
	check(!smmToddlerXPWorthwhile(1,1000,49,50,0,100),"the optional XP cast cannot consume reserved combat MP");
	check(!smmToddlerXPWorthwhile(1,1000,100,50,50,100),"an unsafe extra round preserves the daily cast");
	check(smmToddlerXPMacro($monster[fluffy bunny],1000,"")=="","unlearned Army of Toddlers never emits a combat action");
	check(!smmToddlerSuppressedByPendingForce(false,false),"Army of Toddlers is not suppressed when no forced noncombat is pending");
	check(smmToddlerSuppressedByPendingForce(true,false),"pending spikolodon spikes suppress Army of Toddlers so it cannot kill the foe before launching");
	check(smmToddlerSuppressedByPendingForce(false,true),"pending McHugeLarge Avalanche suppresses Army of Toddlers so it cannot kill the foe before launching");
	// One forced noncombat a fight, never a spent one (#636)
	string spikesMacro="if hasskill Launch spikolodon spikes;skill Launch spikolodon spikes;endif;";
	string avalancheMacro="if hasskill McHugeLarge Avalanche;skill McHugeLarge Avalanche;endif;";
	check(smmSpikesCanArm(4,false) && !smmSpikesCanArm(5,false) && !smmSpikesCanArm(0,true),"spikes are armed only when one is left and no Avalanche is armed");
	check(smmForceCastMacro(true,4,false,false)==spikesMacro,"an armed spike with one left is cast");
	check(smmForceCastMacro(true,5,false,false)=="","a spent spike is never put in the macro");
	check(smmForceCastMacro(false,0,true,true)==avalancheMacro,"an armed Avalanche with the ski on is cast");
	check(smmForceCastMacro(true,5,true,true)==avalancheMacro,"spent spikes cannot block an armed Avalanche (2026-12-24)");
	check(smmForceCastMacro(true,0,true,true)==avalancheMacro,"a fight casts one force at most, the armed Avalanche first");
	check(smmForceCastMacro(true,0,true,false)=="" && smmForceCastMacro(false,0,false,true)=="","no cast without the ski, or with nothing armed");
	check(!canStagger($monster[Naughty Sorceress]),"a boss is never planned around a stagger");
	check(canStagger($monster[fluffy bunny]),"an ordinary monster at no added ML can be staggered");
	// Everfull Dart Holster Bullseye guard & macro ordering (#271)
	check(smmConsultMayBullseye($monster[fluffy bunny],true,0,"",false,false,false),"Bullseye is allowed on an ordinary paid fight with holster equipped and no ELR");
	check(!smmConsultMayBullseye($monster[fluffy bunny],false,0,"",false,false,false),"Bullseye requires the Everfull Dart Holster to be equipped");
	check(!smmConsultMayBullseye($monster[fluffy bunny],true,1,"",false,false,false),"Bullseye is skipped while Everything Looks Red is active");
	check(!smmConsultMayBullseye($monster[none],true,0,"",false,false,false),"Bullseye is skipped for an unknown monster");
	check(!smmConsultMayBullseye($monster[Naughty Sorceress],true,0,"",false,false,false),"Bullseye is skipped for bosses");
	check(!smmConsultMayBullseye($monster[angry ghost],true,0,"",false,false,false),"Bullseye respects non-instakillable monsters");
	check(!smmConsultMayBullseye($monster[fluffy bunny],true,0,"skill Hugs and Kisses!;skill Douse Foe;",false,false,false),"Bullseye is skipped when a caller supplies a pickpocket customScript");
	check(!smmConsultMayBullseye($monster[fluffy bunny],true,0,"skill Feel Nostalgic;",false,false,false),"Bullseye is skipped when a caller supplies a Feel Nostalgic customScript");
	check(!smmConsultMayBullseye($monster[fluffy bunny],true,0,"skill Use the Force;",false,false,false),"Bullseye is skipped when a caller supplies a Saber Force customScript");
	check(smmConsultMayBullseye($monster[fluffy bunny],true,0,"   ",false,false,false),"whitespace-only customScript does not suppress Bullseye");
	check(!smmConsultMayBullseye($monster[fluffy bunny],true,0,"",true,false,false),"Bullseye is skipped when Deliver your Thesis is queued");
	check(!smmConsultMayBullseye($monster[fluffy bunny],true,0,"",false,true,false),"Bullseye is skipped on free fights");
	check(!smmConsultMayBullseye($monster[fluffy bunny],true,0,"",false,false,true),"Bullseye is skipped when Heartstone letter stealing is queued");
	check(smmConsultWantsThesis(0,$familiar[Pocket Professor],625,false),"Deliver your Thesis triggers for Pocket Professor on >= 625 HP monsters");
	check(!smmConsultWantsThesis(1,$familiar[Pocket Professor],1000,false),"broken champagne bottle suppresses Deliver your Thesis");
	check(!smmConsultWantsThesis(0,$familiar[Pocket Professor],624,false),"low-HP monsters do not trigger Deliver your Thesis");
	check(!smmConsultWantsThesis(0,$familiar[Pocket Professor],1000,true),"already-delivered thesis does not re-queue");
	check(!smmConsultWantsThesis(0,$familiar[none],1000,false),"other familiars do not trigger Deliver your Thesis");
	string locketCustom="skill Hugs and Kisses!;skill Douse Foe;";
	string locketTail=smmConsultClosingMacro(locketCustom,false,smmConsultMayBullseye($monster[fluffy bunny],true,0,locketCustom,false,false,false));
	check(locketTail==locketCustom && !locketTail.contains_text("Darts: Aim for the Bullseye"),"customScript fights never queue Bullseye before or after caller actions");
	string thesisTail=smmConsultClosingMacro("",true,smmConsultMayBullseye($monster[fluffy bunny],true,0,"",true,false,false));
	check(thesisTail=="if hasskill 7316;skill 7316;endif;" && !thesisTail.contains_text("Darts: Aim for the Bullseye"),"Deliver your Thesis fights never queue Bullseye");
	string plainTail=smmConsultClosingMacro("",false,smmConsultMayBullseye($monster[fluffy bunny],true,0,"",false,false,false));
	check(plainTail=="skill Darts: Aim for the Bullseye;","ordinary paid fights queue Bullseye at the tail of the preamble");
	string orderedTail=smmConsultClosingMacro("skill Feel Nostalgic;",true,true);
	int idxCustom=index_of(orderedTail,"skill Feel Nostalgic;");
	int idxThesis=index_of(orderedTail,"skill 7316;");
	int idxBullseye=index_of(orderedTail,"skill Darts: Aim for the Bullseye;");
	check(idxCustom>=0 && idxThesis>idxCustom && idxBullseye>idxThesis,"closing macro always orders customScript before Deliver your Thesis before Bullseye");
	// Free-fight exclusions for Bullseye (#271)
	check(!smmConsultIsFreeFight($monster[fluffy bunny],$location[Noob Cave],$monster[none],0,0,0,0,0,0),"an ordinary monster in a normal zone is not a free fight");
	check(smmConsultIsFreeFight($monster[sausage goblin],$location[Noob Cave],$monster[none],3,10,10,3,5,5),"sausage goblin is always a free fight");
	check(smmConsultIsFreeFight($monster[terrible mutant],$location[Noob Cave],$monster[terrible mutant],0,10,10,3,5,5),"first free vote fight is excluded from Bullseye");
	check(smmConsultIsFreeFight($monster[government bureaucrat],$location[Noob Cave],$monster[none],2,10,10,3,5,5),"third free vote fight (_voteFreeFights == 2) is excluded even without _voteMonster set");
	boolean paidVoteFree=smmConsultIsFreeFight($monster[terrible mutant],$location[Noob Cave],$monster[terrible mutant],3,10,10,3,5,5);
	check(!paidVoteFree && smmConsultMayBullseye($monster[terrible mutant],true,0,"",false,paidVoteFree,false),"paid vote fight (_voteFreeFights >= 3) allows Bullseye");
	boolean freeVoteFree=smmConsultIsFreeFight($monster[terrible mutant],$location[Noob Cave],$monster[terrible mutant],2,10,10,3,5,5);
	check(freeVoteFree && !smmConsultMayBullseye($monster[terrible mutant],true,0,"",false,freeVoteFree,false),"free vote fight (_voteFreeFights < 3) blocks Bullseye");
	check(smmConsultIsFreeFight($monster[fluffy bunny],$location[The Neverending Party],$monster[none],3,9,10,3,5,5),"Neverending Party free turns (< 10) are excluded");
	check(!smmConsultIsFreeFight($monster[fluffy bunny],$location[The Neverending Party],$monster[none],3,10,10,3,5,5),"Neverending Party paid turns (>= 10) allow Bullseye");
	check(smmConsultIsFreeFight($monster[Eldritch Tentacle],$location[Noob Cave],$monster[none],3,10,10,3,5,5),"Eldritch Tentacle is excluded as a free fight");
	foreach m in $monsters[void guy, void slab, void spider]
		check(smmConsultIsFreeFight(m,$location[Noob Cave],$monster[none],3,10,10,3,5,5),"void monster "+m+" is excluded as a free fight");
	foreach m in $monsters[flaming leaflet, flaming monstera, leaviathan]
		check(smmConsultIsFreeFight(m,$location[Noob Cave],$monster[none],3,10,10,3,5,5),"burning-leaf monster "+m+" is excluded as a free fight");
	check(smmConsultIsFreeFight($monster[fluffy bunny],$location[The X-32-F Combat Training Snowman],$monster[none],3,10,9,3,5,5),"Snojo free turns (< 10) are excluded");
	check(!smmConsultIsFreeFight($monster[fluffy bunny],$location[The X-32-F Combat Training Snowman],$monster[none],3,10,10,3,5,5),"Snojo paid turns (>= 10) allow Bullseye");
	check(smmConsultIsFreeFight($monster[fluffy bunny],$location[An Unusually Quiet Barroom Brawl],$monster[none],3,10,10,2,5,5),"Speakeasy free fights (< 3) are excluded");
	check(!smmConsultIsFreeFight($monster[fluffy bunny],$location[An Unusually Quiet Barroom Brawl],$monster[none],3,10,10,3,5,5),"Speakeasy paid fights (>= 3) allow Bullseye");
	check(smmConsultIsFreeFight($monster[Witchess Pawn],$location[Noob Cave],$monster[none],3,10,10,3,4,5),"Witchess free fights (< 5) are excluded");
	check(!smmConsultIsFreeFight($monster[Witchess Pawn],$location[Noob Cave],$monster[none],3,10,10,3,5,5),"Witchess paid fights (>= 5) allow Bullseye");
	check(smmConsultIsFreeFight($monster[fluffy bunny],$location[The Deep Machine Tunnels],$monster[none],3,10,10,3,5,4),"Deep Machine Tunnels free turns (< 5) are excluded");
	check(!smmConsultIsFreeFight($monster[fluffy bunny],$location[The Deep Machine Tunnels],$monster[none],3,10,10,3,5,5),"Deep Machine Tunnels paid turns (>= 5) allow Bullseye");
	check(smmConsultIsFreeFight($monster[fluffy bunny],$location[The Tunnel of L.O.V.E.],$monster[none],3,10,10,3,5,5),"Tunnel of L.O.V.E. fights are excluded");
	check(smmConsultIsFreeFight($monster[God Lobster],$location[Noob Cave],$monster[none],3,10,10,3,5,5),"God Lobster is excluded");
	check(smmConsultIsFreeFight($monster[%monster%],$location[Noob Cave],$monster[none],3,10,10,3,5,5),"glitch season reward fight is excluded");
	check(smmConsultIsFreeFight($monster[piranha plant],$location[Your Mushroom Garden],$monster[none],3,10,10,3,5,5),"piranha plant is excluded");
	// #444: a fight the first loop does not finish is finished, not abandoned
	check(smmConsultAttackRounds(24)==19 && smmConsultAttackRounds(5)==0 && smmConsultAttackRounds(-3)==0,"the first kill loop holds five rounds back for a finisher");
	check(smmConsultLoopStop("<p>Macro Aborted (\"missed 8\")<div>")=="missed","the 2026-12-20 Daily Dungeon stop is recognised as a miss abort");
	check(smmConsultLoopStop("Macro Aborted (&quot;abort missed 5&quot;)")=="missed","an entity-quoted miss abort is still a miss abort");
	check(smmConsultLoopStop("Macro Aborted (\"hppercentbelow 20\")")=="stop","an HP abort line still stops the fight for a person");
	check(smmConsultLoopStop("Macro Aborted (\"abort pastround 25\")")=="stop","the round cap still stops the fight");
	check(smmConsultLoopStop("Macro Aborted (\"mppercentbelow 50&&mpbelow 26\")")=="stop","an MP abort line still stops the fight");
	check(smmConsultLoopStop("Macro Aborted:  69 instructions (nice.) executed without any actions being taken.")=="stop","a runaway macro still stops the fight");
	check(smmConsultLoopStop("Could not match item(s) for use")=="stop","a missing item is KoLmafia's macro error too");
	check(smmConsultLoopStop("You hit it for 12 damage.")=="","a loop that used up its repeats is no abort");
	check(smmConsultFinishPlan(5,true,true)=="spell" && smmConsultFinishPlan(5,true,false)=="spell","an affordable spell finishes a missing or slow fight");
	check(smmConsultFinishPlan(5,false,false)=="continue","an action that was landing keeps the rounds held back when no spell fits");
	check(smmConsultFinishPlan(5,false,true)=="abort","an action that keeps missing with no spell still stops for a person");
	check(smmConsultFinishPlan(0,true,false)=="abort","no rounds left means no finisher");
	string noMiss=setupAborts(loopFoe,false);
	check(!noMiss.contains_text("abort missed") && noMiss.contains_text("abort pastround ") && noMiss.contains_text("abort hppercentbelow "),"the spell loop drops only the miss line, which has already fired");
	AbortRecord hpOnly; hpOnly.hpbelow=40;
	check(smmConsultHpAbortLines(hpOnly,1000,2)=="abort hppercentbelow 50&&hpbelow 40;","an hpbelow-only abort rule is preserved");
	AbortRecord pctRule; pctRule.hppercentbelow=20; pctRule.hpbelow=20;
	check(smmConsultHpAbortLines(pctRule,100000,2)=="abort hppercentbelow 20&&hpbelow 4;","a percentage abort on a huge HP pool is capped by expected damage");
	check(smmConsultHpAbortLines(pctRule,200,150)=="abort hppercentbelow 20&&hpbelow 40;","a percentage abort on a small HP pool keeps its class percentage");
	AbortRecord zeroRule;
	check(smmConsultHpAbortLines(zeroRule,100000,2)=="","a zeroed HP abort record emits no HP abort");
	check(smmConsultLoopMacro(loopFoe,"ESC",4,"skill Saucestorm;",false)=="mark ESC;if !times 4;"+noMiss+"skill Saucestorm;;goto ESC;endif;","the finisher loop checks every remaining abort line before each cast");
	// #445: an item the executor's Museum guard would refuse never reaches it
	check(smmConsultThrowMacro("abort missed 2;",$item[New Age hurting crystal],0)=="","no allowed throws emit no throws");
	check(smmConsultThrowMacro("A;",$item[New Age hurting crystal],2)=="A;use New Age hurting crystal, New Age hurting crystal;A;use New Age hurting crystal, New Age hurting crystal;","each bounded throw checks the abort lines first");
	check(smmConsultThrowTimes(11,40,22)==11 && smmConsultThrowTimes(11,40,3)==1 && smmConsultThrowTimes(11,40,1)==0 && smmConsultThrowTimes(11,3,22)==1,"throws stay within the cap, the copies in hand and the guard's allowance");
	check(smmConsultMuseumAllowedUses($item[seal tooth],0,false)==0,"no wanted uses asks nothing");
	item [int] cmd=smmConsultCommandItems("use "+$item[seal tooth].to_int()+", "+$item[blue rocket].to_int());
	check(count(cmd)==2 && cmd[0]==$item[seal tooth] && cmd[1]==$item[blue rocket],"a numeric funkslinging pair reads as both items");
	check(count(smmConsultCommandItems("use Arr, M80"))==1,"a comma inside an item name is one item, as the guard reads it");
	check(count(smmConsultCommandItems("skill Saucestorm"))==0,"a skill uses no item");
	int [item] allow; allow[$item[seal tooth]]=1;
	check(smmConsultTrimItemUses("use "+$item[seal tooth].to_int()+", "+$item[blue rocket].to_int()+";skill Saucestorm;",allow)=="use "+$item[seal tooth].to_int()+";skill Saucestorm;","a pair that loses one item throws the other alone and keeps the rest");
	check(smmConsultTrimItemUses("use seal tooth;use seal tooth;",allow)=="use seal tooth;","only the allowed number of uses is kept, in their own words");
	check(smmConsultTrimItemUses("skill Saucestorm;",allow)=="skill Saucestorm;","a macro with no items is returned unchanged");
	// Logged out nothing is owned, so the guard refuses every item.
	check(!smmConsultMuseumAllows("use seal tooth;") && smmConsultMuseumAllows("skill Saucestorm;"),"the consult asks the executor's own guard");
	string safe=smmConsultMuseumSafe("abort pastround 25;use seal tooth;use rock band flyers, beehive;skill Sing Along;","skill Feel Nostalgic;");
	check(safe=="abort pastround 25;skill Sing Along;","refused optional throws are left out and everything else kept");
	check(smmConsultMuseumSafe("skill Sing Along;","use seal tooth;")=="skill Sing Along;","the caller's own script is never edited");
	check(!smmConsultItemActionAllowed(new ActionRecord(false,false,$skill[none],$item[seal tooth])),"a repeated seal tooth that is not in hand is not chosen");
	check(!smmConsultItemActionAllowed(new ActionRecord(false,false,$skill[none],$item[Arr, M80],$item[Arr, M80])),"a repeated Arr, M80 pair needs two copies the guard allows");
	// pre-review fixes
	ActionRecord storm=new ActionRecord(false,false,$skill[Saucestorm]);
	check(smmConsultFinishExcluded(storm,false)==$skill[none],"a spell the first loop never cast is not excluded from the finisher");
	check(smmConsultFinishExcluded(storm,true)==$skill[Saucestorm],"a spell that already failed to finish is excluded");
	check(smmConsultSoftStop("missed",true) && smmConsultSoftStop("",false),"a miss abort or a loop out of repeats is finished another way");
	check(!smmConsultSoftStop("",true) && !smmConsultSoftStop("stop",true),"any other abort still stops for a person");
	check(smmConsultLoopStop("macro aborted (\"missed 3\")")=="missed","the miss abort is matched whatever its case");
	string [int] cmds={"abort missed 2","use seal tooth","abort missed 2","abort hppercentbelow 20","abort missed 2","skill Saucestorm","abort missed 2"};
	remove cmds[1];
	check(smmConsultDropRepeatedAborts(cmds)=="abort missed 2;abort hppercentbelow 20;skill Saucestorm;abort missed 2;","abort lines left by removed throws are not repeated before the next action");
	check(smmConsultWithoutItems("abort pastround 25;use seal tooth;use 2, 2;skill Sing Along;")=="abort pastround 25;skill Sing Along;","the fallback drops every command the guard's own parser sees using an item");
	check(smmConsultMuseumSafe("use seal tooth;skill Sing Along;","use blue rocket;")=="use seal tooth;skill Sing Along;","a caller script the guard refuses on its own gets our macro unchanged, so the guard stops the fight as before");
	check(!smmConsultSpellUseful($monster[drippy tree],$skill[Saucestorm]) && !smmConsultSpellUseful($monster[drippy reveler],$skill[Weapon of the Pastalord]),"the finisher never casts at a drippy monster, which takes only weapon attacks");
	check(!smmConsultSpellUseful($monster[Spooky hobo],$skill[Saucegeyser]) && smmConsultSpellUseful($monster[Spooky hobo],$skill[Weapon of the Pastalord]),"a spooky hobo gets no sauce spell");
	check(!smmConsultSpellUseful($monster[Normal hobo],$skill[Saucegeyser]) && smmConsultSpellUseful($monster[fluffy bunny],$skill[Saucestorm]),"normal hobos keep their overkill guard; ordinary monsters can take any spell");
	check(smmConsultCheapestSpell($monster[drippy bat],1,$skill[none]).skillToUse==$skill[none],"a drippy monster gets no finishing spell");
	check(smmConsultNeedsRefresh("You hit it for 12 damage.") && !smmConsultNeedsRefresh("<script>var monsterstats = {\"hp\":\"30\",\"def\":\"5\",\"off\":\"6\"};</script>"),"a loop page without monster stats is refreshed before the finisher is chosen");
	if (failures==0) print("PASS smmConsultEconomyTest: "+checks+" checks");
	else print("FAILED smmConsultEconomyTest: "+failures+" of "+checks);
}
