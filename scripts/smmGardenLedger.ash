// The garden ledger (docs/slot-plans/garden.md section 9, #594).
//
// One row per game day, read from that day's session log: smmdaily cannot see
// the fights inside garbo any other way. close.report writes today's row
// (marked incomplete: the day may go on) and rebuilds yesterday's from its
// whole log when yesterday has no complete row. A ledger error is only a note,
// because close.report is a critical task. The same parser builds the
// baseline over earlier logs, and `gardenledger report` checks section 9's
// acceptance over the last 14 days.
//
// The file is smm-garden-ledger-<player id>.txt in KoLmafia's data folder,
// outside Git: date, then key=value fields separated by "|". It holds counts
// and the garden's own events, never a session log's text.
//
// What a row holds (section 9): the crop at rollover; plantings (every seed
// used, garbo's included), the schedule's own swaps and refusals; harvested
// outputs by item; Poké-Gro fertilizer drops (and those after garbo's main
// run), copies gained and used, tall grass patches taken; paid fights, in tall
// grass or not, before and after garbo's main run ended, and those after
// garden.open outside tall grass and the rose and mushroom visits; the
// mushroom visit (action, page level, preference before and after, or why it
// was skipped); rose fights offered (the census), fought and photographed, and
// the maze's points; the test night; c* at the end of the day; and for each
// garden output, copies deposited and used from the log, copies sold and Meat
// received from the store log, and, apart, the day's pricegun value of the
// harvest (cached averages only, no request).

import <smmGarden.ash>
import <smmPricegun.ash>
import <smmDailyIncome.ash>

string smmGardenLedgerFileOverride; // offline tests only
string smmGardenLedgerPlayerOverride; // offline tests only
string smmGardenLedgerPlayer() { return smmGardenLedgerPlayerOverride!="" ? smmGardenLedgerPlayerOverride : my_name(); }
string smmGardenLedgerFile() {
    if (smmGardenLedgerFileOverride!="") return smmGardenLedgerFileOverride;
    return "smm-garden-ledger-"+my_id()+".txt";
}

// Seed packets by name, as the session log prints them, and their crop.
string [string] kSmmGLSeeds = {
    "black garden rose":"black_rose", "packet of rock seeds":"rock", "packet of mushroom spores":"mushroom",
    "packet of tall grass seeds":"grass", "packet of thanksgarden seeds":"thanksgarden", "packet of pumpkin seeds":"pumpkin",
    "Peppermint Pip Packet":"peppermint", "packet of dragon's teeth":"skeleton", "packet of beer seeds":"beer", "packet of winter seeds":"winter"
};

boolean smmGLOutput(item it) {
    if (it==$item[none]) return false;
    int id=it.to_int();
    if (id>=10483 && id<=10497) return true; // the mushroom sizes, slab, filet, tea, whiskey, Masquerade pieces and the house
    if (id==kSmmGardenFertilizer) return true;
    return $items[groveling gravel, milestone, whet stone, fruity pebble, bolder boulder, hard rock, lodestone, molehill mountain, strange stalagmite,
        cornucopia, megacopia, amulet coin, luck incense, muscle band, razor fang, shell bell, smoke ball,
        Egnaro berry, Glum berry, Jamocha berry, Keese berry, Nadsat berry, Sitrep berry, Snarf berry, Tapioc berry, Mu,
        Unspeakachu, Stooper, Disgeist, Bowlet, Cornbeefadon, black rose bowl, clove incense, piranha pollen] contains it
        || it==to_item("black garden rosé");
}

boolean smmGLRoseFoe(string name) {
    return $strings[rose golem, rose garden gnome, hollow-eyed angel statue, giant flamingo statue, weeping cherub statue] contains name.to_lower_case();
}

// "You acquire an item: X" or "You acquire X (N)": the item and how many.
record SmmGLGain { item it; int copies; };
SmmGLGain smmGLGainFrom(string line) {
    SmmGLGain gain;
    matcher one=create_matcher("^(?:Round [0-9]+: |After Battle: )?You acquire an item: (.+?)\\s*$",line);
    if (one.find()) { gain.it=to_item(entity_decode(one.group(1))); gain.copies=1; return gain; }
    matcher many=create_matcher("^(?:Round [0-9]+: |After Battle: )?You acquire (.+) \\(([0-9,]+)\\)\\s*$",line);
    if (many.find()) { gain.it=to_item(entity_decode(many.group(1))); gain.copies=many.group(2).to_int(); }
    return gain;
}

