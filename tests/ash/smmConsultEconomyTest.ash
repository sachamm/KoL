import <smmConsult.ash>
int checks;
int failures;
void check(boolean ok,string why) {
	checks+=1;
	if (!ok) { failures+=1; print("FAIL: "+why); }
}
void main() {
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
	if (failures==0) print("PASS smmConsultEconomyTest: "+checks+" checks");
	else print("FAILED smmConsultEconomyTest: "+failures+" of "+checks);
}
