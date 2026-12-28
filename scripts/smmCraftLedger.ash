import <smmResourcePlanner.ash>
// Shared by Daily and standalone Museum callers. No Daily imports.
// Persist only evidence and identifiers, never request URLs or session data.
string smmCraftFileOverride;
string smmCraftFile(boolean backup) {
    string name=smmCraftFileOverride!="" ? smmCraftFileOverride : "smm-freecraft-ledger-v1-"+my_id();
    return name+(backup ? ".bak.txt" : ".txt");
}

string smmCraftCanonical(string [string] state) {
    buffer b;
    foreach key,v in state if (key!="trailer") b.append(url_encode(key)+"="+url_encode(v)+"&");
    return b.to_string();
}

boolean smmCraftRead(string [string] state) {
    clear(state);
    string [string] other;
    file_to_map(smmCraftFile(false),state);
    file_to_map(smmCraftFile(true),other);
    if (count(state)==0 && count(other)==0)
        return file_to_buffer(smmCraftFile(false)).length()==0 && file_to_buffer(smmCraftFile(true)).length()==0
            && (smmCraftFileOverride!="" || get_property("smm.daily.craftLedgerPresent")!="true");
    return state["schema"]=="v1" && state["generation"].to_int()>0
        && state["trailer"]=="end-"+smmCraftCanonical(state)
        && state["trailer"]==other["trailer"] && smmCraftCanonical(state)==smmCraftCanonical(other);
}

boolean smmCraftSave(string [string] state) {
    string [string] disk;
    if (!smmCraftRead(disk) || state["generation"]!=disk["generation"]) return false;
    state["schema"]="v1";
    state["generation"]=(state["generation"].to_int()+1).to_string();
    state["trailer"]="end-"+smmCraftCanonical(state);
    if (!map_to_file(state,smmCraftFile(true)) || !map_to_file(state,smmCraftFile(false))) return false;
    if (!smmCraftRead(disk) || disk["trailer"]!=state["trailer"]) return false;
    if (smmCraftFileOverride=="" && get_property("smm.daily.craftLedgerPresent")!="true")
        set_property("smm.daily.craftLedgerPresent","true");
    return true;
}

// No adapter has both a pinned no-replay proof and captured receipt fixtures.
// This allowlist is intentionally empty. A setting alone cannot supply proof.
boolean smmCraftTransport(string operation) {
    if (get_property("retryFailedNetworkRequests")!="false") return false;
    return false;
}

boolean smmCraftBlocked(string [string] state) {
    return state["active"]!="" || state["redress"]!="" || state["halt"]!="" || state["lease"]!="";
}

string smmCraftHoldKey(item it) { return "smm.daily.freeCraftsHold."+it.to_int(); }
string smmCraftMuseumKey(item it) { return "smm.IR.museumHold."+it.to_int(); }

// Store transitions by contribution ID. Membership in the proven chain, not
// monotonicity, permits restoring settings lost before the client saved them.
boolean smmCraftTarget(string [string] state, string id, string key, int previous, int target) {
    string entry="mirror."+key;
    string contribution="posted."+id+"."+key;
    string delta=previous+":"+target;
    if (state contains contribution) return state[contribution]==delta;
    if ((state contains entry) && state[entry]!=previous.to_string()) return false;
    state[contribution]=delta;
    state["known."+key+"."+previous]="1";
    state[entry]=target.to_string();
    return true;
}

boolean smmCraftProven(string [string] state, string key, int current) {
    return state["mirror."+key]==current.to_string() || state["known."+key+"."+current]=="1";
}

