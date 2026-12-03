import <smmUnrestricted.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 check(!smmBackupMayLecture(1,true,8,true,false),"the final budgeted fight cannot queue an extra copy");
 check(smmBackupMayLecture(2,true,1,true,false),"two budgeted fights may use one remaining lecture");
 check(!smmBackupMayLecture(0,true,8,true,false) && !smmBackupMayLecture(-1,true,8,true,false),"empty and invalid budgets cannot start a chain");
 check(!smmBackupMayLecture(5,false,8,true,false),"another familiar cannot lecture");
 check(!smmBackupMayLecture(5,true,0,true,false),"an exhausted Professor cannot promise another fight");
 check(!smmBackupMayLecture(5,true,8,false,false),"an unsafe health state preserves lectures");
 check(!smmBackupMayLecture(5,true,8,true,true),"a finished goal never queues an additional fight");
 int turns=total_turns_played(); int meat=my_meat(); int wins=smmBackupFightWins; familiar companion=my_familiar();
 check(grindBackupCamera($location[none],0,$monster[none])==0,"zero requested fights return before requiring gear or a target");
 grindBackupCameraWithDressup($location[none],0,$monster[none]);
 check(total_turns_played()==turns && my_meat()==meat && my_familiar()==companion && smmBackupFightWins==wins,"an empty copy request does not dress, buy, adventure or invent a fight");
 if (failures==0) print("PASS smmBackupCameraTest: "+checks+" checks");
 else print("FAILED smmBackupCameraTest: "+failures+" of "+checks);
}
