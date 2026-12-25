// The garden schedule (docs/slot-plans/garden.md 5.1, #593).
//
// The one garden slot does several jobs a day, in a fixed order, not a crop
// chosen for 14 days: the rose visit, the rock harvest, the mushroom visit,
// tall grass for the day's paid fights, and a crop for the night. Seeds come
// back when you switch, and there is no once-a-day limit on changing gardens
// (R1, R2). A pure function, smmGardenNextStep, returns the next step from
// what is observed; a thin executor, smmGardenRun, performs it and checks the
// result. Three entry points share it:
//
//   smmGardenOpen()        task garden.open, free phase, just before route
//   smmGardenEnsureGrass() before route.paid, every garbo start and crimbo.labyrinth
//   smmGardenClose()       task garden.close, close phase, once the fighting is over
//
// Nothing here buys anything: a day pass or a loam is used only when it is on
// hand and its setting allows it (5.4, #597). Fights (the piranha plant, the spade's digs)
// run through the route's worker (smmIRExecute) inside the shared combat
// setup (smmIRCombatBegin/End). A failed gate, an owed mushroom visit or an
// unconfirmed swap is a journal note: it never fails a task or the day.
//
// Settings (all optional):
//   smm.IR.gardenHeld=<crop>|<reason>|<until>  a crop left planted on purpose
//   smm.IR.gardenAbsence=<yyyyMMdd>            a planned absence, until that date
//   smm.IR.gardenAscend=<yyyyMMdd>             an ascension on that day: pick at any level
//   smm.IR.gardenTestNight                     the test night: "", pending:<date>:<size>, passed, failed
//   smm.IR.mushroomBreakdown=true              F7 question 3 approved and F3's worker live
//   smm.IR.museumSpend.9761=true               F7 question 5: use the fertilizer on the grass
//   smm.IR.gardenGrassStop=true                question 5's use stopped (section 6's trigger)
//   smm.IR.gardenPatchValue                    one tall grass patch without question 5 (3,900)
//   smm.IR.gardenMasquerade=claimed|declined   the Mushroom Masquerade tattoo is settled
//   smm.IR.gardenSlabTopTen=false              F7 question 1 gives up the slab's top ten
//   smm.IR.gardenSlabsSell=false               slabs no longer sell
//   smm.IR.gardenRosePasses=<n>                Sacha approved n day passes in all (5.4): use one a day
//   smm.IR.gardenLoamTrial=rock                Sacha approved one homeowner's loam on fresh rock

import <smmIotmRoute.ash>

int kSmmGardenSwapCap = 10;      // verified swaps a day, garbo's not counted
int kSmmGardenSpadeDigs = 11;
int kSmmGardenFertilizer = 9761; // Poké-Gro fertilizer
int kSmmGardenPassCap = 10;      // day passes in all, whatever the setting says (5.4)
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

// Whole days from one yyyyMMdd date to another (negative when `last` is earlier).
int smmGardenDaysBetween(string first, string last) {
    if (first=="" || last=="") return 0;
    return round((date_to_timestamp("yyyyMMdd",last)-date_to_timestamp("yyyyMMdd",first))/86400000.0);
}

string [int] smmGardenNotes;
void smmGardenNote(string text) {
    foreach i, seen in smmGardenNotes if (seen==text) return;
    smmGardenNotes[count(smmGardenNotes)]=text;
    print("Garden: "+text,"orange");
}
void smmGardenJournal(string line) { print(kSmmGardenTag+" "+line,"gray"); }

// ---------------------------------------------------------------------------
// The garden itself, read and changed through this seam. In test mode a fake
// garden follows the game's rules: planting returns the old packet (R1), a
// fresh crop starts with a day's growth unless something was harvested today
// (R3), and a harvest empties the crop.

string smmGardenFakeType = "none";
int [int] smmGardenFakeRock;       // rock plot ages
int smmGardenFakeAge;              // grass patches (8: very tall) or Thanksgarden days
boolean [string] smmGardenFakeSeeds;
boolean smmGardenFakeRefuse;       // the game refuses the next planting
boolean smmGardenFakeHarvestFails; // a harvest request changes nothing
int smmGardenFakePage;             // the Mushy Center's page level (smmIRMushroomPageLevel)
boolean smmGardenFakeChoiceFails;  // the Mushy Center's choice does not finish
boolean smmGardenFakeSpadeFails;   // a dig fails
string smmGardenFakeVisit = "ok";  // ok | gate (the visit cannot be made)
int smmGardenFakeSpade;            // spade digs left
string [int] smmGardenFakeLog;     // what the executor did
int smmGardenFakeFertilizer;       // Poké-Gro fertilizer held
string smmGardenFakeHeal = "";     // the heal that will work, "" when none
string smmGardenFakeNextHeal = ""; // a second heal needed after it
boolean smmGardenTestGate = true;  // the visit's gate passes (a heal that works makes it pass)

int smmGardenFakePasses;           // pressed black garden roses on hand
string smmGardenFakePause = "all"; // the pass's Museum pause
boolean smmGardenFakePassFails;    // the pass is not consumed
int smmGardenFakeLoam;             // homeowner's loam on hand
int smmGardenFakeLoamGrows = 1;    // growth one loam gives each plot
boolean smmGardenFakeKey;          // a black thorn key may be spent
string smmGardenFakeChest = "";    // what the chest holds
int [int] smmGardenFakeBehind;     // maze point -> the monster point that blocks it
boolean [int] smmGardenFakePointFails; // a maze point whose worker fails

void smmGardenFakeDid(string what) { smmGardenFakeLog[count(smmGardenFakeLog)]=what; }

item smmGardenSeed(string crop) {
    switch (crop) {
    case "black_rose": return $item[black garden rose];
    case "rock": return $item[packet of rock seeds];
    case "mushroom": return $item[packet of mushroom spores];
    case "grass": return $item[packet of tall grass seeds];
    case "thanksgarden": return $item[packet of thanksgarden seeds];
    // Older crops: never planted here, but harvested when one stands.
    case "pumpkin": return to_item(4760);
    case "peppermint": return to_item(5404);
    case "skeleton": return to_item(5880);
    case "beer": return to_item(6751);
    case "winter": return to_item(7070);
    }
    return $item[none];
}

string smmGardenType() { return smmGardenTestMode ? smmGardenFakeType : my_garden_type(); }

boolean smmGardenHasSeed(string crop) {
    if (smmGardenType()==crop) return true;
    if (smmGardenTestMode) return smmGardenFakeSeeds[crop];
    item seed=smmGardenSeed(crop);
    return seed!=$item[none] && available_amount(seed)>0;
}

int smmGardenRockAge(int plot) { return smmGardenTestMode ? smmGardenFakeRock[plot] : smmIRRockAge(plot); }

// KoLmafia keeps an older crop's stage as the count of its seed packet. From
// day six a skeleton garden is a fight, not a harvest: it counts as nothing.
int smmGardenOlderAge(string crop, int stage) { return crop=="skeleton" && stage>=6 ? 0 : max(0,stage); }

// Growth of the planted crop: rock, its largest plot; tall grass, its patches
// (8: very tall); Thanksgarden, its days (7: the megacopia).
int smmGardenAge(string crop) {
    if (crop=="rock") return max(smmGardenRockAge(0),max(smmGardenRockAge(1),smmGardenRockAge(2)));
    if (smmGardenTestMode) return smmGardenFakeAge;
    int [item] camp=get_campground();
    if (crop=="grass") return camp[$item[packet of tall grass seeds]];
    if (crop=="thanksgarden") {
        if (camp contains $item[megacopia]) return 7;
        int [int] days={1:1,3:2,5:3,8:4,11:5,15:6};
        int copies=camp[$item[cornucopia]];
        return (days contains copies) ? days[copies] : 0;
    }
    if ($strings[pumpkin, peppermint, skeleton, beer, winter] contains crop) return smmGardenOlderAge(crop,camp[smmGardenSeed(crop)]);
    return 0;
}

