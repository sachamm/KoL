import <smmUtils.ash>

// Input is a TSV map: ID, then fields below in declaration order.
record SmmRPRequest {
    string description;
    int limit;
    boolean eligible;
    boolean valued;
    float direct_meat;
    float loot_value;
    float adventure_delta;
    float avoided_cost;
    float input_cost;
    float displaced_value;
    float future_cost;
    string costs; // pool=units,pool=units
    string goal;
    int missing;
    float collection_value;
    string choice_group;
    string choice;
};

record SmmBTTimedRequest {
    int offset;
    string source;
    monster target;
    float input;
    float carrier_value;
    boolean valued;
    string costs;
};

record SmmRPSetupRequest {
    string description;
    int order;
    boolean known;
    float opportunity;
    string costs;
    string gains;
    string caps;
    int cash;
    int paid_turns;
    string goal;
};

int [string] smmRPSetupUnits(string text,int limit) {
    int [string] result;
    if (text=="") return result;
    if (text.starts_with(",") || text.ends_with(",") || text.contains_text(",,")) abort("Empty preparation resource entry.");
    foreach i, pair in text.split_string(",") {
        matcher entry=create_matcher("^([A-Za-z0-9._:-]+)=([0-9]{1,10})$",pair);
        if (!entry.find() || !smmRPIdentifier(entry.group(1))) abort("Malformed preparation resource: "+pair);
        int units=entry.group(2).to_int();
        if (units<1 || units>limit || (result contains entry.group(1))) abort("Invalid or duplicate preparation resource: "+pair);
        result[entry.group(1)]=units;
    }
    return result;
}

SmmRPPreparation smmRPSetupModel(SmmRPSetupRequest request) {
    SmmRPPreparation result;
    result.description=request.description; result.order=request.order; result.known=request.known;
    result.opportunity=request.opportunity; result.cash=request.cash; result.paid_turns=request.paid_turns; result.goal=request.goal;
    result.costs=smmRPSetupUnits(request.costs,1000000);
    result.gains=smmRPSetupUnits(request.gains,1000000);
    result.caps=smmRPSetupUnits(request.caps,1000000000);
    return result;
}

SmmRPContext smmRPDefaultContext(string owner,int collection_budget);

void smmBTTimeline(string sourceFile,string rewardFile,string initialFile,string eventFile,int horizon,string owner) {
    skill [string] skills; SmmBTSource [string] sources;
    SmmBTReward [monster] rewards; SmmBTEntry [int] initial;
    SmmBTTimedRequest [string] requests; SmmBTEvent [string] events;
    if (!file_to_map(sourceFile,skills) || count(skills)==0 || !file_to_map(rewardFile,rewards) || count(rewards)==0
        || !file_to_map(eventFile,requests) || count(requests)==0) abort("Cannot read nonempty timeline source, encounter and event forecasts.");
    if (initialFile!="-" && !file_to_map(initialFile,initial)) abort("Cannot read initial FIFO records; use - for an explicitly empty initial state.");
    foreach id, sk in skills {
        sources[id]=smmBTNativeSource(sk);
        if (!sources[id].known) abort("Timeline source has unsupported duration/reset metadata: "+id);
    }
    foreach id, request in requests {
        if (!(skills contains request.source)) abort("Unknown event source: "+id);
        SmmBTEvent event; event.offset=request.offset; event.source=request.source; event.target=request.target;
        event.input=request.input; event.carrier_value=request.carrier_value; event.valued=request.valued;
        foreach pool, units in smmRPSkillCosts(skills[request.source]) if (!pool.starts_with("banish.slot.")) event.costs[pool]=units;
        if (request.costs!="") foreach i, cost in request.costs.split_string(",") {
            string [int] fields=cost.split_string("=");
            if (count(fields)!=2 || !smmRPIdentifier(fields[0]) || !create_matcher("^[0-9]+$",fields[1]).find()
                || fields[1].to_int()<1 || (event.costs contains fields[0])) abort("Invalid or duplicate additional event cost: "+id);
            event.costs[fields[0]]=fields[1].to_int();
        }
        events[id]=event;
    }
    SmmBTPlan plan=smmBTSolve(sources,rewards,initial,events,horizon,smmRPLiveResources(),smmRPReservations(),smmRPDefaultContext(owner,0));
    if (!plan.valid) abort("Banish timeline refused: "+plan.error);
    print("Banish timeline forecast: "+plan.value+" Meat over the supplied baseline; "+plan.nodes+" nodes; "+(plan.optimal ? "optimal within supplied model" : "bounded result, search limit reached"),"blue");
    foreach step, id in plan.sequence print(step+": paid-turn offset "+events[id].offset+" — "+id+" / "+skills[events[id].source]+" / "+events[id].target);
    print("Read-only supplied-state forecast. No casts, acquisition, reservations, encounter-feasibility claims or account measurements are performed.");
}

