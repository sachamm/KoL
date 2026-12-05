import <smmRecovery.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 check(!smmRecoveryHook("HP",20),"HP requests fall through to native recovery instead of aborting");
 check(!smmRecoveryHook("unknown",20),"unknown recovery types decline without an action");
 check(!smmRecoveryHook("MP",-1),"negative MP requests decline");
 check(!smmRecoveryHook("MP",20),"a logged-out character cannot confirm positive recovery by clamping its maximum to zero");
 if (failures==0) print("PASS smmRecoveryTest: "+checks+" checks");
 else print("FAILED smmRecoveryTest: "+failures+" of "+checks);
}
