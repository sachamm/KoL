import <basty.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
    check(bastyThreshold("")==1900 && bastyThreshold("-1")==1900,"unset and unsupported leaderboard modes retain the default");
    check(bastyThreshold("0")==1900 && bastyThreshold("oops")==1900 && bastyThreshold("9999999999")==1900,"invalid or overflowing settings cannot become zero");
    check(bastyThreshold("2100")==2100,"an explicit positive threshold is respected");
    check(!bastyLockScore(1900,1900,1,true) && bastyLockScore(1901,1900,1,true),"the established strictly-above boundary is preserved");
    check(bastyLockScore(10,1900,5,true),"the last offered game is locked even below threshold");
    check(!bastyLockScore(9999,1900,5,false),"a missing lock-in option is never submitted");
    check(bastyArgumentsValid(" WIN ") && bastyArgumentsValid(""),"explicit and default play commands are accepted");
    check(bastyArgumentsValid("threshold 2100") && bastyArgumentsValid("threshold"),"threshold settings and queries are recognised");
    check(!bastyArgumentsValid("win typo") && !bastyArgumentsValid("list") && !bastyArgumentsValid("buff 11"),"unknown and formerly unimplemented commands cannot start games");
    check(!bastyArgumentsValid("threshold -1") && !bastyArgumentsValid("threshold 0"),"unsupported modes cannot silently play");
    check(!playBastille(),"a logged-out account without a rig stops before entering the game");
    int games=get_property("_bastilleGames").to_int();
    doBastille();
    check(get_property("_bastilleGames").to_int()==games,"a failed start returns without looping or recording a game");
    if (failures==0) print("PASS smmBastyTest: "+checks+" checks");
    else print("FAILED smmBastyTest: "+failures+" of "+checks);
}