SmmRPContext smmRPDefaultContext(string owner, int collection_budget) {
    SmmRPContext context;
    context.owner=owner;
    string turn_value=get_property("smm.TurnValue");
    boolean valid_turn=create_matcher("^[0-9]+(\\.[0-9]+)?$",turn_value).find() && turn_value.to_float()<=1000000000.0;
    context.turn_value=valid_turn ? turn_value.to_float() : 5000.0;
    context.collection=collection_budget > 0;
    context.collection_budget=collection_budget;
    string nodes=get_property("smmPlanner.nodeLimit");
    boolean valid_nodes=create_matcher("^[0-9]+$",nodes).find() && nodes.to_int()>=1 && nodes.to_int()<=1000000;
    context.node_limit=valid_nodes ? nodes.to_int() : 20000;
    return context;
}

// A target no banish can hold on stops the command before anything is solved or
// reserved. smmBTSolve makes the same check for banish-timeline.
void smmBanishPlan(string needFile,string priceFile,string owner,boolean reserve) {
    SmmRPBanishNeed [string] needs; SmmRPBanishPrice [skill] prices;
    if (!file_to_map(needFile,needs) || count(needs)==0 || !file_to_map(priceFile,prices) || count(prices)==0)
        abort("Cannot read nonempty banish need and source-price files.");
    string [monster] refused=smmRPBanishRefusals(needs);
    if (count(refused)>0) abort("Banish plan refused: Refused banish targets: "+smmRPBanishRefusalText(refused)+". Nothing was planned or reserved.");
    SmmRPBanishSource [string] sources=smmBanishSources(prices);
    SmmRPAction [string] actions=smmRPBanishCandidates(needs,sources);
    SmmRPResource [string] pools=smmRPLiveResources();
    SmmRPContext context=smmRPDefaultContext(owner,0);
    SmmRPPlan plan=smmRPSolve(actions,pools,smmRPReservations(),context);
    print("Banish horizons and benefits are explicit forecasts; only currently castable mapped monster sources are offered. No banish is cast.");
    smmRPReport(plan,actions,context);
    if (reserve && !smmRPReservePlan(plan,actions,pools,context)) abort("Banish allocation changed or could not be reserved.");
}

void smmRPStatus(boolean all) {
    SmmRPResource [string] pools=smmRPLiveResources();
    SmmRPReservation [int] reservations=smmRPReservations();
    string owner=get_property("smmPlanner.owner");
    if (owner == "") owner="legacy";
    print("Shared resource status — " + smmRPEpoch() + "; owner=" + owner, "blue");
    foreach id, pool in pools {
        int reserved=smmRPReservedForOthers(id,owner,reservations);
        if (!all && pool.remaining == 0 && reserved == 0) continue;
        print(id + ": " + pool.remaining + " remaining; " + reserved + " reserved for others; "
            + smmRPSpendable(id,owner,pools,reservations) + " spendable"
            + (pool.reason == "" ? "" : " (" + pool.reason + ")"));
    }
    foreach i, entry in reservations print("  reservation " + entry.owner + ": " + entry.resource + " × " + entry.units);
}

void smmRPReleaseOwner(string owner) {
    if (!smmRPIdentifier(owner)) abort("Owner must contain only letters, digits, dot, colon, underscore or dash.");
    SmmRPReservation [int] entries=smmRPReservations();
    foreach i, entry in entries if (entry.owner == owner) entries[i].units=0;
    smmRPSaveReservations(entries);
    print("Released reservations for " + owner);
}

