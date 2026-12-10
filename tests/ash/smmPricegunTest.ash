import <smmPricegun.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
	smmPGFixtureMode=true;
	smmPGFileOverride="smm-pricegun-test.txt";
	string [item] empty;
	map_to_file(empty,smmPGFileOverride);
	item tooth=$item[seal tooth];
	item soda=$item[Knob Goblin seltzer];
	smmPGFixture[tooth]="{\"itemId\":"+tooth.to_int()+",\"value\":{\"__decimal__\":\"12.5\"},\"sales\":[{}],\"history\":[{}]}";
	smmPGFixture[soda]="<html>Service unavailable</html>";
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==1,"the first lookup asks Pricegun");
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==1,"a second lookup in the same runtime sends nothing");
	check(smmPricegunResponse(soda)=="" && smmPGRequests==2,"an answer that does not name the item is unusable");
	check(smmPricegunResponse($item[none])=="" && smmPGRequests==2,"no item sends nothing");
	// A new runtime (the garbo bridge, the diet) reads today's file instead of asking again.
	clear(smmPGResponses); smmPGFileLoaded=false;
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==2,"another runtime reuses today's saved answer");
	check(smmPricegunResponse(soda)=="" && smmPGRequests==3,"an unusable answer is not saved, so it is asked again");
	map_to_file(empty,smmPGFileOverride);
	if (failures==0) print("PASS smmPricegunTest: "+checks+" checks");
	else print("FAILED smmPricegunTest: "+failures+" of "+checks);
}
