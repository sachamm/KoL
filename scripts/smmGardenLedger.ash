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
// garden.open outside tall grass and the rose and mushroom visits (the day's
// last fight stays unsettled: only the next adventure's number shows its cost); the
// mushroom visit (action, page level, preference before and after, or why it
// was skipped); rose fights offered (the census), fought and photographed, and
// the maze's points, age and chests (rose.source=pass for a day pass), what
// an opened chest held; a loam trial's growth; the test night; c* at the end of the day, gap
// purchases and whether a whole gap was bought; berries and Mu; and for each
// garden output, copies deposited and used from the log, copies a Museum pause
// holds back at the close, copies sold and Meat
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

// KoLmafia numbers an adventure "[N] Zone" before it happens, by turns played
// or (logReverseOrder) by adventures left. True when this log counts down.
boolean smmGLCountsDown(string [int] lines) {
    int last=-1; int up; int down;
    foreach i, line in lines if (line.starts_with("[")) {
        matcher header=create_matcher("^\\[([0-9]+)\\] ",line);
        if (!header.find()) continue;
        int turn=header.group(1).to_int();
        if (last>=0 && turn==last+1) up+=1;
        if (last>=0 && turn==last-1) down+=1;
        last=turn;
    }
    return down>up;
}

// Whether the adventure numbered `turn` cost a turn, from the next number.
// Counting down, adventures gained in between are part of the difference.
boolean smmGLPaid(int turn, int next, int gained, boolean countsDown) {
    return next!=turn+(countsDown ? gained : 0);
}

// A paid fight, with the crop planted when it was won.
void smmGLPaidFight(string [string] row, string part, string crop, boolean outside, int n) {
    if (crop=="grass") smmGLAdd(row,"fights.grass."+part,n);
    else if (outside) smmGLAdd(row,"fights.notGrass",n);
}