// key=value pairs of a "> SMM_GARDEN <event> k=v ..." line.
string [string] smmGLFields(string rest) {
    string [string] out;
    foreach i, part in split_string(rest," ") {
        int eq=index_of(part,"=");
        if (eq>0) out[substring(part,0,eq)]=substring(part,eq+1);
    }
    return out;
}

void smmGLAdd(string [string] row, string key, int n) { if (n!=0) row[key]=(row[key].to_int()+n).to_string(); }

// One day's row from its session log.
string [string] smmGardenLedgerParse(string log) {
    string [string] row;
    string crop="";          // the planted crop, "" until the log shows it
    string firstReturned=""; // the crop before the day's first planting
    boolean expectReturn=false;
    boolean afterMain=false; // garbo's main run (task garbo) has ended
    boolean inGarbo=false;
    boolean openRan=false;   // garden.open has run
    int lastTurn=-1;
    string zone=""; boolean paid=false; boolean fight=false; boolean rose=false;
    int dropsAtSplit=-1; int dropsMax=0;
    string harvestCrop="";   // inside a harvest's item lines
    int [item] harvested;
    int [item] deposited; int [item] used;
    foreach n, raw in split_string(log,"\n") {
        string line=raw.replace_string("\r","");
        // A harvest's items follow its journal line or KoLmafia's "Harvesting your garden".
        if (harvestCrop!="") {
            SmmGLGain gain=smmGLGainFrom(line);
            if (gain.it!=$item[none]) { harvested[gain.it]+=gain.copies; continue; }
            if (!line.starts_with("Preference ") && line!="" && !line.contains_text("campground.php") && !line.starts_with("> SMM_GARDEN harvest")) harvestCrop="";
        }
        // A new adventure. KoLmafia numbers it by turns played or, as here, by
        // adventures left: a number that changed means a paid turn, a repeated
        // one a free fight (food or drink between two fights can blur this).
        matcher header=create_matcher("^\\[([0-9]+)\\] (.+)$",line);
        if (header.find()) {
            int turn=header.group(1).to_int();
            zone=header.group(2); paid=lastTurn>=0 && turn!=lastTurn; lastTurn=turn;
            fight=false; rose=zone=="The Black Rose Garden";
            continue;
        }
        // A paid fight counts once, with the crop planted when it was won.
        if (line.starts_with("Round ") && line.contains_text(" wins the fight!") && paid && !fight) {
            fight=true;
            string part=afterMain ? "after" : "main";
            smmGLAdd(row,"fights.paid."+part,1);
            if (crop=="grass") smmGLAdd(row,"fights.grass."+part,1);
            else if (openRan && !rose && zone!="Your Mushroom Garden") smmGLAdd(row,"fights.notGrass",1);
        }
        if (line.starts_with("Encounter: ") && rose && smmGLRoseFoe(substring(line,11))) smmGLAdd(row,"rose.fought",1);
        if (line.contains_text("photo of your foe appears inside it") && rose) smmGLAdd(row,"rose.photographed",1);
        // Plantings: "use 1 <seed>", then the packet it gives back.
        matcher plant=create_matcher("^use 1 (.+?)\\s*$",line);
        if (plant.find() && (kSmmGLSeeds contains entity_decode(plant.group(1)))) {
            smmGLAdd(row,"plantings",1);
            if (firstReturned=="" && row["plantings"]=="1") expectReturn=true;
            crop=kSmmGLSeeds[entity_decode(plant.group(1))];
            continue;
        }
        if (expectReturn) {
            SmmGLGain back=smmGLGainFrom(line);
            if (back.it!=$item[none] && (kSmmGLSeeds contains back.it.to_string())) { firstReturned=kSmmGLSeeds[back.it.to_string()]; expectReturn=false; continue; }
            if (!line.starts_with("Preference ") && line!="") expectReturn=false;
        }
        if (line=="Harvesting your garden") { harvestCrop=crop=="" ? "?" : crop; smmGLAdd(row,"harvests",1); continue; }
        // The garden schedule's own lines.
        if (line.starts_with("> SMM_GARDEN ")) {
            string rest=substring(line,13);
            string event=index_of(rest," ")<0 ? rest : substring(rest,0,index_of(rest," "));
            string [string] f=smmGLFields(rest);
            switch (event) {
            case "plant": smmGLAdd(row,"swaps",1); break;
            case "refused": smmGLAdd(row,"refused",1); break;
            case "stop": row["stopped"]=replace_string(substring(rest,length("stop reason=")),"|","/"); break;
            case "harvest":
                harvestCrop=f["crop"];
                if (f["crop"]=="grass") smmGLAdd(row,"patches",(f contains "patches") ? f["patches"].to_int() : f["age"].to_int()>=8 ? 1 : f["age"].to_int());
                if (f["crop"]=="rock") smmGLAdd(row,"harvests",1);
                break;
            case "census":
                string [string] c;
                foreach i, part in split_string(substring(rest,7),";") { int eq=index_of(part,"="); if (eq>0) c[substring(part,0,eq)]=substring(part,eq+1); }
                row["rose.offered"]=c["open"]; row["rose.points"]=c["points"];
                break;
            case "mushroom":
                row["mushroom.action"]=f["action"]; row["mushroom.page"]=f["page"];
                row["mushroom.before"]=f["preference"]; row["mushroom.after"]=f["after"];
                break;
            case "mushroomSkipped": row["mushroom.skipped"]=replace_string(substring(rest,length("mushroomSkipped reason=")),"|","/"); break;
            case "testnight": if (f contains "result") row["testNight"]=f["result"]; else row["testNight"]="started:"+f["size"]; break;
            case "close": row["closeCrop"]=f["crop"]; break;
            case "fertilizer": break;
            }
            continue;
        }
        // The mushroom visit in logs from before the schedule.
        if (line.starts_with("Took choice 1410/1")) { if (row["mushroom.action"]=="") row["mushroom.action"]="fertilize"; continue; }
        if (line.starts_with("Took choice 1410/2")) { if (row["mushroom.action"]=="") row["mushroom.action"]="pick"; continue; }
        matcher level=create_matcher("^Preference mushroomGardenCropLevel changed from ([0-9]*) to ([0-9]*)",line);
        if (level.find()) { if (row["mushroom.before"]=="") row["mushroom.before"]=level.group(1); row["mushroom.after"]=level.group(2); continue; }
        // Fertilizer.
        matcher drops=create_matcher("^Preference _pokeGrowFertilizerDrops changed from ([0-9]*) to ([0-9]+)",line);
        if (drops.find()) { int now=drops.group(2).to_int(); if (now>dropsMax) dropsMax=now; continue; }
        matcher use=create_matcher("^use ([0-9]+) (.+?)\\s*$",line);
        if (use.find()) {
            item it=to_item(entity_decode(use.group(2)));
            if (smmGLOutput(it)) used[it]+=use.group(1).to_int();
            continue;
        }
        matcher put=create_matcher("^put in display case: ([0-9,]+) (.+?)\\s*$",line);
        if (put.find()) {
            item it=to_item(entity_decode(put.group(2)));
            if (smmGLOutput(it)) deposited[it]+=put.group(1).to_int();
            continue;
        }
        SmmGLGain gain=smmGLGainFrom(line);
        if (gain.it==to_item(kSmmGardenFertilizer)) { smmGLAdd(row,"fertilizer.got",gain.copies); continue; }
        // Task boundaries.
        if (line.starts_with("> smmDaily: garden.open ")) openRan=true;
        if (line.starts_with("> smmDaily: garbo ")) inGarbo=true;
        else if (line.starts_with("> smmDaily: ")) inGarbo=false;
        if (line.starts_with("> This run of garbo") && inGarbo && !afterMain) { afterMain=true; dropsAtSplit=dropsMax; }
        if (line.starts_with("Preference smm.museum.placePrice changed from ")) {
            int to=index_of(line," to ");
            if (to>0) row["cstar"]=substring(line,to+4);
        }
    }
    if (dropsMax>0) row["fertilizer.drops"]=dropsMax.to_string();
    if (dropsAtSplit>=0 && dropsMax>dropsAtSplit) row["fertilizer.dropsAfter"]=(dropsMax-dropsAtSplit).to_string();
    smmGLAdd(row,"fertilizer.used",used[to_item(kSmmGardenFertilizer)]);
    if (firstReturned!="") row["crop.start"]=firstReturned;
    if (crop!="") row["crop.end"]=crop;
    foreach it, copies in harvested if (smmGLOutput(it)) smmGLAdd(row,"out."+it.to_int()+".harvested",copies);
    foreach it, copies in deposited smmGLAdd(row,"out."+it.to_int()+".deposited",copies);
    foreach it, copies in used if (it.to_int()!=kSmmGardenFertilizer) smmGLAdd(row,"out."+it.to_int()+".used",copies);
    return row;
}

