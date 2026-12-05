import <smmUtils.ash>
string __smmRecovery_version = "0.1";



// adds the ability to use magical sausages for recovery
// type is either "HP" or "MP".
// amount is the desired amount of restoration needed or 0 to use mafia's default recovery level and target
// NOTE: this function is called by mafia's recovery system, so it should not call restore_hp or restore_mp
boolean smmRecoveryHook(string type, int amount) {
    print("custom recovery script, recovering " + amount + " " + type, "blue");

    if (type == "MP") {
        int target=smmRecoveryConfiguredTarget(my_mp(),my_maxmp(),amount,get_property("mpAutoRecovery").to_float(),get_property("mpAutoRecoveryTarget").to_float());
        if (target<0 || my_id()<1) return false;
        if (my_mp()>=target) return true;
        if (my_id()<1 || current_round()>0 || handling_choice()) return false;
        // A recovery hook has its own interpreter: require finished, spare
        // inventory before calling a wrapper that could otherwise acquire it.
        while (my_mp() < target && item_amount($item[magical sausage])>0
            && smmMuseumOwnedCopies($item[magical sausage])-smmMuseumReservedCopies($item[magical sausage],false)>0
            && smmRPMayConsume(1,$item[magical sausage])
            // during an smmdaily run (smm.daily.active) nobody is there to answer: take the default at once
            && (get_property("smm.daily.active") != "" || user_confirm("Wasn't able to recover mp to " + target + ". Use magical sausage to recover 999 mp?", 60000, true))) {
            int before=my_mp();
            if (!museumSafeEat(1, $item[magical sausage]) || my_mp()<=before) break;
        }
        return my_mp() >= target;
    }

    return false; // HP and unknown requests fall through to native recovery.
}

boolean main(string type,int amount) { return smmRecoveryHook(type,amount); }
