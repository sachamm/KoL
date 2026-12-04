import <smmIotmRouteMore.ash>
int checks;
int failures;
void check(boolean ok, string why) {
    checks+=1;
    if (!ok) { failures+=1; print("FAIL: "+why); }
}
void main() {
    check(!smmIRLeafJumpReady(false,0),"live refusal: an unstoked fire cannot grant Aura of Fire");
    check(!smmIRLeafJumpReady(true,5),"an already-used jump is not repeated");
    check(smmIRLeafJumpReady(false,1),"only an already-stoked fire may be inspected for its offered jump");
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
    check(smmIRLeafMonster(11)==$monster[flaming leaflet] && smmIRLeafMonster(111)==$monster[flaming monstera] && smmIRLeafMonster(666)==$monster[leaviathan],"only the three native fight recipes map to monsters");
    check(smmIRLeafMonster(0)==$monster[none] && smmIRLeafMonster(37)==$monster[none],"ordinary leaf crafts cannot masquerade as a fight");
    SmmIRWork fight; fight.kind="more.leaves.fight"; fight.option=11; fight.foe=$monster[flaming leaflet];
    check(!smmIRLeafFightReady(fight),"logged-out or missing campground ownership refuses before using leaves");
    check(!smmIRMoreDispatch(fight),"a stale or unavailable free fight never opens the leaf choice");
    SmmRPResource [string] resources;
    resources["leaves.fights"]=new SmmRPResource("shared fights",1,true,"");
    resources["route.item."+$item[inflammable leaf].to_int()]=new SmmRPResource("leaves",1000,true,"");
    SmmRPAction [string] actions;
    actions["leaflet"]=smmRPNewAction("leaflet",1,100); actions["leaflet"].costs["leaves.fights"]=1;
    actions["monstera"]=smmRPNewAction("monstera",1,200); actions["monstera"].costs["leaves.fights"]=1;
    SmmRPReservation [int] reservations;
    SmmRPContext context=new SmmRPContext("iotm.route",0,false,0,2000);
    SmmRPPlan plan=smmRPSolve(actions,resources,reservations,context);
    check(plan.quantity["leaflet"]==0 && plan.quantity["monstera"]==1,"different leaf monsters compete for the same last free fight");
    reservations[0]=new SmmRPReservation("leaves.fights","other.task",1);
    plan=smmRPSolve(actions,resources,reservations,context);
    check(plan.quantity["leaflet"]==0 && plan.quantity["monstera"]==0,"another task can hold the remaining leaf encounter");
    if (failures==0) print("PASS smmIotmLeavesTest: "+checks+" checks");
    else print("FAILED smmIotmLeavesTest: "+failures+" of "+checks);
}
