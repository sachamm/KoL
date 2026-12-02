import <smmIotmRouteMore.ash>
int checks;
int failures;
void check(boolean ok, string why) {
    checks+=1;
    if (!ok) { failures+=1; print("FAIL: "+why); }
}
void main() {
    string [int] options;
    check(smmIRLeafJumpOption(options)==0,"an absent jump never submits an option");
    options[1]="Throw leaves into the fire";
    options[2]="Leave";
    check(smmIRLeafJumpOption(options)==0,"option 2 is not assumed to be a jump");
    options[3]="Jump in the Flames";
    check(smmIRLeafJumpOption(options)==3,"only the offered jump is selected");
    remove options[3];
    options[2]="Jump in the Flames";
    check(smmIRLeafJumpOption(options)==2,"the official jump option remains supported");
    options[2]="Jump in the Flames! (once per day)";
    check(smmIRLeafJumpOption(options)==2,"the official HTML button includes punctuation and a daily-use suffix");
    if (failures==0) print("PASS smmIotmLeavesTest: "+checks+" checks");
    else print("FAILED smmIotmLeavesTest: "+failures+" of "+checks);
}
