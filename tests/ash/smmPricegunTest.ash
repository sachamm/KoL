import <smmPricegun.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void newRuntime() { clear(smmPGResponses); clear(smmPGFailed); smmPGFileLoaded=false; smmPGLoadedDay=""; smmPGUnsaved=0; smmPGFailuresInARow=0; }
void main() {
	smmPGFixtureMode=true;
	smmPGFileOverride="smm-pricegun-test.txt";
	smmPGDateOverride="20261210";
	set_property(kSmmPGRequestsKey,"0");
	string [int] empty;
	map_to_file(empty,smmPGFileOverride);
	item tooth=$item[seal tooth];
	item soda=$item[Knob Goblin seltzer];
	item lily=$item[carbonated water lily];
	item cola=$item[Cloaca-Cola];
	smmPGFixture[tooth]="{\"itemId\":"+tooth.to_int()+",\"value\":{\"__decimal__\":\"12.5\"},\"sales\":[{}],\"history\":[{}]}";
	smmPGFixture[soda]="<html>Service unavailable</html>";
	smmPGFixture[lily]="{\"itemId\":"+lily.to_int()+",\"value\":5}";
	smmPGFixture[cola]="{\"itemId\":"+tooth.to_int()+",\"value\":5}"; // JSON about another item
	check(smmPGAnswered("{}") && smmPGAnswered(" null") && smmPGAnswered("[]") && !smmPGAnswered("") && !smmPGAnswered("<html>"),"only a JSON reply counts as an answer");
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==1,"the first lookup asks Pricegun");
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==1,"a second lookup in the same runtime sends nothing");
	check(smmPricegunResponse(cola)=="" && smmPGRequests==2,"an answer that does not name the item is no answer");
	check(smmPricegunResponse(soda)=="" && smmPGRequests==3 && smmPGFailuresInARow==1,"an HTML error page is a failure");
	check(smmPricegunResponse(soda)=="" && smmPGRequests==3,"a failed item is not asked again in the same runtime");
	check(smmPricegunResponse($item[none])=="" && smmPGRequests==3,"no item sends nothing");
	smmPricegunFlush();
	string [int] saved; file_to_map(smmPGFileOverride,saved);
	check((saved contains cola.to_int()) && !(saved contains soda.to_int()),"Pricegun's empty answers are saved, failures are not");
	// Another runtime (the garbo bridge, the diet) asks again only for what failed.
	newRuntime();
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPricegunResponse(cola)=="" && smmPGRequests==3,"a new runtime reuses today's saved answers");
	check(smmPricegunResponse(soda)=="" && smmPGRequests==4,"a new runtime retries a failure");
	// Merge before write: an answer another runtime saved after this one read the file survives.
	file_to_map(smmPGFileOverride,saved);
	saved[lily.to_int()]=smmPGFixture[lily];
	map_to_file(saved,smmPGFileOverride);
	smmPGFixture[$item[Dyspepsi-Cola]]="{\"itemId\":"+$item[Dyspepsi-Cola].to_int()+",\"value\":7}";
	smmPricegunResponse($item[Dyspepsi-Cola]);
	smmPricegunFlush();
	newRuntime();
	smmPricegunResponse(lily); smmPricegunResponse($item[Dyspepsi-Cola]);
	check(smmPGRequests==5,"answers saved by two runtimes are both kept");
	// A new KoL day in the same runtime: memory and the old file are dropped.
	smmPGDateOverride="20261211";
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==6,"a new KoL day asks again, even in a running script");
	smmPricegunFlush();
	file_to_map(smmPGFileOverride,saved);
	check(saved[0]=="20261211" && count(saved)==2,"the file holds only the current day");
	// Three failures in a row stop the runtime asking.
	newRuntime(); smmPGDateOverride="20261212";
	foreach it in $items[Knob Goblin seltzer, Mountain Stream soda, fortune cookie, ketchup] smmPricegunResponse(it);
	check(smmPGRequests==9,"after three failures in a row the site is not asked again");
	// The daily request ceiling holds across runtimes.
	newRuntime(); smmPGDateOverride="20261213";
	kSmmPGDailyRequests=smmPGRequests;
	check(smmPricegunResponse(tooth)=="" && smmPGRequests==9,"no request once today's share is spent");
	map_to_file(empty,smmPGFileOverride);
	if (failures==0) print("PASS smmPricegunTest: "+checks+" checks");
	else print("FAILED smmPricegunTest: "+failures+" of "+checks);
}
