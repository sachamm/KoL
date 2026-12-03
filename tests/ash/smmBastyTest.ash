import <basty.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
    check(bastyThreshold("")==-1 && bastyThreshold("-1")==-1,"the default selects the current leaderboard");
    check(bastyThreshold("0")==-1 && bastyThreshold("oops")==-1 && bastyThreshold("9999999999")==-1,"invalid or overflowing settings cannot become zero");
    check(bastyThreshold("2100")==2100,"an explicit positive threshold is respected");
    check(!bastyLockScore(1900,1900,1,true) && bastyLockScore(1901,1900,1,true),"the established strictly-above boundary is preserved");
    check(bastyLockScore(10,1900,5,true),"the last offered game is locked even below threshold");
    check(!bastyLockScore(9999,1900,5,false),"a missing lock-in option is never submitted");
    check(bastyArgumentsValid(" WIN ") && bastyArgumentsValid(""),"explicit and default play commands are accepted");
    check(bastyArgumentsValid("threshold 2100") && bastyArgumentsValid("threshold"),"threshold settings and queries are recognised");
    check(!bastyArgumentsValid("win typo") && !bastyArgumentsValid("buff 11"),"unknown commands cannot start games");
    check(bastyArgumentsValid("threshold -1") && bastyArgumentsValid("list") && !bastyArgumentsValid("threshold 0"),"leaderboard commands are implemented and zero remains invalid");
    string page="<b>Cheesemasters:</b><p><table><tr><td><b>Player</b></td><td width=30></td><td><b>Cheese</b></td></tr>"
        +"<tr><td><b><a class=nounder href=showplayer.php?who=1>Player One</a></b></td><td></td><td>2,027 curds</td></tr>"
        +"<tr><td><b><a href=showplayer.php?who=2>Player &amp; Two</a></b></td><td></td><td>1,718 curds</td></tr></table>"
        +"<b>Yesterday's final standings:</b><table><tr><td>Old Winner</td><td></td><td>9,999 curds</td></tr></table>";
    BastyLeaderboard board=bastyLeaderboard(page);
    check(board.valid && board.highScore==2027 && count(board.player)==2,"the inspected live table format parses today's comma-separated scores only");
    check(board.player[1]=="Player & Two" && board.cheese[1]==1718,"display names are decoded without retaining player links");
    check(!bastyLeaderboard("Yesterday's final standings: "+page.substring(page.index_of("<table>"))).valid,"yesterday alone never stands in for today's table");
    check(!bastyLeaderboard(replace_string(page,"2,027 curds","unknown")).valid,"a malformed current row invalidates the whole board");
    check(!bastyLeaderboard("Cheesemasters: <table><tr><td>layout changed</td></tr></table>").valid,"a heading without the expected columns is not a known empty board");
    check(bastyLeaderboard("Cheesemasters: <table><tr><td>Player</td><td></td><td>Cheese</td></tr></table>").highScore==0,"a valid empty current table has no score to beat");
    check(!bastyLockScore(2027,-1,5,true,2027,true) && bastyLockScore(2028,-1,1,true,2027,true),"automatic mode beats, rather than ties, today's leader even on the final game");
    check(!bastyLockScore(2300,-2500,1,true,2027,true) && bastyLockScore(2500,-2500,1,true,2027,true),"negative thresholds require both the leaderboard win and the requested minimum");
    check(!bastyLockScore(2500,-2500,1,true,2600,true),"meeting a minimum is insufficient while another player leads");
    check(bastyLockScore(100,1,5,true,2027,true) && !bastyLockScore(100,1,4,true,2027,true),"mode one permits the explicit final-game fallback");
    check(!bastyLockScore(9999,-1,5,true,-1,false) && !bastyLockScore(9999,1,5,true,-1,false),"an unknown leaderboard never invents a win or final fallback");
    check(!bastyReadLeaderboard().valid,"a logged-out account cannot fetch or start a rig");
    check(!playBastille(),"a logged-out account without a rig stops before entering the game");
    int games=get_property("_bastilleGames").to_int();
    doBastille();
    check(get_property("_bastilleGames").to_int()==games,"a failed start returns without looping or recording a game");
    if (failures==0) print("PASS smmBastyTest: "+checks+" checks");
    else print("FAILED smmBastyTest: "+failures+" of "+checks);
}