boolean smmGardenPlantRequest(string crop) {
    if (smmGardenTestMode) {
        smmGardenFakeDid("plant "+crop);
        if (smmGardenFakeRefuse) { smmGardenFakeRefuse=false; return false; }
        if (smmGardenFakeType!="none") smmGardenFakeSeeds[smmGardenFakeType]=true;
        smmGardenFakeSeeds[crop]=false;
        smmGardenFakeType=crop;
        int fresh=smmGardenFlag("_smm.garden.harvested") ? 0 : 1;
        smmGardenFakeAge=fresh; smmGardenFakeRock[0]=fresh; smmGardenFakeRock[1]=fresh; smmGardenFakeRock[2]=fresh;
        return true;
    }
    item seed=smmGardenSeed(crop);
    if (seed==$item[none] || available_amount(seed)<1 || !smmIROwnedRetrieve(1,seed)) return false;
    boolean used=use(1,seed);
    smmIRVisit("campground.php");
    return used;
}

// One harvest request: a rock plot (1-3), or the whole crop (0).
void smmGardenHarvestRequest(string crop, int plot) {
    if (smmGardenTestMode) {
        smmGardenFakeDid("harvest "+crop+(plot>0 ? " plot "+plot : ""));
        if (smmGardenFakeHarvestFails) return;
        if (crop=="rock") smmGardenFakeRock[plot-1]=0;
        else if (crop=="grass") smmGardenFakeAge=smmGardenFakeAge>=8 ? 0 : max(0,smmGardenFakeAge-1);
        else smmGardenFakeAge=0;
        return;
    }
    smmIRVisit("campground.php?action="+(crop=="rock" ? "rgarden"+plot : "garden"));
}

// ---------------------------------------------------------------------------
// Values. Every output is counted the same way (section 6): its reward value
// (smmIRRewardValue: a copy that still fills a kept Museum place counts in
// full, surplus copies at what the market takes). A tall grass patch counts
// at one fertilizer's price, which buys the same patch, while F7 question 5 is
// approved, else at its berries.

float [item] smmGardenTestPrices;
float smmGardenValue(item it, int copies) {
    if (it==$item[none] || copies<1) return 0;
    if (smmGardenTestMode) return copies*smmGardenTestPrices[it];
    return smmIRRewardValue(it,copies);
}

boolean smmGardenGrassUseApproved() {
    return smmGardenFlag("smm.IR.museumSpend."+kSmmGardenFertilizer) && !smmGardenFlag("smm.IR.gardenGrassStop");
}

float smmGardenPatchValue() {
    if (smmGardenGrassUseApproved()) return smmGardenValue(to_item(kSmmGardenFertilizer),1);
    string set=smmGardenGet("smm.IR.gardenPatchValue");
    return set!="" ? max(0,set.to_float()) : 3900.0;
}

float smmGardenWorth(string crop, int [int] rockAges, int age) {
    if (crop=="rock") {
        float total;
        for plot from 0 to 2 {
            SmmIRGardenYield out=smmIRGardenYield("rock",rockAges[plot],plot);
            total+=smmGardenValue(out.product,out.quantity);
        }
        return total;
    }
    if (crop=="grass") {
        if (age<1) return 0;
        if (age>=8) return smmGardenTestMode ? smmGardenTestPrices[$item[none]] : smmIRGrassValue(8,true,false);
        return age*smmGardenPatchValue();
    }
    SmmIRGardenYield out=smmIRGardenYield(crop,age,0);
    return smmGardenValue(out.product,out.quantity);
}

float smmGardenFreshWorth(string crop) {
    int [int] fresh={0:1,1:1,2:1};
    return smmGardenWorth(crop,fresh,1);
}

float smmGardenStandingWorth(string crop) {
    int [int] ages;
    for plot from 0 to 2 ages[plot]=smmGardenRockAge(plot);
    return smmGardenWorth(crop,ages,smmGardenAge(crop));
}

// Section 6's first row: the owned day-1 crop worth most is harvested each
// day; rock unless another is worth more.
string smmGardenDailyCrop(float rock, float grass, float thanks, boolean rockOwned, boolean grassOwned, boolean thanksOwned) {
    string best=""; float value=-1;
    if (rockOwned) { best="rock"; value=rock; }
    if (grassOwned && grass>value) { best="grass"; value=grass; }
    if (thanksOwned && thanks>value) { best="thanksgarden"; value=thanks; }
    return best;
}

// ---------------------------------------------------------------------------
// Absence, ascension and the test night (5.1, section 6).

// 1-2 missed days: rock; 3-5: Thanksgarden; 6 or more: tall grass.
string smmGardenAbsenceCrop(int days) {
    if (days<1) return "";
    if (days<=2) return "rock";
    if (days<=5) return "thanksgarden";
    return "grass";
}

// The test night is run once, at level 2 or 3 after today's visit.
boolean smmGardenTestNightTonight(string state, boolean visited, int size) {
    // A test night already begun tonight still is one when garden.close runs again.
    return (state=="" || state.starts_with("pending:"+smmGardenToday()+":")) && visited && (size==2 || size==3);
}

// Next morning: the same size or larger, rock stays overnight from then on;
// smaller, spores stay overnight for good. The comparison is with the size the
// page showed after the previous day's visit; the state survives rollover.
string smmGardenTestNightResult(string state, string today, int sizeNow) {
    if (!state.starts_with("pending:") || sizeNow<1) return state;
    string [int] parts=split_string(state,":");
    if (count(parts)<3 || parts[1]>=today) return state;
    return sizeNow>=parts[2].to_int() ? "passed" : "failed";
}

// The night's crop: the absence crop when one is due; else spores until the
// test night has passed, and rock on the test night itself; after it, the
// daily crop.
string smmGardenNightCrop(string absence, string testNight, boolean testTonight, string dailyCrop) {
    if (absence!="") return absence;
    if (testTonight) return "rock";
    if (testNight=="passed" && dailyCrop!="") return dailyCrop;
    return "mushroom";
}

// garden.close plants the night's crop only once the day's fighting is over.
boolean smmGardenCloseReady(boolean goodnightDone, int secondsToCutoff, boolean teardownOnly) {
    return goodnightDone || secondsToCutoff<=0 || teardownOnly;
}

// ---------------------------------------------------------------------------
// Healing for the gate (5.1): never Meat. A free bat-wing rest or a healing
// skill from spare MP, then the gate is checked again.

boolean smmGardenGate(boolean visited, boolean overdrunk, int adventures, int mp, int hp, int maxhp, boolean beaten) {
    return smmIRMushroomReady(visited,overdrunk,adventures,mp,hp,maxhp) && !beaten;
}

string smmGardenHealSource(int hp, int maxhp, boolean beaten, int mp, int cocoonCost, int walrusCost, boolean batWings, int batRests) {
    if (beaten) return walrusCost>=0 && mp>=walrusCost ? "Tongue of the Walrus" : "";
    if (hp>=maxhp/3) return "";
    if (batWings && batRests<11) return "bat wings";
    if (cocoonCost>=0 && mp>=cocoonCost) return "Cannelloni Cocoon";
    if (walrusCost>=0 && mp>=walrusCost) return "Tongue of the Walrus";
    return "";
}

string smmGardenHealNow() {
    if (smmGardenTestMode) return smmGardenFakeHeal;
    return smmGardenHealSource(my_hp(),my_maxhp(),have_effect($effect[Beaten Up])>0,
        min(smmIRMPAvailable(),my_mp()-30), // the visit itself needs 30 MP
        have_skill($skill[Cannelloni Cocoon]) ? mp_cost($skill[Cannelloni Cocoon]) : -1,
        have_skill($skill[Tongue of the Walrus]) ? mp_cost($skill[Tongue of the Walrus]) : -1,
        available_amount($item[bat wings])>0,get_property("_batWingsRestUsed").to_int());
}

boolean smmGardenHeal(string source) {
    if (smmGardenTestMode) { smmGardenFakeDid("heal "+source); smmGardenFakeHeal=smmGardenFakeNextHeal; smmGardenFakeNextHeal=""; if (source!="" && smmGardenFakeHeal=="") smmGardenTestGate=true; return source!=""; }
    if (source=="bat wings") {
        item back=equipped_item($slot[back]);
        boolean ok=back==$item[bat wings] || equip($slot[back],$item[bat wings]);
        try { if (ok) ok=smmRPUseSkill(1,$skill[Rest upside down]); }
        finally { if (back!=$item[bat wings] && !equip($slot[back],back)) abort("Garden: could not put "+back+" back on after resting upside down."); }
        return ok;
    }
    skill heal=to_skill(source);
    return heal!=$skill[none] && smmIRCast(heal);
}

// ---------------------------------------------------------------------------
// The day-pass maze (5.4, #597). A pressed black garden rose opens a rose maze
// beside whatever is planted. Used on consecutive days it should grow, so each
// pass day is recorded by age: smm.IR.gardenPassHistory holds
// "<date>:<age>:<points>:<fights>:<items>:<chests>" entries joined by ";".
// A missed day counts as a restart until shown otherwise.