// Store-log sales of garden outputs on `date` (yyyyMMdd): copies and Meat
// received, by item. The store log's date is the server's, not the game day's.
void smmGardenLedgerSales(string [string] row, string [int] shopLog, string date) {
    foreach i, entry in shopLog {
        SmmIncomeSale sale=smmIncomeSaleFrom(entry);
        if (!sale.valid || "20"+substring(sale.stamp.to_string(),0,6)!=date) continue;
        string [int] fields=split_string(sale.key,"\\|");
        item it=to_item(url_decode(fields[2]));
        if (!smmGLOutput(it)) continue;
        smmGLAdd(row,"out."+it.to_int()+".sold",sale.quantity);
        smmGLAdd(row,"out."+it.to_int()+".meat",sale.meat);
        smmGLAdd(row,"meat.received",sale.meat);
    }
}

// The harvest's value at pricegun's cached averages, apart from Meat received.
void smmGardenLedgerValue(string [string] row) {
    float value;
    foreach key, copies in row if (key.starts_with("out.") && key.ends_with(".harvested")) {
        item it=to_item(split_string(key,"\\.")[1].to_int());
        string cached=smmPricegunCachedResponse(it);
        if (cached!="") value+=copies.to_int()*max(0.0,smmPricegunParseAverage(cached,it.to_int()));
    }
    if (value>0) row["value.pricegun"]=round(value).to_string();
}