SmmRPAction [string] smmRPReadRequests(string filename) {
    SmmRPRequest [string] requests;
    SmmRPAction [string] actions;
    if (!file_to_map(filename, requests) || count(requests) == 0) abort("Cannot read nonempty planner request file: " + filename);
    foreach id, r in requests {
        SmmRPAction action;
        action.description=r.description; action.limit=r.limit; action.eligible=r.eligible;
        action.valued=r.valued; action.direct_meat=r.direct_meat; action.loot_value=r.loot_value;
        action.adventure_delta=r.adventure_delta; action.avoided_cost=r.avoided_cost;
        action.input_cost=r.input_cost; action.displaced_value=r.displaced_value; action.future_cost=r.future_cost;
        action.goal=r.goal; action.missing=r.missing; action.collection_value=r.collection_value;
        action.choice_group=r.choice_group; action.choice=r.choice;
        if (r.costs != "") foreach i, part in split_string(r.costs, ",") {
            string [int] pair=split_string(part, "=");
            if (count(pair) != 2 || !smmRPIdentifier(pair[0]) || !create_matcher("^[0-9]+$",pair[1]).find()
                || pair[1].to_int() <= 0 || action.costs contains pair[0]) abort("Invalid or duplicate cost in " + id + ": " + part);
            action.costs[pair[0]]=pair[1].to_int();
        }
        actions[id]=action;
    }
    return actions;
}

void smmRPDemo() {
    SmmRPResource [string] pools;
    pools["carrier.free"]=new SmmRPResource("Compatible free fights",2,true,"");
    pools["sword.loot"]=new SmmRPResource("Sword replacements",1,true,"");
    SmmRPAction [string] actions;
    actions["a.tempting"]=smmRPNewAction("Best individual action, uses both carriers",1,100);
    actions["a.tempting"].costs["carrier.free"]=2;
    actions["a.tempting"].costs["sword.loot"]=1;
    actions["b.sword"]=smmRPNewAction("One replacement after native/familiar displacement",1,70);
    actions["b.sword"].costs["carrier.free"]=1;
    actions["b.sword"].costs["sword.loot"]=1;
    actions["c.bones"]=smmRPNewAction("Bone collection, alternative familiar",1,50);
    actions["c.bones"].costs["carrier.free"]=1;
    SmmRPReservation [int] reservations;
    SmmRPContext context=smmRPDefaultContext("demo",0);
    smmRPReport(smmRPSolve(actions,pools,reservations,context),actions,context);
    print("Demo uses synthetic values and performs no game actions or reservation writes.");
}

void smmRPUsage() {
    print("resources banish-timeline <sources> <encounters> <initial-or-dash> <events> <paid-horizon> <owner> — review timed FIFO/phylum alternatives");
    print("resources status [all] — cached live budgets and reservations");
    print("resources reserve <pool> <owner> <units> — replace that owner's reservation");
    print("resources release <owner> | clear — release reservations");
    print("resources owner <owner> — set caller identity for legacy skill selectors");
    print("resources plan <file.txt> <owner> <compatible-free-fights> [collection-Meat-budget]");
    print("resources reserve-plan <file.txt> <owner> <compatible-free-fights> [collection-Meat-budget]");
    print("resources marginal-values <file.txt> <owner> <compatible-free-fights> [collection-Meat-budget] — compare loss from each remaining resource unit");
    print("resources marginal-values-offline <file.txt> <resources.txt> <holds-or-dash> <owner> <turn-value> [collection-Meat-budget] — read-only supplied-state marginal comparison");
    print("resources setup-plan <actions> <setup-prices> <owner> <compatible-free-fights> — forecast verified free MP preparation before an economic block");
    print("resources funded-setup-plan <actions> <preparations> <resources> <holds-or-dash> <owner> <turn-value> <collection-budget> — read-only supplied-state financing forecast");
    print("resources demo — synthetic competing allocations; no game actions");
    print("resources banish-plan <needs.txt> <prices.txt> <owner> — compare complete banish horizons; no execution");
    print("resources reserve-banish-plan <needs.txt> <prices.txt> <owner> — reserve a reviewed live allocation");
}