record SmmGardenPassDay { string date; int age; int points; int fights; int items; int chests; };

SmmGardenPassDay [int] smmGardenPassDays(string history) {
    SmmGardenPassDay [int] days;
    foreach i, entry in split_string(history,";") {
        string [int] f=split_string(entry,":");
        if (count(f)<6) continue;
        days[count(days)]=new SmmGardenPassDay(f[0],f[1].to_int(),f[2].to_int(),f[3].to_int(),f[4].to_int(),f[5].to_int());
    }
    return days;
}

// The age of the maze a pass opens on `today`: one more than yesterday's.
int smmGardenPassAge(string history, string today) {
    int age=1;
    foreach i, day in smmGardenPassDays(history) {
        if (day.date==today) return day.age;
        if (smmGardenDaysBetween(day.date,today)==1) age=day.age+1;
    }
    return age;
}

// The history with today's first census added; a second one the same day,
// with points already used, changes nothing.
string smmGardenPassRecord(string history, string today, SmmIRGardenPoint [int] points) {
    SmmGardenPassDay [int] days=smmGardenPassDays(history);
    foreach i, day in days if (day.date==today) return history;
    int fights; int items; int chests;
    foreach i, point in points {
        if (point.kind=="monster") fights+=1;
        else if (point.kind=="chest") chests+=1;
        else if (point.kind!="fountain") items+=1;
    }
    string entry=today+":"+smmGardenPassAge(history,today)+":"+count(points)+":"+fights+":"+items+":"+chests;
    string out;
    int drop=max(0,count(days)-19); // the last 20 pass days are kept
    foreach i, day in days if (i>=drop) out+=day.date+":"+day.age+":"+day.points+":"+day.fights+":"+day.items+":"+day.chests+";";
    return out+entry;
}

// Step 3's stop: from day 5 on, a maze as large as KoLmafia's 4-fight test
// page (which has a chest) that has none ends the passes.
string smmGardenPassStop(string history) {
    SmmGardenPassDay [int] days=smmGardenPassDays(history);
    if (count(days)<1) return "";
    SmmGardenPassDay last=days[count(days)-1];
    if (last.age>=5 && last.fights>=4 && last.chests<1) return "the day-"+last.age+" maze has "+last.fights+" fights and no chest";
    return "";
}

// What day two and later show about growth, for the journal and the issue.
string smmGardenPassGrowth(string history) {
    SmmGardenPassDay [int] days=smmGardenPassDays(history);
    int n=count(days);
    if (n<1) return "";
    SmmGardenPassDay last=days[n-1];
    string size="pass maze, day "+last.age+": "+last.points+" points, "+last.fights+" fights, "+last.items+" items, "+last.chests+" chests";
    if (last.age<2 || n<2) return size;
    SmmGardenPassDay before=days[n-2];
    return size+(last.points>before.points ? " (grew from " : " (growth NOT confirmed: the day before had ")+before.points+" points)";
}

// Why today's pass is not used, or "" when it is. Nothing is said while no
// pass is approved. The pause keeps the route from depositing tomorrow's pass.
string smmGardenPassRefusal(int approved, int used, int held, string pause, string stop, boolean harvested) {
    if (used>=min(approved,kSmmGardenPassCap)) return "the "+min(approved,kSmmGardenPassCap)+" approved day passes are used";
    if (stop!="") return stop+": no more day passes until Sacha decides";
    if (pause!="all") return "set smm.IR.museumPause.12327=all before a day pass is used, or the route may deposit the next one";
    if (harvested) return "something was harvested before today's day pass, which may shrink its maze (R3): the pass is kept";
    if (held<1) return "a day pass is approved but none is on hand (nothing here buys one)";
    return "";
}

int smmGardenPassesApproved() { return max(0,smmGardenGet("smm.IR.gardenRosePasses").to_int()); }

// A key is spent on a chest only when Sacha funds the Black Thorn work: day
// passes approved, or a positive smm.IR.thornOutfitValue, as in the route.
boolean smmGardenMayOpenChest() {
    if (smmGardenPassesApproved()<1 && smmGardenGet("smm.IR.thornOutfitValue").to_float()<=0) return false;
    return smmGardenTestMode ? smmGardenFakeKey : smmIRMayConsume($item[black thorn key],1);
}

// The next maze point to work: items first, then the fights that open the way
// to more, then a chest. The fountain is left alone. -1 when none is left.
int smmGardenNextPoint(SmmIRGardenPoint [int] points, boolean [int] tried, boolean fight, boolean chest) {
    string [int] order={"item","monster","chest"};
    foreach n, wanted in order foreach i, point in points {
        if (point.done || !point.reachable || tried[i] || point.kind=="fountain") continue;
        string kind=point.kind=="monster" || point.kind=="chest" ? point.kind : "item";
        if (kind!=wanted || (kind=="monster" && !fight) || (kind=="chest" && !chest)) continue;
        return i;
    }
    return -1;
}

// ---------------------------------------------------------------------------
// The state and the step.

record SmmGardenState {
    string mode;            // open, ensure or close
    string current;         // the planted garden (my_garden_type)
    int age;                // the planted crop's growth (smmGardenAge)
    boolean harvested;      // _smm.garden.harvested
    string stopped;         // _smm.garden.stopped: why garden work stopped today
    int swaps;              // _smm.garden.swaps
    boolean [string] seeds; // crops planted or whose seed is on hand
    string held;            // smm.IR.gardenHeld's crop
    string dailyCrop;       // section 6's first row
    float standing;         // the planted crop's harvest
    float fresh;            // a fresh day-1 harvest of the daily crop
    boolean overdrunk;
    boolean roseDone;       // step 2 done or skipped today
    boolean dayPass;        // a pressed black garden rose is active: no rose today
    boolean passDue;        // an approved day pass is on hand and not yet used today
    boolean mazeWorked;     // a day-pass or held maze has been worked today
    boolean loamDue;        // the approved loam trial, with a loam on hand
    boolean rockDone;       // step 3 done or skipped today
    boolean mushroomOwed;   // today's mushroom visit not yet made
    boolean mushroomSkipped;// step 4 given up this pass (a note)
    boolean fights;         // garden fights allowed this pass (no route lock from today)
    boolean gate;           // the visit's gate (smmGardenGate)
    string heal;            // a free heal that could pass the gate
    boolean spade;          // spade digs left, with the mushroom garden the last zone
    int fertilizer;         // yesterday's drops still to use on the grass (question 5)
    boolean closeReady;     // smmGardenCloseReady
    boolean closed;         // tonight's crop planted
    string nightCrop;       // smmGardenNightCrop
};

record SmmGardenStep { string action; string crop; string why; };

SmmGardenStep smmGardenStep(string action, string crop, string why) {
    SmmGardenStep step; step.action=action; step.crop=crop; step.why=why;
    return step;
}

boolean smmGardenHarvestable(string crop) {
    return $strings[rock, grass, thanksgarden, pumpkin, peppermint, skeleton, beer, winter] contains crop;
}

SmmGardenStep smmGardenPlantOr(SmmGardenState s, string crop, SmmGardenStep then) {
    if (s.current!=crop) return smmGardenStep("plant",crop,then.why);
    return then;
}

