import <pr.ash>
int checks;
int failures;
void check(boolean ok,string why) {
	checks+=1;
	if (!ok) { failures+=1; print("FAIL "+why); }
}
void main() {
	string [int] options;
	check(smmPRShipChoice(options,false)==0,"an empty menu never invents a ship");
	options[1]="Rigged Frigate"; options[2]="Intimidating Galleon"; options[3]="Speedy Caravel";
	check(smmPRShipChoice(options,false)==3,"short mode falls back to the fastest offered ordinary ship");
	check(smmPRShipChoice(options,true)==1,"long mode takes a seven-turn ship when the nine-turn ship is locked");
	options[4]="Swift Clipper"; options[5]="Menacing Man o' War";
	check(smmPRShipChoice(options,false)==4,"short mode prefers the four-turn clipper");
	check(smmPRShipChoice(options,true)==5,"long mode prefers the nine-turn Man o' War");
	clear(options); options[9]="<b>Speedy Caravel</b>";
	check(smmPRShipChoice(options,true)==9,"the offered option is selected by its actual label");
	clear(options); options[1]="Leave";
	check(smmPRShipChoice(options,true)==0,"an unrelated menu cannot trigger a ship purchase");
	// #457: the stored island is KoLmafia's location name.
	check($location[The Temple].to_string()=="The Temple","KoLmafia names the temple island The Temple");
	check(smmPRIslandTier("The Temple")==3 && smmPRIslandTier("Temple Island")==0,"the temple is known by the name KoLmafia stores, not Temple Island");
	int islands;
	foreach place in $locations[] {
		if (place.zone!="PirateRealm Island") continue;
		islands+=1;
		check(smmPRIslandTier(place.to_string())>0,"every PirateRealm island KoLmafia knows has a tier: "+place);
	}
	check(islands==17,"KoLmafia lists the 17 PirateRealm islands smmPRIslandTier names, so every listed name is a real island ("+islands+")");
	check(smmPRIslandTier("Skull Island")==1 && smmPRIslandTier("Crab Island")==1,"first islands");
	check(smmPRIslandTier("Trash Island")==2 && smmPRIslandTier("Prison Island")==2,"second islands");
	check(smmPRIslandTier("Red Roger's Fortress")==3 && smmPRIslandTier("Tiki Island")==3,"third islands");
	check(smmPRIslandTier("")==0 && smmPRIslandTier("unknown")==0 && smmPRIslandTier("PirateRealm Island")==0,"no island and unknown names have no tier");
	check(smmPRLegsLeft("",false)==3,"a fresh voyage has three legs");
	check(smmPRLegsLeft("Skull Island",false)==3 && smmPRLegsLeft("Skull Island",true)==2,"a first island in progress has three legs left, a finished one two");
	check(smmPRLegsLeft("Trash Island",false)==2 && smmPRLegsLeft("Cemetery Island",true)==1,"a second island in progress has two legs left, a finished one one");
	check(smmPRLegsLeft("The Temple",false)==1 && smmPRLegsLeft("Red Roger's Fortress",false)==1 && smmPRLegsLeft("Signal Island",false)==1,"a third island is the last leg");
	check(smmPRLegsLeft("The Temple",true)==1,"a restart after the temple was chosen resumes it instead of aborting");
	check(smmPRLegsLeft("Tiki Island",false)==1 && smmPRLegsLeft("Crab Island",false)==3 && smmPRLegsLeft("Prison Island",false)==2,"islands chosen by hand resume by their tier");
	check(smmPRLegsLeft("Temple Island",false)==1 && smmPRLegsLeft("unknown",false)==1,"an unknown island finishes the island in progress");
	check(smmPRVoyageEnded(1380) && smmPRVoyageEnded(1378) && smmPRVoyageEnded(1384),"the temple's and the other third islands' last choices end the voyage");
	check(!smmPRVoyageEnded(0) && !smmPRVoyageEnded(1354) && !smmPRVoyageEnded(1370),"an island choice or a first island's end does not");
	check(smmPRIslandGoal("The Temple")=="item" && smmPRIslandGoal("Temple Island")=="","the temple is dressed for items under its stored name");
	check(smmPRIslandGoal("Trash Island")=="meat" && smmPRIslandGoal("Skull Island")=="" && smmPRIslandGoal("")=="","Trash Island is dressed for Meat and the others keep the default");
	string [3] third;
	third[0]="Red Roger's Fortress"; third[1]="Temple"; third[2]="Signal";
	clear(options); options[1]="Signal Island"; options[2]="The Temple"; options[3]="Decide Later";
	check(smmPRIslandChoice(options,third)==2,"the temple is taken over the Signal Island fallback");
	options[4]="Red Roger's Fortress";
	check(smmPRIslandChoice(options,third)==4,"the first-priority island wins when offered");
	clear(options); options[1]="Tiki Island"; options[2]="Signal Island";
	check(smmPRIslandChoice(options,third)==2,"the fallback island is taken when nothing better is offered");
	clear(options); options[1]="Tiki Island"; options[2]="Storm Island"; options[3]="Decide Later";
	check(smmPRIslandChoice(options,third)==0,"no wanted island offered: no option is invented");
	check(smmPRDecideLaterChoice(options)==3,"and the choice is left by Decide Later");
	clear(options); options[1]="Tiki Island";
	check(smmPRDecideLaterChoice(options)==0,"a menu without Decide Later has no such exit");
	string [3] second;
	second[0]="Trash"; second[1]=""; second[2]="Trash";
	clear(options); options[1]="Cemetery Island"; options[2]="Trash Island";
	check(smmPRIslandChoice(options,second)==2,"an empty second priority matches nothing");
	if (failures==0) print("PASS smmPirateRealmTest: "+checks+" checks");
	else print("FAILED smmPirateRealmTest: "+failures+" of "+checks);
}
