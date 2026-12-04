import <smmDailyTasks.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
    item target=$item[Red Roger's reliquary];
    check(smmDailyRealmProblem(true,target,3,4,true)=="","one new reward and a confirmed finish satisfy the postcondition");
    check(smmDailyRealmProblem(true,target,3,3,true)!="","old owned rewards cannot confirm a new voyage");
    check(smmDailyRealmProblem(true,target,3,2,true)!="","consumption or stock movement cannot manufacture a reward");
    check(smmDailyRealmProblem(false,target,3,4,true)!="","a failed command retains an incomplete outcome even with partial gains");
    check(smmDailyRealmProblem(true,$item[none],0,1,true)!="","a missing intended target cannot silently mark a realm done");
    check(smmDailyRealmProblem(true,target,3,4,false)!="","an unconfirmed route endpoint remains incomplete after a partial reward");
    check(smmDailyGingerbreadProblem(true,20)=="" && smmDailyGingerbreadProblem(true,19)!="","the native Gingerbread endpoint is verified rather than inferred from a command return");
    check(smmDailyGingerbreadProblem(false,20)!="","a failed Gingerbread command cannot pass on counter state alone");
    check(smmDNGingerbreadReady()!="","logged-out planning refuses Gingerbread before requesting its leaderboard");
    smmDTestMode=true;
    foreach i, task in smmDTasks if (task.id=="fantasyRealm" || task.id=="pirateRealm" || task.id=="dailyDungeon" || task.id=="gingerbread")
        check(task.do_fn!="" && task.legacy_fn!="","new realm outcomes and the explicit legacy mode are both wired: "+task.id);
    if (failures==0) print("PASS smmDailyRealmsTest: "+checks+" checks");
    else print("FAILED smmDailyRealmsTest: "+failures+" of "+checks);
}