string smmGardenLedgerEncode(string [string] row) {
    string out;
    foreach key, value in row if (value!="") out+=(out=="" ? "" : "|")+key+"="+replace_string(replace_string(value,"|","/"),"\t"," ");
    return out;
}
string [string] smmGardenLedgerDecode(string text) {
    string [string] row;
    foreach i, part in split_string(text,"\\|") { int eq=index_of(part,"="); if (eq>0) row[substring(part,0,eq)]=substring(part,eq+1); }
    return row;
}

string [string] smmGardenLedgerLoad() {
    string [string] ledger;
    file_to_map(smmGardenLedgerFile(),ledger);
    return ledger;
}

boolean smmGardenLedgerSave(string date, string [string] row) {
    string [string] ledger=smmGardenLedgerLoad();
    ledger[date]=smmGardenLedgerEncode(row);
    return map_to_file(ledger,smmGardenLedgerFile());
}

boolean smmGardenLedgerComplete(string date) {
    string [string] ledger=smmGardenLedgerLoad();
    return (ledger contains date) && smmGardenLedgerDecode(ledger[date])["complete"]=="true";
}

// One day's row from its session logs (KoLmafia's per-date files).
string [string] smmGardenLedgerDay(string player, string date, string [int] shopLog, string source, boolean complete) {
    string log;
    foreach i, text in session_logs(player,date,0) log+=text;
    string [string] row=smmGardenLedgerParse(log);
    smmGardenLedgerSales(row,shopLog,date);
    smmGardenLedgerValue(row);
    row["source"]=source; row["complete"]=complete.to_string();
    if (log=="") row["log"]="missing";
    return row;
}

string smmGardenLedgerShift(string date, int days) {
    return timestamp_to_date(date_to_timestamp("yyyyMMdd",date)+43200000+days*86400000,"yyyyMMdd");
}

// close.report: today's row, and yesterday's again when it is not complete.
// Returns a note, "" when all went well.
string smmGardenLedgerClose(string todaysLog, string today) {
    if (my_id().to_int()<1 && smmGardenLedgerFileOverride=="") return ""; // logged out: no player to file it under
    {
        string [int] shop=get_shop_log();
        string [string] row=smmGardenLedgerParse(todaysLog);
        smmGardenLedgerSales(row,shop,today);
        smmGardenLedgerValue(row);
        row["source"]="close"; row["complete"]="false";
        if (!smmGardenLedgerSave(today,row)) return "the garden ledger could not be written";
        string yesterday=smmGardenLedgerShift(today,-1);
        if (!smmGardenLedgerComplete(yesterday)) {
            string [string] back=smmGardenLedgerDay(smmGardenLedgerPlayer(),yesterday,shop,"rebuilt",true);
            if (back["log"]!="missing" && !smmGardenLedgerSave(yesterday,back)) return "yesterday's garden ledger row could not be rebuilt";
        }
    }
    return "";
}

// ---------------------------------------------------------------------------
// The 14-day report (section 9's acceptance) and the baseline.

int smmGLInt(string [string] row, string key) { return row[key].to_int(); }

