import <smmIotmRouteCore.ash>

// Shared by the garden schedule and the standalone route.
string kSmmGardenTag = "SMM_GARDEN"; // journal lines the garden ledger reads (#594)

// ---------------------------------------------------------------------------
// Properties, with the seam the offline test uses (tests/ash/smmGardenPlannerTest.ash).

boolean smmGardenTestMode;
string [string] smmGardenTestProps;
string smmGardenTestToday = "20270110";

string smmGardenGet(string key) {
    if (smmGardenTestMode) return (smmGardenTestProps contains key) ? smmGardenTestProps[key] : "";
    return get_property(key);
}
void smmGardenSet(string key, string value) {
    if (smmGardenTestMode) smmGardenTestProps[key]=value;
    else set_property(key,value);
}
boolean smmGardenFlag(string key) { return smmGardenGet(key)=="true"; }
string smmGardenToday() { return smmGardenTestMode ? smmGardenTestToday : smmGameDate(); }

void smmGardenJournal(string line) { print(kSmmGardenTag+" "+line,"gray"); }

// A daily point is claimed before 1637/1, including across interrupted runs.
string smmGardenChestKey(int id) { return "_smm.garden.chest."+id; }
boolean smmGardenChestTried(int id) { return smmGardenGet(smmGardenChestKey(id))!=""; }

int [item] smmGardenChestCounts() {
    int [item] held;
    foreach it in $items[black thorn crown, black thorn whip, black thorn sarong, black thorn necklace, pressed black garden rose]
        held[it]=item_amount(it);
    return held;
}

// One chest awards one item. Neither a spent key nor a done flag identifies
// the contents. Take the delta at the choice, before route cleanup moves gear.
item smmGardenChestReward(int [item] before, int [item] after) {
    item got=$item[none];
    foreach it, n in after {
        if (n==before[it]) continue;
        if (n!=before[it]+1 || got!=$item[none]) return $item[none];
        got=it;
    }
    return got;
}

boolean smmGardenChestReceipt(int id, item got, boolean done, int keys, int left) {
    if (smmGardenGet(smmGardenChestKey(id))!="pending") return false;
    smmGardenSet(smmGardenChestKey(id),got==$item[none] ? "unconfirmed" : got.to_string());
    print("Garden chest "+id+": point done="+done+", keys="+keys+"->"+left+", reward="+got);
    if (got==$item[none]) return false;
    string log=smmGardenGet("smm.IR.gardenChests");
    smmGardenSet("smm.IR.gardenChests",(log=="" ? "" : log+";")+smmGardenToday()+":"+got);
    smmGardenJournal("chest contents="+replace_string(got.to_string()," ","_"));
    return true;
}
