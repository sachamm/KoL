import <smmDailyTasks.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
    int now=1800000000;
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
    ForcedNcTarget target=new ForcedNcTarget($location[The Haunted Bathroom],105,1,1);
    check(!forcedNcTargetReady(target),"logged-out launch readiness refuses before resting or spending Cinch");
    if (failures==0) print("PASS smmForcedNcValuesTest: "+checks+" checks");
    else print("FAILED smmForcedNcValuesTest: "+failures+" of "+checks);
}
