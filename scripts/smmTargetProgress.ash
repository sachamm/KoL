import <smmUtils.ash>

record SmmTargetObservation {
    string epoch;
    string source;
    item target;
    int turns;
    int gained;
    int attempts;
};

string smmTargetProgressFile() { return "smm-target-progress-"+my_id()+".txt"; }

boolean smmTargetRowsValid(SmmTargetObservation [int] rows) {
    boolean [string] seen;
    foreach i, row in rows {
        if (!create_matcher("^[0-9]{8}:[0-9]+$",row.epoch).find() || !smmRPIdentifier(row.source)
            || row.target==$item[none] || !is_displayable(row.target) || row.turns<0 || row.gained<0 || row.attempts<1) return false;
        string key=row.epoch+"|"+row.source+"|"+row.target.to_int();
        if (seen[key]) return false;
        seen[key]=true;
    }
    return true;
}

boolean smmTargetTextValid(string text) {
    boolean [int] keys;
    foreach i, line in text.split_string("\\r?\\n") {
        if (line=="" || line.starts_with("#")) continue;
        string [int] fields=line.split_string("\t");
        if (count(fields)!=7 || !fields[0].is_integer() || fields[0].to_int()<0 || keys[fields[0].to_int()]) return false;
        keys[fields[0].to_int()]=true;
    }
    return count(keys)>0;
}

void smmTargetRead(SmmTargetObservation [int] rows) {
    string file=smmTargetProgressFile();
    buffer contents=file_to_buffer(file);
    if (contents.length()==0) return; // a missing/empty first-run ledger
    if (!smmTargetTextValid(contents.to_string()) || !file_to_map(file,rows) || count(rows)==0 || !smmTargetRowsValid(rows))
        abort("Target production history is unreadable or invalid; preserve "+file+" and reconcile it before recording more evidence.");
}

int [item] smmTargetHoldings() {
    int [item] held;
    foreach it, n in get_inventory() held[it]+=n;
    foreach it, n in get_closet() held[it]+=n;
    foreach it, n in get_display() held[it]+=n;
    foreach it, n in get_storage() held[it]+=n;
    foreach it, n in get_free_pulls() held[it]+=n;
    foreach it, n in get_shop() held[it]+=n;
    boolean [item] worn;
    foreach sl in $slots[] if (sl!=$slot[none] && equipped_item(sl)!=$item[none]) worn[equipped_item(sl)]=true;
    foreach fam, it in all_familiar_equipped_equipment() if (it!=$item[none]) worn[it]=true;
    foreach it in worn held[it]+=equipped_amount(it,true);
    return held;
}

// One observation per intended target, including attempts with no reward.
// Other positive displayable outputs are recorded separately, with the same
// block cost; costs across different items must not be added together.
boolean smmTargetObserve(string epoch,string source,int turns,boolean [item] intended,
                      int [item] before,int [item] after,SmmTargetObservation [int] rows) {
    boolean [item] targets;
    foreach it in intended if (it!=$item[none] && is_displayable(it)) targets[it]=true;
    foreach it, n in after if (n>before[it] && is_displayable(it)) targets[it]=true;
    foreach it in targets {
        int gained=max(0,after[it]-before[it]);
        boolean merged;
        foreach i, row in rows if (row.epoch==epoch && row.source==source && row.target==it) {
            rows[i].turns+=max(0,turns); rows[i].gained+=gained; rows[i].attempts+=1; merged=true; break;
        }
        if (!merged) rows[count(rows)]=new SmmTargetObservation(epoch,source,it,max(0,turns),gained,1);
    }
    return count(targets)>0;
}

boolean smmTargetObserve(string epoch,string source,int turns,item intended,
                      int [item] before,int [item] after,SmmTargetObservation [int] rows) {
    boolean [item] targets;
    if (intended!=$item[none]) targets[intended]=true;
    return smmTargetObserve(epoch,source,turns,targets,before,after,rows);
}

void smmTargetRecord(string epoch,string source,int turns,boolean [item] intended,int [item] before,int [item] after) {
    if (epoch!=smmRPEpoch()) return;
    SmmTargetObservation [int] rows;
    smmTargetRead(rows);
    boolean changed=smmTargetObserve(epoch,source,turns,intended,before,after,rows);
    if (changed && !map_to_file(rows,smmTargetProgressFile()))
        abort("Could not persist target production evidence; inspect the completed action before continuing.");
}

void smmTargetRecord(string epoch,string source,int turns,item intended,int [item] before,int [item] after) {
    boolean [item] targets;
    if (intended!=$item[none]) targets[intended]=true;
    smmTargetRecord(epoch,source,turns,targets,before,after);
}

int [string] smmTargetTotals(item target,string source,SmmTargetObservation [int] rows) {
    int [string] totals;
    boolean [string] days;
    foreach i, row in rows if (row.target==target && (source=="" || row.source==source)) {
        totals["turns"]+=max(0,row.turns); totals["gained"]+=max(0,row.gained); totals["attempts"]+=max(1,row.attempts);
        // Several sources, or an ascension, on one date still count as one day.
        days[split_string(row.epoch,":")[0]]=true;
    }
    totals["days"]=count(days);
    return totals;
}