// garden.open: steps 1 to 5 (5.1).
SmmGardenStep smmGardenOpenStep(SmmGardenState s) {
    if (s.overdrunk) return smmGardenStep("done","","overdrunk: garden.open changes nothing");
    // 0. An approved day pass, before anything is harvested and while another crop is planted (5.4).
    if (s.passDue) {
        if (s.current!="black_rose") return smmGardenStep("usePass","","open the day-pass maze before anything is harvested");
        foreach i, crop in split_string("rock,mushroom,grass,thanksgarden",",") if (s.seeds[crop])
            return smmGardenStep("plant",crop,"the game refuses a day pass while the rose is planted");
        return smmGardenStep("skipPass","","no other seed to plant, and the game refuses a day pass while the rose is planted");
    }
    // 1. A held crop first; then a crop left from a missed day.
    if (s.held!="") {
        if (s.current!=s.held) return smmGardenStep("clearHeld","","the held "+s.held+" is no longer planted");
        if (s.held=="black_rose") {
            if (!s.roseDone) return smmGardenStep("census","black_rose","the held rose: its census before any other planting");
            if (!s.mazeWorked) return smmGardenStep("workMaze","black_rose","the held rose: its maze before any other planting");
            return smmGardenStep("clearHeld","","the held rose has had its visit");
        }
        if (!s.harvested && s.age>=1) return smmGardenStep("harvest",s.held,"the held "+s.held+" is harvested first");
        return smmGardenStep("clearHeld","","the held "+s.held+" is done with");
    }
    if (!s.harvested && smmGardenHarvestable(s.current) && s.age>=2 && s.standing>s.fresh)
        return smmGardenStep("harvest",s.current,"a missed day: "+s.age+" days of "+s.current+" ("+round(s.standing)+") beat a fresh crop ("+round(s.fresh)+")");
    // 2. The rose, before anything is harvested today.
    if (!s.roseDone) {
        if (s.dayPass) return smmGardenStep("census","","a day pass is active: its maze, and no rose is planted today");
        if (!s.seeds["black_rose"]) return smmGardenStep("skipRose","","no black garden rose on hand");
        return smmGardenPlantOr(s,"black_rose",smmGardenStep("census","black_rose","open the maze and record its points"));
    }
    if (s.dayPass && !s.mazeWorked) return smmGardenStep("workMaze","","the day-pass maze: its items, fights and chests");
    // 3. The day's harvest: rock, unless tall grass is the daily crop (step 5) or the harvest is settled.
    if (!s.rockDone) {
        if (s.harvested) return smmGardenStep("skipRock","","today's harvest is settled");
        if (s.dailyCrop=="" || s.dailyCrop=="grass") return smmGardenStep("skipRock","","tall grass is the daily crop: its patch is taken in step 5");
        if (!s.seeds[s.dailyCrop]) return smmGardenStep("skipRock","","no "+s.dailyCrop+" seeds on hand");
        if (s.loamDue && s.current=="rock" && s.dailyCrop=="rock" && s.age==1) return smmGardenStep("loam","rock","the approved loam trial: one dose on fresh rock, before the harvest");
        return smmGardenPlantOr(s,s.dailyCrop,smmGardenStep("harvest",s.dailyCrop,"harvest every plot that shows growth"));
    }
    // 4. The mushroom visit, behind its gate; the spade's digs while the garden is planted.
    if (s.mushroomOwed && !s.mushroomSkipped && s.seeds["mushroom"]) {
        if (!s.fights) return smmGardenStep("skipMushroom","","an IoTM route lock from today is in place, so no garden fights this pass: the mushroom visit is owed");
        if (!s.gate) {
            if (s.heal!="") return smmGardenStep("heal","",s.heal);
            return smmGardenStep("skipMushroom","","the mushroom visit's gate failed (adventures, sobriety, MP, HP or Beaten Up): the visit is owed");
        }
        return smmGardenPlantOr(s,"mushroom",smmGardenStep("mushroom","mushroom","the free fight, then fertilize or pick (5.2)"));
    }
    if (s.spade && s.fights && s.current=="mushroom") return smmGardenStep("spade","mushroom","a spade dig while the mushroom garden is planted");
    // 5. Tall grass for the day's paid fights.
    if (s.seeds["grass"]) {
        if (s.current!="grass") return smmGardenStep("plant","grass","tall grass for the day's paid fights");
        if (s.dailyCrop=="grass" && !s.harvested) {
            if (s.age>=8) return smmGardenStep("harvest","grass","very tall grass comes out in one harvest");
            if (s.age>=1) return smmGardenStep("patch","grass","tall grass is the daily crop: its fresh patch");
            return smmGardenStep("harvest","grass","a fresh crop with no growth: today's harvest is already taken");
        }
        if (s.fertilizer>0 && s.harvested && s.age<7) return smmGardenStep("fertilize","grass","yesterday's fertilizer, one patch at a time (F7 question 5)");
    }
    return smmGardenStep("done","","harvest settled and tall grass planted");
}

// smmGardenEnsureGrass(): harvest first, then plant tall grass.
SmmGardenStep smmGardenEnsureStep(SmmGardenState s) {
    if (s.current=="black_rose" && s.held=="black_rose") return smmGardenStep("done","","a held rose is left alone");
    if (!s.harvested && s.held!="" && s.current==s.held && s.age>=1) return smmGardenStep("harvest",s.held,"the held "+s.held+" is harvested first");
    if (!s.harvested) {
        boolean standing=smmGardenHarvestable(s.current) && s.age>=1;
        boolean freshOk=s.dailyCrop!="" && s.seeds[s.dailyCrop];
        if (standing && (s.standing>=s.fresh || !freshOk)) return smmGardenStep("harvest",s.current,"the standing "+s.current+" is today's best harvest");
        if (freshOk) return smmGardenPlantOr(s,s.dailyCrop,smmGardenStep("harvest",s.dailyCrop,"nothing harvested today: a fresh "+s.dailyCrop));
    }
    if (s.current!="grass" && s.seeds["grass"]) return smmGardenStep("plant","grass","tall grass before the paid fights");
    return smmGardenStep("done","","tall grass planted");
}

// garden.close: the night's crop, once the fighting is over.
SmmGardenStep smmGardenCloseStep(SmmGardenState s) {
    if (!s.closeReady) return smmGardenStep("done","","the day's fighting is not over");
    if (s.closed) return smmGardenStep("done","","tonight's crop is planted");
    if (s.held!="" && s.current==s.held) return smmGardenStep("done","","the held "+s.held+" stays planted");
    if (s.nightCrop=="" || !s.seeds[s.nightCrop]) return smmGardenStep("closed",s.current,"no seed for tonight's crop: the garden stays as it is");
    return smmGardenPlantOr(s,s.nightCrop,smmGardenStep("closed",s.nightCrop,"tonight's crop is planted"));
}

SmmGardenStep smmGardenNextStep(SmmGardenState s) {
    if (s.stopped!="") return smmGardenStep("done","","garden work stopped today: "+s.stopped);
    if (s.mode=="close") return smmGardenCloseStep(s);
    if (s.mode=="ensure") return smmGardenEnsureStep(s);
    return smmGardenOpenStep(s);
}

// ---------------------------------------------------------------------------
// Observing the game.

boolean smmGardenFightsAllowed; // the shared combat setup is in force for this pass

boolean smmGardenTestOverdrunk;
boolean smmGardenTestFights = true;
boolean smmGardenTestCloseReady;
SmmIRMushroomPlan smmGardenTestMushroom;

string smmGardenHeldCrop() {
    string held=smmGardenGet("smm.IR.gardenHeld");
    return held=="" ? "" : split_string(held,"\\|")[0];
}

// Days of a declared absence, counted from tomorrow, or 0.
int smmGardenAbsenceDays() {
    string back=smmGardenGet("smm.IR.gardenAbsence");
    if (back=="") return 0;
    return max(0,smmGardenDaysBetween(smmGardenToday(),back)-1);
}

string smmGardenAbsenceNight() {
    string crop=smmGardenAbsenceCrop(smmGardenAbsenceDays());
    if (crop=="thanksgarden" && !smmGardenHasSeed("thanksgarden")) {
        smmGardenNote("the Thanksgarden packet is not on hand (in the Display Case?): rock instead for the absence");
        return "rock";
    }
    return crop;
}

// The size after today's visit, as the page showed it: "<date>:<size>".
int smmGardenSizeToday() {
    string [int] parts=split_string(smmGardenGet("smm.IR.gardenMushroomSize"),":");
    return count(parts)>=2 && parts[0]==smmGardenToday() ? parts[1].to_int() : 0;
}

int smmGardenFertilizerLeft() {
    if (!smmGardenGrassUseApproved()) return 0;
    string [int] parts=split_string(smmGardenGet("smm.IR.gardenFertilizer"),":");
    // Only yesterday's: an older record means garden.close was missed since.
    if (count(parts)<2 || smmGardenDaysBetween(parts[0],smmGardenToday())!=1) return 0;
    int held=smmGardenTestMode ? smmGardenFakeFertilizer : item_amount(to_item(kSmmGardenFertilizer));
    return max(0,min(held,parts[1].to_int()-max(0,smmGardenGet("_smm.garden.fertilizerUsed").to_int())));
}

boolean smmGardenVisited() {
    return smmGardenTestMode ? smmGardenFlag("_mushroomGardenVisited") : get_property("_mushroomGardenVisited").to_boolean();
}

