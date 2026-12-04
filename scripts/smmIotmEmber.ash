import <smmIotmRouteCore.ash>

boolean smmIREmberHulkReady(SmmIRWork work) {
    return my_id()>0 && work.kind=="ember.hulk" && work.foe==$monster[Embering Hulk]
        && work.product==$item[embering hunk] && work.ingredient1==$item[miniature Embering Hulk]
        && work.allowed_turns==1 && work.batch==0 && current_round()==0 && !handling_choice()
        && !get_property("_emberingHulkFought").to_boolean() && smmIRPaidRemaining()>0
        && my_adventures()>0 && !isOverdrunk() && have_effect($effect[Beaten Up])<1
        && my_hp()>=my_maxhp()/2 && my_mp()>=30 && item_amount(work.ingredient1)>0
        && smmIRMayConsume(work.ingredient1,1) && my_familiar()!=$familiar[Sword of S Words];
}

void smmIRGenerateEmber() {
    SmmIRWork work=smmIRCombatLoadout($monster[Embering Hulk]);
    work.kind="ember.hulk"; work.foe=$monster[Embering Hulk]; work.product=$item[embering hunk];
    work.ingredient1=$item[miniature Embering Hulk]; work.allowed_turns=1;
    if (!smmIREmberHulkReady(work) || work.companion==$familiar[Sword of S Words]) return;
    float cost=smmIRInputValue(work.ingredient1,1)+smmIRTurnValue()+max(0,smmIRSetting("combatCost",50));
    work.why="One paid once-daily Hulk from an owned surplus miniature; retain protected Museum/operating copies. Charge the item and full paid combat. The native conditional hunk is credited only for this known win reward; a daily flag alone proves nothing.";
    work.expect="A confirmed Embering Hulk win, exactly one miniature consumed, native daily flag, at least one new hunk and no more than one paid turn.";
    string id="2024-09.ember.hulk";
    smmIRAdd(id,"Fight an owned Embering Hulk for a hunk",work,smmIRCombatValue(work.foe,work)+smmIRRewardValue(work.product),cost,"route.emberHulk",1);
    if (!(smmIRActions contains id)) return;
    smmIRActions[id].costs["route.item."+work.ingredient1.to_int()]=1;
    if (!have_familiar($familiar[Emberiza Aureola]) && item_amount($item[ember egg])==0 && item_amount(work.product)<21) {
        smmIRActions[id].goal="completion.emberiza"; smmIRActions[id].missing=1;
        smmIRActions[id].collection_value=max(1,smmIRTurnValue())/max(1,21-item_amount(work.product));
    }
}

boolean smmIREmberDispatch(SmmIRWork work) {
    if (!smmIREmberHulkReady(work) || work.companion!=my_familiar() || work.companion_equipment!=equipped_item($slot[familiar])) return false;
    int mini=item_amount(work.ingredient1); int hunks=item_amount(work.product); int turns=total_turns_played();
    string page=smmIRVisit("inv_use.php?whichitem="+work.ingredient1.to_int()+"&ajax=1");
    if (current_round()>0 && last_monster()==work.foe) page=run_combat();
    return isWinPage(page) && last_monster()==work.foe && get_property("_emberingHulkFought").to_boolean()
        && item_amount(work.ingredient1)==mini-1 && item_amount(work.product)>hunks
        && total_turns_played()-turns<=1 && !handling_choice() && current_round()==0 && !in_multi_fight();
}
