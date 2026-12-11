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

string smmForcedNcTrim(string text) {
    matcher m=create_matcher("^\\s*(.*?)\\s*$",text);
    return m.find() ? m.group(1) : text;
}

int smmForcedNcTimestamp(string raw) {
    string clean=smmForcedNcTrim(raw);
    if (!create_matcher("^[0-9]+$",clean).find()) return 0;
    return clean.to_int();
}

int smmForcedNcMaxAgeDays(string raw) {
    string clean=smmForcedNcTrim(raw);
    if (clean=="") return 30;
    if (!create_matcher("^[0-9]+$",clean).find()) return 0;
    int days=clean.to_int();
    return days>0 ? min(365,days) : 0;
}

int smmForcedNcMaxSkewDays(string raw,int maxAgeDays) {
    if (maxAgeDays<=0) return 0;
    int cap=min(365,maxAgeDays);
    string clean=smmForcedNcTrim(raw);
    if (clean=="") return min(cap,7);
    if (!create_matcher("^[0-9]+$",clean).find()) return 0;
    int days=clean.to_int();
    return days>0 ? min(cap,days) : 0;
}

boolean smmForcedNcValidNumber(string raw) {
    string clean=smmForcedNcTrim(raw);
    if (!create_matcher("^[0-9]+(?:\\.[0-9]+)?$",clean).find()) return false;
    float value=clean.to_float();
    return value>=0.0 && value<=1000000000.0;
}

boolean smmForcedNcFresh(int measured,int now,int maxAgeDays,string evidence) {
    string cleanEvidence=smmForcedNcTrim(evidence);
    return measured>0 && now>=measured && maxAgeDays>0 && cleanEvidence!=""
        && !create_matcher("[\\t\\r\\n]",evidence).find()
        && now.to_float()-measured<=min(365,maxAgeDays)*86400.0;
}

boolean smmForcedNcComparable(int candidateMeasured,int baselineMeasured,int now,int maxAgeDays,int maxSkewDays,
                              string candidateEvidence,string baselineEvidence) {
    if (!smmForcedNcFresh(candidateMeasured,now,maxAgeDays,candidateEvidence)) return false;
    if (!smmForcedNcFresh(baselineMeasured,now,maxAgeDays,baselineEvidence)) return false;
    if (maxSkewDays<=0) return false;
    float allowedSkew=min(min(365,maxAgeDays),maxSkewDays)*86400.0;
    float diff=candidateMeasured.to_float()-baselineMeasured.to_float();
    if (diff<0.0) diff=-diff;
    return diff<=allowedSkew;
}

string smmForcedNcNormalizeFile(string raw) {
    string clean=to_lower_case(smmForcedNcTrim(raw));
    if (clean=="" || create_matcher("[\\t\\r\\n]",raw).find()) return "";
    clean=replace_string(clean,"\\","/");
    string [int] stack;
    int depth=0;
    foreach i, part in split_string(clean,"/") {
        if (part=="" || part==".") continue;
        if (part=="..") {
            if (depth>0) { depth-=1; remove stack[depth]; }
            else return "";
            continue;
        }
        stack[depth]=part;
        depth+=1;
    }
    if (depth==0) return "";
    int start=stack[0]=="data" && depth>1 ? 1 : 0;
    string norm="";
    for i from start to depth-1 norm+=(norm=="" ? "" : "/")+stack[i];
    return norm;
}

boolean smmForcedNcFileIsolated(string profileFile,string fiestaFile) {
    string normProfile=smmForcedNcNormalizeFile(profileFile);
    if (normProfile=="") return false;
    string cleanFiesta=smmForcedNcTrim(fiestaFile);
    if (cleanFiesta=="") return true;
    string normFiesta=smmForcedNcNormalizeFile(cleanFiesta);
    if (normFiesta=="") return false;
    return normProfile!=normFiesta;
}

