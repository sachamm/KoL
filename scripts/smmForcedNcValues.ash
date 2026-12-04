import <smmUtils.ash>

// Values cover the whole forced-NC reward chain after carrier/setup/turn
// costs, in Meat equivalent. These are measurements, not nominal item prices.
record SmmForcedNcValue {
    location where;
    int choice;
    int option;
    int per_day;
    float net_value;
    int measured_at;
    string evidence;
};

boolean smmForcedNcFresh(int measured,int now,int maxAgeDays,string evidence) {
    return measured>0 && now>=measured && maxAgeDays>0 && evidence!=""
        && now.to_float()-measured<=min(365,maxAgeDays)*86400.0;
}

string smmForcedNcProfile(string usesPref,string kind) {
    string source=usesPref=="_spikolodonSpikeUses" ? "spikes" : usesPref=="_mcHugeLargeAvalancheUses" ? "avalanche" : "";
    return source!="" && (kind=="free" || kind=="kill" || kind=="paid") ? "smm.forcedNC."+source+"."+kind+"." : "";
}

string smmForcedNcPick(SmmForcedNcValue [string] rows,boolean [string] accessible,int [string] used,
                       boolean [string] rejected,int now,int maxAgeDays,float riftValue) {
    string best;
    float value=riftValue;
    if (riftValue<0 || riftValue>1000000000.0) return "";
    foreach id, row in rows {
        if (!smmRPIdentifier(id) || !accessible[id] || rejected[id] || row.where==$location[none]
            || row.choice<1 || row.option<1 || row.per_day<1 || row.per_day>100 || used[id]>=row.per_day
            || !smmForcedNcFresh(row.measured_at,now,maxAgeDays,row.evidence)
            || row.net_value<0 || row.net_value>1000000000.0) continue;
        if (row.net_value>value) { best=id; value=row.net_value; }
    }
    return best;
}