string [string] smmCraftFixturePrefs;
int smmCraftStopAfter=-1;
string smmCraftPref(string key) {
    return smmCraftFileOverride!="" ? smmCraftFixturePrefs[key] : get_property(key);
}
boolean smmCraftReplay(string [string] state, boolean sameDay) {
    boolean [string] pending;
    foreach field,v in state if (field.starts_with("mirror.")) {
        string key=field.substring(7);
        if (!create_matcher("^(_smm[.]spend[.](spent|logAdjustment)|_smm[.]daily[.]freeCrafts(Cash|UntradeableCash|PlansUsed)|smm[.](IR[.]museumHold|daily[.]freeCraftsHold)[.][0-9]+)$",key).find()) return false;
        if (!sameDay && key.starts_with("_")) continue;
        string raw=smmCraftPref(key);
        if ((raw!="" && !raw.is_integer()) || !v.is_integer() || !smmCraftProven(state,key,raw.to_int())) return false;
        if (raw.to_int()!=v.to_int()) pending[key]=true;
    }
    string historyKey="smm.IR.lastMuseumDeposit";
    string history=smmCraftPref(historyKey);
    boolean restoreHistory=sameDay && state["historyTarget"]!="" && history!=url_decode(state["historyTarget"]);
    if (restoreHistory && state["historyBefore."+url_encode(history)]!="1") return false;
    foreach key in pending {
        if (smmCraftFileOverride!="") {
            if (smmCraftStopAfter==0) return false;
            smmCraftStopAfter-=1;
            smmCraftFixturePrefs[key]=state["mirror."+key];
        } else set_property(key,state["mirror."+key]);
        if (smmCraftPref(key)!=state["mirror."+key]) return false;
    }
    if (restoreHistory) {
        string target=url_decode(state["historyTarget"]);
        if (smmCraftFileOverride!="") smmCraftFixturePrefs[historyKey]=target;
        else set_property(historyKey,target);
        if (smmCraftPref(historyKey)!=target) return false;
    }
    return true;
}

// Start at the first observed shared change, before its preference writes.
// Never assume that zero was a persisted baseline for an unknown prior spend.
boolean smmCraftSharedContribution(string [string] state, string epoch, int cost, int adjustment) {
    if (smmCraftBlocked(state) || epoch=="" || (state["epoch"]!="" && state["epoch"]!=epoch)) return false;
    state["epoch"]=epoch;
    string id="shared."+(state["generation"].to_int()+1);
    string spent="_smm.spend.spent";
    string signedKey="_smm.spend.logAdjustment";
    int before=smmCraftPref(spent).to_int();
    int prior=smmCraftPref(signedKey).to_int();
    if (cost<0 || before>2147483647-cost) return false;
    return smmCraftTarget(state,id,spent,before,before+cost) &&
        smmCraftTarget(state,id,signedKey,prior,prior+adjustment) && smmCraftSave(state) && smmCraftReplay(state,true);
}

boolean smmCraftHoldTargets(string [string] state, string id, item it, int craft, int museum, int afterCraft, int afterMuseum) {
    return smmCraftTarget(state,id,smmCraftHoldKey(it),craft,max(0,afterCraft))
        && smmCraftTarget(state,id,smmCraftMuseumKey(it),museum,max(0,afterMuseum));
}

boolean smmCraftSetHolds(item it, int craft, int museum) {
    string [string] state;
    if (!smmCraftRead(state) || smmCraftBlocked(state)) return false;
    int old=get_property(smmCraftHoldKey(it)).to_int();
    int held=get_property(smmCraftMuseumKey(it)).to_int();
    if (old==0 && craft==0 && !(state contains ("mirror."+smmCraftHoldKey(it)))) {
        set_property(smmCraftMuseumKey(it),museum);
        return get_property(smmCraftMuseumKey(it)).to_int()==museum;
    }
    if (state["epoch"]=="") state["epoch"]=smmGameDate()+":"+my_ascensions()+":"+my_id();
    return smmCraftHoldTargets(state,"hold."+(state["generation"].to_int()+1),it,old,held,craft,museum)
        && smmCraftSave(state) && smmCraftReplay(state,false);
}

boolean smmCraftNeedsSync(item it) {
    if (get_property(smmCraftHoldKey(it)).to_int()>0) return true;
    string [string] state;
    return !smmCraftRead(state) || smmCraftBlocked(state) || state["mirror."+smmCraftHoldKey(it)].to_int()>0;
}

