import <smmDailyTasks.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
    int now=1800000000;
    check(smmDTForcedAdventureBlock(0)!="" && smmDTForcedAdventureBlock(-1)!="", "forced.nc waits at 0 adventures: KoL starts no fight, free or not (2026-12-17 abort)");
    check(smmDTForcedAdventureBlock(1)=="", "one adventure is enough for a free Shadow Rift fight");
    check(smmForcedNcProfile("_spikolodonSpikeUses","free")=="smm.forcedNC.spikes.free." && smmForcedNcProfile("_mcHugeLargeAvalancheUses","paid")=="smm.forcedNC.avalanche.paid.","different forcers and carrier costs have independent evidence profiles");
    check(smmForcedNcProfile("_spikolodonSpikeUses","kill")!="" && smmForcedNcProfile("unknown","free")=="" && smmForcedNcProfile("_spikolodonSpikeUses","fiesta")=="","unsupported launch identities cannot borrow Fiesta or other carrier evidence");
    string [int] offered; offered[4]="future"; offered[7]="better";
    SmmMobiusValue [string] timelines;
    timelines["future"].before=13; timelines["future"].after=14; timelines["future"].horizon=100;
    timelines["future"].net=100; timelines["future"].measured=now-100; timelines["future"].evidence="full timeline fixture"; timelines["future"].context="fixture";
    timelines["better"].before=13; timelines["better"].after=12; timelines["better"].horizon=100;
    timelines["better"].net=200; timelines["better"].measured=now-100; timelines["better"].evidence="full alternative fixture"; timelines["better"].context="fixture";
    check(smmMobiusPick(offered,timelines,13,100,"fixture",now,30)=="better","Möbius compares future costs and current timeline rather than a fixed option number");
    offered[2]=offered[7]; remove offered[7];
    check(smmMobiusPick(offered,timelines,13,100,"fixture",now,30)=="better","reordered Möbius buttons preserve label identity");
    check(smmMobiusPick(offered,timelines,14,100,"fixture",now,30)=="" && smmMobiusPick(offered,timelines,13,99,"fixture",now,30)=="","different Paradoxicity or remaining horizon cannot reuse a timeline forecast");
    timelines["better"].meat=-1;
    check(smmMobiusPick(offered,timelines,13,100,"fixture",now,30)=="future","immediate cash costs cannot escape the spending boundary");
    timelines["future"].measured=now+1;
    check(smmMobiusPick(offered,timelines,13,100,"fixture",now,30)=="","future evidence cannot authorize the remaining timeline choice");
    check(!smmMobiusHandle(),"a logged-out timeline handler makes no requests");
    string key=smmMobiusOfferKey(offered);
    offered[8]=offered[2]; remove offered[2];
    check(smmMobiusOfferKey(offered)==key,"the timeline context fingerprints labels rather than shuffled button numbers");
    offered[9]="new consequence";
    check(smmMobiusOfferKey(offered)!=key,"another available timeline branch invalidates the old future-state context");
    SmmForcedNcValue [string] rows;
    rows["first"]=new SmmForcedNcValue($location[The Haunted Billiards Room],875,1,1,2000,now-100,"measured full-chain fixture");
    rows["better"]=new SmmForcedNcValue($location[The Haunted Bathroom],105,1,2,3000,now-100,"second measured full-chain fixture");
    boolean [string] accessible; accessible["first"]=true; accessible["better"]=true;
    int [string] used; boolean [string] rejected;
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="better","the measured best target wins regardless of input order");
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,3000)=="","a tie retains the established Rift baseline");
    used["better"]=2;
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="first","daily exhausted targets cannot displace another useful target");
    rejected["first"]=true;
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="","a mismatched encounter is not retried for more Cinch");
    clear(used); clear(rejected); accessible["better"]=false;
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="first","inaccessible targets supply no forecast value");
    rows["first"].measured_at=now-31*86400;
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="","stale measurements leave the default route intact");
    rows["first"].measured_at=now+1;
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="","future timestamps are not accepted as evidence");
    rows["first"].measured_at=now; rows["first"].evidence="";
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="","an unlabeled price is not a measured chain");
    check(!smmForcedNcFresh(now-1,now,0,"fixture") && !smmForcedNcFresh(0,now,30,"fixture"),"invalid age bounds and absent measurement dates refuse");
    rows["first"].evidence="fixture"; rows["first"].choice=0;
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="","an incomplete choice specification never creates a worker");
    rows["first"].choice=875; rows["first"].evidence="   \t  ";
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="","whitespace-only evidence is rejected");
    rows["first"].evidence="fixture"; used["first"]=-1;
    check(smmForcedNcPick(rows,accessible,used,rejected,now,30,1000)=="","negative corrupted usage counter fails closed");
    clear(used);
    // Strict parsing and comparability helpers
    check(smmForcedNcTimestamp("1800000000")==1800000000 && smmForcedNcTimestamp(" 1800000000 ")==1800000000,"strict integer timestamps accept trimmed digits");
    check(smmForcedNcTimestamp("1800000000abc")==0 && smmForcedNcTimestamp("2026-12-04")==0 && smmForcedNcTimestamp("-5")==0,"malformed timestamps fail closed instead of stripping non-digits");
    check(smmForcedNcMaxAgeDays("")==30 && smmForcedNcMaxAgeDays("14")==14 && smmForcedNcMaxAgeDays("999")==365,"max age defaults to 30 and clamps at 365");
    check(smmForcedNcMaxAgeDays("0")==0 && smmForcedNcMaxAgeDays("-7")==0 && smmForcedNcMaxAgeDays("30d")==0,"invalid max age values fail closed");
    check(smmForcedNcMaxSkewDays("",30)==7 && smmForcedNcMaxSkewDays("",3)==3 && smmForcedNcMaxSkewDays("10",30)==10 && smmForcedNcMaxSkewDays("40",30)==30,"max skew defaults to min(age,7) and clamps at maxAgeDays");
    check(smmForcedNcMaxSkewDays("0",30)==0 && smmForcedNcMaxSkewDays("7d",30)==0 && smmForcedNcMaxSkewDays("",0)==0,"invalid max skew values fail closed");
    check(smmForcedNcValidNumber("15000") && smmForcedNcValidNumber(" 15000.5 ") && !smmForcedNcValidNumber("-1") && !smmForcedNcValidNumber("15k") && !smmForcedNcValidNumber("1000000001"),"baseline numeric parser accepts bounded non-negative decimals only");
    check(smmForcedNcFileIsolated("spikes-free.txt","fiesta.txt") && smmForcedNcFileIsolated("spikes-free.txt",""),"isolated combat-carrier files are accepted");
    check(!smmForcedNcFileIsolated("fiesta.txt","fiesta.txt") && !smmForcedNcFileIsolated("FIESTA.TXT"," fiesta.txt ") && !smmForcedNcFileIsolated("","fiesta.txt"),"combat carriers cannot reuse the Fiesta values file");
    check(!smmForcedNcFileIsolated("./fiesta.txt","fiesta.txt") && !smmForcedNcFileIsolated("data\\FIESTA.TXT","fiesta.txt") && !smmForcedNcFileIsolated("sub/../fiesta.txt","data/./fiesta.txt"),"normalized path aliases cannot bypass Fiesta file isolation");
    check(!smmForcedNcFileIsolated("../escape.txt","fiesta.txt") && smmForcedNcNormalizeFile("../escape.txt")=="","escaping relative paths fail closed");
    check(!smmForcedNcFresh(now-100,now,30,"line1\nline2") && !smmForcedNcFresh(now-100,now,30,"col1\tcol2"),"evidence containing TSV delimiters is rejected");
    // Comparable picking: baseline freshness and candidate-to-baseline skew
    rows["first"].measured_at=now-100; rows["first"].evidence="measured full-chain fixture";
    rows["better"].measured_at=now-100; rows["better"].evidence="second measured full-chain fixture";
    accessible["first"]=true; accessible["better"]=true;
    check(smmForcedNcPickComparable(rows,accessible,used,rejected,now,30,7,1000,now-200,"rift fixture")=="better","comparable fresh target strictly beating Rift wins");
    check(smmForcedNcPickComparable(rows,accessible,used,rejected,now,30,7,3000,now-200,"rift fixture")=="","comparable tie retains Rift");
    check(smmForcedNcPickComparable(rows,accessible,used,rejected,now,30,7,1000,now-31*86400,"rift fixture")=="","stale Rift baseline refuses override");
    check(smmForcedNcPickComparable(rows,accessible,used,rejected,now,30,7,1000,now-200,"   ")=="","whitespace-only Rift baseline evidence refuses override");
    rows["better"].measured_at=now-10*86400;
    check(smmForcedNcPickComparable(rows,accessible,used,rejected,now,30,7,1000,now-200,"rift fixture")=="first","candidate skewed more than maxSkewDays from Rift baseline is skipped");
    rows["first"].measured_at=now-10*86400;
    check(smmForcedNcPickComparable(rows,accessible,used,rejected,now,30,7,1000,now-200,"rift fixture")=="","all skewed candidates fall back to Rift");
    // Profile readiness across Fiesta and all six combat-carrier profiles
    check(smmForcedNcFiestaReady("fiesta.txt","15000",(now-100).to_string(),"rift fixture",now,30,7),"complete Fiesta profile is ready");
    check(!smmForcedNcFiestaReady("fiesta.txt","15000","bad-ts","rift fixture",now,30,7),"malformed Fiesta baseline timestamp refuses");
    check(!smmForcedNcFiestaReady("fiesta.txt","15000",(now-100).to_string(),"   ",now,30,7),"blank Fiesta baseline evidence refuses");
    foreach pref in $strings[_spikolodonSpikeUses,_mcHugeLargeAvalancheUses] {
        check(smmForcedNcProfileReady(pref,"free","freeFunc|12|0|0","carrier-free.txt","fiesta.txt","14000",(now-100).to_string(),"rift fixture","freeFunc|12|0|0",now,30,7),pref+" free profile passes with matching carrierKey");
        check(!smmForcedNcProfileReady(pref,"free","freeFunc|12|0|0","carrier-free.txt","fiesta.txt","14000",(now-100).to_string(),"rift fixture","otherFunc|12|0|0",now,30,7),pref+" free profile rejects mismatched carrierKey");
        check(!smmForcedNcProfileReady(pref,"free","|0|0|0","carrier-free.txt","fiesta.txt","14000",(now-100).to_string(),"rift fixture","|0|0|0",now,30,7),pref+" free profile rejects empty AdventureRecord carrierKey");
        check(!smmForcedNcProfileReady(pref,"free","freeFunc|12|0|0","fiesta.txt","fiesta.txt","14000",(now-100).to_string(),"rift fixture","freeFunc|12|0|0",now,30,7),pref+" free profile cannot reuse Fiesta valuesFile");
        check(smmForcedNcProfileReady(pref,"kill","|0|0|0","carrier-kill.txt","fiesta.txt","13000",(now-100).to_string(),"rift fixture","",now,30,7),pref+" kill profile passes with isolated file");
        check(smmForcedNcProfileReady(pref,"paid","|0|0|0","carrier-paid.txt","fiesta.txt","10500",(now-100).to_string(),"rift fixture","",now,30,7),pref+" paid profile passes with isolated file");
    }
    ForcedNcTarget target=new ForcedNcTarget($location[The Haunted Bathroom],105,1,1);
    check(!forcedNcTargetReady(target),"logged-out launch readiness refuses before resting or spending Cinch");
    if (failures==0) print("PASS smmForcedNcValuesTest: "+checks+" checks");
    else print("FAILED smmForcedNcValuesTest: "+failures+" of "+checks);
}
