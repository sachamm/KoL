import <smmDailyTasks.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
    check(smmPrismDay("20261203",12,"2771003","20261203:12:2771003"),"only the recorded day of this character and ascension is blocked");
    check(!smmPrismDay("20261204",12,"2771003","20261203:12:2771003"),"the next day is available automatically");
    check(!smmPrismDay("20261203",13,"2771003","20261203:12:2771003"),"a prior ascension's marker cannot block the new run");
    check(!smmPrismDay("20261203",12,"123","20261203:12:2771003"),"a different character's marker does not apply");
    check(!smmPrismDay("20261203",12,"2771003",""),"an unknown historical date is not invented from lastKingLiberation");
    check(!smmPrismDay("bad",12,"2771003","bad:12:2771003") && !smmPrismDay("20261203",12,"0","20261203:12:0"),"invalid dates and logged-out characters cannot match");
    check(!smmPrismDay("20261203",12,"-1","20261203:12:-1") && !smmPrismDay("20261203",12,"none","20261203:12:none"),"negative and nonnumeric player identifiers are rejected");
    string old=get_property("smm.prism.epoch");
    try {
        set_property("smm.prism.epoch","unchanged");
        string before=get_property("smm.prism.epoch");
        check(!smmRecordPrismDay() && get_property("smm.prism.epoch")==before,"the hook refuses to record while logged out");
        set_property("smm.prism.epoch",today_to_string()+":"+my_ascensions()+":"+my_id());
        // A positive synthetic player id exercises the live marker guard via
        // the pure function above; the logged-out state must stay unblocked.
        check(!smmPrismDay(),"a forged zero-id epoch is still not a live prism day");
    } finally { set_property("smm.prism.epoch",old); }
    if (failures==0) print("PASS smmPrismDayTest: "+checks+" checks");
    else print("FAILED smmPrismDayTest: "+failures+" of "+checks);
}
