import <smmUtils.ash>

record SmmCDModel {
    monster foe;
    item product;
    string source;
    float rate;
    boolean item_bonus;
    string conditions;
    int measured;
    string evidence;
    string context;
    boolean complete;
};
SmmCDModel [string] smmCDRows;

string smmCDContext() { return my_id()+"|"+my_ascensions()+"|"+my_path().to_int(); }

boolean smmCDConditions(string conditions,string [string] actual) {
    if (conditions=="" || conditions.starts_with("&") || conditions.ends_with("&") || conditions.contains_text("&&")) return false;
    boolean [string] seen;
    foreach i, pair in conditions.split_string("&") {
        matcher field=create_matcher("^([A-Za-z_][A-Za-z0-9_.]*)=(.*)$",pair);
        if (!field.find() || seen[field.group(1)]) return false;
        seen[field.group(1)]=true;
        if (!(actual contains field.group(1)) || actual[field.group(1)]!=url_decode(field.group(2))) return false;
    }
    return count(seen)>0;
}

boolean smmCDValid(SmmCDModel row,string context,int now,int age,string [string] actual) {
    if (!row.complete || row.source!="locket" || row.foe==$monster[none] || row.product==$item[none]
        || row.rate<0 || row.rate>100 || row.context!=context || context=="" || row.evidence==""
        || age<1 || age>365 || row.measured<=0 || row.measured>now || now-row.measured>age*86400
        || !smmCDConditions(row.conditions,actual)) return false;
    int matching;
    foreach i, drop in item_drops_array(row.foe) if (drop.drop==row.product && drop.type=="c") matching+=1;
    return matching==1;
}

string [string] smmCDProperties(SmmCDModel row) {
    string [string] actual;
    foreach i, pair in row.conditions.split_string("&") {
        matcher field=create_matcher("^([A-Za-z_][A-Za-z0-9_.]*)=(.*)$",pair);
        if (field.find()) actual[field.group(1)]=get_property(field.group(1));
    }
    return actual;
}

void smmCDLoad() {
    clear(smmCDRows);
    if (my_id()>0 && get_property("smm.IR.conditionalDropsFile")!="") file_to_map(get_property("smm.IR.conditionalDropsFile"),smmCDRows);
}

float [item] smmCDChances(monster foe,string source,float bonus) {
    float [item] result; boolean [item] duplicate;
    int age=get_property("smm.IR.conditionalDropMaxAgeDays")=="" ? 30 : get_property("smm.IR.conditionalDropMaxAgeDays").to_int();
    foreach id, row in smmCDRows if (row.foe==foe && row.source==source && smmCDValid(row,smmCDContext(),now_to_int()/1000,age,smmCDProperties(row))) {
        if (result contains row.product) duplicate[row.product]=true;
        result[row.product]=min(1.0,max(0.0,row.rate/100.0*(row.item_bonus ? 1+bonus/100.0 : 1)));
    }
    foreach it in duplicate remove result[it];
    return result;
}

string smmCDKey(monster foe,string source) {
    string key;
    float [item] reduced=smmCDChances(foe,source,-50);
    foreach product, chance in smmCDChances(foe,source,0) key+=product.to_int()+":"+chance+":"+reduced[product]+"|";
    return key;
}
