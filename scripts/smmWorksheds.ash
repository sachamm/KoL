import <smmUtils.ash>
import <smmWorkshedGoods.ash>
import <smmChoir.ash>
import <smmLocketRefusals.ash>

record SmmWorkshedValue {
    int horizon;
    float net;
    int measured;
    string evidence;
    string context;
};

boolean smmWorkshedFresh(SmmWorkshedValue row,int horizon,string context,int now,int age) {
    return horizon>0 && row.horizon==horizon && row.context==context && context!="" && row.evidence!=""
        && row.measured>0 && row.measured<=now && age>0 && now-row.measured<=age;
}

item smmWorkshedPick(item current,SmmWorkshedValue [item] values,boolean [item] owned,int horizon,string context,int now,int age) {
    if (current==$item[none] || !(values contains current) || !smmWorkshedFresh(values[current],horizon,context,now,age)) return $item[none];
    item best=current;
    foreach it, row in values if (owned[it] && smmWorkshedFresh(row,horizon,context,now,age)
        && row.net>values[best].net) best=it;
    return best; // ties keep the installed workshed and its daily change
}

string smmWorkshedContext() {
    // Values-file forecasts are one-off installs in an exact context. Leaving
    // the Asdon no longer drives first (#611): fuel and driving belong to the
    // visit's own load, never to a switch. "return" marks forecasts made under
    // that rule, so older ones no longer match.
    return "return:"+my_id()+":"+my_path().to_int()+":"+get_workshed().to_int()+":"+get_property("_workshedItemUsed")
        +":"+get_property("_takerSpaceSuppliesDelivered")+":"+get_property("takerSpaceSpice")+":"+get_property("takerSpaceRum")
        +":"+get_property("takerSpaceAnchor")+":"+get_property("takerSpaceMast")+":"+get_property("takerSpaceSilk")+":"+get_property("takerSpaceGold")
        +":"+get_property("trainsetPosition")+":"+get_property("trainsetConfiguration");
}

