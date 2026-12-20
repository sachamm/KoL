import <smmPricegun.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
// Writes a day file the way another runtime would.
void writeDayFile(string [int] m, string day) { smmPGWriteFile(m,day); }
void newRuntime() { clear(smmPGResponses); clear(smmPGFailed); smmPGFileLoaded=false; smmPGLoadedDay=""; smmPGUnsaved=0; smmPGFailuresInARow=0; smmPGRequestsToday=0; }
void main() {
	smmPGFixtureMode=true;
	smmPGFileOverride="smm-pricegun-test.txt";
	smmPGDateOverride="20261210";
	clear(smmPGTestProps);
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
	writeDayFile(saved,smmPGDateOverride);
	// An answer another runtime saved after this one loaded the file is read, not asked for.
	int asked=smmPGRequests;
	saved[$item[ketchup].to_int()]="{\"itemId\":"+$item[ketchup].to_int()+",\"value\":3}";
	writeDayFile(saved,smmPGDateOverride);
	check(smmPricegunResponse($item[ketchup])==saved[$item[ketchup].to_int()] && smmPGRequests==asked,"an answer saved by another runtime since this one loaded is reused without a request");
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
	check(saved[0]=="v2:20261211:1" && saved[kSmmPGTrailerKey]==saved[0] && count(saved)==3,"the file holds only the current day, with its entry count at both ends");
	// A file caught half written is not trusted, wherever the cut falls.
	saved[0]="v2:20261211:5"; saved[kSmmPGTrailerKey]=saved[0]; map_to_file(saved,smmPGFileOverride);
	check(count(smmPGReadFile())==1 && smmPGFileTorn,"a file whose entry count does not match its header is today's file cut short");
	writeDayFile(saved,"20261211");
	remove saved[kSmmPGTrailerKey]; // cut inside the last answer: every entry there, the trailer missing
	saved[tooth.to_int()]="{\"itemId\":"+tooth.to_int()+",\"val"; map_to_file(saved,smmPGFileOverride);
	check(!(smmPGReadFile() contains tooth.to_int()) && smmPGFileTorn,"a file cut inside its last answer does not give that answer");
	// A flush that finds today's file cut short waits for the next flush rather than drop the other runtime's answers.
	string [int] before; file_to_map(smmPGFileOverride,before);
	smmPGResponses[lily.to_int()]=""; smmPGUnsaved=1;
	smmPricegunFlush();
	string [int] after; file_to_map(smmPGFileOverride,after);
	check(smmPGUnsaved==1 && count(after)==count(before) && !(after contains lily.to_int()),"a flush leaves a file being written alone and keeps its answers for later");
	// The same cut file at the next flush: its writer is gone, so its whole answers are kept and the file is repaired.
	string [int] cutFile; file_to_map(smmPGFileOverride,cutFile);
	cutFile[tooth.to_int()]=smmPGFixture[tooth]; // whole
	int cutId=lily.to_int(); // one past the highest id: the last line, cut
	foreach id in cutFile if (id>cutId) cutId=id;
	cutId+=1;
	cutFile[cutId]="{\"itemId\":"+cutId+",\"val";
	map_to_file(cutFile,smmPGFileOverride);
	check(smmPGReadFile()[tooth.to_int()]==smmPGFixture[tooth] && !(smmPGReadFile() contains cutId),"a later run reads the whole answers of a cut file, not its last one");
	string [int] cutBefore; file_to_map(smmPGFileOverride,cutBefore);
	smmPricegunFlush(); // first sight of this cut file: left alone, and remembered for later scripts
	file_to_map(smmPGFileOverride,after);
	check(smmPGTestProps[kSmmPGTornSeenKey]==smmPGTornSignature && smmPGUnsaved==1 && count(after)==count(cutBefore) && !(after contains kSmmPGTrailerKey),"the first flush leaves a cut file alone and records it in the shared preference");
	// Without that record a later script would leave it alone again: the preference is what allows the repair.
	smmPGTestProps[kSmmPGTornSeenKey]=""; smmPricegunFlush(); file_to_map(smmPGFileOverride,after);
	check(!(after contains kSmmPGTrailerKey) && smmPGUnsaved==1,"a flush that has no record of the cut file leaves it alone");
	// A later script flushes once: the cut copy an earlier one left alone is repaired.
	newRuntime(); smmPGLoad();
	check(smmPGResponses[tooth.to_int()]==smmPGFixture[tooth] && !(smmPGResponses contains cutId),"a later run loads the whole answers of a cut file");
	smmPGResponses[lily.to_int()]=""; smmPGUnsaved=1;
	smmPricegunFlush();
	file_to_map(smmPGFileOverride,after);
	check(smmPGUnsaved==0 && after[0]==after[kSmmPGTrailerKey] && (after contains lily.to_int()) && after[tooth.to_int()]==smmPGFixture[tooth] && !(after contains cutId) && smmPGTestProps[kSmmPGTornSeenKey]=="","a file still cut at the next flush is repaired, without its last (cut) answer, and the record cleared");
	string [int] trailerCut; file_to_map(smmPGFileOverride,trailerCut);
	trailerCut[kSmmPGTrailerKey]="v2:2026"; map_to_file(trailerCut,smmPGFileOverride);
	check(smmPGReadFile()[tooth.to_int()]==smmPGFixture[tooth] && (smmPGReadFile() contains lily.to_int()) && smmPGFileTorn,"a file cut inside its trailer keeps every answer");
	string [int] old; old[0]="20261211:1"; old[tooth.to_int()]=smmPGFixture[tooth]; map_to_file(old,smmPGFileOverride);
	check(count(smmPGReadFile())==0 && !smmPGFileTorn,"a file in the old format is not taken for one being written");
	smmPGUnsaved=1; smmPricegunFlush(); file_to_map(smmPGFileOverride,after);
	check(smmPGUnsaved==0 && after[0].starts_with("v2:20261211:"),"a flush replaces a file in the old format");
	remove smmPGResponses[lily.to_int()];
	writeDayFile(saved,"20261211");
	// Three failures in a row stop the runtime asking.
	newRuntime(); smmPGDateOverride="20261212";
	foreach it in $items[Knob Goblin seltzer, Mountain Stream soda, fortune cookie, ketchup] smmPricegunResponse(it);
	check(smmPGRequests==9,"after three failures in a row the site is not asked again");
	// The fixture's preferences never reset at rollover (KoLmafia clears the
	// real _ preferences), so the count runs on across the fixture days.
	check(smmPGTestProps[kSmmPGRequestsKey]=="9","every live request is counted in the shared daily counter");
	// The daily request ceiling holds across runtimes: a fresh runtime that has
	// sent nothing still stops once the shared counter reaches the ceiling.
	newRuntime(); smmPGDateOverride="20261213";
	smmPGTestProps[kSmmPGRequestsKey]=kSmmPGDailyRequests.to_string();
	check(smmPricegunResponse(tooth)=="" && smmPGRequests==9 && smmPGRequestsToday==0,"no request once today's shared share is spent");
	// A running script that spent its share yesterday may ask again after rollover.
	smmPGRequestsToday=kSmmPGDailyRequests; smmPGTestProps[kSmmPGRequestsKey]=""; // KoLmafia clears _ preferences at rollover
	smmPGDateOverride="20261214";
	check(smmPricegunResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==10,"the runtime's own count starts again on a new KoL day");
	// Merging: a real answer another runtime saved beats this runtime's empty one.
	newRuntime(); smmPGDateOverride="20261215";
	smmPGFixture[lily]="";
	smmPricegunResponse(lily); // a failure: nothing to save
	smmPGFixture[lily]="{\"note\":\"no data\"}";
	clear(smmPGFailed);
	check(smmPricegunResponse(lily)=="" && smmPGUnsaved==1,"Pricegun's own no-data answer is remembered as empty");
	string real="{\"itemId\":"+lily.to_int()+",\"value\":5}";
	string [int] other; other[0]="20261215"; other[lily.to_int()]=real;
	writeDayFile(other,"20261215");
	smmPricegunFlush();
	file_to_map(smmPGFileOverride,saved);
	check(saved[lily.to_int()]==real,"another runtime's real answer survives this runtime's empty one");

	// PR 1a: raised 500 daily cap, dynamic reserve floors, non-fetching cached lookup,
	// tier-denial bypass of failure breaker, and order-independent admission.
	check(kSmmPGDailyRequests==500,"daily Pricegun request cap raised to 500 per Sacha's authorization");
	check(smmPGFinishReserveFrom("","20261219")==10,"finishReserve defaults to 10 before Pass 1");
	check(smmPGFinishReserveFrom("20261218|3","20261219")==10,"stale-day finishReserve defaults to 10");
	check(smmPGFinishReserveFrom("20261219|4","20261219")==4 && smmPGFinishReserveFrom("20261219:231:2771003|4","20261219")==4,"same-day finishReserve parses both day and epoch prefixes");
	check(smmPGAuditReserveFrom("")==3 && smmPGAuditReserveFrom("5")==5 && smmPGAuditReserveFrom("0")==0,"auditReserve defaults to 3 and respects setting");
	// Fixture (a): normal fills to limit - finishHeld - auditHeld; finish still gets full reserve and can borrow unreserved headroom above 10 without touching auditHeld.
	check(smmPGAdmitFrom("normal",186,0,0,10,3,false,false,200) && !smmPGAdmitFrom("normal",187,0,0,10,3,false,false,200),"normal stops at 187 when finish(10) and audit(3) are held under 200");
	check(smmPGAdmitFrom("finish",187,0,0,10,3,false,false,200) && smmPGAdmitFrom("finish",196,9,0,10,3,false,false,200) && !smmPGAdmitFrom("finish",197,10,0,10,3,false,false,200),"finish guaranteed all 10 slots without stealing audit(3)");
	check(smmPGAdmitFrom("finish",100,10,0,10,3,false,false,500) && !smmPGAdmitFrom("finish",497,15,0,10,3,false,false,500),"finish may borrow unreserved daily headroom past 10 while strictly preserving audit(3)");
	check(smmPGAdmitFrom("normal",486,0,0,10,3,false,false,500) && !smmPGAdmitFrom("normal",487,0,0,10,3,false,false,500),"normal stops at 487 when finish(10) and audit(3) are held under 500");
	// Fixture (b): 187 normal + 6 finish (terminal) + 7 audit (3 reserved + 4 freed finish) = 200; 201 rejected.
	check(smmPGAdmitFrom("audit",199,6,6,10,3,true,false,200) && !smmPGAdmitFrom("audit",200,6,7,10,3,true,false,200),"terminal finish release gives unused slots to audit up to 200, rejecting 201");
	// Fixture (c): order-independent 175 normal + 15 early audit + 10 finish = 200.
	check(smmPGAdmitFrom("audit",14,0,14,10,3,false,false,200),"early audit allowed opportunistically while leaving finishHeld intact");
	check(smmPGAdmitFrom("normal",189,0,15,10,3,false,false,200) && !smmPGAdmitFrom("normal",190,0,15,10,3,false,false,200),"after 15 early audit, normal stops at 175 (total 190)");
	check(smmPGAdmitFrom("finish",199,9,15,10,3,false,false,200) && !smmPGAdmitFrom("finish",200,10,15,10,3,false,false,200),"finish still gets all 10 after 15 early audit + 175 normal");
	// Fixture (d): retryable failure retains finishHeld; terminal release frees it to normal.
	check(!smmPGAdmitFrom("normal",187,0,0,10,3,false,false,200) && smmPGAdmitFrom("normal",196,0,0,10,3,true,false,200),"terminal finish release returns unused reserve to normal");
	// Fixture (e): Phase 7 counterexample (175 main + 8 shortlist = 183 used, finishTerminal, auditHeld=3 -> 14 left).
	int p7Left = max(0, 200 - 183 - 0 - 3);
	check(p7Left == 14 && smmPGAdmitFrom("normal",196,0,0,10,3,true,false,200) && !smmPGAdmitFrom("normal",197,0,0,10,3,true,false,200),"Phase 7 counterexample leaves exact 14 normal slots (183..196) before audit(3)");
	// Fixture (f) & (g): non-fetching smmPricegunCachedResponse merges disk, and 5 consecutive tier denials
	// bypass smmPGFailed / 3-failure breaker so a later finish lookup for the SAME item succeeds live!
	newRuntime(); smmPGDateOverride="20261219";
	smmPGTestProps[kSmmPGRequestsKey]="487"; // normal ceiling under 500 when finish(10)+audit(3) held
	smmPGTestProps[kSmmPGFinishReserveKey]="";
	smmPGTestProps[kSmmPGFinishReleasedKey]="";
	smmPGTestProps[kSmmPGAuditDoneKey]="";
	smmPGTestProps[kSmmPGFinishUsedKey]="";
	smmPGTestProps[kSmmPGAuditUsedKey]="";
	int reqBefore = smmPGRequests;
	string [int] diskOnly; diskOnly[tooth.to_int()]=smmPGFixture[tooth];
	writeDayFile(diskOnly,"20261219");
	check(smmPricegunCachedResponse(tooth)==smmPGFixture[tooth] && smmPGRequests==reqBefore,"smmPricegunCachedResponse merges disk without fetching");
	// 5 consecutive denials in normal/cacheonly must NOT increment smmPGFailuresInARow or populate smmPGFailed
	smmPGFixture[$item[ketchup]]="{\"itemId\":"+$item[ketchup].to_int()+",\"value\":99,\"sales\":[{}],\"history\":[{}]}";
	foreach it in $items[ketchup, Mountain Stream soda, fortune cookie, Cloaca-Cola, Dyspepsi-Cola] {
		check(smmPricegunResponse(it)=="" && smmPricegunLastThrottled(),"normal tier denial returns empty and marks throttled: " + it);
	}
	check(smmPGRequests==reqBefore && smmPGFailuresInARow==0 && count(smmPGFailed)==0,"5 consecutive tier denials leave smmPGFailed empty and 3-failure breaker untouched");
	string prevCtx = smmPricegunSetContext("finish");
	check(smmPricegunResponse($item[ketchup])==smmPGFixture[$item[ketchup]] && smmPGRequests==reqBefore+1 && !smmPricegunLastThrottled(),"later finish lookup for the same denied item fetches live");
	smmPricegunSetContext(prevCtx);
	map_to_file(empty,smmPGFileOverride);
	if (failures==0) print("PASS smmPricegunTest: "+checks+" checks");
	else print("FAILED smmPricegunTest: "+failures+" of "+checks);
}