record SmmSpendReceipt {
    string id;
    string status;
    int received;
    int charged;
    int adjustment;
    boolean freeze;
};

SmmSpendReceipt smmCraftObserve(string id, int requested, int price, string evidence, int parsed,
        int received, int paid, int logged, int priorAdjustment) {
    SmmSpendReceipt r;
    r.id=id; r.received=received; r.freeze=true; r.status="ambiguous";
    r.charged=max(0,max(paid,logged));
    r.adjustment=priorAdjustment+logged-r.charged;
    if (requested<=0 || price<=0 || received>requested || paid>to_float(requested)*price || logged>to_float(requested)*price) {
        r.status="invariant";
        return r;
    }
    if (evidence=="rejected" && parsed==0 && received==0 && paid==0 && logged==0) r.status="rejected";
    else if (evidence=="accepted" && received>0 && parsed==received && paid==to_float(received)*price && logged==paid)
        r.status=received==requested ? "filled" : "partial";
    else return r;
    r.freeze=false;
    return r;
}

string smmCraftBegin(string [string] state, string epoch, string task, int begin, string kind, item it,
        int qty, int limit, string outfit, string fingerprint) {
    boolean standalone=kind=="deposit" && task=="" && begin==0;
    if (smmCraftBlocked(state) || epoch=="" || (!standalone && (task=="" || begin<1)) || qty<1 || limit<0 ||
        (state["epoch"]!="" && state["epoch"]!=epoch) || qty*to_float(limit)>2147483647) return "";
    string origin=standalone ? "" : epoch+"/"+task+"/"+begin;
    if (state["candidate"]!="" && state["candidate"]!=origin) return "";
    if (!standalone) {
        state["candidate"]=origin;
        state["remaining"]="true";
        state["checkpointPending"]=origin;
    }
    state["epoch"]=epoch;
    int seq=state["lastSeq"].to_int()+1;
    state["lastSeq"]=seq.to_string();
    string id="op."+seq;
    state["active"]=id;
    state[id+".origin"]=standalone ? "standalone" : origin;
    state[id+".marker"]=epoch+"/"+seq;
    state[id+".kind"]=kind;
    state[id+".item"]=it.to_int().to_string();
    state[id+".qty"]=qty.to_string();
    state[id+".limit"]=limit.to_string();
    state[id+".maximum"]=(limit*qty).to_string();
    if (kind=="deposit") state[id+".history"]="v"+url_encode(smmCraftPref("smm.IR.lastMuseumDeposit"));
    state[id+".craft"]=smmCraftPref(smmCraftHoldKey(it)).to_int().to_string();
    state[id+".museum"]=smmCraftPref(smmCraftMuseumKey(it)).to_int().to_string();
    state[id+".inventory"]=item_amount(it).to_string();
    state[id+".case"]=smmCraftFileOverride!="" ? "0" : display_amount(it).to_string();
    state[id+".meat"]=my_meat().to_string();
    state[id+".adv"]=my_adventures().to_string();
    state[id+".outfit"]=url_encode(outfit);
    state[id+".inputs"]=url_encode(fingerprint);
    state[id+".spentBefore"]=smmCraftPref("_smm.spend.spent").to_int().to_string();
    state[id+".adjustBefore"]=smmCraftPref("_smm.spend.logAdjustment").to_int().to_string();
    state[id+".dailyBefore"]=smmCraftPref("_smm.daily.freeCraftsCash").to_int().to_string();
    state[id+".status"]="pending";
    return smmCraftSave(state) ? id : "";
}