string smmGLAfter(string text, string prefix) {
    if (!text.starts_with(prefix)) return "";
    return replace_string(substring(text,length(prefix)),"|","/");
}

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
    int gained=0;            // adventures gained since the last header
    string zone=""; boolean rose=false;
    boolean fight=false;     // a won fight waiting for the next header, which tells whether it was paid
    string fightCrop; string fightPart; boolean fightOutside;
    int [string] early; int [string] earlyOutside; // paid fights before the log shows the crop
    boolean journaled=false; // the schedule's own mushroom line has been read
    boolean chose=false;     // choice 1410 was just taken (logs from before the schedule)
    int dropsAtSplit=-1; int dropsMax=0;
    string harvestCrop="";   // inside a harvest's item lines
    int [item] harvested;
    int [item] deposited; int [item] used;
    string [int] lines=split_string(log,"\n");
    boolean countsDown=smmGLCountsDown(lines);
    foreach n, raw in lines {
        string line=raw.replace_string("\r","");
        // A harvest's items follow its journal line or KoLmafia's "Harvesting your garden".
        if (harvestCrop!="") {
            SmmGLGain gain=smmGLGainFrom(line);
            if (gain.it!=$item[none]) { harvested[gain.it]+=gain.copies; continue; }
            if (!line.starts_with("Preference ") && line!="" && !line.contains_text("campground.php") && !line.contains_text("whichchoice=1410") && !line.starts_with("> SMM_GARDEN harvest")) harvestCrop="";
        }
        // A new adventure: its number settles the fight before it.
        matcher header=create_matcher("^\\[([0-9]+)\\] (.+)$",line);
        if (header.find()) {
            int turn=header.group(1).to_int();
            if (fight && smmGLPaid(lastTurn,turn,gained,countsDown)) {
                smmGLAdd(row,"fights.paid."+fightPart,1);
                if (fightCrop!="") smmGLPaidFight(row,fightPart,fightCrop,fightOutside,1);
                else if (fightOutside) earlyOutside[fightPart]+=1;
                else early[fightPart]+=1;
            }
            zone=header.group(2); lastTurn=turn; gained=0;
            fight=false; chose=false; rose=zone=="The Black Rose Garden";
            continue;
        }
        matcher more=create_matcher("^(?:Round [0-9]+: |After Battle: )?You gain ([0-9,]+) Adventures?\\b",line);
        if (more.find()) { gained+=more.group(1).to_int(); continue; }
        if (line.starts_with("Round ") && line.contains_text(" wins the fight!") && lastTurn>=0 && !fight) {
            fight=true; fightCrop=crop; fightPart=afterMain ? "after" : "main";
            fightOutside=openRan && !rose && zone!="Your Mushroom Garden";
        }
        if (line.starts_with("Took choice 1637/1: ")) smmGLAdd(row,line.starts_with("Took choice 1637/1: Fight ") ? "rose.fought" : "rose.taken",1);
        if (line.contains_text("photo of your foe appears inside it") && rose) smmGLAdd(row,"rose.photographed",1);
        // Plantings: "use 1 <seed>", then the packet it gives back.
        matcher plant=create_matcher("^use 1 (.+?)\\s*$",line);
        if (plant.find() && (kSmmGLSeeds contains entity_decode(plant.group(1)))) {
            smmGLAdd(row,"plantings",1); chose=false;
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
            case "plant":
                smmGLAdd(row,"swaps",1);
                if (firstReturned=="") firstReturned=f["from"];
                crop=f["crop"];
                break;
            case "refused": // the seed's use line named a crop that was not planted
                smmGLAdd(row,"refused",1);
                if (firstReturned=="") firstReturned=f["from"];
                crop=f["now"]; expectReturn=false;
                break;
            case "stop": row["stopped"]=smmGLAfter(rest,"stop reason="); break;
            case "harvest":
                harvestCrop=f["crop"];
                if (firstReturned=="" && row["plantings"].to_int()==0) firstReturned=f["crop"];
                if (crop=="") crop=f["crop"];
                if (f["crop"]=="grass") smmGLAdd(row,"patches",(f contains "patches") ? f["patches"].to_int() : f["age"].to_int()>=8 ? 1 : f["age"].to_int());
                if (f["crop"]=="rock") smmGLAdd(row,"harvests",1);
                break;
            case "census":
                string [string] c;
                foreach i, part in split_string(smmGLAfter(rest,"census "),";") { int eq=index_of(part,"="); if (eq>0) c[substring(part,0,eq)]=substring(part,eq+1); }
                row["rose.offered"]=c["open"]; row["rose.points"]=c["points"]; row["rose.age"]=c["age"];
                row["rose.chests"]=c["chests"]; if (c["source"]!="") row["rose.source"]=c["source"];
                break;
            case "chest": row["rose.chest"]=(row["rose.chest"]=="" ? "" : row["rose.chest"]+",")+f["contents"]; break;
            case "pass": row["rose.pass"]=f["used"]; break;
            case "loam": row["loam"]=f["crop"]+":"+f["before"]+">"+f["after"]; break;
            case "mushroom":
                journaled=true;
                row["mushroom.action"]=f["action"]; row["mushroom.page"]=f["page"];
                row["mushroom.before"]=f["preference"]; row["mushroom.after"]=f["after"];
                break;
            case "mushroomSkipped": row["mushroom.skipped"]=smmGLAfter(rest,"mushroomSkipped reason="); break;
            case "testnight": if (f contains "result") row["testNight"]=f["result"]; else row["testNight"]="started:"+f["size"]; break;
            case "close": row["closeCrop"]=f["crop"]; break;
            case "fertilizer": break;
            }
            continue;
        }
        // The mushroom visit in logs from before the schedule: the choice, then
        // the one level change that follows it. Later changes are not the visit's.
        // A picked mushroom follows its choice line. Walking away (3) is no visit.
        boolean picked=line.starts_with("Took choice 1410/2");
        if (picked) harvestCrop="mushroom";
        if (picked || line.starts_with("Took choice 1410/1")) {
            if (!journaled) { row["mushroom.action"]=picked ? "pick" : "fertilize"; chose=true; }
            continue;
        }
        matcher level=create_matcher("^Preference mushroomGardenCropLevel changed from ([0-9]*) to ([0-9]*)",line);
        if (level.find()) {
            if (chose && !journaled) { row["mushroom.before"]=level.group(1); row["mushroom.after"]=level.group(2); }
            chose=false;
            continue;
        }
        // Fertilizer.
        matcher drops=create_matcher("^Preference _pokeGrowFertilizerDrops changed from ([0-9]*) to ([0-9]+)",line);
        if (drops.find()) { int now=drops.group(2).to_int(); if (now>dropsMax) dropsMax=now; continue; }
        matcher use=create_matcher("^use ([0-9]+) (.+?)\\s*$",line);
        if (use.find()) {
            item it=to_item(entity_decode(use.group(2)));
            if (smmGLOutput(it)) used[it]+=use.group(1).to_int();
            continue;
        }
        if (line.starts_with("put in display case: ")) { // one or more "N item", comma-separated
            foreach i, part in split_string(substring(line,21),", (?=[0-9])") {
                matcher put=create_matcher("^([0-9,]+) (.+?)\\s*$",part);
                if (!put.find()) continue;
                item it=to_item(entity_decode(put.group(2)));
                if (smmGLOutput(it)) deposited[it]+=put.group(1).to_int();
            }
            continue;
        }
        SmmGLGain gain=smmGLGainFrom(line);
        if (gain.it==to_item(kSmmGardenFertilizer)) { smmGLAdd(row,"fertilizer.got",gain.copies); continue; }
        // Task boundaries.
        if (line.starts_with("> smmDaily: garden.open [on] ")) openRan=true;
        if (line.starts_with("> smmDaily: garbo ")) inGarbo=true;
        else if (create_matcher("^> smmDaily: [a-z.]+ \\[(?:on|legacy|dry|off)\\]",line).find()) inGarbo=false; // another task, not a message
        if (line.starts_with("> This run of garbo") && inGarbo && !afterMain) { afterMain=true; dropsAtSplit=dropsMax; }
        if (line.starts_with("> Spending: bought ") && line.contains_text("(portfolio ")) smmGLAdd(row,"gap.buys",1);
        if (line.starts_with("Preference _smm.museum.placePriceDay changed from ")) {
            int to=index_of(line," to ");
            if (to>0 && substring(line,to+4).to_int()>0) row["gap.closed"]="true"; // a whole Museum gap was bought today
        }
        if (line.starts_with("Preference smm.museum.placePrice changed from ")) {
            int to=index_of(line," to ");
            if (to>0) row["cstar"]=substring(line,to+4);
        }
    }
    // The day's last fight has no later number to settle it.
    if (fight) row["fights.unsettled"]="1";
    foreach part in $strings[main, after] {
        if (firstReturned!="") {
            smmGLPaidFight(row,part,firstReturned,false,early[part]);
            smmGLPaidFight(row,part,firstReturned,true,earlyOutside[part]);
        } else smmGLAdd(row,"fights.unknownCrop",early[part]+earlyOutside[part]);
    }
    if (dropsMax>0) row["fertilizer.drops"]=dropsMax.to_string();
    if (dropsAtSplit>=0 && dropsMax>dropsAtSplit) row["fertilizer.dropsAfter"]=(dropsMax-dropsAtSplit).to_string();
    smmGLAdd(row,"fertilizer.used",used[to_item(kSmmGardenFertilizer)]);
    if (firstReturned!="") row["crop.start"]=firstReturned;
    if (crop!="") row["crop.end"]=crop;
    foreach it, copies in harvested {
        if (it.to_string().ends_with(" berry")) smmGLAdd(row,"berries",copies);
        if (it==$item[Mu]) smmGLAdd(row,"mu",copies);
    }
    foreach it, copies in harvested if (smmGLOutput(it)) smmGLAdd(row,"out."+it.to_int()+".harvested",copies);
    foreach it, copies in deposited smmGLAdd(row,"out."+it.to_int()+".deposited",copies);
    foreach it, copies in used if (it.to_int()!=kSmmGardenFertilizer) smmGLAdd(row,"out."+it.to_int()+".used",copies);
    return row;
}

