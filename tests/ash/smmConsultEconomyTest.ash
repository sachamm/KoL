import <smmConsult.ash>
int checks;
int failures;
void check(boolean ok,string why) {
	checks+=1;
	if (!ok) { failures+=1; print("FAIL: "+why); }
}
void main() {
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
	if (failures==0) print("PASS smmConsultEconomyTest: "+checks+" checks");
	else print("FAILED smmConsultEconomyTest: "+failures+" of "+checks);
}
