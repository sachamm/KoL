import <smmConsult.ash>
import <smmIotmRoute.ash>

void main(int round, monster foe, string page) {
    if (get_property("smm.IR.activeEpoch")!=smmRPEpoch()) abort("The IoTM combat script is only for an active IoTM route.");
    initConsult(foe);
    int club=get_property("smm.IR.combatSkill").to_int();
    if (club>=7582 && club<=7584) {
        string prefix=smmIRCombatPrefix(foe);
        if (prefix=="") abort("The planned club kill is no longer eligible; no substitute kill was queued.");
        string result=executeScript(setupAborts(foe)+prefix);
        if (!isWinPage(result) || current_round()>0 || last_monster()!=foe) abort("The planned club skill did not confirm its instant kill; reassess the encounter before continuing.");
        set_property("smm.IR.lastWin",smmRPEpoch()+":"+foe.to_int());
        return;
    }
    // Reuse the existing damage/survival strategy, without its optional items,
    // olfaction, replacements, banishes, or instakills. Preserve the valued loot.
    string result=doMainLoop(foe,real_monster_hp(page),setupAborts(foe)+smmIRBatPrefix(foe)+smmIRHeadPrefix(foe)+smmIREnvyPrefix(foe)+smmIRCombatPrefix(foe));
    if (isWinPage(result) && current_round()==0 && last_monster()==foe) set_property("smm.IR.lastWin",smmRPEpoch()+":"+foe.to_int());
}
