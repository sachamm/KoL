import <smmIotmRoute.ash>
import <smmGarden.ash>
import <smmPricegun.ash> // smmPricegunFlush

void iotmrouteCommand(string command) {
    command=replace_all(create_matcher("^\\s+|\\s+$",command.to_lower_case()),"");
    switch (command) {
    case "":
    case "plan": smmIRDailyRoute(false,false); break;
    case "plan-free": smmIRDailyRoute(true,false); break;
    // The same garden schedule smmdaily runs (garden.md 5.1), before the route.
    case "run": smmGardenOpen(); smmIRDailyRoute(false,true); break;
    case "free": smmGardenOpen(); smmIRDailyRoute(true,true); break;
    case "status":
        print("IoTM route enabled="+smmIREnabled()+", paid turns remaining="+smmIRPaidRemaining()+", active="+get_property("smm.IR.activeEpoch"));
        print("Garden="+my_garden_type()+", harvested today="+(get_property("_smm.garden.harvested")=="true")+", own swaps today="+max(0,get_property("_smm.garden.swaps").to_int())+(get_property("_smm.garden.stopped")!="" ? ", garden work stopped: "+get_property("_smm.garden.stopped") : "")+", collection budget remaining="+smmIRCollectionRemaining());
        if (smmGardenGet("smm.IR.museumSpend.9761")=="true") print("Tall grass: "+smmGardenStakeText()+".");
        break;
    case "reset":
        if (handling_choice() || current_round()>0) abort("Resolve the current encounter before resetting the route lock.");
        if (!smmIRRestorePendingGear()) abort("Could not restore the saved IoTM outfit; route state retained for inspection.");
        smmIRRestoreSettings();
        set_property("smm.IR.activeEpoch",""); set_property("smm.IR.combatSkill","");
        print("Cleared route lock. Daily usage and turn accounting were preserved.");
        break;
    default: abort("Use iotmroute plan | plan-free | run | free | status | reset");
    }
}

// Pricegun answers the route asked for are kept for the day, even on an abort.
void main(string command) {
    try { iotmrouteCommand(command); }
    finally { smmPricegunFlush(); }
}