boolean smmGLSmallRocks(string [string] row) {
    foreach it in $items[groveling gravel, milestone, whet stone] if (smmGLInt(row,"out."+it.to_int()+".harvested")<1) return false;
    return true;
}

// Lines for the days in `ledger` from `first` to `last`, in order.
string [int] smmGardenLedgerReport(string [string] ledger, string first, string last) {
    string [int] out;
    int days; int harvestDays; int rockSets; int notGrass; int fertileDays; int dryFertileDays;
    int visits; int skipped; string skips; int resets; int roseFights; int roseDays; int photographed;
    int deposited; int sold; int meat; int value; int swaps; int refused;
    int lastSize=-1;
    foreach date, text in ledger {
        if (date<first || date>last) continue;
        string [string] row=smmGardenLedgerDecode(text);
        days+=1;
        if (smmGLInt(row,"harvests")>0 || smmGLInt(row,"patches")>0) harvestDays+=1;
        if (smmGLSmallRocks(row)) rockSets+=1;
        notGrass+=smmGLInt(row,"fights.notGrass");
        int grassFights=smmGLInt(row,"fights.grass.main")+smmGLInt(row,"fights.grass.after");
        if (grassFights>=60) { fertileDays+=1; if (smmGLInt(row,"fertilizer.drops")<1) dryFertileDays+=1; }
        if (row["mushroom.action"]!="") visits+=1;
        else if (row["mushroom.skipped"]!="") { skipped+=1; skips+=(skips=="" ? "" : "; ")+date+": "+row["mushroom.skipped"]; }
        int page=smmGLInt(row,"mushroom.page");
        if (lastSize>0 && page>0 && page<lastSize) resets+=1;
        if (row["mushroom.action"]=="pick") lastSize=1;
        else if (row["mushroom.action"]=="fertilize" && page>0) lastSize=page<=3 ? page+1 : page==4 ? 5 : page;
        roseFights+=smmGLInt(row,"rose.fought"); photographed+=smmGLInt(row,"rose.photographed");
        if (smmGLInt(row,"rose.fought")>0) roseDays+=1;
        swaps+=smmGLInt(row,"swaps"); refused+=smmGLInt(row,"refused");
        meat+=smmGLInt(row,"meat.received"); value+=smmGLInt(row,"value.pricegun");
        foreach key, n in row {
            if (key.ends_with(".deposited")) deposited+=n.to_int();
            if (key.ends_with(".sold")) sold+=n.to_int();
        }
    }
    out[count(out)]="Garden ledger "+first+" to "+last+": "+days+" days with a row.";
    out[count(out)]="Harvest on "+harvestDays+" of "+days+" days (13 of 14 wanted); one of each small rock on "+rockSets+".";
    out[count(out)]="Paid fights after garden.open outside tall grass, the rose and the mushroom visit: "+notGrass+" (0 wanted).";
    out[count(out)]="Days with 60 or more paid fights in tall grass: "+fertileDays+", of which "+dryFertileDays+" without fertilizer (two withdraw the estimate).";
    out[count(out)]="Mushroom visits: "+visits+" of "+days+" days; missed "+skipped+(skips!="" ? " ("+skips+")" : "")+"; unexplained level drops "+resets+".";
    out[count(out)]="Rose fights: "+roseFights+" on "+roseDays+" days ("+(days>0 ? to_string(roseFights/to_float(days),"%.1f") : "0")+" a day; baseline 2); photographed "+photographed+".";
    out[count(out)]="Own swaps "+swaps+", refused "+refused+".";
    out[count(out)]="Outputs: "+deposited+" copies deposited, "+sold+" sold for "+meat+" Meat received; harvest value at pricegun's averages "+value+" (not Meat).";
    return out;
}

// Writes baseline rows for `first` to `last` from the session logs, one day
// at a time. Days that already have a row are left alone.
int smmGardenLedgerBaseline(string player, string first, string last) {
    string [int] shop=get_shop_log();
    string [string] ledger=smmGardenLedgerLoad();
    int written;
    for (string date=first; date<=last; date=smmGardenLedgerShift(date,1)) {
        if (ledger contains date) continue;
        string [string] row=smmGardenLedgerDay(player,date,shop,"baseline",true);
        if (row["log"]=="missing") continue;
        ledger[date]=smmGardenLedgerEncode(row);
        written+=1;
    }
    if (written>0 && !map_to_file(ledger,smmGardenLedgerFile())) abort("Could not write "+smmGardenLedgerFile()+".");
    return written;
}
