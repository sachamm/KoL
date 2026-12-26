// Offline tests for the garden ledger (scripts/smmGardenLedger.ash, #594),
// on two short hand-written logs (tests/fixtures/sessions/SmmGarden_*.txt):
// one from before the garden schedule, one with its SMM_GARDEN lines.
import <smmGardenLedger.ash>

int checks;
int failures;
void check(boolean ok, string why) {
    checks+=1;
    if (!ok) { failures+=1; print("FAIL: "+why,"red"); }
}

string logOf(string date) {
    string log;
    foreach i, text in session_logs("SmmGarden",date,0) log+=text;
    return log;
}
string out(item it, string what) { return "out."+it.to_int()+"."+what; }

void main() {
    string dayOne=logOf("20270109");
    string dayTwo=logOf("20270110");
    check(dayOne!="" && dayTwo!="","the fixture logs are found");

    // Before the schedule: garbo's plantings, the old mushroom visit, the rose and paid fights.
    string [string] one=smmGardenLedgerParse(dayOne);
    check(one["crop.start"]=="grass" && one["crop.end"]=="grass" && one["plantings"]=="2","day one: the crop before and after, two plantings ("+smmGardenLedgerEncode(one)+")");
    check(one["swaps"]=="" && one["refused"]=="","no swaps of our own before the schedule");
    check(one["mushroom.action"]=="fertilize" && one["mushroom.before"]=="3" && one["mushroom.after"]=="4","the old visit is read from the choice and the preference");
    check(one["rose.fought"]=="1" && one["rose.photographed"]=="1","one rose fight, photographed");
    check(one["fights.paid.main"]=="3" && one["fights.grass.main"]=="3" && one["fights.paid.after"]=="1" && one["fights.grass.after"]=="1","paid fights in tall grass, split at the end of garbo's main run");
    check(one["fights.unsettled"]=="1","free fights are not paid ones, and the day's last fight stays unsettled");
    check(one["fights.notGrass"]=="","nothing is counted outside tall grass before garden.open exists");
    check(one["fertilizer.drops"]=="2" && one["fertilizer.dropsAfter"]=="1" && one["fertilizer.got"]=="1","fertilizer drops, those after garbo's main run, and copies gained");
    check(one["cstar"]=="3200000","c* at the end of the day");
    check(one["harvests"]=="" && one[out($item[piranha pollen],"harvested")]=="","a fight's loot is not a harvest");

    // With the schedule.
    string [string] two=smmGardenLedgerParse(dayTwo);
    check(two["crop.start"]=="grass" && two["crop.end"]=="mushroom" && two["closeCrop"]=="mushroom","day two: spores overnight ("+smmGardenLedgerEncode(two)+")");
    check(two["plantings"]=="8" && two["swaps"]=="5" && two["refused"]=="1","every planting, our own swaps and a refusal");
    check(two["rose.offered"]=="2" && two["rose.points"]=="5" && two["rose.age"]=="1","the census: open fights and points");
    check(two[out($item[groveling gravel],"harvested")]=="1" && two[out($item[milestone],"harvested")]=="1" && two[out($item[whet stone],"harvested")]=="1","one of each small rock");
    check(two[out($item[Egnaro berry],"harvested")]=="1" && two[out($item[Mu],"harvested")]=="2","tall grass outputs, with quantities");
    check(two["patches"]=="2" && two["harvests"]=="3","two patches; three harvests in all");
    check(two["fertilizer.used"]=="1","a fertilizer used on the grass");
    check(two["mushroom.action"]=="fertilize" && two["mushroom.page"]=="4" && two["mushroom.before"]=="4" && two["mushroom.after"]=="5","the visit, with the size on the page");
    check(two["fights.paid.main"]=="2" && two["fights.grass.main"]=="1" && two["fights.notGrass"]=="1","a paid fight after garden.open outside tall grass is counted");
    check(two[out($item[groveling gravel],"deposited")]=="1" && two[out($item[milestone],"deposited")]=="1","copies deposited, two items on one line");
    check(two[out($item[piranha pollen],"harvested")]=="","the free fight's loot is not a harvest");

    check(two["gap.buys"]=="1" && two["gap.closed"]=="true" && one["gap.closed"]=="","a Museum gap bought that day");
    check(two["berries"]=="1" && two["mu"]=="2","berries and Mu");
    string [string] rebuilt; smmGardenLedgerKeepPaused(rebuilt,smmGardenLedgerDecode("out.11100.paused=4|out.11100.sold=9"));
    check(rebuilt["out.11100.paused"]=="4" && !(rebuilt contains "out.11100.sold"),"a rebuilt row keeps the paused copies the log cannot show");
    // A day-pass maze, a chest and a loam trial (#597).
    string [string] passDay=smmGardenLedgerParse("> SMM_GARDEN pass used=1 approved=2\n> SMM_GARDEN census points=6;fights=2;open=2;items=3;chests=1;fountain=0;foes=rose golem,rose garden gnome;age=2;source=pass\n> SMM_GARDEN chest contents=black_thorn_whip\n> SMM_GARDEN loam crop=rock before=1 after=2\n");
    check(passDay["rose.source"]=="pass" && passDay["rose.age"]=="2" && passDay["rose.chests"]=="1" && passDay["rose.pass"]=="1" && passDay["rose.chest"]=="black_thorn_whip" && passDay["loam"]=="rock:1>2","a day-pass maze by age, what a chest held and a loam trial ("+smmGardenLedgerEncode(passDay)+")");
    check(passDay["swaps"]=="" && two["rose.source"]=="" && two["rose.chests"]=="1","a pass is no swap, and a planted rose has no source");
    // Who pays: the next adventure's number tells, less adventures gained when counting down.
    check(smmGLPaid(100,99,0,true) && !smmGLPaid(100,100,0,true) && smmGLPaid(100,100,1,true) && !smmGLPaid(100,115,15,true),"counting down: paid, free, paid with an adventure gained, free before a meal");
    check(smmGLPaid(100,101,0,false) && !smmGLPaid(100,100,5,false),"counting up: paid, and free whatever was eaten");
    string win="Encounter: garbage tourist\nRound 2: Tester wins the fight!\n";
    // Tall grass standing from the night before: the first planting shows what it was.
    string [string] early=smmGardenLedgerParse("> smmDaily: garden.open [on] - x\n[10] Barf Mountain\n"+win+"[11] Barf Mountain\n"+win+"[12] Barf Mountain\nuse 1 packet of mushroom spores\nYou acquire an item: packet of tall grass seeds\n");
    check(early["fights.grass.main"]=="2" && early["fights.notGrass"]=="" && early["crop.end"]=="mushroom","paid fights before the first planting ("+smmGardenLedgerEncode(early)+")");
    // A refused first swap leaves the crop as it was.
    string [string] refused=smmGardenLedgerParse("> smmDaily: garden.open [on] - x\nuse 1 packet of rock seeds\n> SMM_GARDEN refused crop=rock from=grass now=grass\n[10] Barf Mountain\n"+win+"[11] Barf Mountain\n");
    check(refused["fights.grass.main"]=="1" && refused["fights.notGrass"]=="" && refused["crop.start"]=="grass" && refused["crop.end"]=="grass","a refused swap keeps the crop ("+smmGardenLedgerEncode(refused)+")");
    string [string] unknown=smmGardenLedgerParse("[10] Barf Mountain\n"+win+"[11] Barf Mountain\n");
    check(unknown["fights.paid.main"]=="1" && unknown["fights.unknownCrop"]=="1","a crop the log never shows is said to be unknown");
    string [string] pick=smmGardenLedgerParse("[10] Your Mushroom Garden\nTook choice 1410/2: Pick the mushroom\nchoice.php?whichchoice=1410&option=2&pwd\nYou acquire an item: bulky free-range mushroom\nPreference mushroomGardenCropLevel changed from 3 to 1\n");
    check(pick["mushroom.action"]=="pick" && pick["mushroom.before"]=="3" && pick["mushroom.after"]=="1" && pick[out($item[bulky free-range mushroom],"harvested")]=="1","a picked mushroom is an output ("+smmGardenLedgerEncode(pick)+")");
    string [string] away=smmGardenLedgerParse("[10] Your Mushroom Garden\nTook choice 1410/3: Walk away\nPreference mushroomGardenCropLevel changed from 3 to 1\n");
    check(away["mushroom.action"]=="" && away["mushroom.after"]=="","walking away is no visit");
    string [string] dry=smmGardenLedgerParse("> smmDaily: garden.open [dry] - x\nuse 1 packet of rock seeds\n[10] Barf Mountain\n"+win+"[11] Barf Mountain\n");
    check(dry["fights.paid.main"]=="1" && dry["fights.notGrass"]=="","a dry run of garden.open promises no tall grass");
    string [string] chatty=smmGardenLedgerParse("> smmDaily: garbo [on] - x\n> smmDaily: a warning\n> This run of garbo, across 1 turns\n[10] Barf Mountain\n"+win+"[11] Barf Mountain\n");
    check(chatty["fights.paid.after"]=="1","a message inside garbo does not end its task");
    check(smmGardenLedgerParse("> SMM_GARDEN stop\n> SMM_GARDEN census\n> SMM_GARDEN mushroomSkipped\n")["stopped"]=="","a cut-off line stops nothing");

    // The store log: sales on the day, garden outputs only.
    string [int] shop={"01/10/27 12:00:00 a buyer bought 2 (milestone) for 1,000 Meat.","01/09/27 12:00:00 a buyer bought 1 (milestone) for 500 Meat.",
        "01/10/27 13:00:00 a buyer bought 3 (seal tooth) for 300 Meat."};
    smmGardenLedgerSales(two,shop,"20270110");
    check(two[out($item[milestone],"sold")]=="2" && two[out($item[milestone],"meat")]=="1000" && two["meat.received"]=="1000","sales and Meat received, by day and garden output");
    string [string] muSales;
    smmGardenLedgerSales(muSales,string [int] {"01/10/27 12:00:00 a buyer bought 1 (Mu) for 6,000,000 Meat.","01/10/27 13:00:00 a buyer bought 1 (Mu) for 3,000,000 Meat.",
        "01/10/27 14:00:00 a buyer bought 1 (Mu) for 4,000,000 Meat."},"20270110");
    check(muSales["out.9812.sold"]=="3" && muSales["mu.cheap"]=="1","one Mu under 4,000,000 is counted, whatever the average ("+smmGardenLedgerEncode(muSales)+")");

    // Encoding.
    string [string] odd={"stopped":"a|b","x":"1"};
    check(smmGardenLedgerDecode(smmGardenLedgerEncode(odd))["stopped"]=="a/b" && smmGardenLedgerDecode(smmGardenLedgerEncode(odd))["x"]=="1","a value cannot break the row");
    check(smmGardenLedgerShift("20270101",-1)=="20261231" && smmGardenLedgerShift("20270228",1)=="20270301","dates move by whole days");

    // close.report: today's row, incomplete; yesterday rebuilt from its log.
    smmGardenLedgerFileOverride="smm-garden-ledger-test.txt";
    smmGardenLedgerPlayerOverride="SmmGarden";
    string [string] none;
    map_to_file(none,smmGardenLedgerFile());
    check(smmGardenLedgerClose(dayTwo,"20270110")=="","close writes the ledger");
    string [string] ledger=smmGardenLedgerLoad();
    check((ledger contains "20270110") && smmGardenLedgerDecode(ledger["20270110"])["complete"]=="false","today's row is marked incomplete");
    check((ledger contains "20270109") && smmGardenLedgerDecode(ledger["20270109"])["source"]=="rebuilt" && smmGardenLedgerComplete("20270109"),"yesterday is rebuilt from its whole log");
    check(smmGardenLedgerClose(dayTwo,"20270110")=="" && count(smmGardenLedgerLoad())==2,"a second close changes no other day");
    // The baseline leaves rows alone and skips days with no log.
    smmGardenTestMode=true; // today is 2027-01-10: its log is not finished
    map_to_file(none,smmGardenLedgerFile());
    check(smmGardenLedgerBaseline("SmmGarden","20270108","20270111")==1 && !(smmGardenLedgerLoad() contains "20270110"),"the baseline never writes today's row");
    smmGardenTestToday="20270111";
    map_to_file(none,smmGardenLedgerFile());
    check(smmGardenLedgerBaseline("SmmGarden","20270108","20270110")==2,"the baseline writes one row per day with a log");
    check(smmGardenLedgerBaseline("SmmGarden","20270108","20270110")==0,"and none twice");
    string [string] half={"20270109":"complete=false|source=close"};
    map_to_file(half,smmGardenLedgerFile());
    check(smmGardenLedgerBaseline("SmmGarden","20270109","20270109")==(1),"an unfinished row of a past day is rebuilt");
    map_to_file(none,smmGardenLedgerFile()); smmGardenLedgerBaseline("SmmGarden","20270108","20270110");
    smmGardenTestMode=false;
    // A level change after another adventure or planting is not the visit's.
    string visit="[100] Your Mushroom Garden\nTook choice 1410/1: Fertilize\n";
    string change="Preference mushroomGardenCropLevel changed from 5 to 1\n";
    check(smmGardenLedgerParse(visit+change)["mushroom.after"]=="1" && smmGardenLedgerParse(visit+"[99] The Haiku Dungeon\n"+change)["mushroom.after"]==""
        && smmGardenLedgerParse(visit+"use 1 packet of tall grass seeds\n"+change)["mushroom.after"]=="","a later level change is not the visit's");
    // The 14-day report.
    string [int] report=smmGardenLedgerReport(smmGardenLedgerLoad(),"20270108","20270110");
    string all;
    foreach i, line in report all+=line+"\n";
    check(all.contains_text("2 days with a row") && all.contains_text("Harvest on 1 of 2 days") && all.contains_text("one of each small rock on 1"),"the report: rows, harvest days and rock sets ("+all+")");
    check(all.contains_text("outside tall grass, the rose and the mushroom visit: 1"),"the report: paid fights outside tall grass");
    check(all.contains_text("Mushroom visits: 2 of 2 days") && all.contains_text("unexplained level drops 0"),"the report: mushroom visits");
    check(all.contains_text("Rose fights: 1 on 1 days") && all.contains_text("photographed 1"),"the report: rose fights");
    check(all.contains_text("2 copies deposited"),"the report: deposits, apart from sales and Meat");
    // A level that drops without a pick is counted; a pick is not a drop.
    string [string] made={"20270101":"mushroom.action=fertilize|mushroom.page=4","20270102":"mushroom.action=fertilize|mushroom.page=2",
        "20270103":"mushroom.action=pick|mushroom.page=3","20270104":"mushroom.action=fertilize|mushroom.page=1",
        "20270105":"mushroom.skipped=the gate failed|grassfights=0","20270106":"fights.grass.main=70","20270107":"fights.grass.main=65|fertilizer.drops=1"};
    string made14;
    foreach i, line in smmGardenLedgerReport(made,"20270101","20270114") made14+=line+"\n";
    check(made14.contains_text("unexplained level drops 1"),"an unexplained level drop ("+made14+")");
    check(made14.contains_text("missed 1 (20270105: the gate failed)"),"a missed visit with its reason");
    check(made14.contains_text("60 or more paid fights in tall grass: 2, of which 1 without fertilizer"),"fertile days without a drop");
    // Question 5's use and section 6's Mu trigger (#599).
    string [string] grass={"20270101":"fertilizer.used=3|mu=1","20270102":"fertilizer.used=2|out.9812.sold=2|out.9812.meat=9000000|mu.cheap=1|out.9761.sold=4"};
    string used5;
    foreach i, line in smmGardenLedgerReport(grass,"20270101","20270114") used5+=line+"\n";
    check(used5.contains_text("Fertilizer: 5 used on the grass, 4 sold. Mu harvested: 1; sold 2 at 4500000 each on average. 1 sold under 4,000,000"),"fertilizer used, Mu and a cheap Mu sale ("+used5+")");
    grass["20270102"]="fertilizer.used=2|out.9812.sold=1|out.9812.meat=4000000";
    used5="";
    foreach i, line in smmGardenLedgerReport(grass,"20270101","20270114") used5+=line+"\n";
    check(!used5.contains_text("under 4,000,000") && !made14.contains_text("under 4,000,000"),"no stop at 4,000,000, or with no sale");
    map_to_file(none,smmGardenLedgerFile());
    smmGardenLedgerFileOverride=""; smmGardenLedgerPlayerOverride="";

    if (failures==0) print("PASS smmGardenLedgerTest: "+checks+" checks","green");
    else print("FAIL smmGardenLedgerTest: "+failures+" of "+checks+" checks failed","red");
}
