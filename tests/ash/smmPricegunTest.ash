import <smmPricegun.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void newRuntime() { clear(smmPGResponses); smmPGFileLoaded=false; smmPGUnsaved=0; smmPGFailuresInARow=0; }
void main() {
	smmPGFixtureMode=true;
	smmPGFileOverride="smm-pricegun-test.txt";
	smmPGDateOverride="20261210";
	string [int] empty;
	map_to_file(empty,smmPGFileOverride);
	item tooth=$item[seal tooth];
	item soda=$item[Knob Goblin seltzer];
	item lily=$item[carbonated water lily];
	smmPGFixture[tooth]="{\"itemId\":"+tooth.to_int()+",\"value\":{\"__decimal__\":\"12.5\"},\"sales\":[{}],\"history\":[{}]}";
	smmPGFixture[soda]="<html>Service unavailable</html>";
	smmPGFixture[lily]="{\"itemId\":"+lily.to_int()+",\"value\":5}";
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==1,"the first lookup asks Pricegun");
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==1,"a second lookup in the same runtime sends nothing");
	check(smmPricegunResponse(soda)=="" && smmPGRequests==2,"an answer that does not name the item is no answer");
	check(smmPricegunResponse(soda)=="" && smmPGRequests==2,"no answer is remembered too");
	check(smmPricegunResponse($item[none])=="" && smmPGRequests==2,"no item sends nothing");
	smmPricegunFlush();
	// Another runtime (the garbo bridge, the diet) saves an answer of its own.
	newRuntime();
	check(smmPricegunResponse(lily)==smmPGFixture[lily] && smmPGRequests==3,"a new runtime asks only for what nobody asked today");
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPricegunResponse(soda)=="" && smmPGRequests==3,"it reuses today's saved answers and failures");
	smmPricegunFlush();
	newRuntime();
	smmPricegunResponse(tooth); smmPricegunResponse(lily);
	check(smmPGRequests==3,"answers saved by two runtimes are both kept");
	// A file from an earlier day is ignored and then replaced.
	newRuntime(); smmPGDateOverride="20261211";
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==4,"a new KoL day asks again");
	smmPricegunFlush();
	string [int] saved; file_to_map(smmPGFileOverride,saved);
	check(saved[0]=="20261211" && count(saved)==2,"the file holds only the current day");
	// Three failures in a row stop the runtime asking.
	newRuntime(); smmPGDateOverride="20261212";
	foreach it in $items[Knob Goblin seltzer, Cloaca-Cola, Dyspepsi-Cola, Mountain Stream soda] smmPricegunResponse(it);
	check(smmPGRequests==7,"after three failures in a row the site is not asked again");
	map_to_file(empty,smmPGFileOverride);
	if (failures==0) print("PASS smmPricegunTest: "+checks+" checks");
	else print("FAILED smmPricegunTest: "+failures+" of "+checks);
}
