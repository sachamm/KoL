import <smmUnrestricted.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 check(smmRemainingPoolGames(0,false,false,false)=="pool aggressive, strategic, stylish","a fresh day preserves all three original stances");
 check(smmRemainingPoolGames(1,true,false,false)=="pool strategic, stylish","a partial day fills the two absent buffs without exceeding its cap");
 check(smmRemainingPoolGames(2,true,true,false)=="pool stylish","the final game fills the absent buff");
 check(smmRemainingPoolGames(2,false,true,true)=="pool aggressive","prior games need not have been played in the default order");
 check(smmRemainingPoolGames(0,true,true,true)=="pool aggressive, strategic, stylish","spare games can extend existing buffs once each");
 check(smmRemainingPoolGames(3,false,false,false)=="" && smmRemainingPoolGames(4,false,false,false)=="","an exhausted counter never submits a pool command");
 check(smmRemainingPoolGames(-1,false,false,false)=="","an invalid counter does not invent four games");
 int beforeTurns=total_turns_played(); int beforeMeat=my_meat();
 burnBuffs();
 check(total_turns_played()==beforeTurns && my_meat()==beforeMeat,"logged-out daily buff calls stop before any game action");
 if (failures==0) print("PASS smmDailyBuffsTest: "+checks+" checks");
 else print("FAILED smmDailyBuffsTest: "+failures+" of "+checks);
}