string smmForcedNcProfile(string usesPref,string kind) {
    string source=usesPref=="_spikolodonSpikeUses" ? "spikes" : usesPref=="_mcHugeLargeAvalancheUses" ? "avalanche" : "";
    return source!="" && (kind=="free" || kind=="kill" || kind=="paid") ? "smm.forcedNC."+source+"."+kind+"." : "";
}

boolean smmForcedNcFiestaReady(string file,string baseline,string baselineMeasuredAt,string baselineEvidence,
                               int now,int maxAgeDays,int maxSkewDays) {
    if (smmForcedNcNormalizeFile(file)=="" || !smmForcedNcValidNumber(baseline) || maxSkewDays<=0) return false;
    return smmForcedNcFresh(smmForcedNcTimestamp(baselineMeasuredAt),now,maxAgeDays,baselineEvidence);
}

boolean smmForcedNcProfileReady(string usesPref,string carrierKind,string carrierKey,string file,string fiestaFile,
                                string baseline,string baselineMeasuredAt,string baselineEvidence,
                                string configuredCarrierKey,int now,int maxAgeDays,int maxSkewDays) {
    if (smmForcedNcProfile(usesPref,carrierKind)=="") return false;
    if (!smmForcedNcFileIsolated(file,fiestaFile)) return false;
    if (!smmForcedNcValidNumber(baseline) || maxSkewDays<=0) return false;
    if (!smmForcedNcFresh(smmForcedNcTimestamp(baselineMeasuredAt),now,maxAgeDays,baselineEvidence)) return false;
    if (carrierKind=="free") {
        string cleanCarrier=smmForcedNcTrim(carrierKey);
        string cleanConfigured=smmForcedNcTrim(configuredCarrierKey);
        if (cleanCarrier=="" || cleanCarrier=="|0|0|0" || cleanConfigured!=cleanCarrier) return false;
    }
    return true;
}

string smmForcedNcPick(SmmForcedNcValue [string] rows,boolean [string] accessible,int [string] used,
                       boolean [string] rejected,int now,int maxAgeDays,float riftValue) {
    string best;
    float value=riftValue;
    if (!(riftValue>=0.0 && riftValue<=1000000000.0)) return "";
    foreach id, row in rows {
        if (!smmRPIdentifier(id) || !accessible[id] || rejected[id] || row.where==$location[none]
            || row.choice<1 || row.option<1 || row.per_day<1 || row.per_day>100 || used[id]<0 || used[id]>=row.per_day
            || !smmForcedNcFresh(row.measured_at,now,maxAgeDays,row.evidence)
            || !(row.net_value>=0.0 && row.net_value<=1000000000.0)) continue;
        if (row.net_value>value) { best=id; value=row.net_value; }
    }
    return best;
}

string smmForcedNcPickComparable(SmmForcedNcValue [string] rows,boolean [string] accessible,int [string] used,
                                 boolean [string] rejected,int now,int maxAgeDays,int maxSkewDays,
                                 float riftValue,int baselineMeasuredAt,string baselineEvidence) {
    string best;
    float value=riftValue;
    if (!(riftValue>=0.0 && riftValue<=1000000000.0)) return "";
    if (!smmForcedNcFresh(baselineMeasuredAt,now,maxAgeDays,baselineEvidence) || maxSkewDays<=0) return "";
    foreach id, row in rows {
        if (!smmRPIdentifier(id) || !accessible[id] || rejected[id] || row.where==$location[none]
            || row.choice<1 || row.option<1 || row.per_day<1 || row.per_day>100 || used[id]<0 || used[id]>=row.per_day
            || !smmForcedNcComparable(row.measured_at,baselineMeasuredAt,now,maxAgeDays,maxSkewDays,row.evidence,baselineEvidence)
            || !(row.net_value>=0.0 && row.net_value<=1000000000.0)) continue;
        if (row.net_value>value) { best=id; value=row.net_value; }
    }
    return best;
}