// KoLmafia sets this when a pass is used, and when the campground shows one.
boolean smmGardenDayPass() {
    return smmGardenTestMode ? smmGardenFlag("_blackRoseGardenToday") : get_property("_blackRoseGardenToday").to_boolean();
}

boolean smmGardenOverdrunk() { return smmGardenTestMode ? smmGardenTestOverdrunk : my_inebriety()>inebriety_limit(); }

boolean smmGardenPassDue() {
    int approved=smmGardenPassesApproved();
    if (approved<1 || smmGardenFlag("_smm.garden.passTried")) return false;
    item pass=$item[pressed black garden rose];
    string history=smmGardenGet("smm.IR.gardenPassHistory");
    string refusal=smmGardenPassRefusal(approved,max(0,smmGardenGet("smm.IR.gardenRosePassesUsed").to_int()),
        smmGardenTestMode ? smmGardenFakePasses : available_amount(pass),
        smmGardenTestMode ? smmGardenFakePause : smmMuseumPause(pass),smmGardenPassStop(history),smmGardenFlag("_smm.garden.harvested"));
    if (refusal!="") { smmGardenNote(refusal); return false; }
    return true;
}

boolean smmGardenLoamDue() {
    if (smmGardenGet("smm.IR.gardenLoamTrial")!="rock" || smmGardenFlag("_smm.garden.loamTried")) return false;
    if ((smmGardenTestMode ? smmGardenFakeLoam : available_amount($item[homeowner's loam]))>0) return true;
    smmGardenNote("the loam trial is approved but no homeowner's loam is on hand (nothing here buys one)");
    return false;
}

SmmGardenState smmGardenObserve(string mode) {
    SmmGardenState s;
    s.mode=mode;
    s.current=smmGardenType();
    s.age=smmGardenAge(s.current);
    s.harvested=smmGardenFlag("_smm.garden.harvested");
    s.stopped=smmGardenGet("_smm.garden.stopped");
    s.swaps=max(0,smmGardenGet("_smm.garden.swaps").to_int());
    foreach crop in $strings[black_rose, rock, mushroom, grass, thanksgarden] s.seeds[crop]=smmGardenHasSeed(crop);
    s.held=smmGardenHeldCrop();
    float rock=s.seeds["rock"] ? smmGardenFreshWorth("rock") : 0;
    float grass=s.seeds["grass"] ? smmGardenPatchValue() : 0;
    float thanks=s.seeds["thanksgarden"] ? smmGardenFreshWorth("thanksgarden") : 0;
    s.dailyCrop=smmGardenDailyCrop(rock,grass,thanks,s.seeds["rock"],s.seeds["grass"],s.seeds["thanksgarden"]);
    s.fresh=s.dailyCrop=="grass" ? grass : s.dailyCrop=="" ? 0 : smmGardenFreshWorth(s.dailyCrop);
    s.standing=smmGardenHarvestable(s.current) ? smmGardenStandingWorth(s.current) : 0;
    s.overdrunk=smmGardenOverdrunk();
    s.roseDone=smmGardenFlag("_smm.garden.roseDone");
    s.dayPass=smmGardenDayPass();
    s.mazeWorked=smmGardenFlag("_smm.garden.mazeWorked");
    s.passDue=mode=="open" && !s.overdrunk && !s.dayPass && !s.roseDone && s.held!="black_rose" && smmGardenPassDue();
    s.rockDone=smmGardenFlag("_smm.garden.rockDone");
    s.loamDue=mode=="open" && !s.overdrunk && !s.harvested && !s.rockDone && smmGardenLoamDue();
    s.mushroomOwed=!smmGardenVisited();
    s.mushroomSkipped=smmGardenFlag("_smm.garden.mushroomSkipped");
    s.fights=smmGardenTestMode ? smmGardenTestFights : smmGardenFightsAllowed;
    if (smmGardenTestMode) {
        s.gate=smmGardenTestGate && smmGardenFakeVisit=="ok";
        s.heal=smmGardenFakeHeal;
        s.spade=smmGardenFakeSpade>0 && smmGardenFlag("_smm.garden.visitedHere");
    } else {
        s.gate=smmGardenGate(false,s.overdrunk,my_adventures(),my_mp(),my_hp(),my_maxhp(),have_effect($effect[Beaten Up])>0);
        // Heal only when HP or Beaten Up is all that fails.
        s.heal=!s.gate && smmGardenGate(false,s.overdrunk,my_adventures(),my_mp(),my_maxhp(),my_maxhp(),false) ? smmGardenHealNow() : "";
        s.spade=available_amount($item[Archaeologist's Spade])>0 && get_property("_archSpadeDigs").to_int()<kSmmGardenSpadeDigs
            && to_location(get_property("lastAdventure"))==$location[Your Mushroom Garden];
    }
    if (smmGardenFlag("_smm.garden.spadeSkipped")) s.spade=false;
    // Each heal is tried once: Beaten Up may need the Walrus first, then HP.
    foreach i, tried in split_string(smmGardenGet("_smm.garden.healTried"),",") if (tried==s.heal) s.heal="";
    s.fertilizer=smmGardenFertilizerLeft();
    if (mode=="close") {
        s.closed=smmGardenFlag("_smm.garden.closed");
        s.closeReady=smmGardenTestMode ? smmGardenTestCloseReady : true; // the task's ready test decides in production
        string testNight=smmGardenGet("smm.IR.gardenTestNight");
        boolean tonight=s.seeds["rock"] && smmGardenTestNightTonight(testNight,smmGardenVisited(),smmGardenSizeToday());
        s.nightCrop=smmGardenNightCrop(smmGardenAbsenceNight(),testNight,tonight,s.dailyCrop);
    }
    return s;
}

// The inputs of 5.2's rule, from the Display Case, the rankings and settings.
item [int] kSmmGardenSizes = {1:$item[free-range mushroom], 2:$item[plump free-range mushroom], 3:$item[bulky free-range mushroom], 4:$item[giant free-range mushroom]};

SmmIRMushroomPlan smmGardenMushroomPlan() {
    if (smmGardenTestMode) return smmGardenTestMushroom;
    SmmIRMushroomPlan plan;
    plan.breakdowns=get_property("smm.IR.mushroomBreakdown")=="true";
    foreach level, it in kSmmGardenSizes {
        SmmMuseumGoal goal=smmMuseumGoal(it);
        if (!goal.known) continue;
        int have=display_amount(it)+item_amount(it)+closet_amount(it)+storage_amount(it);
        plan.missing[level]=max(0,goal.tenth-have);
    }
    item slab=$item[mushroom slab];
    int folded;
    foreach piece in $items[mushroom cap, mushroom shield, mushroom pants, mushroom badge] if (available_amount(piece)+storage_amount(piece)>0) folded+=1;
    SmmMuseumGoal slabGoal=smmMuseumGoal(slab);
    plan.slabsCovered=smmIRSlabsCovered(item_amount(slab)+closet_amount(slab)+storage_amount(slab),
        item_amount($item[immense free-range mushroom])+closet_amount($item[immense free-range mushroom])+storage_amount($item[immense free-range mushroom]),
        $strings[claimed, declined] contains get_property("smm.IR.gardenMasquerade"),folded,
        get_property("smm.IR.gardenSlabTopTen")=="false",display_amount(slab),slabGoal.known ? slabGoal.tenth : 5);
    plan.slabsSell=get_property("smm.IR.gardenSlabsSell")!="false";
    item colossal=$item[colossal free-range mushroom];
    plan.colossals=item_amount(colossal)+closet_amount(colossal)+storage_amount(colossal)+shop_amount(colossal);
    plan.anyLevel=get_property("smm.IR.gardenAscend")==smmGameDate()
        || (smmGardenAbsenceDays()>0 && get_property("smm.IR.gardenTestNight")!="passed");
    return plan;
}

// ---------------------------------------------------------------------------
// The executor.


void smmGardenStop(string why) {
    smmGardenSet("_smm.garden.stopped",why);
    smmGardenNote("garden work stops for today: "+why);
    smmGardenJournal("stop reason="+why);
}

// A swap counts only when the planted garden changes (5.1). One unconfirmed
// swap stops garden work for the day.
boolean smmGardenPlant(string crop, SmmGardenState s) {
    if (s.swaps>=kSmmGardenSwapCap) { smmGardenStop("the cap of "+kSmmGardenSwapCap+" verified swaps is reached"); return false; }
    string before=smmGardenType();
    boolean used=smmGardenPlantRequest(crop);
    string after=smmGardenType();
    if (!used || after!=crop || after==before) {
        smmGardenJournal("refused crop="+crop+" from="+before+" now="+after);
        smmGardenStop("planting "+crop+" was not confirmed (garden is "+after+")");
        return false;
    }
    smmGardenSet("_smm.garden.swaps",(s.swaps+1).to_string());
    // A rerun after garden.close took tonight's crop out: close plants it again.
    if (s.mode!="close") smmGardenSet("_smm.garden.closed","");
    smmGardenSet("smm.IR.gardenRosePlanted",crop=="black_rose" ? smmGardenToday() : "");
    smmGardenJournal("plant crop="+crop+" from="+before);
    return true;
}

// Harvests every plot or patch that shows growth. _smm.garden.harvested is
// set before the first request: KoLmafia has no harvested-today preference.
// A crop that shows no growth means something else was harvested today.
boolean smmGardenHarvest(string crop) {
    int before=smmGardenAge(crop);
    if (before<1) {
        smmGardenSet("_smm.garden.harvested","true");
        smmGardenNote("the "+crop+" garden shows no growth: something else was harvested today");
        return true;
    }
    smmGardenSet("_smm.garden.harvested","true");
    smmGardenJournal("harvest crop="+crop+" age="+before);
    if (crop=="rock") {
        int [int] ages;
        for plot from 0 to 2 ages[plot]=smmGardenRockAge(plot);
        for plot from 0 to 2 if (ages[plot]>0) smmGardenHarvestRequest("rock",plot+1);
        if (!smmGardenTestMode) smmIRVisit("campground.php");
        boolean all=true;
        for plot from 0 to 2 if (ages[plot]>0 && smmGardenRockAge(plot)>=ages[plot]) all=false;
        return all;
    }
    int requests=crop=="grass" && before<8 ? before : 1;
    for n from 1 to requests smmGardenHarvestRequest(crop,0);
    if (!smmGardenTestMode) smmIRVisit("campground.php");
    int left=smmGardenAge(crop);
    return crop=="grass" ? left==0 : left<before; // every patch, or the whole crop
}

// One fresh tall grass patch, or one fertilizer and the patch it grows.
boolean smmGardenPatch(boolean fertilize) {
    if (fertilize) {
        if (smmGardenTestMode) {
            if (smmGardenFakeFertilizer<1) return false;
            smmGardenFakeFertilizer-=1; smmGardenFakeAge+=1; smmGardenFakeDid("use fertilizer");
        } else {
            item can=to_item(kSmmGardenFertilizer);
            int had=item_amount(can);
            if (had<1 || !use(1,can) || item_amount(can)>=had) return false;
            smmIRVisit("campground.php");
        }
        smmGardenSet("_smm.garden.fertilizerUsed",(max(0,smmGardenGet("_smm.garden.fertilizerUsed").to_int())+1).to_string());
        smmGardenJournal("fertilizer used=1");
    }
    int before=smmGardenAge("grass");
    if (before<1 || before>=8) return false;
    smmGardenSet("_smm.garden.harvested","true");
    smmGardenJournal("harvest crop=grass age="+before+" patches=1");
    smmGardenHarvestRequest("grass",0);
    if (!smmGardenTestMode) smmIRVisit("campground.php");
    return smmGardenAge("grass")<before;
}

// The census: the maze's points, in one daily property, and garbo's two
// settings when no fight or loot is left for it.
string smmGardenCensusLine(SmmIRGardenPoint [int] points) {
    int fights; int items; int chests; int fountains; int open;
    string foes;
    foreach i, point in points {
        if (point.kind=="monster") {
            fights+=1;
            if (!point.done) { open+=1; foes+=(foes=="" ? "" : ",")+replace_string(point.label,"Fight ",""); }
        } else if (point.kind=="chest") chests+=1;
        else if (point.kind=="fountain") fountains+=1;
        else if (!point.done) items+=1;
    }
    return "points="+count(points)+";fights="+fights+";open="+open+";items="+items+";chests="+chests+";fountain="+fountains+";foes="+foes;
}

void smmGardenGarboFlags(boolean fightsLeft, boolean itemsLeft) {
    if (!fightsLeft) smmGardenSet("_garbo_blackRoseFightsDone","true");
    if (!itemsLeft) smmGardenSet("_garbo_roseGardenLooted","true");
}

// The gate for one maze fight: the mushroom visit's, inside today's shared combat setup.
boolean smmGardenFightReady() {
    if (smmGardenTestMode) return smmGardenTestFights && smmGardenTestGate;
    return smmGardenFightsAllowed && smmGardenGate(false,smmGardenOverdrunk(),my_adventures(),my_mp(),my_hp(),my_maxhp(),have_effect($effect[Beaten Up])>0);
}

// One free heal, each source once a day, when HP or Beaten Up is all that fails.
boolean smmGardenHealOnce() {
    if (smmGardenTestMode ? !smmGardenTestFights
        : !smmGardenFightsAllowed || !smmGardenGate(false,smmGardenOverdrunk(),my_adventures(),my_mp(),my_maxhp(),my_maxhp(),false)) return false;
    string source=smmGardenHealNow();
    string tried=smmGardenGet("_smm.garden.healTried");
    foreach i, name in split_string(tried,",") if (name==source) return false;
    if (source=="") return false;
    smmGardenSet("_smm.garden.healTried",tried+","+source);
    smmGardenHeal(source);
    return true;
}

SmmIRGardenPoint [int] smmGardenTestMaze;
void smmGardenMazeFlags(SmmIRGardenPoint [int] points);
boolean smmGardenCensus() {
    SmmIRGardenPoint [int] points;
    if (smmGardenTestMode) { points=smmGardenTestMaze; smmGardenFakeDid("census"); }
    else {
        string page=smmIRVisit("campground.php?action=rosegarden");
        boolean opened=handling_choice() && last_choice()==1637;
        if (opened) points=smmIRParseGarden(page);
        smmIRLeaveChoice(1637,2);
        if (!opened) { smmGardenNote("the rose maze did not open"); return false; }
        smmIRGarden=points; // the route's rose workers see today's maze
    }
    string line=smmGardenCensusLine(points);
    smmGardenSet("_smm.garden.census",line);
    if (smmGardenDayPass()) {
        string history=smmGardenPassRecord(smmGardenGet("smm.IR.gardenPassHistory"),smmGardenToday(),points);
        smmGardenSet("smm.IR.gardenPassHistory",history);
        smmGardenJournal("census "+line+";age="+smmGardenPassAge(history,smmGardenToday())+";source=pass");
        smmGardenNote(smmGardenPassGrowth(history));
        smmGardenGarboFlags(false,false); // garbo has no rose to plant today
        return true;
    }
    // The maze's age in days, 1 when planted today; 0 when we did not plant it.
    string since=smmGardenGet("smm.IR.gardenRosePlanted");
    smmGardenJournal("census "+line+";age="+(since=="" ? 0 : 1+smmGardenDaysBetween(since,smmGardenToday())));
    smmGardenMazeFlags(points);
    return true;
}

// garbo's two settings, from what the planted rose's maze still offers.
void smmGardenMazeFlags(SmmIRGardenPoint [int] points) {
    boolean fights; boolean loot; boolean blockedLoot;
    foreach i, point in points if (!point.done) {
        if (point.kind=="monster") { if (point.reachable) fights=true; }
        else if (point.kind!="fountain" && point.kind!="chest") { if (point.reachable) loot=true; else blockedLoot=true; }
    }
    // Loot behind a monster garbo can still fight opens once it has won.
    smmGardenGarboFlags(fights,loot || (fights && blockedLoot));
}

// Uses today's approved pass. It counts as used once it has left the
// inventory, whatever the campground then shows.
boolean smmGardenUsePass() {
    boolean gone;
    if (smmGardenTestMode) {
        smmGardenFakeDid("use pass");
        gone=!smmGardenFakePassFails;
        if (gone) { smmGardenFakePasses-=1; smmGardenSet("_blackRoseGardenToday","true"); }
    } else {
        item pass=$item[pressed black garden rose];
        if (!smmIROwnedRetrieve(1,pass)) return false;
        int held=item_amount(pass);
        boolean used=use(1,pass);
        gone=item_amount(pass)<held;
        smmIRVisit("campground.php"); // the campground shows an active pass
    }
    if (gone) {
        smmGardenSet("smm.IR.gardenRosePassesUsed",(max(0,smmGardenGet("smm.IR.gardenRosePassesUsed").to_int())+1).to_string());
        smmGardenJournal("pass used="+smmGardenGet("smm.IR.gardenRosePassesUsed")+" approved="+smmGardenPassesApproved());
    }
    return gone && smmGardenDayPass();
}

// One maze point, through the route's worker: its gear, lease and Museum
// bookkeeping apply.
boolean smmGardenWorkPoint(SmmIRGardenPoint point) {
    if (smmGardenTestMode) {
        smmGardenFakeDid("maze "+point.kind+" "+point.id);
        if (smmGardenFakePointFails[point.id]) return false;
        smmGardenTestMaze[point.id].done=true;
        foreach blocked, blocker in smmGardenFakeBehind if (blocker==point.id) smmGardenTestMaze[blocked].reachable=true;
        return true;
    }
    SmmIRWork work;
    if (point.kind=="monster") {
        monster foe=to_monster(replace_string(point.label,"Fight ",""));
        if (foe==$monster[none]) return false;
        work=smmIRCombatLoadout(foe); work.foe=foe;
    }
    work.kind="garden"; work.option=point.id;
    work.parameters="rgpoi="+point.id+"&rgx="+point.x+"&rgy="+point.y+"&rgf=0";
    if (point.kind=="chest") { work.kind="extra.garden"; work.choice_id=1637; work.counter="chest"; work.product=$item[black thorn key]; }
    SmmIRResult result=smmIRExecute(work);
    if (!result.success) smmGardenNote("the maze's "+point.kind+" (point "+point.id+") did not finish: "+result.reason);
    return result.success;
}

int [item] smmGardenChestCounts() {
    int [item] held;
    foreach it in $items[black thorn crown, black thorn whip, black thorn sarong, black thorn necklace, pressed black garden rose]
        held[it]=smmGardenTestMode ? (smmGardenFakeChest==it.to_string() ? count(smmGardenFakeLog) : 0) : item_amount(it);
    return held;
}

// Works a day-pass or held maze: items, fights behind the gate, and chests
// when a key may be spent. smm.IR.gardenChests keeps what each chest held.
void smmGardenWorkMaze() {
    // A rerun after an interruption between the census and this step has no maze in memory.
    if (!smmGardenTestMode && count(smmIRGarden)==0) smmGardenCensus();
    boolean [int] tried;
    for guard from 1 to 40 {
        SmmIRGardenPoint [int] points=smmGardenTestMode ? smmGardenTestMaze : smmIRGarden;
        boolean fight=smmGardenFightReady();
        int next=smmGardenNextPoint(points,tried,fight,smmGardenMayOpenChest());
        if (next<0) {
            if (!fight && smmGardenNextPoint(points,tried,true,false)>=0) {
                if (smmGardenHealOnce()) continue;
                smmGardenNote("the gate for a maze fight failed (adventures, MP, HP or Beaten Up): the rest of the maze is left");
            }
            break;
        }
        tried[next]=true;
        int [item] before=smmGardenChestCounts();
        boolean ok=smmGardenWorkPoint(points[next]);
        if (points[next].kind=="chest" && ok) {
            string got="unknown";
            foreach it, n in smmGardenChestCounts() if (n>before[it]) got=it;
            string log=smmGardenGet("smm.IR.gardenChests");
            smmGardenSet("smm.IR.gardenChests",(log=="" ? "" : log+";")+smmGardenToday()+":"+got);
            smmGardenJournal("chest contents="+replace_string(got," ","_"));
            smmGardenNote("a chest held: "+got);
        }
        if (!smmGardenTestMode && (handling_choice() || current_round()>0)) break;
    }
    if (smmGardenDayPass()) return;
    smmGardenMazeFlags(smmGardenTestMode ? smmGardenTestMaze : smmIRGarden);
}

// One loam on fresh rock, before the harvest, with the plots read before and
// after (5.4). One dose is the whole trial: the setting is cleared.
void smmGardenLoam() {
    int before=smmGardenAge("rock"); boolean used;
    if (smmGardenTestMode) {
        smmGardenFakeDid("use loam"); used=true; smmGardenFakeLoam-=1;
        for plot from 0 to 2 smmGardenFakeRock[plot]+=smmGardenFakeLoamGrows;
    } else {
        item loam=$item[homeowner's loam];
        if (smmIROwnedRetrieve(1,loam)) {
            int held=item_amount(loam);
            boolean ok=use(1,loam);
            used=item_amount(loam)<held;
            smmIRVisit("campground.php");
        }
    }
    if (!used) { smmGardenNote("the loam was not used: no trial today"); return; }
    int after=smmGardenAge("rock");
    smmGardenSet("smm.IR.gardenLoamTrial","");
    smmGardenSet("smm.IR.gardenLoamResult","rock:"+smmGardenToday()+":"+before+":"+after);
    smmGardenJournal("loam crop=rock before="+before+" after="+after);
    smmGardenNote("the loam trial: rock went from "+before+" to "+after+" days' growth");
}

// The visit, through the route's worker so its gear, lease and Museum
// bookkeeping apply. The tearaway pants come on for the plant when owned.
boolean smmGardenMushroomVisit() {
    SmmIRMushroomPlan plan=smmGardenMushroomPlan();
    int size; string action; boolean made; // made: today's choice was recorded
    if (smmGardenTestMode) {
        smmGardenFakeDid("mushroom visit");
        made=!smmGardenFakeChoiceFails;
        smmIRMushroomLast=new SmmIRMushroomVisit();
        smmIRMushroomToday=plan;
        int preference=max(1,smmGardenGet("mushroomGardenCropLevel").to_int());
        int corrected=smmIRMushroomCorrectedPreference(smmGardenFakePage,preference);
        smmIRMushroomToday.level=smmIRMushroomLevel(smmGardenFakePage,corrected);
        action=smmIRMushroomAction(smmIRMushroomToday);
        if (made) {
            smmGardenSet("mushroomGardenCropLevel",(action=="pick" ? 1 : min(11,corrected+1)).to_string());
            smmGardenSet("_mushroomGardenVisited","true");
        }
        smmGardenSet("_smm.garden.visitedHere","true");
        smmIRMushroomLast.action=action; smmIRMushroomLast.page=smmGardenFakePage;
        smmIRMushroomLast.preference=preference; smmIRMushroomLast.corrected=corrected;
    } else {
        if (!smmGardenFightsAllowed) return false;
        SmmIRWork work=smmIRCombatLoadout($monster[piranha plant]);
        work.kind="garden.mushroom"; work.foe=$monster[piranha plant];
        smmIRMushroomToday=plan;
        SmmIRResult result=smmIRExecute(work);
        if (!result.success) smmGardenNote("the mushroom visit did not finish: "+result.reason);
        action=smmIRMushroomLast.action;
        made=result.success && get_property("_mushroomGardenVisited").to_boolean();
        if (made) smmGardenSet("_smm.garden.visitedHere","true");
    }
    // The size on the page after the visit: level 1 after a pick, one larger after fertilizing.
    int page=smmIRMushroomLast.page;
    if (action=="pick") size=1;
    else if (action=="fertilize" && page>=1) size=page<=3 ? page+1 : page==4 ? 5 : page;
    if (made && size>0) smmGardenSet("smm.IR.gardenMushroomSize",smmGardenToday()+":"+size);
    // The test night is judged on the page before today's choice.
    string testNight=smmGardenGet("smm.IR.gardenTestNight");
    string judged=smmGardenTestNightResult(testNight,smmGardenToday(),page);
    if (judged!=testNight) {
        smmGardenSet("smm.IR.gardenTestNight",judged);
        smmGardenNote("the test night "+judged+(judged=="passed" ? ": rock stays overnight from now on" : ": spores stay overnight for good"));
        smmGardenJournal("testnight result="+judged+" page="+page);
    }
    if (!made) return false;
    smmGardenSet("_smm.garden.mushroom",action+":"+page+":"+smmIRMushroomLast.preference+":"+smmGardenGet("mushroomGardenCropLevel"));
    smmGardenJournal("mushroom action="+action+" page="+page+" preference="+smmIRMushroomLast.preference+" after="+(smmGardenTestMode ? smmGardenGet("mushroomGardenCropLevel") : get_property("mushroomGardenCropLevel")));
    return action!="";
}

boolean smmGardenSpadeDig() {
    if (smmGardenTestMode) { smmGardenFakeDid("spade dig"); if (smmGardenFakeSpadeFails) return false; smmGardenFakeSpade-=1; return true; }
    if (!smmGardenFightsAllowed) return false;
    SmmIRWork work; work.kind="spade"; work.zone=$location[Your Mushroom Garden]; work.option=1; work.counter="_archSpadeDigs";
    return smmIRExecute(work).success;
}

// Records tonight's crop: the absence hold, the test night, and today's
// fertilizer drops for tomorrow's step 5.
void smmGardenRecordClose(string crop) {
    smmGardenSet("_smm.garden.closed","true");
    string absence=smmGardenAbsenceNight();
    if (absence!="" && crop==absence) smmGardenSet("smm.IR.gardenHeld",crop+"|absence|"+smmGardenGet("smm.IR.gardenAbsence"));
    string testNight=smmGardenGet("smm.IR.gardenTestNight");
    if (absence=="" && crop=="rock" && smmGardenTestNightTonight(testNight,smmGardenVisited(),smmGardenSizeToday())) {
        smmGardenSet("smm.IR.gardenTestNight","pending:"+smmGardenToday()+":"+smmGardenSizeToday());
        smmGardenJournal("testnight start size="+smmGardenSizeToday());
    }
    int drops=smmGardenTestMode ? max(0,smmGardenGet("_pokeGrowFertilizerDrops").to_int()) : get_property("_pokeGrowFertilizerDrops").to_int();
    smmGardenSet("smm.IR.gardenFertilizer",smmGardenToday()+":"+drops);
    smmGardenJournal("close crop="+crop+" fertilizerDrops="+drops);
}

// Performs one step. False ends the pass.
boolean smmGardenDo(SmmGardenStep step, SmmGardenState s) {
    switch (step.action) {
    case "plant":
        return smmGardenPlant(step.crop,s);
    case "harvest":
        if (smmGardenHarvest(step.crop)) {
            if (s.held!="" && step.crop==s.held) {
                smmGardenSet("smm.IR.gardenHeld",""); smmGardenSet("_smm.garden.rockDone","true");
                if (step.crop=="thanksgarden") smmGardenNote("put the Thanksgarden packet back in the Display Case by hand");
            }
            return true;
        }
        if (s.mode=="ensure") smmGardenStop("the "+step.crop+" harvest was not confirmed: left for garbo's own harvest");
        else smmGardenStop("the "+step.crop+" harvest was not confirmed");
        return false;
    case "clearHeld":
        smmGardenSet("smm.IR.gardenHeld","");
        if (s.current=="thanksgarden") smmGardenNote("put the Thanksgarden packet back in the Display Case by hand");
        return true;
    case "census":
        smmGardenCensus();
        smmGardenSet("_smm.garden.roseDone","true");
        return true;
    case "skipRose":
        smmGardenSet("_smm.garden.roseDone","true");
        return true;
    case "usePass":
        smmGardenSet("_smm.garden.passTried","true");
        if (!smmGardenUsePass()) smmGardenNote("the day pass was not confirmed: the rose visit goes on as usual");
        return true;
    case "skipPass":
        smmGardenSet("_smm.garden.passTried","true");
        smmGardenNote(step.why);
        return true;
    case "workMaze":
        smmGardenSet("_smm.garden.mazeWorked","true");
        smmGardenWorkMaze();
        return true;
    case "loam":
        smmGardenSet("_smm.garden.loamTried","true");
        smmGardenLoam();
        return true;
    case "skipRock":
        smmGardenSet("_smm.garden.rockDone","true");
        return true;
    case "heal":
        smmGardenSet("_smm.garden.healTried",smmGardenGet("_smm.garden.healTried")+","+step.why);
        smmGardenHeal(step.why);
        return true;
    case "skipMushroom":
        smmGardenSet("_smm.garden.mushroomSkipped","true");
        smmGardenNote(step.why);
        smmGardenJournal("mushroomSkipped reason="+step.why);
        return true;
    case "mushroom":
        if (!smmGardenMushroomVisit()) {
            smmGardenSet("_smm.garden.mushroomSkipped","true");
            smmGardenJournal("mushroomSkipped reason=the visit did not reach the Mushy Center");
        }
        return true;
    case "spade":
        if (!smmGardenSpadeDig()) {
            smmGardenSet("_smm.garden.spadeSkipped","true");
            smmGardenNote("a spade dig did not finish: no more digs in the garden today");
        }
        return true;
    case "patch":
        if (!smmGardenPatch(false)) { smmGardenStop("the tall grass patch was not confirmed"); return false; }
        return true;
    case "fertilize":
        if (!smmGardenPatch(true)) { smmGardenNote("a fertilizer patch was not confirmed: no more today"); smmGardenSet("_smm.garden.fertilizerUsed","999"); }
        return true;
    case "closed":
        smmGardenRecordClose(step.crop);
        return false;
    }
    return false;
}

// Runs one pass in `mode` (open, ensure, close). Returns the last step's reason.
string smmGardenRun(string mode) {
    string why;
    // With a day pass active the game refuses the rose, also when garden.open was missed or stopped.
    if (smmGardenDayPass()) smmGardenGarboFlags(false,false);
    for guard from 1 to 40 {
        SmmGardenState s=smmGardenObserve(mode);
        SmmGardenStep step=smmGardenNextStep(s);
        why=step.why;
        if (step.action=="done") break;
        print("Garden ("+mode+"): "+step.action+(step.crop!="" ? " "+step.crop : "")+" - "+step.why,"blue");
        if (!smmGardenDo(step,s)) break;
        if (!smmGardenTestMode && (handling_choice() || current_round()>0)) {
            smmGardenNote("an encounter is still open: the garden pass ends here");
            break;
        }
    }
    return why;
}

// ---------------------------------------------------------------------------
// The entry points.

boolean smmGardenEnabled() {
    if (smmGardenTestMode) return true;
    return smmIREnabled() && !inRonin() && my_path()==$path[none] && !(handling_choice() || current_round()>0);
}

// Task garden.open: steps 1 to 5. Its fights run inside the shared combat
// setup; a route lock from today means no fights, and a note.
string smmGardenOpen() {
    clear(smmGardenNotes);
    if (!smmGardenEnabled()) return "the IoTM route is off, or this is not unrestricted aftercore";
    string why;
    if (smmGardenTestMode) why=smmGardenRun("open");
    else {
        smmIRRepairInterrupted(true);
        smmGardenFightsAllowed=get_property("smm.IR.activeEpoch")=="" && get_property("smm.IR.pendingGear")=="";
        try {
            if (smmGardenFightsAllowed) smmIRCombatBegin();
            why=smmGardenRun("open");
        } finally {
            if (smmGardenFightsAllowed) smmIRCombatEnd();
            smmGardenFightsAllowed=false;
        }
    }
    if (smmGardenOverdrunk()) return why; // nothing was done; smmGardenOpenDone tells
    if (smmGardenGet("_smm.garden.stopped")!="" || smmGardenType()=="grass" || !smmGardenHasSeed("grass")) smmGardenSet("_smm.garden.openDone","true");
    return why;
}

// garden.open is done when the harvest is settled and tall grass is planted,
// or garden work has stopped for the day; and when the schedule has nothing it
// may do: the route is off, no unrestricted aftercore, or overdrunk.
boolean smmGardenOpenDone() {
    if (!smmGardenTestMode && (!smmIREnabled() || inRonin() || my_path()!=$path[none])) return true;
    return smmGardenOverdrunk() || smmGardenFlag("_smm.garden.openDone") || smmGardenGet("_smm.garden.stopped")!="";
}

// nightcap.before: a mushroom visit still owed is retried once the gate
// passes, then tall grass goes back.
void smmGardenRetryMushroom() {
    if (!smmGardenEnabled() || smmGardenVisited() || smmGardenGet("_smm.garden.stopped")!="") return;
    smmGardenSet("_smm.garden.mushroomSkipped","");
    smmGardenSet("_smm.garden.healTried","");
    smmGardenOpen();
}

// Before route.paid, every garbo start and crimbo.labyrinth. No fights.
string smmGardenEnsureGrass() {
    clear(smmGardenNotes);
    if (!smmGardenEnabled()) return "";
    return smmGardenRun("ensure");
}

// Task garden.close: tonight's crop, once the day's fighting is over.
string smmGardenClose() {
    clear(smmGardenNotes);
    if (!smmGardenEnabled()) return "";
    return smmGardenRun("close");
}
