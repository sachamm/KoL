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
	if (failures==0) print("PASS smmPirateRealmTest: "+checks+" checks");
	else print("FAILED smmPirateRealmTest: "+failures+" of "+checks);
}