// The worksheds a script may install (#647): the five owned workshed IoTMs
// other than Hell's Bell Choir. The portable Mayo Clinic is not owned (#626).
// The Choir is never a keeper: it is on kSmmWorkshedVisitorOnly, which only the
// visit scheduler reads. The boxed Choir is on no list (#615).
boolean [item] kSmmWorkshedAllowed = $items[
    model train set,
    TakerSpace letter of Marque,
    Asdon Martin keyfob (on ring),
    cold medicine cabinet,
    diabolic pizza cube
];
boolean [item] kSmmWorkshedVisitorOnly = $items[Hell's Bell Choir];
boolean smmWorkshedVisitorAllowed(item it) { return (kSmmWorkshedAllowed contains it) || (kSmmWorkshedVisitorOnly contains it); }

string smmWorkshedTrim(string s) {
    matcher m = create_matcher("^\\s*(.*?)\\s*$", s);
    return m.find() ? m.group(1) : s;
}

item smmWorkshedDefaultFallback(item current, string configuredTarget) {
    // no setting keeps the Choir in
    if (current == $item[Hell's Bell Choir]) return $item[model train set];
    string trimmed = smmWorkshedTrim(configuredTarget);
    string clean = to_lower_case(trimmed);
    if (clean == "keep" || clean == "none") return current;
    if (trimmed != "") {
        item want = trimmed.to_item();
        if (kSmmWorkshedAllowed contains want) return want;
    }
    return current == $item[Asdon Martin keyfob (on ring)] ? $item[model train set] : current;
}

int smmWorkshedOwnedCopies(int invCount, int closetCount, int storageCount, boolean canWithdrawStorage) {
    return max(0, invCount) + max(0, closetCount) + (canWithdrawStorage ? max(0, storageCount) : 0);
}

item smmWorkshedTarget(item fallback) {
    if (get_workshed()==$item[Hell's Bell Choir]) return $item[model train set]; // nor does a values file
    string file=get_property("smm.workshed.valuesFile");
    if (file=="") return fallback;
    if (my_id()<1 || get_property("_workshedItemUsed").to_boolean()) return $item[none];
    SmmWorkshedValue [item] values;
    if (!file_to_map(file,values)) return $item[none];
    // Owned means held where a script may take it from: inventory, the closet,
    // or Hagnk's when storage can be used (#647; the cabinet was in storage).
    boolean [item] owned;
    foreach it in kSmmWorkshedAllowed
        owned[it]=smmWorkshedOwnedCopies(item_amount(it),closet_amount(it),storage_amount(it),can_interact())>0;
    int horizon=my_adventures();
    int days=get_property("smm.workshed.maxAgeDays")=="" ? 30 : min(365,max(1,get_property("smm.workshed.maxAgeDays").to_int()));
    return smmWorkshedPick(get_workshed(),values,owned,horizon,smmWorkshedContext(),now_to_int()/1000,days*86400);
}

string smmWorkshedReadyFrom(boolean usedToday, item current, item target, int ownedCopies, boolean takerDelivered, boolean usingValuesFile) {
    if (usedToday) return "the workshed was already changed today";
    if (target==$item[none]) return "workshed values need a fresh evidenced baseline and matching horizon/context";
    if (target==current) return "the installed workshed is preferred";
    if (ownedCopies<1) return "the preferred workshed is not owned in inventory/closet/storage";
    if (usingValuesFile && current==$item[TakerSpace letter of Marque] && !takerDelivered) return "collect the TakerSpace delivery before replacing it";
    return "";
}

item smmWorkshedKeeperFrom(string configuredTarget);
string smmWorkshedScheduledId();

// The fallback target: with a scheduled visitor installed (#611), the keeper,
// so the stage 3 task is the return's backstop even with a blank target.
item smmWorkshedFallbackFrom(item current, string configuredTarget, string scheduledVisitor) {
    if (current==$item[Hell's Bell Choir]) return $item[model train set];
    item keeper=smmWorkshedKeeperFrom(configuredTarget);
    if (keeper!=$item[none] && current!=$item[none] && current!=keeper && scheduledVisitor==current.to_int().to_string()) return keeper;
    return smmWorkshedDefaultFallback(current, configuredTarget);
}

string smmWorkshedReady() {
    item current=get_workshed();
    if (current==$item[Hell's Bell Choir] && smmChoirPendingFrom(get_property(kSmmChoirMorningProp), smmGameDate(), get_property(kSmmChoirDemonsProp)))
        return kSmmChoirArmedText;
    item fallback=smmWorkshedFallbackFrom(current, get_property("smm.workshed.target"), smmWorkshedScheduledId());
    item target=smmWorkshedTarget(fallback);
    int owned=target==$item[none] ? 0 : smmWorkshedOwnedCopies(item_amount(target), closet_amount(target), storage_amount(target), can_interact());
    return smmWorkshedReadyFrom(
        get_property("_workshedItemUsed").to_boolean(),
        current,
        target,
        owned,
        get_property("_takerSpaceSuppliesDelivered").to_boolean(),
        get_property("smm.workshed.valuesFile")!=""
    );
}

// How to leave an open choice after visiting TakerSpace (choice 1537):
// "choice2" when exit option 2 exists, "walk" to walk away via main.php,
// or "" to refuse touching an unexpected or non-walk-away choice (#808).
string smmWorkshedTakerChoiceAction(int choiceId, boolean hasExit2, boolean canWalk) {
    if (choiceId != 1537) return "";
    if (hasExit2) return "choice2";
    if (canWalk) return "walk";
    return "";
}

boolean smmWorkshedCollectTakerSpace() {
    if (get_workshed()!=$item[TakerSpace letter of Marque]) return true;
    if (get_property("_takerSpaceSuppliesDelivered").to_boolean()) return true;
    if (my_id()<1 || current_round()>0 || handling_choice()) return false;
    visit_url("campground.php?action=workshed");
    if (handling_choice()) {
        string action = smmWorkshedTakerChoiceAction(last_choice(), (available_choice_options() contains 2), can_walk_from_choice());
        if (action == "choice2") run_choice(2);
        else if (action == "walk") visit_url("main.php");
        else return false;
    }
    return !handling_choice() && get_property("_takerSpaceSuppliesDelivered").to_boolean();
}

// Installs an owned workshed without buying it: from inventory, the closet,
// or Hagnk's when storage can be used. True only when the game confirms the
// install and no turn, adventure or Meat was spent.
boolean smmWorkshedInstallOwned(item target) {
    if (target==$item[none] || current_round()>0 || handling_choice() || get_property("_workshedItemUsed").to_boolean()) return false;
    if (item_amount(target)<1) {
        if (closet_amount(target)>0) {
            if (!take_closet(1,target)) return false;
        } else if (can_interact() && storage_amount(target)>0) {
            if (!take_storage(1,target)) return false;
        } else return false;
    }
    int turns=total_turns_played(); int adventures=my_adventures(); int meat=my_meat();
    boolean installed=use(1,target);
    return installed && get_workshed()==target && get_property("_workshedItemUsed").to_boolean()
        && total_turns_played()==turns && my_adventures()==adventures && my_meat()==meat;
}

// ---------------------------------------------------------------------------
// Visits (workshed plan 4.1, 4.2, 4.3 and 9; follow-up 3, #611).
//
// The keeper (smm.workshed.target, the model train set) stays in for every
// fight. A visitor is installed in the evening with that day's change and put
// back before the next day's first fight with the next day's change, so it is
// harvested on both days and the keeper misses no fight.
//
// The return is the one path every caller (the run-start hook, the stage 3
// workshed task, smmUnrestricted.ash) uses to put the keeper back. It harvests
// what takes no turn, leaves an open workshed choice and installs the keeper
// whether or not the harvest worked. It never buys, never drives the Asdon and
// never aborts. While a scheduled visitor is installed, its item id is in
// smm.workshed.scheduledVisitor; KoLUtils reads it to keep its automatic
// refuels, drives and consults off the visitor, and the scheduler clears it
// around its own harvest.
//
// Everything that touches the game goes through smmWorkshedIo(), which the
// tests replace (smmWorkshedTestIo).

string kSmmWorkshedLockProp = "smm.workshed.scheduledVisitor";
string kSmmWorkshedOpenProp = "smm.workshed.visitOpen"; // "<item id>|<game day of the install>|<installing, installed or harvested>"
string smmWorkshedLedgerFile = "smm-workshed-visits.txt";
int kSmmWorkshedMarginSeconds = 900;     // the evening install keeps 15 minutes before rollover
int kSmmWorkshedFloor = 10000;           // the risk charge a visit must clear (4.1)
int kSmmWorkshedStopWindowDays = 14;     // the stop rule's window (4.2)

// The workshed choices: cabinet 1455, train set 1485, TakerSpace 1537,
// Hell's Bell Choir 1643. Each
// is left by loading the main page when the game allows walking away.
boolean smmWorkshedChoice(int choice) { return choice == 1455 || choice == 1485 || choice == 1537 || choice == 1643; }

record SmmWorkshedVisit {
    string day;        // game day (yyyyMMdd) of the install, or of a lost day
    int visitor;       // item id
    string status;     // open, returned, partial, failed or lost
    string steps;      // what was done, in order
    string products;   // what the harvests gave
    int value;         // Meat value of the products (recent completed sales less 10%, smmWorkshedCopyValueFrom)
    int installTurns;  // turns played at the install
    int returnTurns;   // and at the return; -1 until then
    string returnDay;  // game day of the return
};

record SmmWorkshedOpen {
    int visitor;
    string day;
    string step;
};

record SmmWorkshedHarvest {
    string products;
    int value;
    string problem;
};

record SmmWorkshedChoiceOf {
    item visitor;
    string why;
};

string smmWorkshedTestIo;   // tests only: string fn(string op, string arg)
string smmWorkshedAsdonHook; // #612: string fn(string op); op "due" -> "" when a load is due, else why not; op "load" -> "" when loaded, else the problem; op "result" -> "<value>|<what the load did>" or ""

string smmWorkshedIo(string op, string arg) {
    if (smmWorkshedTestIo != "") return call string smmWorkshedTestIo(op, arg);
    switch (op) {
        case "workshed": return get_workshed().to_int().to_string();
        case "used": return get_property("_workshedItemUsed").to_boolean().to_string();
        case "today": return smmGameDate();
        case "get": return get_property(arg);
        case "set": {
            int at=index_of(arg, "=");
            set_property(substring(arg, 0, at), substring(arg, at+1));
            return "true";
        }
        case "fight": return (current_round()>0).to_string();
        case "choice": return handling_choice() ? last_choice().to_string() : "0";
        case "canWalk": return can_walk_from_choice().to_string();
        case "main": visit_url("main.php"); return "true";
        case "turns": return total_turns_played().to_string();
        case "copies": {
            item it=arg.to_int().to_item();
            return smmWorkshedOwnedCopies(item_amount(it), closet_amount(it), storage_amount(it), can_interact()).to_string();
        }
        case "install": return smmWorkshedInstallOwned(arg.to_int().to_item()).to_string();
        case "delivered": return get_property("_takerSpaceSuppliesDelivered").to_boolean().to_string();
        case "collect": return smmWorkshedCollectTakerSpace().to_string();
        // cabinet and TakerSpace products (#613, smmWorkshedGoods.ash)
        case "drunk": return (my_inebriety()>inebriety_limit()).to_string();
        case "worth": return smmWorkshedWorthNow(arg.to_int().to_item());
        case "cabinet": return smmCabinetStateNow();
        case "take": return smmCabinetTakeNow(arg.to_int().to_item());
        case "supplies": return smmTakerSuppliesNow();
        case "craft": return smmTakerCraftNow();
        // Hell's Bell Choir (#647)
        case "status": { boolean ok=cli_execute("refresh status"); return ok.to_string(); }
        case "choirPage": visit_url("campground.php?action=workshed"); return "true";
        case "choirSilence": { boolean ok=cli_execute("hellsbells none"); return ok.to_string(); }
        case "choirWanted": return count(smmLRChoirWanted(get_locket_monsters(), smmLRParse(get_property(kSmmLRKey)))).to_string();
        case "say": print("smmWorkshed: "+arg, "orange"); return "true";
        case "asdon": return smmWorkshedAsdonHook=="" ? "the Asdon loader (smmAsdonLoad.ash, #612) is not imported" : call string smmWorkshedAsdonHook(arg);
    }
    abort("smmWorkshedIo: unknown operation "+op);
    return "";
}

string smmWorkshedSay(string text) { smmWorkshedIo("say", text); return text; }
item smmWorkshedInstalled() { return smmWorkshedIo("workshed", "").to_int().to_item(); }
void smmWorkshedSet(string name, string value) { smmWorkshedIo("set", name+"="+value); }

// The keeper: smm.workshed.target when it names an allowed workshed, the
// model train set when it is blank, none for keep, none or anything else.
item smmWorkshedKeeperFrom(string configuredTarget) {
    string trimmed=smmWorkshedTrim(configuredTarget);
    string clean=to_lower_case(trimmed);
    if (clean=="keep" || clean=="none") return $item[none];
    if (trimmed=="") return $item[model train set];
    item want=trimmed.to_item();
    return (kSmmWorkshedAllowed contains want) ? want : $item[none];
}
// With the Choir installed the train set is always the keeper, whatever the target.
item smmWorkshedKeeper() {
    if (smmWorkshedInstalled()==$item[Hell's Bell Choir]) return $item[model train set];
    return smmWorkshedKeeperFrom(smmWorkshedIo("get", "smm.workshed.target"));
}

// A visitor the return puts back. With smm.workshed.target naming the keeper,
// any other allowed workshed; with it blank, as before only the Asdon, and a
// visitor the scheduler installed.
boolean smmWorkshedIsVisitorFrom(item current, item keeper, boolean targetNamed, int scheduled) {
    if (keeper==$item[none] || current==$item[none] || current==keeper || !smmWorkshedVisitorAllowed(current)) return false;
    return (kSmmWorkshedVisitorOnly contains current) || targetNamed || current==$item[Asdon Martin keyfob (on ring)] || current.to_int()==scheduled;
}

// What the return does with a visitor: "none" (nothing to put back),
// "tonight" (today's change is used, so the visitor is tonight's, not a
// missed return) or "return".
string smmWorkshedReturnActionFrom(boolean isVisitor, boolean usedToday) {
    if (!isVisitor) return "none";
    return usedToday ? "tonight" : "return";
}

SmmWorkshedOpen smmWorkshedOpenFrom(string raw) {
    SmmWorkshedOpen o;
    string [int] parts=split_string(raw, "\\|");
    if (count(parts)!=3 || !is_integer(parts[0]) || parts[0].to_int()<=0 || length(parts[1])!=8) return o;
    o.visitor=parts[0].to_int(); o.day=parts[1]; o.step=parts[2];
    return o;
}
string smmWorkshedOpenText(int visitor, string day, string step) { return visitor+"|"+day+"|"+step; }
SmmWorkshedOpen smmWorkshedOpenNow() { return smmWorkshedOpenFrom(smmWorkshedIo("get", kSmmWorkshedOpenProp)); }

int smmWorkshedDaysBetween(string first, string last) {
    if (length(first)!=8 || length(last)!=8 || !is_integer(first) || !is_integer(last)) return -1;
    return (date_to_timestamp("yyyyMMddZ", last+"-0000")-date_to_timestamp("yyyyMMddZ", first+"-0000"))/86400000;
}

SmmWorkshedVisit [int] smmWorkshedLedger() {
    SmmWorkshedVisit [int] rows;
    file_to_map(smmWorkshedLedgerFile, rows);
    return rows;
}
boolean smmWorkshedLedgerSave(SmmWorkshedVisit [int] rows) {
    if (map_to_file(rows, smmWorkshedLedgerFile)) return true;
    smmWorkshedSay("could not write the visit ledger "+smmWorkshedLedgerFile);
    return false;
}
int smmWorkshedLedgerNext(SmmWorkshedVisit [int] rows) { int next=0; foreach i in rows if (i>=next) next=i+1; return next; }
// The ledger row of an open visit, or -1.
int smmWorkshedOpenRow(SmmWorkshedVisit [int] rows, SmmWorkshedOpen o) {
    int at=-1;
    foreach i, r in rows if (r.status=="open" && r.visitor==o.visitor && r.day==o.day) at=i;
    return at;
}
string smmWorkshedJoin(string a, string b) { return a=="" ? b : b=="" ? a : a+"; "+b; }

// Adds what happened to the open visit's row; status "" keeps it open.
void smmWorkshedLedgerNote(SmmWorkshedOpen o, string status, string step, SmmWorkshedHarvest h) {
    if (o.visitor<=0) return;
    SmmWorkshedVisit [int] rows=smmWorkshedLedger();
    int at=smmWorkshedOpenRow(rows, o);
    if (at<0) {
        at=smmWorkshedLedgerNext(rows);
        rows[at]=new SmmWorkshedVisit(o.day, o.visitor, "open", "", "", 0, -1, -1, "");
    }
    rows[at].steps=smmWorkshedJoin(rows[at].steps, step);
    rows[at].products=smmWorkshedJoin(rows[at].products, h.products);
    rows[at].value+=h.value;
    if (status=="returned" || status=="partial" || status=="failed") {
        rows[at].returnTurns=smmWorkshedIo("turns", "").to_int();
        rows[at].returnDay=smmWorkshedIo("today", "");
    }
    if (status!="") rows[at].status=status;
    smmWorkshedLedgerSave(rows);
}

// Leaves an open workshed choice by loading the main page. False when a fight
// or another choice is open, or the game does not allow walking away.
boolean smmWorkshedLeaveChoice() {
    if (smmWorkshedIo("fight", "")=="true") return false;
    for tries from 1 to 3 {
        int choice=smmWorkshedIo("choice", "").to_int();
        if (choice==0) return true;
        if (!smmWorkshedChoice(choice) || smmWorkshedIo("canWalk", "")!="true") return false;
        smmWorkshedIo("main", "");
    }
    return smmWorkshedIo("choice", "").to_int()==0;
}

// Keeps what the visitor showed: the evidence for the plan's untested rules.
void smmWorkshedRecord(item visitor, string state, string taken) {
    SmmWorkshedReading r;
    r.day=smmWorkshedIo("today", ""); r.visitor=visitor.to_int();
    r.half=smmWorkshedIo("used", "")=="true" ? "evening" : "morning";
    r.turns=smmWorkshedIo("turns", "").to_int(); r.drunk=smmWorkshedIo("drunk", "")=="true";
    r.state=state; r.taken=taken;
    if (!smmWorkshedReadingAdd(r)) smmWorkshedSay("could not write the readings file "+smmWorkshedReadingsFile);
}

// The TakerSpace's half (#613): the delivery, then the best use of the
// supplies. Crafted in both halves, because it is untested whether supplies
// survive the removal. Only what was made has a value.
SmmWorkshedHarvest smmWorkshedHarvestTaker(item visitor) {
    SmmWorkshedHarvest h;
    string before=smmWorkshedIo("supplies", "");
    boolean already=smmWorkshedIo("delivered", "")=="true";
    boolean collected=!already && smmWorkshedIo("collect", "")=="true";
    string delivered=smmWorkshedIo("supplies", "");
    string crafted;
    if (already) h.products="no TakerSpace delivery (already collected today)";
    else if (collected) h.products="TakerSpace delivery";
    else h.problem="the TakerSpace delivery was not collected";
    if (already || collected) {
        string got=smmWorkshedIo("craft", "");
        int bar=index_of(got, "|");
        string made=bar<0 ? got : substring(got, 0, bar);
        string problem=bar<0 ? "" : substring(got, bar+1);
        foreach i, part in split_string(made, ",") {
            string [int] f=split_string(part, ":");
            if (count(f)!=3) continue;
            h.products+=", "+f[1]+" "+f[0].to_int().to_item();
            h.value+=f[1].to_int()*f[2].to_int();
            crafted+=(crafted=="" ? "" : ",")+f[0]+":"+f[1];
        }
        if (problem!="") h.problem="TakerSpace craft: "+problem;
    }
    smmWorkshedRecord(visitor, "before="+before+";collected="+collected+";delivered="+delivered+";left="+smmWorkshedIo("supplies", ""), crafted);
    return h;
}

// The cabinet's half (#613): all five offers with what decides them, then the
// one worth most at recent sales.
SmmWorkshedHarvest smmWorkshedHarvestCabinet(item visitor) {
    SmmWorkshedHarvest h;
    string state=smmWorkshedIo("cabinet", "");
    string offers=smmWorkshedField(state, "offers");
    string taken;
    smmWorkshedLeaveChoice(); // the offers are priced with no choice open
    if (smmWorkshedField(state, "ready")!="true") h.products="no cabinet consult was ready";
    else if (offers=="") h.problem="the cabinet consult failed: its offers were not read";
    else {
        float [int] worth; string seen;
        foreach i, part in split_string(offers, ",") {
            int id=part.to_int();
            worth[id]=0;
            if (id>=10819) worth[id]=split_string(smmWorkshedIo("worth", part), "\\|")[0].to_float();
            seen+=(seen=="" ? "" : ", ")+id.to_item()+" "+to_int(worth[id]);
        }
        string got=smmWorkshedIo("take", smmCabinetBestFrom(offers, worth));
        if (got.starts_with("failed")) h.problem="the cabinet consult "+got+" (offers: "+seen+")";
        else {
            taken=got;
            h.products=got.to_int().to_item()+" (offers: "+seen+")";
            h.value=to_int(worth[got.to_int()]);
        }
    }
    smmWorkshedRecord(visitor, state, taken);
    return h;
}

// Reads the cabinet by hand (workshed offers), taking nothing. As in the
// harvest, the KoLUtils guard is lifted for it, or a scheduled visitor's
// consult would read as not due.
string smmWorkshedCabinetLook() {
    string state;
    string guard=smmWorkshedIo("get", kSmmWorkshedLockProp);
    smmWorkshedSet(kSmmWorkshedLockProp, "");
    try { state=smmWorkshedIo("cabinet", ""); }
    finally { smmWorkshedSet(kSmmWorkshedLockProp, guard); }
    return state;
}

// Hell's Bell Choir (4.1): silences the demon bells and confirms it, without a
// turn. The setting can be stale, and KoLmafia writes it from the form it sent,
// so it is read from the game before and, after "unread" is put in its place,
// again afterwards. "" once the bells are confirmed 000; otherwise the problem,
// with smm.workshed.choirBellsUnconfirmed set, which every check reads as not
// silent. A stop part way leaves "unread", which reads the same.
string smmWorkshedChoirRead() {
    smmWorkshedIo("status", "");
    string bells=smmWorkshedIo("get", kSmmChoirBellsProp);
    if (smmChoirBellsValid(bells)) return bells;
    smmWorkshedIo("choirPage", "");
    smmWorkshedLeaveChoice();
    return smmWorkshedIo("get", kSmmChoirBellsProp);
}
string smmWorkshedChoirSilence() {
    string problem;
    if (!smmWorkshedLeaveChoice()) problem="a fight or another choice is open";
    else {
        string first=smmWorkshedChoirRead();
        string bells;
        for tries from 1 to 2 {
            if (!smmWorkshedLeaveChoice()) { problem="the Choir's choice could not be left"; break; }
            boolean sent=smmWorkshedIo("choirSilence", "")=="true";
            if (!smmWorkshedLeaveChoice()) { problem="the Choir's choice could not be left"; break; }
            smmWorkshedSet(kSmmChoirBellsProp, "unread");
            bells=smmWorkshedChoirRead();
            if (!smmWorkshedLeaveChoice()) { problem="the Choir's choice could not be left"; break; }
            if (smmChoirSilentFrom(bells, "")) { problem=""; break; }
            problem=(sent ? "" : "hellsbells none failed, and ")+"the bells read "+bells;
            if (!smmChoirBellsValid(bells)) break; // no value from the game to send against
        }
        if (bells=="unread") smmWorkshedSet(kSmmChoirBellsProp, first);
    }
    smmWorkshedSet(kSmmChoirUnconfirmedProp, problem=="" ? "" : "true");
    return problem=="" ? "" : "Hell's Bell Choir was not silenced: "+problem;
}

// Harvests what takes no turn: the TakerSpace delivery and its crafts, or a
// ready cabinet consult. The Asdon has nothing to harvest (its load is the
// evening's). The Choir's harvest is its morning block, which takes turns and is
// not run from here; its step is the silencing, after the install and before the
// removal. The scheduler's own harvest is not automatic, so the KoLUtils
// guard is lifted for it and put back even when the harvest aborts.
SmmWorkshedHarvest smmWorkshedHarvest(item visitor) {
    SmmWorkshedHarvest h;
    string guard=smmWorkshedIo("get", kSmmWorkshedLockProp);
    smmWorkshedSet(kSmmWorkshedLockProp, "");
    try {
        if (visitor==$item[TakerSpace letter of Marque]) h=smmWorkshedHarvestTaker(visitor);
        else if (visitor==$item[cold medicine cabinet]) h=smmWorkshedHarvestCabinet(visitor);
        else if (visitor==$item[Hell's Bell Choir]) {
            h.problem=smmWorkshedChoirSilence();
            if (h.problem=="") h.products="bells silenced";
        }
    } finally { smmWorkshedSet(kSmmWorkshedLockProp, guard); }
    return h;
}

// The scheduled visitor's item id: the open visit's, else the guard's, else "".
string smmWorkshedScheduledId() {
    SmmWorkshedOpen o=smmWorkshedOpenNow();
    return o.visitor>0 ? o.visitor.to_string() : smmWorkshedIo("get", kSmmWorkshedLockProp);
}

// How a returned visit is closed: "returned" (a full visit, which counts as a
// measurement) only after its evening harvest; "partial" when the install was
// confirmed but the evening step never ran; "failed" when the install never
// happened.
string smmWorkshedClosedStatus(SmmWorkshedOpen o) {
    return o.step=="harvested" ? "returned" : o.step=="installing" ? "failed" : "partial";
}

void smmWorkshedClearOpen() { smmWorkshedSet(kSmmWorkshedOpenProp, ""); smmWorkshedSet(kSmmWorkshedLockProp, ""); }

// The safe return. "" when there is nothing to put back, "returned" once the
// keeper is in, "left: <why>" when the visitor stays on purpose, "failed:
// <why>" when it could not be put back (the visitor stays, still guarded).
string smmWorkshedReturn(string caller) {
    item keeper=smmWorkshedKeeper();
    item current=smmWorkshedInstalled();
    SmmWorkshedOpen o=smmWorkshedOpenNow();
    SmmWorkshedHarvest none;
    boolean choir=current==$item[Hell's Bell Choir];
    string demons=choir ? smmWorkshedIo("get", kSmmChoirDemonsProp) : "";
    if (choir && smmChoirPendingFrom(smmWorkshedIo("get", kSmmChoirMorningProp), smmWorkshedIo("today", ""), demons)) return "left: "+kSmmChoirArmedText;
    if (keeper!=$item[none] && current==keeper) {
        // Not a measurement: the install never happened, or the visitor was
        // taken out by hand and its morning harvest was not seen.
        if (o.visitor>0) smmWorkshedLedgerNote(o, o.step=="installing" ? "failed" : "partial", "the keeper was already back ("+caller+")"
            +(o.step=="installing" ? "; the install was not confirmed" : o.step!="harvested" ? "; no evening harvest" : "; no morning harvest seen"), none);
        if (o.visitor>0 || smmWorkshedIo("get", kSmmWorkshedLockProp)!="") smmWorkshedClearOpen();
        return "";
    }
    boolean named=smmWorkshedTrim(smmWorkshedIo("get", "smm.workshed.target"))!="";
    boolean scheduled=o.visitor>0 && o.visitor==current.to_int();
    string action=smmWorkshedReturnActionFrom(smmWorkshedIsVisitorFrom(current, keeper, named, smmWorkshedScheduledId().to_int()), smmWorkshedIo("used", "")=="true");
    if (action=="none") return "";
    if (action=="tonight") return "left: today's workshed change is used, so "+current+" is tonight's visitor";
    if (!smmWorkshedLeaveChoice()) {
        string why="a fight or a choice other than the workshed's is open";
        if (choir) smmWorkshedSet(kSmmChoirUnconfirmedProp, "true"); // it could not be silenced either
        if (scheduled) smmWorkshedLedgerNote(o, "", "return failed ("+caller+"): "+why, none);
        return "failed: "+smmWorkshedSay(caller+": "+current+" is still installed: "+why);
    }
    SmmWorkshedHarvest h=smmWorkshedHarvest(current);
    smmWorkshedLeaveChoice();
    if (smmWorkshedIo("install", keeper.to_int().to_string())!="true" && smmWorkshedInstalled()!=keeper) {
        if (scheduled) {
            smmWorkshedSet(kSmmWorkshedLockProp, current.to_int().to_string());
            smmWorkshedLedgerNote(o, "", smmWorkshedJoin("return failed ("+caller+"): the keeper was not installed", h.problem), h);
        }
        return "failed: "+smmWorkshedSay(caller+": "+keeper+" could not be installed in place of "+current+"; the visitor stays"
            +(h.problem=="" ? "" : " ("+h.problem+")"));
    }
    if (choir && smmChoirArmedFrom(smmWorkshedIo("get", kSmmChoirMorningProp), smmWorkshedIo("today", ""))) smmWorkshedSet(kSmmChoirMorningProp, "");
    if (scheduled) {
        // a Choir morning with no demon fought is no block and no measurement
        boolean unfought=choir && demons.to_int()<1;
        smmWorkshedLedgerNote(o, unfought ? "partial" : smmWorkshedClosedStatus(o), smmWorkshedJoin("returned ("+caller+")"+(o.step=="harvested" ? "" : "; no evening harvest")
            +(unfought ? "; no demon was fought" : choir ? "; "+demons+" demons fought" : ""), h.problem), h);
        smmWorkshedClearOpen();
    } else if (o.visitor>0) {
        // an open record for a visitor that is no longer installed
        smmWorkshedLedgerNote(o, "failed", "the visitor was replaced before its return ("+caller+")", none);
        smmWorkshedClearOpen();
    } else if (smmWorkshedIo("get", kSmmWorkshedLockProp)!="") smmWorkshedClearOpen();
    smmWorkshedSay(caller+": put "+keeper+" back in place of "+current+(h.products=="" ? "" : "; harvest: "+h.products)
        +(h.problem=="" ? "" : "; "+h.problem));
    return "returned";
}

// The evening install's conditions (4.1). "" when it may go ahead.
string smmWorkshedEveningGateFrom(boolean usedToday, item current, item keeper, string runDay, string today, int secondsLeft, boolean inEncounter) {
    if (keeper==$item[none]) return "no keeper is set (smm.workshed.target is keep, none or not a workshed)";
    if (usedToday) return "today's workshed change is used";
    if (current!=keeper) return "the keeper ("+keeper+") is not installed";
    if (runDay=="" || runDay!=today) return "the game day is not the one the run began on";
    if (secondsLeft<kSmmWorkshedMarginSeconds) return "less than 15 minutes to rollover";
    if (inEncounter) return "a fight or a choice is open";
    return "";
}

// The stop rule (4.2): one lost day in 14 stops visits other than the Asdon,
// two stop all. A lost day counts until Sacha marks the cause fixed by
// setting the clearing day (yyyyMMdd) on or after it.
string smmWorkshedStopFrom(SmmWorkshedVisit [int] rows, string today, string clearedRaw) {
    string cleared=smmWorkshedTrim(clearedRaw);
    if (length(cleared)!=8 || !is_integer(cleared)) cleared=""; // a typo clears nothing
    int lost=0;
    foreach i, r in rows {
        if (r.status!="lost") continue;
        if (cleared!="" && r.day<=cleared) continue;
        int age=smmWorkshedDaysBetween(r.day, today);
        if (age>=0 && age<kSmmWorkshedStopWindowDays) lost+=1;
    }
    return lost>=2 ? "all" : lost==1 ? "asdon" : "";
}

// The Choir may be tonight's visitor: Sacha armed tomorrow morning, and the
// opened Choir is held.
boolean smmWorkshedChoirArmedTomorrow(string morning, string today) { return morning!="" && morning==smmChoirNextDay(today); }

// Rule 0 (4.1): the Choir's locket block, wanted while a demon is missing from
// the locket and not on the refusal list, for at most two blocks; a third is
// Sacha's question. available holds the Choir only when the morning is armed.
int kSmmWorkshedChoirBlocks = 2;
boolean smmWorkshedChoirBlockDue(boolean armed, int demonsWanted, int blocksDone) {
    return armed && demonsWanted>0 && blocksDone<kSmmWorkshedChoirBlocks;
}

// Which visitor (4.1): the Asdon when its load is due; then the Choir's locket
// block, when due; then, until both are
// measured, a cabinet visit and then a TakerSpace visit; then the one with
// the better measured value, when it clears the 10,000 floor. A forced
// visitor (smm.daily.workshedVisitor) replaces the measured choice.
SmmWorkshedChoiceOf smmWorkshedPickVisitorFrom(string stop, string asdonDue, boolean [item] available, int [item] measured, float [item] meanValue, item forced, boolean choirBlock) {
    item choir=$item[Hell's Bell Choir];
    item asdon=$item[Asdon Martin keyfob (on ring)];
    item cabinet=$item[cold medicine cabinet];
    item taker=$item[TakerSpace letter of Marque];
    if (stop=="all") return new SmmWorkshedChoiceOf($item[none], "the stop rule: two days in 14 were lost to missed returns; fix the cause, then set smm.daily.workshedVisitStopCleared");
    if (forced!=$item[none]) {
        if (!available[forced]) return new SmmWorkshedChoiceOf($item[none], "the forced visitor "+forced+(forced==choir ? " is not held opened, or tomorrow is not armed (smmdaily choir arm tomorrow)" : " is not held"));
        if (forced==asdon && asdonDue!="") return new SmmWorkshedChoiceOf($item[none], "no Asdon load: "+asdonDue);
        if (forced!=asdon && stop=="asdon") return new SmmWorkshedChoiceOf($item[none], "the stop rule: a day in 14 was lost, so only Asdon visits");
        return new SmmWorkshedChoiceOf(forced, "forced by smm.daily.workshedVisitor");
    }
    if (available[asdon] && asdonDue=="") return new SmmWorkshedChoiceOf(asdon, "the Asdon load is due");
    if (stop=="asdon") return new SmmWorkshedChoiceOf($item[none], "the stop rule: a day in 14 was lost, so only Asdon visits");
    if (available[choir] && choirBlock) return new SmmWorkshedChoiceOf(choir, "the Choir's locket block, armed for tomorrow morning");
    if (available[cabinet] && measured[cabinet]<1) return new SmmWorkshedChoiceOf(cabinet, "the first cabinet visit, to read its offers");
    if (available[taker] && measured[taker]<1) return new SmmWorkshedChoiceOf(taker, "the first TakerSpace visit");
    item best=$item[none];
    foreach it in $items[cold medicine cabinet, TakerSpace letter of Marque, Hell's Bell Choir]
        if (available[it] && measured[it]>0 && (best==$item[none] || meanValue[it]>meanValue[best])) best=it;
    if (best==$item[none]) return new SmmWorkshedChoiceOf($item[none], "no visitor is held");
    if (meanValue[best]<kSmmWorkshedFloor) return new SmmWorkshedChoiceOf($item[none], "nothing is expected to clear "+kSmmWorkshedFloor+" Meat (best: "+best+" at "+to_int(meanValue[best])+")");
    return new SmmWorkshedChoiceOf(best, "the best measured visit ("+to_int(meanValue[best])+" Meat)");
}

SmmWorkshedChoiceOf smmWorkshedPickVisitorFrom(string stop, string asdonDue, boolean [item] available, int [item] measured, float [item] meanValue, item forced) {
    return smmWorkshedPickVisitorFrom(stop, asdonDue, available, measured, meanValue, forced, false);
}

item smmWorkshedForcedFrom(string raw, item keeper) {
    string trimmed=smmWorkshedTrim(raw);
    if (trimmed=="" || to_lower_case(trimmed)=="auto") return $item[none];
    item it=trimmed.to_item();
    return smmWorkshedVisitorAllowed(it) && it!=keeper ? it : $item[none];
}

SmmWorkshedChoiceOf smmWorkshedPickVisitor(item keeper, string forcedRaw, string cleared) {
    string forcedName=smmWorkshedTrim(forcedRaw);
    item forced=smmWorkshedForcedFrom(forcedRaw, keeper);
    // a typo or the keeper never falls back to the measured choice
    if (forced==$item[none] && forcedName!="" && to_lower_case(forcedName)!="auto")
        return new SmmWorkshedChoiceOf($item[none], "smm.daily.workshedVisitor is not an allowed visitor: "+forcedName);
    SmmWorkshedVisit [int] rows=smmWorkshedLedger();
    SmmWorkshedReading [int] notes=smmWorkshedReadings();
    boolean [item] available; int [item] measured; float [item] total; float [item] meanValue;
    foreach it in kSmmWorkshedAllowed if (it!=keeper) available[it]=smmWorkshedIo("copies", it.to_int().to_string()).to_int()>0;
    // the opened Choir only, and only for a morning Sacha armed
    item choir=$item[Hell's Bell Choir];
    boolean armed=smmWorkshedChoirArmedTomorrow(smmWorkshedIo("get", kSmmChoirMorningProp), smmWorkshedIo("today", ""));
    available[choir]=armed && smmWorkshedIo("copies", choir.to_int().to_string()).to_int()>0;
    int blocks;
    foreach i, r in rows {
        if (r.status!="returned") continue;
        item it=r.visitor.to_item();
        if (it==choir) {
            blocks+=1;
            if (r.value<1) continue; // fought, but its goods were not recorded
        }
        measured[it]+=1; total[it]+=smmWorkshedNetFrom(r.value, r.installTurns, r.returnTurns, smmWorkshedCostFrom(notes, r.visitor, r.day));
    }
    foreach it, n in measured meanValue[it]=total[it]/n;
    string asdonDue=available[$item[Asdon Martin keyfob (on ring)]] ? smmWorkshedIo("asdon", "due") : "the Asdon is not held";
    return smmWorkshedPickVisitorFrom(smmWorkshedStopFrom(rows, smmWorkshedIo("today", ""), cleared), asdonDue, available, measured, meanValue, forced,
        available[choir] && smmWorkshedChoirBlockDue(armed, smmWorkshedIo("choirWanted", "").to_int(), blocks));
}

// Finishes the open visit's evening step on the day of its install: the
// Asdon's load or the first harvest. A later run on the same game day calls it
// again when a run stopped in between (interrupted visits, 4.1). The caller
// checks the time margin first.
string smmWorkshedVisitFinish(string caller) {
    SmmWorkshedOpen o=smmWorkshedOpenNow();
    if (o.visitor<=0 || o.step=="harvested") return "";
    string today=smmWorkshedIo("today", "");
    if (o.day!=today) return ""; // the morning return harvests and closes it
    item visitor=o.visitor.to_item();
    item current=smmWorkshedInstalled();
    SmmWorkshedHarvest none;
    if (current!=visitor) {
        string why=o.step=="installing" ? "the install was not confirmed" : "the visitor was removed before its evening harvest";
        smmWorkshedLedgerNote(o, "failed", why+" ("+caller+")", none);
        smmWorkshedClearOpen();
        return "failed: "+smmWorkshedSay(caller+": "+visitor+" visit: "+why);
    }
    if (o.step=="installing") smmWorkshedSet(kSmmWorkshedOpenProp, smmWorkshedOpenText(o.visitor, o.day, "installed"));
    if (!smmWorkshedLeaveChoice()) {
        smmWorkshedSet(kSmmWorkshedLockProp, o.visitor.to_string());
        smmWorkshedLedgerNote(o, "", "evening step waits ("+caller+"): a fight or another choice is open", none);
        return "failed: "+smmWorkshedSay(caller+": "+visitor+" is installed but a fight or another choice is open; a later run today finishes the visit");
    }
    SmmWorkshedHarvest h;
    if (visitor==$item[Asdon Martin keyfob (on ring)]) {
        smmWorkshedSet(kSmmWorkshedLockProp, "");
        string problem;
        try { problem=smmWorkshedIo("asdon", "load"); }
        finally { smmWorkshedSet(kSmmWorkshedLockProp, o.visitor.to_string()); }
        if (problem!="") h.problem="the Asdon load did not finish: "+problem;
        // a load that stopped part way still counts for what it added
        string did=smmWorkshedIo("asdon", "result");
        int bar=index_of(did, "|");
        if (bar>0) { h.value=substring(did, 0, bar).to_int(); h.products="Asdon load: "+substring(did, bar+1); }
        else if (problem=="") h.products="Asdon load";
    } else h=smmWorkshedHarvest(visitor);
    smmWorkshedLeaveChoice();
    smmWorkshedSet(kSmmWorkshedLockProp, o.visitor.to_string());
    smmWorkshedSet(kSmmWorkshedOpenProp, smmWorkshedOpenText(o.visitor, o.day, "harvested"));
    smmWorkshedLedgerNote(o, "", smmWorkshedJoin("evening harvest ("+caller+")", h.problem), h);
    if (h.problem!="") smmWorkshedSay(caller+": "+visitor+" visit: "+h.problem);
    return "visited: "+visitor+(h.products=="" ? "" : " ("+h.products+")");
}

// Installs the visitor in the evening and takes its first harvest. The caller
// has checked smmWorkshedEveningGateFrom and the visit setting.
string smmWorkshedVisitInstall(item visitor, string caller) {
    if (visitor==$item[none] || !smmWorkshedVisitorAllowed(visitor)) return "failed: no visitor";
    string today=smmWorkshedIo("today", "");
    SmmWorkshedVisit [int] rows=smmWorkshedLedger();
    rows[smmWorkshedLedgerNext(rows)]=new SmmWorkshedVisit(today, visitor.to_int(), "open", "installing ("+caller+")", "", 0, smmWorkshedIo("turns", "").to_int(), -1, "");
    smmWorkshedLedgerSave(rows);
    SmmWorkshedOpen o=new SmmWorkshedOpen(visitor.to_int(), today, "installing");
    smmWorkshedSet(kSmmWorkshedOpenProp, smmWorkshedOpenText(o.visitor, o.day, o.step));
    // guarded from before the install, so an abort inside it leaves no gap
    smmWorkshedSet(kSmmWorkshedLockProp, o.visitor.to_string());
    if (smmWorkshedIo("install", visitor.to_int().to_string())!="true") {
        SmmWorkshedHarvest none;
        if (smmWorkshedInstalled()==visitor) {
            // installed after all, but not confirmed cleanly: finish it as installed
            smmWorkshedSet(kSmmWorkshedLockProp, o.visitor.to_string());
            return smmWorkshedVisitFinish(caller);
        }
        smmWorkshedLedgerNote(o, "failed", "the install was refused or not confirmed", none);
        smmWorkshedClearOpen();
        return "failed: "+smmWorkshedSay(caller+": "+visitor+" could not be installed; no visit today");
    }
    smmWorkshedSet(kSmmWorkshedLockProp, o.visitor.to_string());
    smmWorkshedSet(kSmmWorkshedOpenProp, smmWorkshedOpenText(o.visitor, o.day, "installed"));
    return smmWorkshedVisitFinish(caller);
}

// Before garbo: a warning when the keeper is not installed, because garbo
// would fuel the Asdon or take cabinet consults by itself and hide a missed
// return (4.3). A scheduled visitor from an earlier day still installed is a
// lost day for the stop rule, recorded once a day.
string smmWorkshedBeforeGarbo() {
    item keeper=smmWorkshedKeeper();
    item current=smmWorkshedInstalled();
    if (keeper==$item[none] || current==keeper) return "";
    string warn="the workshed holds "+current+", not "+keeper+", so garbo's fights earn no train income";
    SmmWorkshedOpen o=smmWorkshedOpenNow();
    string today=smmWorkshedIo("today", "");
    if (o.visitor>0 && o.visitor==current.to_int() && o.day!="" && o.day<today) {
        SmmWorkshedVisit [int] rows=smmWorkshedLedger();
        boolean seen=false;
        foreach i, r in rows if (r.status=="lost" && r.day==today) seen=true;
        if (!seen) {
            rows[smmWorkshedLedgerNext(rows)]=new SmmWorkshedVisit(today, o.visitor, "lost", "garbo started with the visitor of "+o.day+" installed", "", 0, smmWorkshedIo("turns", "").to_int(), -1, "");
            smmWorkshedLedgerSave(rows);
        }
        warn+="; a lost day for the stop rule";
    }
    return smmWorkshedSay(warn);
}

boolean smmWorkshedSwitch() {
    if (smmWorkshedReady()!="") return false;
    item fallback=smmWorkshedFallbackFrom(get_workshed(), get_property("smm.workshed.target"), smmWorkshedScheduledId());
    item target=smmWorkshedTarget(fallback);
    // Putting the keeper back is the safe return's: it never buys, drives or
    // aborts (#611). It also leaves an open workshed choice itself.
    if (target==smmWorkshedKeeper() || get_workshed()==$item[Hell's Bell Choir]) {
        string returned=smmWorkshedReturn("workshed");
        if (returned!="") return returned=="returned";
    }
    if (get_workshed()==target || current_round()>0 || handling_choice()) return false;
    if (get_workshed()==$item[TakerSpace letter of Marque] && !get_property("_takerSpaceSuppliesDelivered").to_boolean()) {
        if (!smmWorkshedCollectTakerSpace()) return false;
    }
    if (smmWorkshedReady()!="" || smmWorkshedTarget(target)!=target) return false;
    return smmWorkshedInstallOwned(target);
}

// Section 9's comparison, from the ledger's full visits.
string smmWorkshedCompare() {
    SmmWorkshedReading [int] notes=smmWorkshedReadings();
    int [int] visits; float [int] net;
    foreach i, r in smmWorkshedLedger() if (r.status=="returned") {
        visits[r.visitor]+=1;
        net[r.visitor]+=smmWorkshedNetFrom(r.value, r.installTurns, r.returnTurns, smmWorkshedCostFrom(notes, r.visitor, r.day));
    }
    int c=$item[cold medicine cabinet].to_int(); int t=$item[TakerSpace letter of Marque].to_int();
    return smmWorkshedCompareFrom(visits[c], visits[t], visits[c]>0 ? net[c]/visits[c] : 0, visits[t]>0 ? net[t]/visits[t] : 0);
}