boolean smmCraftBook(string [string] state, SmmSpendReceipt r, int logged, int spent, int adjustment, int daily, boolean untradeable, int utilitySpent) {
    string id=r.id;
    if (id=="" || state["active"]!=id || state[id+".status"]!="pending" ||
        state[id+".spentBefore"].to_int()!=spent || state[id+".dailyBefore"].to_int()!=daily ||
        state[id+".adjustBefore"].to_int()!=adjustment || r.charged<0 ||
        spent>2147483647-r.charged || daily>2147483647-r.charged) return false;
    state[id+".received"]=r.received.to_string();
    state[id+".logged"]=logged.to_string();
    state[id+".charge"]=r.charged.to_string();
    state[id+".status"]=r.status;
    state[id+".adjustment"]=r.adjustment.to_string();
    if (!smmCraftTarget(state,id,"_smm.spend.spent",spent,spent+r.charged)
        || !smmCraftTarget(state,id,"_smm.spend.logAdjustment",adjustment,adjustment+logged-r.charged)
        || !smmCraftTarget(state,id,"_smm.daily.freeCraftsCash",daily,daily+r.charged)
        || (untradeable && !smmCraftTarget(state,id,"_smm.daily.freeCraftsUntradeableCash",utilitySpent,utilitySpent+r.charged))) return false;
    state["checkpointPending"]=state["candidate"];
    if (r.freeze) state["halt"]=id;
    else remove state["active"];
    return smmCraftSave(state) && smmCraftReplay(state,true);
}


// A parsed store row is only a quote. It is never evidence of a purchase.
record SmmCraftStore { int store; int price; int stock; int allowance; };
SmmCraftStore [int] smmCraftStores(string html, item it, int limit, int own, boolean [int] forbidden) {
    SmmCraftStore [int] rows;
    boolean [int] seen;
    int product;
    matcher tr=create_matcher("(?is)<tr\\b[^>]*>.*?</tr>",html);
    while (tr.find()) {
        string row=tr.group(0);
        if (row.contains_text("item_")) {
            matcher header=create_matcher('id="item_([0-9]+)"',row);
            product=header.find() ? header.group(1).to_int() : 0;
        }
        if (product!=it.to_int() || row.contains_text("graybelow limited")) continue;
        matcher link=create_matcher('mallstore.php\\?whichstore=([0-9]+)&(?:amp;)?searchitem=([0-9]+)&(?:amp;)?searchprice=([0-9]+)"',row);
        matcher stock=create_matcher('stock">([0-9,]+)<',row);
        if (!link.find() || !stock.find() || link.group(2).to_int()!=product) continue;
        int store=link.group(1).to_int();
        int price=link.group(3).to_int();
        if (store<1 || store==own || forbidden[store] || seen[store] || price<100 || price>limit || price>999999999) continue;
        int n=stock.group(1).replace_string(",","").to_string().to_int();
        matcher perDay=create_matcher("Limit ([0-9,]+) /",row);
        int allowance=perDay.find() ? perDay.group(1).replace_string(",","").to_string().to_int() : (row.contains_text("Limit") ? 0 : n);
        if (n<=0 || allowance<=0) continue;
        rows[count(rows)]=new SmmCraftStore(store,price,n,allowance);
        seen[store]=true;
    }
    sort rows by value.price;
    return rows;
}

int smmCraftOrderQty(SmmCraftStore row, int remaining, int cash) {
    if (row.price<1 || remaining<1 || cash<row.price) return 0;
    return max(0,min(min(remaining,cash/row.price),min(row.stock,row.allowance)));
}

record SmmCraftReply { string html; int received; int paid; int logged; boolean error; };
SmmSpendReceipt smmCraftParse(string id, item it, int qty, int price, SmmCraftReply reply, int prior) {
    string evidence="unknown";
    int parsed;
    if (!reply.error) {
        matcher acquired=create_matcher('rel="id=([0-9]+)&[^"]*&n=([0-9]+)&[^"]*"',reply.html);
        matcher cost=create_matcher("You spent ([0-9,]+) Meat\\.",reply.html);
        if (acquired.find() && acquired.group(1).to_int()==it.to_int() && cost.find() &&
            cost.group(1).replace_string(",","").to_string().to_int()==reply.paid && reply.html.contains_text("You acquire")) {
            parsed=acquired.group(2).to_int();
            if (!acquired.find() && !cost.find()) evidence="accepted";
        } else if (reply.html=="This store doesn't have that item at that price. Perhaps someone beat you to it, or the shop owner changed the price of the item.")
            evidence="rejected";
    }
    return smmCraftObserve(id,qty,price,evidence,parsed,reply.received,reply.paid,reply.logged,prior);
}