int kSmmGLMuStop=4000000; // a Mu sold for less ends the fertilizer's use (garden.md section 6)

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
        // Each sale counts: the average of several could hide a cheap one.
        if (it==$item[Mu] && sale.meat<kSmmGLMuStop.to_float()*sale.quantity) smmGLAdd(row,"mu.cheap",sale.quantity);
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

// Copies of today's harvest kept out of the case by a Museum pause (#590), as
// held at the close. A log cannot show them, so a rebuilt row keeps them.
void smmGardenLedgerPaused(string [string] row) {
    int [int] held;
    foreach key, copies in row if (key.starts_with("out.") && key.ends_with(".harvested")) {
        item it=to_item(split_string(key,"\\.")[1].to_int());
        string pause=smmMuseumPause(it);
        if (!smmMuseumPauseStopsDeposits(pause)) continue;
        SmmMuseumGoal goal; // "all" needs no ranking
        if (pause=="top10") goal=smmMuseumGoal(it);
        if (pause=="top10" && !goal.known) continue;
        if (smmMuseumPauseHolds(it,goal)) held[it.to_int()]=item_amount(it)+closet_amount(it)+storage_amount(it);
    }
    foreach id, copies in held smmGLAdd(row,"out."+id+".paused",copies);
}
void smmGardenLedgerKeepPaused(string [string] row, string [string] earlier) {
    foreach key, copies in earlier if (key.ends_with(".paused")) row[key]=copies;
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
        smmGardenLedgerPaused(row);
        row["source"]="close"; row["complete"]="false";
        if (!smmGardenLedgerSave(today,row)) return "the garden ledger could not be written";
        string yesterday=smmGardenLedgerShift(today,-1);
        if (!smmGardenLedgerComplete(yesterday)) {
            string [string] back=smmGardenLedgerDay(smmGardenLedgerPlayer(),yesterday,shop,"rebuilt",true);
            string [string] ledger=smmGardenLedgerLoad();
            if (ledger contains yesterday) smmGardenLedgerKeepPaused(back,smmGardenLedgerDecode(ledger[yesterday]));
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
    int fertilized; int fertilizerSold; int mu; int muSold; int muMeat; int muCheap;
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
        fertilized+=smmGLInt(row,"fertilizer.used"); fertilizerSold+=smmGLInt(row,"out."+kSmmGardenFertilizer+".sold");
        mu+=smmGLInt(row,"mu"); muSold+=smmGLInt(row,"out.9812.sold"); muMeat+=smmGLInt(row,"out.9812.meat"); muCheap+=smmGLInt(row,"mu.cheap");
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
    out[count(out)]="Fertilizer: "+fertilized+" used on the grass, "+fertilizerSold+" sold. Mu harvested: "+mu+(muSold>0 ? "; sold "+muSold+" at "+(muMeat/muSold)+" each on average" : "")+"."
        +(muCheap>0 ? " "+muCheap+" sold under 4,000,000: stop using fertilizer (smm.IR.gardenGrassStop=true, garden.md section 6)." : "");
    out[count(out)]="Outputs: "+deposited+" copies deposited, "+sold+" sold for "+meat+" Meat received; harvest value at pricegun's averages "+value+" (not Meat).";
    return out;
}

// Writes baseline rows for `first` to `last` from the session logs, one day
// at a time. Days that already have a complete row are left alone.
int smmGardenLedgerBaseline(string player, string first, string last) {
    string [int] shop=get_shop_log();
    string [string] ledger=smmGardenLedgerLoad();
    int written;
    for (string date=first; date<=last && date<smmGardenToday(); date=smmGardenLedgerShift(date,1)) { // today's log is not finished
        // An unfinished row is rebuilt.
        if ((ledger contains date) && smmGardenLedgerDecode(ledger[date])["complete"]=="true") continue;
        string [string] row=smmGardenLedgerDay(player,date,shop,"baseline",true);
        if (row["log"]=="missing") continue;
        if (ledger contains date) smmGardenLedgerKeepPaused(row,smmGardenLedgerDecode(ledger[date]));
        ledger[date]=smmGardenLedgerEncode(row);
        written+=1;
    }
    if (written>0 && !map_to_file(ledger,smmGardenLedgerFile())) abort("Could not write "+smmGardenLedgerFile()+".");
    return written;
}