boolean smmRPNatural(string input) {
    return create_matcher("^[0-9]+$",input).find() && input.to_int() >= 0;
}

void main(string arguments) {
    arguments=replace_all(create_matcher("^\\s+|\\s+$",arguments),"");
    string [int] args=split_string(arguments,"\\s+");
    if (arguments == "" || args[0] == "status") {
        smmRPStatus(count(args)>1 && args[1] == "all"); return;
    }
    if (args[0] == "demo") { smmRPDemo(); return; }
    if (args[0]=="funded-setup-plan" && count(args)==8 && smmRPIdentifier(args[5]) && smmRPNatural(args[6]) && smmRPNatural(args[7])) {
        SmmRPAction [string] actions=smmRPReadRequests(args[1]);
        SmmRPSetupRequest [string] requests; SmmRPPreparation [string] preparations;
        SmmRPResource [string] pools; SmmRPReservation [int] holds;
        if (!file_to_map(args[2],requests) || count(requests)==0 || !file_to_map(args[3],pools) || count(pools)==0)
            abort("Cannot read nonempty preparation and physical resource forecasts.");
        if (args[4]!="-" && !file_to_map(args[4],holds)) abort("Cannot read supplied holds; use - for an explicitly empty ledger.");
        foreach id, request in requests preparations[id]=smmRPSetupModel(request);
        int budget=args[7].to_int();
        SmmRPContext context=new SmmRPContext(args[5],args[6].to_int(),budget>0,budget,20000);
        SmmRPPreparedPlan plan=smmRPSolveFundedPrepared(actions,preparations,pools,holds,context);
        if (!plan.valid) abort("Funded preparation forecast refused: "+plan.error);
        print("Funded block forecast: economic "+plan.economic+" Meat; objective "+plan.objective+"; collection loss funding "+plan.collection_spent+" / "+budget
            +"; "+plan.nodes+" total nodes; "+(plan.optimal ? "optimal within supplied staged model" : "bounded search result"),"blue");
        foreach step, id in plan.preparations print("First "+step+": "+id+" — "+preparations[id].description);
        smmRPReport(plan.allocation,actions,context);
        print("Read-only supplied-state forecast. Setup costs are deducted above; the downstream allocation excludes them. No live reads, purchases, casts or reservations. Observe setup and replan before spending future capacity.");
        return;
    }
    if (args[0]=="setup-plan" && count(args)==5 && smmRPIdentifier(args[3]) && smmRPNatural(args[4])) {
        SmmRPAction [string] actions=smmRPReadRequests(args[1]);
        SmmRPPrepPrice [string] prices;
        if (!file_to_map(args[2],prices) || count(prices)==0) abort("Cannot read explicit preparation opportunity prices.");
        SmmRPResource [string] pools=smmRPLiveResources();
        pools["carrier.free"]=new SmmRPResource("Caller-verified compatible free fights",args[4].to_int(),true,"");
        SmmRPReservation [int] holds=smmRPReservations(); SmmRPContext context=smmRPDefaultContext(args[3],0);
        SmmRPPreparation [string] preparations=smmRPNativePreparations(pools,prices,args[3],holds);
        SmmRPPreparedPlan prepared=smmRPSolvePrepared(actions,preparations,pools,holds,context);
        if (!prepared.valid) abort("Preparation forecast refused: "+prepared.error);
        print("Full block forecast after preparation opportunity cost: "+prepared.economic+" Meat; "+prepared.nodes+" total nodes; "+(prepared.optimal ? "optimal within supplied staged model" : "bounded search result"),"blue");
        foreach step, id in prepared.preparations print("First "+step+": "+preparations[id].description);
        smmRPReport(prepared.allocation,actions,context);
        print("Read-only forecast. Execute and verify each preparation, then replan against observed capacity before reserving or spending future outputs.");
        return;
    }
    if (args[0]=="banish-timeline" && count(args)==7 && smmRPNatural(args[5]) && smmRPIdentifier(args[6])) {
        smmBTTimeline(args[1],args[2],args[3],args[4],args[5].to_int(),args[6]); return;
    }
    if (args[0] == "clear" && count(args)==1) {
        SmmRPReservation [int] empty;
        smmRPSaveReservations(empty); print("Cleared shared reservations."); return;
    }
    if (args[0] == "release" && count(args)==2) { smmRPReleaseOwner(args[1]); return; }
    if (args[0] == "owner" && count(args)==2 && smmRPIdentifier(args[1])) {
        set_property("smmPlanner.owner",args[1]); print("Shared planner owner=" + args[1]); return;
    }
    if (args[0] == "reserve" && count(args)==4 && smmRPNatural(args[3])) {
        if (!smmRPReserve(args[1],args[2],args[3].to_int())) abort("Reservation rejected: unknown/unavailable pool, invalid owner or insufficient unreserved units.");
        print("Reserved " + args[3] + " " + args[1] + " for " + args[2]); return;
    }
    if ((args[0]=="banish-plan" || args[0]=="reserve-banish-plan") && count(args)==4 && smmRPIdentifier(args[3])) {
        smmBanishPlan(args[1],args[2],args[3],args[0]=="reserve-banish-plan"); return;
    }
    if (args[0]=="marginal-values-offline" && (count(args)==6 || count(args)==7) && smmRPIdentifier(args[4]) && smmRPNatural(args[5]) && (count(args)==6 || smmRPNatural(args[6]))) {
        SmmRPAction [string] actions=smmRPReadRequests(args[1]);
        SmmRPResource [string] pools; SmmRPReservation [int] holds;
        if (!file_to_map(args[2],pools) || count(pools)==0) abort("Cannot read nonempty supplied resource capacities.");
        if (args[3]!="-" && !file_to_map(args[3],holds)) abort("Cannot read supplied holds; use - for an explicitly empty ledger.");
        int budget=count(args)==7 ? args[6].to_int() : 0;
        SmmRPContext context=new SmmRPContext(args[4],args[5].to_int(),budget>0,budget,20000);
        foreach pool, quote in smmRPMarginals(actions,pools,holds,context)
            print(pool+": "+(quote.known ? "economic delta "+quote.economic+" Meat; objective delta "+quote.objective : "unknown")+"; "+quote.reason);
        print("Read-only supplied-state marginal forecast; no live reads, account measurements, reservations or game actions performed.");
        return;
    }
    if ((args[0] == "plan" || args[0] == "reserve-plan" || args[0]=="marginal-values") && (count(args)==4 || count(args)==5) && smmRPIdentifier(args[2])
        && smmRPNatural(args[3]) && (count(args)==4 || smmRPNatural(args[4]))) {
        SmmRPAction [string] actions=smmRPReadRequests(args[1]);
        SmmRPResource [string] pools=smmRPLiveResources();
        pools["carrier.free"]=new SmmRPResource("Caller-verified compatible free fights",args[3].to_int(),true,"");
        SmmRPContext context=smmRPDefaultContext(args[2],count(args)==5 ? args[4].to_int() : 0);
        if (args[0]=="marginal-values") {
            foreach pool, quote in smmRPMarginals(actions,pools,smmRPReservations(),context)
                print(pool+": "+(quote.known ? "economic delta "+quote.economic+" Meat; objective delta "+quote.objective : "unknown")+"; "+quote.reason);
            print("Forecasts for this supplied model only; no account measurements, reservations or game actions performed.");
            return;
        }
        SmmRPPlan plan=smmRPSolve(actions,pools,smmRPReservations(),context);
        print("Free carriers are a supplied forecast; target eligibility and prices come from the request file.");
        smmRPReport(plan,actions,context);
        if (args[0] == "reserve-plan") {
            if (!smmRPReservePlan(plan,actions,pools,context)) abort("Plan changed or could not be reserved; replan against current state.");
            print("Reserved selected live resource costs for " + context.owner + ".");
        }
        return;
    }
    smmRPUsage();
}