// The fixture adapter consumes supplied observations only. It has no URL,
// network callback or access to a real account. A crash leaves intent on disk.
SmmSpendReceipt smmCraftFixtureOrder(string epoch, string task, int begin, item it, int requested, int budget,
        SmmCraftStore [int] rows, SmmCraftReply [int] replies, int [int] submissions) {
    SmmSpendReceipt result;
    result.freeze=true;
    if (!smmCraftFileOverride.starts_with("test-craft-") || my_id().to_int()>0) return result;
    string [string] initial;
    if (!smmCraftRead(initial) || smmCraftBlocked(initial)) return result;
    int remaining=requested;
    int charged;
    foreach i,row in rows {
        int qty=smmCraftOrderQty(row,remaining,budget);
        if (qty<=0) continue;
        result=new SmmSpendReceipt();
        result.freeze=true;
        result.status="ambiguous";
        string [string] state;
        if (!smmCraftRead(state) || smmCraftBlocked(state) || !smmCraftReplay(state,true)) return result;
        string id=smmCraftBegin(state,epoch,task,begin,"mall",it,qty,row.price,"fixture",row.store.to_string());
        if (id=="") return result;
        result.id=id;
        submissions[count(submissions)]=qty;
        if (!(replies contains i)) return result;
        int prior=state[id+".adjustBefore"].to_int();
        result=smmCraftParse(id,it,qty,row.price,replies[i],prior);
        if (!smmCraftBook(state,result,replies[i].logged,state[id+".spentBefore"].to_int(),prior,
            state[id+".dailyBefore"].to_int(),false,0)) result.freeze=true;
        if (result.freeze) return result;
        remaining-=result.received;
        budget-=result.charged;
        charged+=result.charged;
        if (remaining==0 || result.status=="partial") break;
    }
    // Individual store receipts remain unchanged. Report the entire order.
    if (requested>0) {
        result.received=requested-remaining;
        result.charged=charged;
        result.status=remaining==0 ? "filled" : "partial";
        result.freeze=false;
    }
    return result;
}

SmmSpendReceipt smmCraftFixtureOrder(string epoch, int begin, item it, int requested, int budget,
        SmmCraftStore [int] rows, SmmCraftReply [int] replies, int [int] submissions) {
    return smmCraftFixtureOrder(epoch,"close.spend",begin,it,requested,budget,rows,replies,submissions);
}

// A verified create owns only the retained part of the yield. Any sale copies
// remain ordinary surplus even if the later listing fails.
boolean smmCraftSettleOutput(string [string] state, string id, item it, int gained,
        int direct, int retained, int sale, int milestoneSpend, boolean lastChild) {
    if (id=="" || state[id+".kind"]!="create" || state[id+".item"]!=it.to_int().to_string() ||
        gained!=state[id+".qty"].to_int() || gained<=0 || min(direct,min(retained,sale))<0 ||
        direct+retained+sale!=gained || milestoneSpend<0) return false;
    if (state[id+".status"]=="verified") return smmCraftReplay(state,false);
    if (state["active"]!=id || state[id+".status"]!="pending") return false;
    int old=state[id+".craft"].to_int();
    int museum=state[id+".museum"].to_int();
    int held=direct+retained;
    if (held>0 && !smmCraftHoldTargets(state,id,it,old,museum,old+held,museum+held)) return false;
    string key="product."+state["epoch"]+"."+it.to_int();
    state[key+".completed"]=(state[key+".completed"].to_int()+1).to_string();
    state[key+".milestoneSpend"]=(state[key+".milestoneSpend"].to_int()+milestoneSpend).to_string();
    state[id+".status"]="verified";
    state[id+".retained"]=held.to_string();
    state[id+".sale"]=sale.to_string();
    state["checkpointPending"]=state[id+".origin"];
    state["remaining"]=(!lastChild).to_string();
    remove state["active"];
    return smmCraftSave(state) && smmCraftReplay(state,false);
}
