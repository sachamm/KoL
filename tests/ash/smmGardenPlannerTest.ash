// Offline tests for the garden schedule (scripts/smmGarden.ash) and the
// mushroom rule (scripts/smmGardenPlanner.ash): docs/slot-plans/garden.md 5.1
// and 5.2, #593. A fake garden stands in for the game (smmGardenTestMode).
import <smmDailyTasks.ash>

int checks;
int failures;
void check(boolean ok, string why) {
    checks+=1;
    if (!ok) { failures+=1; print("FAIL: "+why,"red"); }
}

string did() {
    string out;
    foreach i, what in smmGardenFakeLog out+=(out=="" ? "" : "|")+what;
    return out;
}
string prop(string key) { return smmGardenGet(key); }
void setp(string key, string value) { smmGardenTestProps[key]=value; }
boolean noted(string part) {
    foreach i, text in smmGardenNotes if (text.contains_text(part)) return true;
    return false;
}

void own(string crops) {
    foreach i, crop in split_string(crops,",") if (crop!="") smmGardenFakeSeeds[crop]=true;
}
void rock(int age) { smmGardenFakeRock[0]=age; smmGardenFakeRock[1]=age; smmGardenFakeRock[2]=age; }
void planted(string crop, int age) {
    smmGardenFakeType=crop;
    if (crop=="rock") rock(age); else smmGardenFakeAge=age;
}

SmmIRGardenPoint point(string kind, boolean done) {
    SmmIRGardenPoint p; p.kind=kind; p.label=kind=="monster" ? "Fight rose golem" : kind; p.done=done; p.reachable=true;
    return p;
}

// A fresh day: nothing planted, nothing owned, rock (300 a day) worth more
// than a tall grass patch (100).
void fresh() {
    smmGardenTestMode=true;
    clear(smmGardenTestProps); clear(smmGardenFakeSeeds); clear(smmGardenFakeLog); clear(smmGardenTestMaze); clear(smmGardenNotes);
    smmGardenFakeType="none"; rock(0); smmGardenFakeAge=0;
    smmGardenFakeRefuse=false; smmGardenFakeHarvestFails=false; smmGardenFakePage=0; smmGardenFakeAdventures=10; smmGardenFakeGateMp=100;
    smmGardenFakeSpade=0; smmGardenFakeFertilizer=0; smmGardenFakeHeal="";
    smmGardenFakeChoiceFails=false; smmGardenFakeSpadeFails=false; smmGardenTestFights=true;
    smmGardenTestGate=true; smmGardenTestOverdrunk=false; smmGardenTestCloseReady=false;
    smmGardenFakePasses=0; smmGardenFakePause="all"; smmGardenFakePassFails=false; smmGardenFakeLoam=0; smmGardenFakeLoamGrows=1;
    smmGardenFakeKey=false; smmGardenFakeChest=""; clear(smmGardenFakeBehind); clear(smmGardenFakePointFails);
    clear(smmGardenTestLocket); clear(smmGardenLocket);
    smmGardenFakePhotoFails=false; smmGardenFakeNoPhoto=false; smmGardenFakeNoSpell=false;
    smmGardenTestMushroom=new SmmIRMushroomPlan();
    smmGardenTestStock=false; smmGardenFakeBreak="ok"; smmGardenFakeRankAge=0; smmGardenFakeFetchFails=false;
    smmGardenFakeWings=false; smmGardenFakeBeaten=false; smmGardenFakeCocoonCost=-1; smmGardenFakeWalrusCost=-1;
    clear(smmGardenFakeLoose); clear(smmGardenFakeCase); clear(smmGardenFakeShop); clear(smmGardenTestGoals);
    smmGardenFakeShopFails=false; smmGardenShopKnown=false; smmGardenFakeShopPrice=0; smmGardenFakeAverage=0; smmGardenFakeSales=0; smmGardenFakeMall=0;
    clear(smmGardenTestPrices);
    foreach it in $items[groveling gravel, milestone, whet stone] smmGardenTestPrices[it]=100;
    foreach it in $items[fruity pebble, bolder boulder, hard rock] smmGardenTestPrices[it]=1000;
    foreach it in $items[lodestone, molehill mountain, strange stalagmite] smmGardenTestPrices[it]=5000;
    smmGardenTestPrices[$item[cornucopia]]=200;
    smmGardenTestPrices[$item[megacopia]]=10000;
    smmGardenTestPrices[to_item(kSmmGardenFertilizer)]=2000;
    smmGardenTestPrices[$item[none]]=20000; // very tall grass
    setp("smm.IR.gardenPatchValue","100");
}
void everything() { own("black_rose,rock,mushroom,grass"); }
void roseDone() { setp("_smm.garden.roseDone","true"); }
void visited() { setp("_mushroomGardenVisited","true"); }

string kRockHarvest = "harvest rock plot 1|harvest rock plot 2|harvest rock plot 3";

SmmIRMushroomPlan plan(boolean breakdowns, int level) {
    SmmIRMushroomPlan p; p.breakdowns=breakdowns; p.level=level; p.slabsSell=true;
    return p;
}
string act(SmmIRMushroomPlan p, int level) { p.level=level; return smmIRMushroomAction(p); }
string acts(SmmIRMushroomPlan p) {
    string out;
    foreach level in $ints[3, 4, 5, 6, 10, 11] out+=(out=="" ? "" : " ")+level+":"+substring(act(p,level),0,1);
    return out;
}

void scheduleTests() {
    // Rock planted: the rose first, then rock, the mushroom visit and tall grass.
    fresh(); everything(); planted("rock",1);
    smmGardenTestMaze[0]=point("monster",false); smmGardenTestMaze[1]=point("food",true);
    smmGardenOpen();
    check(did()=="plant black_rose|census|plant rock|"+kRockHarvest+"|plant mushroom|mushroom visit|plant grass","rock planted: the day's sequence ("+did()+")");
    check(prop("_smm.garden.swaps")=="4" && smmGardenFakeType=="grass","four verified swaps end on tall grass");
    check(prop("_smm.garden.harvested")=="true" && smmGardenOpenDone(),"the harvest is recorded and garden.open is done");
    check(prop("_garbo_roseGardenLooted")=="true" && prop("_garbo_blackRoseFightsDone")=="","the census leaves garbo the open fight and marks the loot gone");
    check(prop("_smm.garden.census").contains_text("fights=1;open=1") && prop("_smm.garden.census").contains_text("foes=rose golem"),"the census line counts the maze ("+prop("_smm.garden.census")+")");
    // Rock not planted.
    fresh(); everything(); planted("grass",1);
    smmGardenOpen();
    check(did()=="plant black_rose|census|plant rock|"+kRockHarvest+"|plant mushroom|mushroom visit|plant grass","rock not planted: one patch of grass is not harvested first ("+did()+")");
    // Already harvested.
    fresh(); everything(); planted("rock",0); setp("_smm.garden.harvested","true"); roseDone(); visited();
    smmGardenOpen();
    check(did()=="plant grass","already harvested: only tall grass goes in ("+did()+")");
    // A missed day: ages 1, 2, 3, 4 and 7, the large rocks filling a Museum gap.
    foreach age in $ints[1, 2, 3, 4, 7] {
        fresh(); everything(); planted("rock",age); visited();
        smmGardenOpen();
        string log=did();
        if (age==1) check(log.starts_with("plant black_rose|census|plant rock|"+kRockHarvest),"rock age 1: a fresh crop, after the rose ("+log+")");
        else check(log.starts_with(kRockHarvest+"|plant black_rose|census|plant grass") && !log.contains_text("plant rock"),"rock age "+age+": harvested before the rose, not replanted ("+log+")");
    }
    // Overdrunk, a day pass, no rose.
    fresh(); everything(); planted("rock",1); smmGardenTestOverdrunk=true;
    smmGardenOpen();
    check(did()=="","overdrunk: garden.open changes nothing");
    fresh(); everything(); planted("rock",1); visited(); setp("_blackRoseGardenToday","true");
    smmGardenOpen();
    check(did()=="census|plant rock|"+kRockHarvest+"|plant grass" || did()=="census|"+kRockHarvest+"|plant grass","a day pass: its census and no rose ("+did()+")");
    check(prop("_garbo_blackRoseFightsDone")=="true" && prop("_garbo_roseGardenLooted")=="true","a day pass: garbo is told the maze is done");
    fresh(); own("rock,grass"); planted("rock",1); visited();
    smmGardenOpen();
    check(did()==kRockHarvest+"|plant grass","no rose on hand: the rose step is skipped ("+did()+")");
}

void maze(int id, string foe, boolean reachable) {
    SmmIRGardenPoint p; p.id=id; p.kind="monster"; p.label="Fight "+foe; p.reachable=reachable;
    smmGardenTestMaze[id]=p;
}
// The locket already holds one of the statues, as the account's does.
void locketDay() {
    fresh(); everything(); planted("rock",1); visited();
    smmGardenTestLocket[$monster[giant flamingo statue]]=true;
}

// Step 2's locket fights (#596).
void photoTests() {
    string rest="|plant rock|"+kRockHarvest+"|plant grass";
    locketDay(); maze(0,"rose golem",true); maze(3,"giant flamingo statue",true);
    smmGardenOpen();
    check(did()=="plant black_rose|census|photo rose golem"+rest,"a missing monster is fought right after the census, the held one is not ("+did()+")");
    check(prop("_garbo_blackRoseFightsDone")=="" && (smmGardenLocket contains $monster[rose golem]),"garbo keeps the other fight; the locket is read again");
    locketDay(); maze(1,"rose golem",true); maze(3,"rose garden ghost",true);
    smmGardenOpen();
    check(did()=="plant black_rose|census|photo rose golem|photo rose garden ghost"+rest,"both missing: both are fought ("+did()+")");
    check(prop("_garbo_blackRoseFightsDone")=="true","no fight left: garbo is told");
    // Nothing missing, or nothing known.
    locketDay(); maze(3,"giant flamingo statue",true);
    smmGardenOpen();
    check(did()=="plant black_rose|census"+rest,"nothing missing: every fight is garbo's");
    locketDay(); clear(smmGardenTestLocket); maze(1,"rose golem",true);
    smmGardenOpen();
    check(did()=="plant black_rose|census"+rest,"an unread locket (or none) is never taken as empty");
    // Refusals and the exclusion setting.
    string [string] leftAlone={"smm.completion.locketRefused":"2541=presumed","smm.daily.completionLocketExclude":"rose golem"};
    foreach key, value in leftAlone {
        locketDay(); maze(1,"rose golem",true); setp(key,value);
        smmGardenOpen();
        check(did()=="plant black_rose|census"+rest,key+" leaves the golem to garbo ("+did()+")");
    }
    // A blocked monster: what may stand in its way is fought first.
    locketDay(); maze(1,"giant flamingo statue",true); maze(2,"rose garden gnome",false);
    smmGardenOpen();
    check(did()=="plant black_rose|census|photo giant flamingo statue|photo rose garden gnome"+rest,"a blocked gnome is reached through the statue ("+did()+")");
    foreach key, value in leftAlone {
        locketDay(); maze(1,"rose golem",true); maze(2,"rose garden gnome",false); setp(key,value);
        smmGardenOpen();
        check(did()=="plant black_rose|census"+rest,key+": the golem is not fought as a blocker either ("+did()+")");
    }
    // The ghost needs a spell.
    check($monster[rose garden ghost].physical_resistance==100,"the ghost is immune to physical damage");
    locketDay(); maze(1,"rose garden ghost",true); maze(2,"rose garden gnome",true); smmGardenFakeNoSpell=true;
    smmGardenOpen();
    check(did()=="plant black_rose|census|photo rose garden gnome"+rest,"no affordable spell: the ghost is left alone, the gnome is not ("+did()+")");
    // The gate, a heal, a route lock.
    locketDay(); maze(1,"rose golem",true); smmGardenTestGate=false;
    smmGardenOpen();
    check(did()=="plant black_rose|census"+rest && noted("locket fight's gate failed") && smmGardenOpenDone(),"gate failed: a note, and the day goes on ("+did()+")");
    locketDay(); maze(1,"rose golem",true); smmGardenTestGate=false; smmGardenFakeWings=true; smmGardenFakeCocoonCost=10; smmGardenFakeHeal="Cannelloni Cocoon";
    smmGardenOpen();
    check(did()=="plant black_rose|census|heal bat wings|heal Cannelloni Cocoon|photo rose golem"+rest,"a free heal, then the fight ("+did()+")");
    check(prop("_smm.garden.healTried")=="","the heal may be tried again for the mushroom visit");
    locketDay(); maze(1,"rose garden ghost",true); smmGardenTestGate=false; smmGardenFakeCocoonCost=10; smmGardenFakeHeal="Cannelloni Cocoon";
    smmGardenOpen();
    check(did()=="plant black_rose|census|heal Cannelloni Cocoon|photo rose garden ghost"+rest,"too hurt for the ghost: healed first, then fought ("+did()+")");
    locketDay(); maze(1,"rose golem",true); smmGardenTestFights=false;
    smmGardenOpen();
    check(did()=="plant black_rose|census"+rest,"a route lock from today: no locket fight ("+did()+")");
    // A fight that does not finish, and a win without a photograph.
    locketDay(); maze(1,"rose golem",true); maze(2,"rose garden gnome",true); smmGardenFakePhotoFails=true;
    smmGardenOpen();
    check(did()=="plant black_rose|census|photo rose golem"+rest && noted("did not finish"),"a failed fight ends the locket fights, not the schedule ("+did()+")");
    locketDay(); maze(1,"rose golem",true); smmGardenFakeNoPhoto=true;
    smmGardenOpen();
    check(did()=="plant black_rose|census|photo rose golem"+rest && noted("locket does not show the rose golem"),"a win is not a photograph: it is reported, and not fought twice ("+did()+")");
    // A held rose: before it gives way to another crop.
    locketDay(); planted("black_rose",0); setp("smm.IR.gardenHeld","black_rose|campaign|20270110"); maze(1,"rose golem",true);
    smmGardenOpen();
    check(did().starts_with("census|photo rose golem|"),"a held rose: its missing monster is fought before any other planting ("+did()+")");
    string planner=file_to_buffer("scripts/smmGardenPlanner.ash").to_string();
    check(planner.contains_text("if (!smmIREquip(locket) || equipped_amount(locket)<1) return false;"),"no fight without the locket on");
    // KoLmafia's data names the wrong key.
    boolean stale;
    foreach i, drop in item_drops_array($monster[rose golem]) if (drop.drop==$item[black rose key]) stale=true;
    check(stale,"KoLmafia still lists the black rose key for the golem; when this fails, smmIRDropItem can go");
    SmmIRWork golem; golem.kind="garden"; golem.foe=$monster[rose golem];
    boolean [item] out=smmIRExpectedOutputs(golem);
    check((out contains $item[black thorn key]) && !(out contains $item[black rose key]),"the rose golem drops the black thorn key");
    check(smmIRDropItem($monster[rose garden ghost],$item[black rose pentacle])==$item[black rose pentacle] && smmIRDropItem($monster[fluffy bunny],$item[black rose key])==$item[black rose key],"other drops are as listed");
}

void gateTests() {
    // Gate failed: the visit is owed, a note, and the nightcap retry makes it.
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestGate=false;
    smmGardenOpen();
    check(!did().contains_text("mushroom") && did().ends_with("plant grass"),"gate failed: no visit, tall grass still planted ("+did()+")");
    check(prop("_smm.garden.mushroomSkipped")=="true" && noted("gate failed") && smmGardenOpenDone(),"the owed visit is a note and garden.open is done");
    smmGardenTestGate=true; clear(smmGardenFakeLog);
    smmGardenRetryMushroom();
    check(did()=="plant mushroom|mushroom visit|plant grass","nightcap.before retries the owed visit ("+did()+")");
    // Low HP with a free heal, and without.
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestGate=false; smmGardenFakeCocoonCost=10; smmGardenFakeHeal="Cannelloni Cocoon";
    smmGardenOpen();
    check(did().contains_text("heal Cannelloni Cocoon|plant mushroom|mushroom visit"),"low HP: a free heal, then the visit ("+did()+")");
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestGate=false;
    smmGardenOpen();
    check(!did().contains_text("heal") && !did().contains_text("mushroom visit"),"low HP with no heal: no Meat is spent, the visit is owed");
    check(smmGardenHealSource(20,100,false,100,10,20,true,3,"")=="bat wings","a free bat-wing rest comes first");
    check(smmGardenHealSource(20,100,false,100,10,20,false,0,"")=="Cannelloni Cocoon" && smmGardenHealSource(20,100,false,15,-1,10,false,0,"")=="Tongue of the Walrus","then a healing skill from spare MP");
    check(smmGardenHealSource(20,100,false,5,10,20,true,11,"")=="" && smmGardenHealSource(90,100,false,100,10,20,true,0,"")=="","no heal without a source, none when HP is fine");
    check(smmGardenHealSource(100,100,true,100,10,20,true,0,"")=="Tongue of the Walrus" && smmGardenHealSource(100,100,true,5,10,20,true,0,"")=="","Beaten Up needs the Walrus");
    check(smmGardenGate(false,false,10,50,100,100,false) && !smmGardenGate(false,false,10,50,20,100,false) && !smmGardenGate(false,false,10,50,100,100,true)
        && !smmGardenGate(false,true,10,50,100,100,false) && !smmGardenGate(false,false,0,50,100,100,false) && !smmGardenGate(false,false,10,20,100,100,false),"the gate: adventures, sobriety, MP, HP and Beaten Up");
    // The first source stays available after each unsuccessful attempt.
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestGate=false;
    smmGardenFakeWings=true; smmGardenFakeCocoonCost=10; smmGardenFakeWalrusCost=20; smmGardenFakeHeal="Tongue of the Walrus";
    smmGardenOpen();
    check(did().contains_text("heal bat wings|heal Cannelloni Cocoon|heal Tongue of the Walrus|plant mushroom|mushroom visit"),"each eligible heal in order ("+did()+")");
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestGate=false;
    smmGardenFakeWings=true; smmGardenFakeCocoonCost=10; smmGardenFakeWalrusCost=20;
    smmGardenOpen();
    check(prop("_smm.garden.healTried")==",bat wings,Cannelloni Cocoon,Tongue of the Walrus" && noted("1 HP, need 33") && noted("no untried free heal") && !did().contains_text("mushroom visit"),"insufficient heals exhausted once ("+did()+")");
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestGate=false;
    smmGardenFakeGateMp=39; smmGardenFakeCocoonCost=10;
    smmGardenOpen();
    check(!did().contains_text("heal") && noted("9 spare MP"),"leave the visit's 30 MP untouched");
    smmGardenFakeWings=true; smmGardenFakeBeaten=true; smmGardenFakeWalrusCost=5;
    setp("_smm.garden.healTried",",Tongue of the Walrus");
    SmmGardenFightGate g=smmGardenCheckFight(true,false);
    check(g.heal=="" && g.block.contains_text("Beaten Up"),"persistent Beaten Up never falls through to HP heals");
    smmGardenFakeBeaten=false;
    foreach i, reason in split_string("lock,drunk,adventures,MP",",") {
        smmGardenFakeAdventures=i==2 ? 0 : 1;
        smmGardenFakeGateMp=i==3 ? 29 : 100;
        g=smmGardenCheckFight(i!=0,i==1);
        check(g.heal=="" && g.block.contains_text(reason),"no healing past a safety block: "+reason);
    }
    // The spade's digs while the mushroom garden is planted.
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenFakeSpade=2;
    smmGardenOpen();
    check(did().ends_with("plant mushroom|mushroom visit|spade dig|spade dig|plant grass"),"the spade digs while the mushroom garden is the last zone ("+did()+")");
}

void reviewTests() {
    // A dig that fails ends the digs, not garden.open.
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenFakeSpade=5; smmGardenFakeSpadeFails=true;
    smmGardenOpen();
    check(did().ends_with("mushroom visit|spade dig|plant grass") && smmGardenOpenDone() && noted("spade dig did not finish"),"a failed dig: one note, tall grass planted, garden.open done ("+did()+")");
    // A route lock from today: no swap is spent on a visit that cannot be fought.
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestFights=false; smmGardenFakeSpade=2;
    smmGardenOpen();
    check(did()==kRockHarvest+"|plant grass","a route lock from today: no mushroom planting ("+did()+")");
    check(noted("route lock from today") && smmGardenOpenDone(),"the lock is noted and garden.open is done");
    fresh(); everything(); planted("mushroom",3); roseDone(); visited(); setp("_smm.garden.visitedHere","true"); setp("_smm.garden.rockDone","true"); smmGardenTestFights=false; smmGardenFakeSpade=2;
    smmGardenOpen();
    check(!did().contains_text("spade") && did().starts_with("plant grass"),"no digs under a route lock ("+did()+")");
    // Loot behind an open fight is left for garbo.
    fresh(); planted("black_rose",1); smmGardenTestMaze[0]=point("monster",false); smmGardenTestMaze[1]=point("food",false); smmGardenTestMaze[1].reachable=false;
    smmGardenCensus();
    check(prop("_garbo_roseGardenLooted")=="" && prop("_garbo_blackRoseFightsDone")=="","loot behind an open fight: garbo may still loot");
    fresh(); planted("black_rose",1); smmGardenTestMaze[0]=point("monster",true); smmGardenTestMaze[1]=point("food",false); smmGardenTestMaze[1].reachable=false;
    smmGardenCensus();
    check(prop("_garbo_roseGardenLooted")=="true" && prop("_garbo_blackRoseFightsDone")=="true","blocked loot with no fight left: the maze is done");
    // A choice that does not finish records nothing.
    fresh(); planted("mushroom",2); smmGardenFakePage=2; smmGardenFakeChoiceFails=true; setp("smm.IR.gardenTestNight","pending:20270109:2");
    check(!smmGardenMushroomVisit() && prop("smm.IR.gardenMushroomSize")=="" && prop("_smm.garden.mushroom")=="","an unfinished choice: no size recorded, the visit is still owed");
    check(prop("smm.IR.gardenTestNight")=="passed","the page before the choice still judges the test night");
    // garden.open missed with tall grass the daily crop and one day of rock standing.
    fresh(); everything(); planted("rock",1); setp("smm.IR.museumSpend.9761","true");
    smmGardenEnsureGrass();
    check(did()=="plant grass|harvest grass","tall grass worth more than the standing rock: its patch is the harvest ("+did()+")");
    fresh(); everything(); planted("rock",7); setp("smm.IR.museumSpend.9761","true");
    smmGardenEnsureGrass();
    check(did()==kRockHarvest+"|plant grass","standing rock worth more than a patch is harvested first ("+did()+")");
    // Harvested by hand: a crop without growth settles the harvest and stops nothing.
    fresh(); everything(); planted("grass",0); roseDone(); visited(); setp("smm.IR.museumSpend.9761","true"); setp("smm.IR.gardenFertilizer","20270109:1"); smmGardenFakeFertilizer=1;
    smmGardenOpen();
    check(did()=="use fertilizer|harvest grass" && prop("_smm.garden.stopped")=="" && smmGardenOpenDone(),"tall grass harvested by hand: yesterday's fertilizer is still used ("+did()+")");
    // Yesterday's fertilizer only: a day without garden.close leaves none to use.
    fresh(); setp("smm.IR.museumSpend.9761","true"); smmGardenFakeFertilizer=9; setp("smm.IR.gardenFertilizer","20270109:3");
    check(smmGardenFertilizerLeft()==3,"yesterday's drops may be used");
    setp("smm.IR.gardenFertilizer","20270108:3");
    check(smmGardenFertilizerLeft()==0,"an older record is not used again");
    // A rerun after garden.close: tonight's crop goes back.
    fresh(); everything(); planted("grass",0); visited(); setp("_smm.garden.harvested","true"); setp("smm.IR.gardenMushroomSize","20270110:2"); smmGardenTestCloseReady=true;
    smmGardenClose(); smmGardenEnsureGrass(); smmGardenClose();
    check(did()=="plant rock|plant grass|plant rock" && prop("_smm.garden.closed")=="true" && prop("smm.IR.gardenTestNight")=="pending:20270110:2","close, a paid fight, close again: the test night's rock is back ("+did()+")");
    fresh(); own("mushroom,grass"); planted("grass",0); visited(); setp("smm.IR.gardenMushroomSize","20270110:2"); smmGardenTestCloseReady=true;
    smmGardenClose();
    check(did()=="plant mushroom" && prop("smm.IR.gardenTestNight")=="","no rock seeds: spores, and no test night");
    // Overdrunk there is nothing to do, and nothing is marked.
    fresh(); everything(); planted("grass",0); smmGardenTestOverdrunk=true;
    smmGardenOpen();
    check(smmGardenOpenDone() && prop("_smm.garden.openDone")=="","overdrunk: done for now, without the day's mark");
    // Beaten Up, then low HP: two heals.
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestGate=false; smmGardenFakeBeaten=true; smmGardenFakeWalrusCost=10; smmGardenFakeWings=true; smmGardenFakeHeal="bat wings";
    smmGardenOpen();
    check(did().contains_text("heal Tongue of the Walrus|heal bat wings|plant mushroom|mushroom visit"),"Beaten Up and low HP: the Walrus, then a rest ("+did()+")");
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestGate=false; smmGardenFakeWings=true;
    smmGardenOpen();
    check(did().contains_text("heal bat wings") && !did().contains_text("heal bat wings|heal") && smmGardenOpenDone(),"the same heal is not repeated");
    // The maze's age.
    fresh(); own("black_rose"); planted("none",0); smmGardenRun("open");
    check(prop("smm.IR.gardenRosePlanted")=="20270110","planting a rose records its day");
    fresh(); own("rock"); planted("black_rose",0); setp("smm.IR.gardenRosePlanted","20270109");
    SmmGardenState other=smmGardenObserve("open");
    check(smmGardenPlant("rock",other) && prop("smm.IR.gardenRosePlanted")=="","planting another crop clears the rose's day");
    // Very tall grass as the daily crop, worth no more than a fresh patch.
    fresh(); everything(); planted("grass",8); visited(); roseDone(); setp("smm.IR.museumSpend.9761","true");
    SmmGardenState tall=smmGardenObserve("open");
    tall.standing=tall.fresh; tall.rockDone=true; tall.stockDone=true;
    check(tall.dailyCrop=="grass" && smmGardenOpenStep(tall).action=="harvest","very tall grass left to step 5 is harvested, not patched ("+smmGardenOpenStep(tall).action+")");
    // garden.open missed: a held crop is harvested even when a fresh one is worth more.
    fresh(); everything(); own("thanksgarden"); planted("thanksgarden",1); setp("smm.IR.gardenHeld","thanksgarden|absence|20270110");
    SmmGardenState kept=smmGardenObserve("ensure");
    kept.fresh=kept.standing+1;
    check(smmGardenEnsureStep(kept).action=="harvest" && smmGardenEnsureStep(kept).crop=="thanksgarden","a held crop is harvested before it is replaced");
    // Older crops.
    check(smmGardenOlderAge("pumpkin",5)==5 && smmGardenOlderAge("skeleton",5)==5 && smmGardenOlderAge("skeleton",6)==0,"older crops keep their stage; a grown skeleton garden is a fight");
    foreach crop in $strings[pumpkin, peppermint, skeleton, beer, winter] check(smmGardenSeed(crop)!=$item[none] && smmMuseumGardenSeed(smmGardenSeed(crop)),"the "+crop+" seed is known");
}

void swapTests() {
    // Garbo left another garden: smmGardenEnsureGrass puts tall grass back.
    fresh(); everything(); planted("black_rose",0); setp("_smm.garden.harvested","true");
    smmGardenEnsureGrass();
    check(did()=="plant grass","garbo left the rose: tall grass goes back ("+did()+")");
    fresh(); everything(); planted("mushroom",3); setp("_smm.garden.harvested","true");
    smmGardenEnsureGrass();
    check(did()=="plant grass","garbo left spores: tall grass goes back");
    // The cap.
    fresh(); everything(); planted("rock",1); setp("_smm.garden.swaps","10");
    smmGardenOpen();
    check(did()=="" && prop("_smm.garden.stopped").contains_text("cap") && smmGardenOpenDone(),"cap reached: no planting, garden work stops, the day goes on");
    // An unconfirmed swap leaves the day complete.
    fresh(); everything(); planted("rock",1); smmGardenFakeRefuse=true;
    smmGardenOpen();
    check(did()=="plant black_rose" && prop("_smm.garden.stopped").contains_text("not confirmed"),"an unconfirmed swap stops garden work ("+did()+")");
    check(smmGardenOpenDone() && prop("_smm.garden.openDone")=="true","garden.open is done, not failed");
    smmGardenEnsureGrass(); smmGardenTestCloseReady=true; smmGardenClose();
    check(did()=="plant black_rose","nothing more is planted that day");
    // A harvest that is not confirmed.
    fresh(); everything(); planted("rock",3); smmGardenFakeHarvestFails=true;
    smmGardenEnsureGrass();
    check(prop("_smm.garden.stopped").contains_text("garbo's own harvest") && !did().contains_text("plant"),"an unconfirmed harvest is left for garbo");
}

void grassTests() {
    // A rock set worth less than one fertilizer, with question 5 approved, refused and stopped.
    fresh(); everything(); planted("rock",1); setp("smm.IR.museumSpend.9761","true");
    check(smmGardenObserve("open").dailyCrop=="grass","question 5 approved: a patch at a fertilizer's price beats the rock set");
    fresh(); everything(); planted("rock",1);
    check(smmGardenObserve("open").dailyCrop=="rock","question 5 refused: berries (set at 100) lose to rock");
    setp("smm.IR.museumSpend.9761","true"); setp("smm.IR.gardenGrassStop","true");
    check(smmGardenObserve("open").dailyCrop=="rock" && smmGardenFertilizerLeft()==0,"question 5 stopped: rock again, no fertilizer used");
    fresh(); everything(); remove smmGardenTestProps["smm.IR.gardenPatchValue"];
    check(smmGardenPatchValue()==3900.0,"a patch counts 3,900 without question 5");
    check(smmGardenDailyCrop(300,100,200,true,true,true)=="rock" && smmGardenDailyCrop(300,400,200,true,true,true)=="grass"
        && smmGardenDailyCrop(300,100,900,true,true,true)=="thanksgarden" && smmGardenDailyCrop(300,900,0,true,false,false)=="rock","the daily crop: the owned crop worth most, rock on ties");
    // Tall grass the daily crop, with yesterday's fertilizer.
    fresh(); everything(); planted("grass",1); visited(); setp("smm.IR.museumSpend.9761","true");
    setp("smm.IR.gardenFertilizer","20270109:2"); smmGardenFakeFertilizer=5;
    smmGardenOpen();
    check(did()=="plant black_rose|census|plant grass|harvest grass|use fertilizer|harvest grass|use fertilizer|harvest grass","grass: a fresh patch, then one per fertilizer ("+did()+")");
    check(prop("_smm.garden.fertilizerUsed")=="2" && smmGardenFakeFertilizer==3,"only yesterday's drops are used");
    check(prop("smm.IR.gardenFertilizerPatches")=="2:0" && prop("smm.IR.gardenGrassStop")=="","and both patches count toward the stake");
    // Question 5's stake (#599): 400 patches without a Mu stop the use.
    void grassDay(string spent) {
        fresh(); everything(); planted("grass",1); visited(); setp("smm.IR.museumSpend.9761","true");
        setp("smm.IR.gardenFertilizer","20270109:3"); smmGardenFakeFertilizer=5; setp("smm.IR.gardenFertilizerPatches",spent);
    }
    grassDay("398:0"); smmGardenOpen();
    check(prop("smm.IR.gardenFertilizerPatches")=="400:0" && prop("smm.IR.gardenGrassStop")=="true" && smmGardenFakeFertilizer==3,"the 400th patch without a Mu stops the use, the third drop unused");
    check(smmGardenStakeText().contains_text("400 of the 400 staked, 0 Mu; the use is stopped"),"and the status says so: "+smmGardenStakeText());
    grassDay("400:0"); smmGardenOpen();
    check(smmGardenFakeFertilizer==5 && prop("smm.IR.gardenGrassStop")=="true","a spent stake uses none");
    grassDay("400:0"); setp("smm.IR.gardenPatchStake","500"); smmGardenOpen();
    check(smmGardenFakeFertilizer==2 && prop("smm.IR.gardenGrassStop")=="","a higher stake goes on");
    grassDay("399:0"); smmGardenFakeMu=1; smmGardenOpen(); smmGardenFakeMu=0;
    check(prop("smm.IR.gardenFertilizerPatches")=="402:3" && prop("smm.IR.gardenGrassStop")=="","a Mu within the stake keeps the use going");
    // Standing grass: one patch is left for step 5, after the rose; two and three are harvested first.
    foreach age in $ints[1, 2, 3] {
        fresh(); everything(); planted("grass",age); visited(); setp("smm.IR.museumSpend.9761","true");
        smmGardenOpen();
        string first=""; for n from 1 to age first+="harvest grass|";
        if (age==1) check(did()=="plant black_rose|census|plant grass|harvest grass","one standing patch: taken in step 5 ("+did()+")");
        else check(did()==first+"plant black_rose|census|plant grass","standing grass, "+age+" patches: harvested first ("+did()+")");
        // garden.open missed: smmGardenEnsureGrass harvests what stands.
        fresh(); everything(); planted("grass",age); setp("smm.IR.museumSpend.9761","true");
        smmGardenEnsureGrass();
        check(did()==substring(first,0,length(first)-1),"garden.open missed, "+age+" patches: harvested before the paid fights ("+did()+")");
    }
}

void heldTests() {
    fresh(); everything(); planted("rock",3); visited(); setp("smm.IR.gardenHeld","rock|absence|20270110");
    smmGardenOpen();
    check(did().starts_with(kRockHarvest+"|plant black_rose|census|plant grass") && prop("smm.IR.gardenHeld")=="","a held rock is harvested first and released ("+did()+")");
    fresh(); everything(); planted("grass",7); visited(); setp("smm.IR.gardenHeld","grass|absence|20270110");
    smmGardenOpen();
    check(did().starts_with("harvest grass|harvest grass|harvest grass|harvest grass|harvest grass|harvest grass|harvest grass|plant black_rose"),"held tall grass, seven patches: each patch taken ("+did()+")");
    fresh(); everything(); planted("grass",8); visited(); setp("smm.IR.gardenHeld","grass|absence|20270110");
    smmGardenOpen();
    check(did().starts_with("harvest grass|plant black_rose"),"held very tall grass: one harvest ("+did()+")");
    fresh(); everything(); planted("black_rose",1); visited(); setp("smm.IR.gardenHeld","black_rose|absence|20270110");
    smmGardenOpen();
    check(did()=="census|plant rock|"+kRockHarvest+"|plant grass" && prop("smm.IR.gardenHeld")=="","a held rose: its census, no second rose ("+did()+")");
    fresh(); everything(); planted("black_rose",1); visited();
    smmGardenOpen();
    check(did()=="census|plant rock|"+kRockHarvest+"|plant grass" && prop("_smm.garden.swaps")=="2","a leftover rose: census without planting ("+did()+")");
    fresh(); everything(); planted("grass",0); visited(); setp("smm.IR.gardenHeld","rock|absence|20270110");
    smmGardenOpen();
    check(prop("smm.IR.gardenHeld")=="" && did().starts_with("plant black_rose"),"a held crop no longer planted is released");
    // garden.open missed, with rock planted and with a held Thanksgarden.
    fresh(); everything(); planted("rock",1);
    smmGardenEnsureGrass();
    check(did()==kRockHarvest+"|plant grass","garden.open missed with rock: harvest, then tall grass ("+did()+")");
    fresh(); everything(); own("thanksgarden"); planted("thanksgarden",3); setp("smm.IR.gardenHeld","thanksgarden|absence|20270110");
    smmGardenEnsureGrass();
    check(did()=="harvest thanksgarden|plant grass" && prop("smm.IR.gardenHeld")=="" && noted("Display Case"),"garden.open missed with a held Thanksgarden ("+did()+")");
    // A held rose is left alone before garbo.
    fresh(); everything(); planted("black_rose",1); setp("smm.IR.gardenHeld","black_rose|absence|20270110");
    smmGardenEnsureGrass();
    check(did()=="","a held rose is not replaced before garbo");
}

void mushroomRuleTests() {
    // Breakdowns off (until F7 is answered): colossal, and every open gap on the way.
    SmmIRMushroomPlan p=plan(false,0);
    check(acts(p)=="3:f 4:f 5:f 6:f 10:f 11:p","breakdowns off, no gap: grow to colossal ("+acts(p)+")");
    p.missing[4]=1;
    check(acts(p)=="3:f 4:p 5:f 6:f 10:f 11:p","breakdowns off, a giant gap: pick at 4 ("+acts(p)+")");
    p=plan(false,0); p.missing[2]=1; p.missing[3]=1;
    check(act(p,3)=="pick" && act(p,2)=="pick","plump and bulky open, level 3: pick");
    p=plan(false,0); p.missing[1]=3; p.missing[3]=1;
    check(smmIRMushroomTarget(p)==1 && act(p,1)=="pick","the gap with the fewest visits comes first (3 x 1 = 3 = 1 x 3: the smaller)");
    p=plan(false,0); p.anyLevel=true;
    check(act(p,3)=="pick","an ascension or the last day before an absence: pick at any level");
    check(act(plan(false,0),0)=="fertilize","an unreadable level only fertilizes");
    // Breakdowns on.
    p=plan(true,0);
    check(acts(p)=="3:f 4:f 5:f 6:f 10:f 11:p","breakdowns on, no colossal held: grow one ("+acts(p)+")");
    p.colossals=1;
    check(acts(p)=="3:f 4:f 5:p 6:f 10:f 11:p","breakdowns on, a colossal held, slabs short: immense picks ("+acts(p)+")");
    p.slabsCovered=true;
    check(acts(p)=="3:f 4:f 5:f 6:f 10:f 11:p","slabs covered, the only colossal listed in our shop: grow a spare ("+acts(p)+")");
    p.colossals=2;
    check(acts(p)=="3:f 4:f 5:p 6:f 10:f 11:p","a colossal and a spare: immense picks while slabs sell ("+acts(p)+")");
    p.slabsSell=false;
    check(acts(p)=="3:f 4:f 5:f 6:f 10:f 11:p","a colossal and a spare, slabs no longer sell: colossal ("+acts(p)+")");
    p=plan(true,0); p.missing[2]=1; p.missing[4]=1;
    check(smmIRMushroomTarget(p)==2 && acts(p)=="3:f 4:f 5:p 6:f 10:f 11:p","breakdowns on, slabs short: grow to immense, break down to the plump gap ("+acts(p)+")");
    p.slabsCovered=true;
    check(smmIRMushroomTarget(p)==2 && act(p,2)=="pick" && act(p,3)=="pick","slabs covered: pick at the gap, or above it (F3 breaks down)");
    // The rule reads no horizon: it is the same before any route pass.
    smmIRGardenHorizon=0; p=plan(false,0);
    check(act(p,10)=="fertilize" && act(p,11)=="pick","the rule is the same with no horizon set (before any route pass)");
    // The slab count.
    check(!smmIRSlabsCovered(8,0,false,0,false,0,5) && smmIRSlabsCovered(9,0,false,0,false,0,5),"slabs: just below and at the number wanted (four for the tattoo, five for the top ten)");
    check(!smmIRSlabsCovered(1,0,true,4,false,0,5),"tattoo claimed, four pieces folded, one slab held: not covered");
    check(!smmIRSlabsCovered(3,0,false,0,true,2,5),"tattoo unclaimed, top ten given up, some displayed, fewer than four loose: not covered");
    check(smmIRSlabsCovered(1,2,false,0,true,0,5) && smmIRSlabsCovered(0,0,true,0,true,0,5),"each held immense counts two slabs; nothing wanted is covered");
    check(smmIRSlabsCovered(2,0,true,0,false,3,5),"displayed slabs count against the top ten");
    // The page decides.
    check(smmIRMushroomPageLevel("You walk around inside the mushroom")==11 && smmIRMushroomPageLevel("an immense mushroom")==5 && smmIRMushroomPageLevel("<img src=mushgrow4.gif>")==4
        && smmIRMushroomPageLevel("a bulky mushroom")==3 && smmIRMushroomPageLevel("a plump mushroom")==2 && smmIRMushroomPageLevel("a decent-sized mushroom")==1 && smmIRMushroomPageLevel("nothing")==0,"the page's level");
    check(smmIRMushroomLevel(1,4)==1 && smmIRMushroomCorrectedPreference(1,4)==1,"preference 4 with a page at level 1: level 1, the preference corrected");
    check(smmIRMushroomLevel(5,11)==10 && smmIRMushroomCorrectedPreference(5,11)==10,"preference 11 with an immense page: level 10");
    check(smmIRMushroomLevel(5,7)==7 && smmIRMushroomLevel(0,11)==10 && smmIRMushroomLevel(11,3)==11,"inside the immense band the preference places the level; an unreadable page never says colossal");
    check(smmIRMushroomVisits(3)==3 && smmIRMushroomVisits(7)==5 && smmIRMushroomVisits(11)==11,"visits per size");
    // Through the executor.
    fresh(); planted("mushroom",1); setp("mushroomGardenCropLevel","4"); smmGardenFakePage=1;
    check(smmGardenMushroomVisit() && smmIRMushroomLast.corrected==1 && smmIRMushroomLast.action=="fertilize" && prop("mushroomGardenCropLevel")=="2","preference 4, page 1: fertilize from level 1");
    check(prop("smm.IR.gardenMushroomSize")=="20270110:2" && prop("_smm.garden.mushroom")=="fertilize:1:4:2","the size after the visit is recorded");
    fresh(); planted("mushroom",10); setp("mushroomGardenCropLevel","11"); smmGardenFakePage=5;
    check(smmGardenMushroomVisit() && smmIRMushroomLast.action=="fertilize" && prop("mushroomGardenCropLevel")=="11","preference 11, immense page: fertilize, no pick");
    fresh(); planted("mushroom",4); setp("mushroomGardenCropLevel","4"); smmGardenFakePage=4; smmGardenTestMushroom.missing[4]=1;
    check(smmGardenMushroomVisit() && smmIRMushroomLast.action=="pick" && prop("mushroomGardenCropLevel")=="1" && prop("smm.IR.gardenMushroomSize")=="20270110:1","a pick at a gap starts over at level 1");
    // The tearaway pants.
    check(smmIRTearawayFight($monster[piranha plant],true,0) && smmIRTearawayFight($monster[rose golem],true,0),"tearaway pants owned and worn: torn away against the plants");
    check(!smmIRTearawayFight($monster[piranha plant],false,0),"tearaway pants not owned: the plain fight");
    check(!smmIRTearawayFight($monster[piranha plant],true,1) && !smmIRTearawayFight($monster[fluffy bunny],true,0),"only until today's adventure has come, only against plants");
}

// ---- the mushroom stock (#595)
item kFree = $item[free-range mushroom]; item kPlump = $item[plump free-range mushroom]; item kBulky = $item[bulky free-range mushroom];
item kGiant = $item[giant free-range mushroom]; item kImmense = $item[immense free-range mushroom]; item kColossal = $item[colossal free-range mushroom];
item kSlab = $item[mushroom slab]; item kHouse = $item[house-sized mushroom]; item kFilet = $item[mushroom filet];

void goal(item it, int tenth, int first, int display) {
    SmmMuseumGoal g; g.known=true; g.tenth=tenth; g.first_minimum=first; g.first=first+10; g.keep=g.first;
    smmGardenTestGoals[it]=g; smmGardenFakeCase[it]=display;
}
void approve() {
    setp("smm.IR.mushroomBreakdown","true");
    foreach id in $ints[10484, 10485, 10486, 10487, 10488] setp("smm.IR.museumSpend."+id,"true");
}
void slabsSettled() { setp("smm.IR.gardenMasquerade","claimed"); goal(kSlab,5,20,5); }
// Every top ten held, bulky's first place too; slabs short (tattoo open, none displayed).
void stockDay() {
    fresh(); everything(); planted("rock",1); roseDone(); smmGardenTestStock=true;
    goal(kFree,33,1207,33); goal(kPlump,6,323,6); goal(kBulky,5,17,17); goal(kGiant,4,42,4);
    goal(kImmense,3,129,3); goal(kColossal,3,200,3); goal(kSlab,5,20,0); goal(kHouse,4,30,4);
    setp("smm.IR.gardenMushroomGap","11");
}
void stockOnly() { smmGardenDo(smmGardenStep("stock","",""),smmGardenObserve("open")); }
int left(item it) { return smmGardenFakeLoose[it]; }

void stockTests() {
    // The table: one use of each size.
    check(smmIRMushroomYield(11)[kHouse]==1 && smmIRMushroomYield(11)[kImmense]==1 && smmIRMushroomYield(5)[kSlab]==1 && smmIRMushroomYield(5)[kGiant]==1
        && smmIRMushroomYield(4)[kSlab]==1 && smmIRMushroomYield(4)[kBulky]==1 && smmIRMushroomYield(3)[kFilet]==3 && smmIRMushroomYield(3)[kPlump]==1
        && smmIRMushroomYield(1)[kFilet]==3 && count(smmIRMushroomYield(6))==0,"R7's breakdown table");
    // Where a breakdown stops.
    SmmIRMushroomPlan p=plan(true,5); p.missing[4]=1; p.missing[3]=1;
    check(smmIRMushroomStop(p,5,true)==3,"giant and bulky open, slabs wanted: an immense stops at bulky");
    p.slabsCovered=true;
    check(smmIRMushroomStop(p,5,true)==4,"giant and bulky open, slabs covered: it stops at giant");
    p=plan(true,5); p.bulkyFirst=2;
    check(smmIRMushroomStop(p,5,true)==3 && smmIRMushroomStop(p,5,false)==3,"no gap: bulky while bulky's #1 is open");
    p.slabsCovered=true;
    check(smmIRMushroomStop(p,5,true)==3,"the same with the slabs covered");
    p.bulkyFirst=0; p.slabsLoose=true;
    check(smmIRMushroomStop(p,5,true)==5 && smmIRMushroomStop(p,5,false)==0,"nothing open: a held immense is kept, a surplus pick goes all the way while slabs sell");
    p.slabsSell=false;
    check(smmIRMushroomStop(p,5,false)==5,"slabs covered and unsold: the pick is kept");
    p=plan(true,4); p.missing[2]=1;
    check(smmIRMushroomStop(p,4,false)==2 && smmIRMushroomStop(p,2,false)==2 && smmIRMushroomStop(p,1,false)==1,"a giant picked above a plump gap goes down to plump, a plump stays");
    // Colossals and slabs.
    check(smmIRColossalsToBreak(1,0,0,false)==0 && smmIRColossalsToBreak(1,1,0,false)==1 && smmIRColossalsToBreak(1,1,0,true)==0 && smmIRColossalsToBreak(2,1,0,true)==1,"one colossal for sale, a spare once the slabs are covered, shop copies counted");
    check(smmIRColossalsToBreak(2,0,2,false)==0 && smmIRColossalsToBreak(0,5,0,false)==0,"copies the case needs, or in the shop, are never broken down");
    check(smmIRSlabsForCase(8,4,false,0,5)==0 && smmIRSlabsForCase(9,4,false,0,5)==5 && smmIRSlabsForCase(5,0,false,0,5)==5 && smmIRSlabsForCase(9,4,true,0,5)==0,"slabs: four for the tattoo first, then the whole top ten, unless given up");
    // The colossal's listing.
    SmmIRColossalListing l=smmIRColossalListing(1,0,0,0,1000000,2,1050000,181000);
    check(l.list==1 && l.price==1000000 && l.why=="","two sales in 14 days: a colossal is listed at the recent sale price ("+l.price+", "+l.why+")");
    check(smmIRColossalListing(1,0,0,0,1000000,2,900000,181000).price==900000 && smmIRColossalListing(1,0,0,0,1000000,2,2000000,181000).price==1800000,"never above a lower mall price, never more than 10% under the market");
    check(smmIRColossalListing(1,0,0,0,1000000,1,1000000,181000).list==1,"one recorded sale is enough");
    check(smmIRColossalListing(1,0,0,0,1000000,0,1000000,181000).list==0 && smmIRColossalListing(1,0,0,0,0,2,1000000,181000).list==0 && smmIRColossalListing(1,0,0,0,1000000,2,0,181000).list==0
        && smmIRColossalListing(1,0,0,0,150000,2,150000,181000).list==0,"no sale, no price or a price under the breakdown's worth: nothing listed");
    l=smmIRColossalListing(1,1,1500000,1500000,1000000,2,1000000,181000);
    check(l.list==0 && l.reprice && l.price==1000000,"one is listed already: no second, our own ask follows the price down");
    check(!smmIRColossalListing(1,1,1500000,1400000,1000000,2,1000000,181000).reprice && !smmIRColossalListing(1,1,900000,900000,1000000,2,1000000,181000).reprice,"a price set by hand stays, and none is raised");
    // Rankings before each new gap.
    check(smmIRMushroomRefreshDue("",11,0) && smmIRMushroomRefreshDue("4",11,0) && smmIRMushroomRefreshDue("11",11,7) && smmIRMushroomRefreshDue("11",11,-1) && !smmIRMushroomRefreshDue("11",11,6),"rankings are renewed for a new gap, weekly, and when never looked up");

    // Before question 3 is approved nothing is broken down, whatever is held.
    foreach how in $strings[neither, switch only, approval only, one size missing] {
        stockDay(); goal(kGiant,4,42,3); smmGardenFakeLoose[kImmense]=2; smmGardenFakeLoose[kColossal]=3; visited();
        if (how!="neither") approve();
        if (how=="switch only") foreach id in $ints[10484, 10485, 10486, 10487, 10488] setp("smm.IR.museumSpend."+id,"");
        if (how=="approval only") setp("smm.IR.mushroomBreakdown","");
        if (how=="one size missing") setp("smm.IR.museumSpend.10486","");
        smmGardenOpen();
        check(!did().contains_text("break ") && left(kImmense)==2 && left(kColossal)==3 && !smmGardenMushroomPlan().breakdowns,"nothing is broken down before question 3 is approved: "+how+" ("+did()+")");
        if (how=="one size missing") check(noted("museumSpend.10486"),"the note names the missing approval");
    }
    // Held immense mushrooms fill gaps before the visit, and the case gets the copy.
    stockDay(); approve(); goal(kGiant,4,42,3); goal(kBulky,5,17,4); smmGardenFakeLoose[kImmense]=1; visited();
    smmGardenOpen();
    check(did().contains_text("break immense free-range mushroom|break giant free-range mushroom|deposit 1 bulky free-range mushroom") && left(kSlab)==2 && !did().contains_text("break bulky"),"slabs wanted: the held immense stops at bulky, which is deposited ("+did()+")");
    stockDay(); approve(); slabsSettled(); goal(kGiant,4,42,3); goal(kBulky,5,17,4); smmGardenFakeLoose[kImmense]=1; visited();
    smmGardenOpen();
    check(did().contains_text("break immense free-range mushroom|deposit 1 giant free-range mushroom") && left(kSlab)==1 && !did().contains_text("break giant"),"slabs covered: it stops at giant ("+did()+")");
    stockDay(); approve(); slabsSettled(); goal(kBulky,5,17,10); smmGardenFakeLoose[kImmense]=9; visited();
    smmGardenOpen();
    check(left(kImmense)==2 && left(kBulky)==7 && left(kPlump)==0,"no gap: held ones stop at bulky, only until bulky's #1 is covered ("+left(kImmense)+", "+left(kBulky)+")");
    stockDay(); approve(); goal(kImmense,3,129,1); goal(kGiant,4,42,3); smmGardenFakeLoose[kImmense]=2; visited();
    smmGardenOpen();
    check(left(kImmense)==2 && !did().contains_text("break "),"copies immense's own top ten needs are never used");
    stockDay(); approve(); remove smmGardenTestGoals[kImmense]; goal(kGiant,4,42,3); smmGardenFakeLoose[kImmense]=2; visited();
    smmGardenOpen();
    check(left(kImmense)==2,"an unknown ranking keeps them all");
    // A backlog of held ones is broken down until the loose slabs are enough.
    int [int] backlog={6:0, 2:7};
    foreach held, loose in backlog {
        stockDay(); approve(); smmGardenFakeLoose[kImmense]=held; smmGardenFakeLoose[kSlab]=loose; visited();
        smmGardenOpen();
        check(left(kSlab)==(held==6 ? 10 : 9) && left(kImmense)==1,"no gap, "+held+" immense and "+loose+" slabs held: broken down until nine are loose ("+left(kSlab)+", "+left(kImmense)+")");
    }
    // Copies the immense's own top ten needs are no slab supply.
    stockDay(); approve(); slabsSettled(); goal(kSlab,5,20,0); goal(kImmense,3,129,0); smmGardenFakeLoose[kImmense]=3;
    check(!smmGardenMushroomPlan().slabsCovered,"reserved immense mushrooms do not cover the slabs");
    goal(kImmense,3,129,3);
    check(smmGardenMushroomPlan().slabsCovered && !smmGardenMushroomPlan().slabsLoose,"free ones do");
    // Our shop is read before a colossal is broken down.
    stockDay(); approve(); smmGardenFakeLoose[kColossal]=1; smmGardenFakeShop[kColossal]=1; visited(); smmGardenFakeShopFails=true;
    smmGardenOpen();
    check(left(kColossal)==1 && noted("could not be read"),"an unread shop: the only loose colossal is never broken down");
    stockDay(); approve(); smmGardenFakeLoose[kColossal]=1; smmGardenFakeShop[kColossal]=1; visited();
    smmGardenOpen();
    check(left(kColossal)==0 && smmGardenFakeShop[kColossal]==1,"a shop read again: the listed one counts, the loose one is broken down");
    stockDay(); setp("smm.IR.museumSell.10488","true"); setp("smm.IR.gardenColossalAsk","1500000"); smmGardenFakeShop[kColossal]=1; smmGardenFakeShopPrice=1500000;
    smmGardenFakeAverage=1000000; smmGardenFakeSales=2; smmGardenFakeMall=1000000; stockOnly();
    check(did()=="reprice colossal at 1000000","none loose, one listed: our ask still follows the price ("+did()+")");
    // Today's pick goes to the size chosen before it was picked.
    stockDay(); approve(); goal(kPlump,6,323,5); smmGardenFakePage=5; setp("mushroomGardenCropLevel","5"); setp("smm.IR.gardenMushroomGap","2");
    smmGardenOpen();
    check(did().contains_text("mushroom visit|break immense free-range mushroom|break giant free-range mushroom|break bulky free-range mushroom|deposit 1 plump free-range mushroom|plant grass"),"slabs short: today's immense goes down to the plump gap, right after the pick ("+did()+")");
    stockDay(); approve(); slabsSettled(); goal(kGiant,4,42,3); smmGardenFakePage=4; setp("mushroomGardenCropLevel","4"); setp("smm.IR.gardenMushroomGap","4");
    smmGardenOpen();
    check(!did().contains_text("break ") && did().contains_text("deposit 1 giant free-range mushroom"),"a giant picked for its own gap stays whole ("+did()+")");
    stockDay(); approve(); goal(kPlump,6,323,6); smmGardenFakeShop[kColossal]=1; smmGardenFakePage=5; setp("mushroomGardenCropLevel","5"); setp("smm.IR.gardenMushroomGap","5");
    smmGardenOpen();
    check(did().contains_text("break plump free-range mushroom") && left(kFree)==1 && !did().contains_text("break free-range"),"nothing open: all the way down, but free-range needs its own approval ("+did()+")");
    // A colossal pick: the first is kept for sale, the next is broken down.
    stockDay(); approve(); smmGardenFakePage=11; setp("mushroomGardenCropLevel","11");
    smmGardenOpen();
    check(left(kColossal)==1 && !did().contains_text("break "),"the only colossal is kept for sale ("+did()+")");
    stockDay(); approve(); goal(kBulky,5,17,10); smmGardenFakeShop[kColossal]=1; smmGardenFakePage=11; setp("mushroomGardenCropLevel","11"); setp("smm.IR.gardenMushroomGap","5");
    smmGardenOpen();
    check(did().contains_text("mushroom visit|break colossal free-range mushroom|break immense free-range mushroom|break giant free-range mushroom") && left(kHouse)==1 && left(kColossal)==0 && left(kBulky)==1,"one listed, slabs short: the next colossal is broken down, and its immense to bulky ("+did()+")");
    // An unexpected result stops the worker for good; no result, for the day.
    stockDay(); approve(); goal(kGiant,4,42,2); smmGardenFakeLoose[kImmense]=3; visited(); smmGardenFakeBreak="odd";
    smmGardenOpen();
    check(left(kImmense)==2 && prop("smm.IR.mushroomBreakdown")=="false" && noted("something unexpected") && smmGardenOpenDone(),"an unexpected result stops the worker and switches it off ("+did()+")");
    stockDay(); approve(); goal(kGiant,4,42,2); smmGardenFakeLoose[kImmense]=3; visited(); smmGardenFakeBreak="nothing";
    smmGardenOpen();
    string once=did(); stockOnly();
    check(left(kImmense)==3 && prop("smm.IR.mushroomBreakdown")=="true" && did()==once && noted("changed nothing"),"a use that changes nothing stops breakdowns for the day only ("+did()+")");
    // Deposits: stored copies that reach a place, never part of one; slabs in order.
    stockDay(); goal(kPlump,6,323,2); smmGardenFakeLoose[kPlump]=3; goal(kGiant,4,42,1); smmGardenFakeLoose[kGiant]=5; visited();
    smmGardenOpen();
    check(did().contains_text("deposit 3 giant") && !did().contains_text("deposit 3 plump") && left(kGiant)==2 && left(kPlump)==3,"stock that reaches a top ten goes in, exactly ("+did()+")");
    stockDay(); smmGardenFakeLoose[kSlab]=8; visited(); setp("smm.IR.gardenSlabTopTen","true"); smmGardenOpen();
    check(!did().contains_text("deposit"),"eight slabs: the tattoo's four leave too few for the top ten");
    stockDay(); smmGardenFakeLoose[kSlab]=9; visited(); smmGardenOpen();
    check(!did().contains_text("deposit"),"nine slabs before F7 question 1 is answered: none is deposited");
    stockDay(); smmGardenFakeLoose[kSlab]=9; visited(); setp("smm.IR.gardenSlabTopTen","true"); smmGardenOpen();
    check(did().contains_text("deposit 5 mushroom slab") && left(kSlab)==4,"nine slabs: five for the case, four stay for the tattoo");
    // The listing waits for F7's answer.
    stockDay(); smmGardenFakeLoose[kColossal]=2; smmGardenFakeAverage=1000000; smmGardenFakeSales=2; smmGardenFakeMall=1000000; visited();
    smmGardenOpen();
    check(!did().contains_text("colossal at"),"no colossal is listed before F7 is answered");
    clear(smmGardenFakeLog); setp("smm.IR.museumSell.10488","true"); stockOnly(); stockOnly();
    check(did()=="list colossal at 1000000" && smmGardenFakeShop[kColossal]==1 && left(kColossal)==1 && prop("smm.IR.gardenColossalAsk")=="1000000","then one is listed, once ("+did()+")");
    stockDay(); goal(kColossal,3,200,2); smmGardenFakeLoose[kColossal]=1; smmGardenFakeAverage=1000000; smmGardenFakeSales=2; smmGardenFakeMall=1000000; setp("smm.IR.museumSell.10488","true"); stockOnly();
    check(did()=="","the copy the top ten needs is not listed");
    // Rankings: once for a new gap, not again the same day, and again after a failure.
    stockDay(); setp("smm.IR.gardenMushroomGap","4");
    smmGardenOpen();
    check(did().contains_text("plant mushroom|refresh rankings|mushroom visit") && prop("smm.IR.gardenMushroomGap")=="11","a new gap renews the rankings first ("+did()+")");
    stockDay(); smmGardenOpen();
    check(!did().contains_text("refresh"),"the same gap does not");
    stockDay(); setp("smm.IR.gardenMushroomGap","4"); smmGardenFakeFetchFails=true; smmGardenOpen();
    check(prop("smm.IR.gardenMushroomGap")=="4" && did().contains_text("mushroom visit") && noted("could not be renewed"),"a failed lookup is a note, and tomorrow asks again");
    stockDay(); approve(); smmGardenFakeShop[kColossal]=1; smmGardenOpen();
    check(did().contains_text("refresh rankings") && prop("smm.IR.gardenMushroomGap")=="5","the only colossal is in our shop: the crop changes from colossal to immense, a new gap ("+prop("smm.IR.gardenMushroomGap")+")");
    stockDay(); approve(); smmGardenFakeShop[kColossal]=1; setp("smm.IR.gardenMushroomGap","5"); smmGardenOpen();
    check(!did().contains_text("refresh") && prop("smm.IR.gardenMushroomGap")=="5","and it is no new gap the next day");
    // A late retry of the visit runs the stock step again.
    stockDay(); approve(); goal(kPlump,6,323,5); smmGardenFakePage=5; setp("mushroomGardenCropLevel","5"); setp("smm.IR.gardenMushroomGap","2"); smmGardenTestGate=false;
    smmGardenOpen();
    check(prop("_smm.garden.stockDone")=="true" && !did().contains_text("mushroom visit"),"a failed gate still handles the stock");
    smmGardenTestGate=true; smmGardenRetryMushroom();
    check(did().contains_text("mushroom visit|break immense") && did().contains_text("deposit 1 plump"),"the retried visit's pick is broken down too ("+did()+")");
    // The approval reaches the shared Museum guard, and no Meat is spent.
    string src=file_to_buffer("scripts/smmGarden.ash").to_string();
    check(src.contains_text("museumSafeUse(1,it)") && src.contains_text("smmSpendCloseCase(it,false)") && !create_matcher("\\bbuy\\s*\\(",src).find(),"breakdowns use the Museum guard, deposits the shared helper, nothing is bought");
}

void nightTests() {
    check(smmGardenTestNightTonight("",true,2) && smmGardenTestNightTonight("",true,3),"the test night runs at level 2 or 3 after the visit");
    check(!smmGardenTestNightTonight("",true,4) && !smmGardenTestNightTonight("",false,2) && !smmGardenTestNightTonight("passed",true,2),"not at other levels, without a visit, or twice");
    check(smmGardenTestNightResult("pending:20270109:3","20270110",3)=="passed" && smmGardenTestNightResult("pending:20270109:3","20270110",4)=="passed","the same size or larger next morning: passed");
    check(smmGardenTestNightResult("pending:20270109:3","20270110",2)=="failed","smaller: failed");
    check(smmGardenTestNightResult("pending:20270110:3","20270110",1)=="pending:20270110:3" && smmGardenTestNightResult("pending:20270109:3","20270110",0)=="pending:20270109:3","judged only the next morning, on a readable page");
    check(smmGardenNightCrop("","",false,"rock")=="mushroom" && smmGardenNightCrop("","failed",false,"rock")=="mushroom","spores until the test night passes, and for good if it fails");
    check(smmGardenNightCrop("","",true,"rock")=="rock" && smmGardenNightCrop("","passed",false,"rock")=="rock" && smmGardenNightCrop("thanksgarden","passed",false,"rock")=="thanksgarden","rock on the test night and after it passes; an absence crop first");
    check(smmGardenAbsenceCrop(0)=="" && smmGardenAbsenceCrop(2)=="rock" && smmGardenAbsenceCrop(3)=="thanksgarden" && smmGardenAbsenceCrop(5)=="thanksgarden" && smmGardenAbsenceCrop(6)=="grass","absence crops by missed days");
    // Close: the test night not yet passed plants spores.
    fresh(); everything(); planted("grass",0); visited(); setp("smm.IR.gardenMushroomSize","20270110:4"); setp("_pokeGrowFertilizerDrops","3");
    smmGardenTestCloseReady=true; smmGardenClose();
    check(did()=="plant mushroom" && prop("_smm.garden.closed")=="true" && prop("smm.IR.gardenFertilizer")=="20270110:3","close: spores for the night, today's fertilizer drops kept for tomorrow ("+did()+")");
    smmGardenClose();
    check(did()=="plant mushroom","close runs once");
    // The test night itself.
    fresh(); everything(); planted("grass",0); visited(); setp("smm.IR.gardenMushroomSize","20270110:2");
    smmGardenTestCloseReady=true; smmGardenClose();
    check(did()=="plant rock" && prop("smm.IR.gardenTestNight")=="pending:20270110:2","the test night: rock, compared with tonight's size ("+prop("smm.IR.gardenTestNight")+")");
    // Next morning, judged on the page before the choice.
    fresh(); planted("mushroom",2); setp("smm.IR.gardenTestNight","pending:20270109:2"); smmGardenFakePage=2;
    smmGardenMushroomVisit();
    check(prop("smm.IR.gardenTestNight")=="passed" && noted("rock stays overnight"),"the size held: passed");
    fresh(); planted("mushroom",1); setp("smm.IR.gardenTestNight","pending:20270109:2"); smmGardenFakePage=1;
    smmGardenMushroomVisit();
    check(prop("smm.IR.gardenTestNight")=="failed","the size dropped: failed");
    fresh(); everything(); planted("grass",0); visited(); setp("smm.IR.gardenTestNight","passed");
    smmGardenTestCloseReady=true; smmGardenClose();
    check(did()=="plant rock","after a passed test night the daily crop stays overnight");
    // A declared absence.
    fresh(); everything(); planted("grass",0); setp("smm.IR.gardenAbsence","20270113");
    smmGardenTestCloseReady=true; smmGardenClose();
    check(did()=="plant rock" && prop("smm.IR.gardenHeld")=="rock|absence|20270113","a two-day absence: rock, held until the return");
    fresh(); everything(); planted("grass",0); setp("smm.IR.gardenAbsence","20270115");
    smmGardenTestCloseReady=true; smmGardenClose();
    check(did()=="plant rock" && noted("Thanksgarden packet is not on hand"),"a four-day absence without the Thanksgarden packet: rock, and a note");
    fresh(); everything(); own("thanksgarden"); planted("grass",0); setp("smm.IR.gardenAbsence","20270115");
    smmGardenTestCloseReady=true; smmGardenClose();
    check(did()=="plant thanksgarden","a four-day absence: the Thanksgarden");
    fresh(); everything(); planted("rock",0); setp("smm.IR.gardenAbsence","20270120");
    smmGardenTestCloseReady=true; smmGardenClose();
    check(did()=="plant grass","a nine-day absence: tall grass");
    // Close waits for the fighting to end.
    fresh(); everything(); planted("grass",0);
    smmGardenClose();
    check(did()=="" && prop("_smm.garden.closed")=="","close before the fighting is over plants nothing");
    check(smmDTGardenCloseReadyFrom(false,3600,false)!="","garbo unfinished: garden.close waits");
    check(smmDTGardenCloseReadyFrom(true,3600,false)=="","goodnight done: garden.close runs");
    check(smmDTGardenCloseReadyFrom(false,0,false)=="" && smmDTGardenCloseReadyFrom(false,-60,false)=="","past last call or the rollover cutoff: garden.close runs");
    check(smmDTGardenCloseReadyFrom(false,3600,true)=="","after an exhausted critical task: garden.close runs in teardown");
    check(kSmmDTeardownTaskIds contains "garden.close" && smmDCapacityLockAllowsTask("garden.close") && !smmDCapacityLockAllowsTask("garden.open"),"garden.close runs under the capacity lock and in teardown; garden.open does not");
}

void wiringTests() {
    check((smmDTaskIndex contains "garden.open") && (smmDTaskIndex contains "garden.close"),"both garden tasks are registered");
    SmmDTask open=smmDTasks[smmDTaskIndex["garden.open"]];
    SmmDTask close=smmDTasks[smmDTaskIndex["garden.close"]];
    check(open.phase==2 && smmDTaskIndex["garden.open"]+1==smmDTaskIndex["route"],"garden.open runs in the free phase, just before the route");
    check(close.phase==7 && smmDTaskIndex["close.outfit"]<smmDTaskIndex["garden.close"] && smmDTaskIndex["garden.close"]<smmDTaskIndex["close.book"]
        && smmDTaskIndex["garden.close"]<smmDTaskIndex["close.spend"],"garden.close runs in the close phase after close.outfit, before close.book and close.spend");
    check(!smmDSpendsTurns(open) && !smmDSpendsTurns(close),"neither task spends turns");
    // Seeds are never deposited by the route.
    check(smmMuseumGardenSeed($item[packet of rock seeds]) && smmMuseumGardenSeed($item[packet of thanksgarden seeds]) && smmMuseumGardenSeed($item[black garden rose]) && !smmMuseumGardenSeed($item[mushroom slab]),"seed packets and the rose are kept out of route deposits");
    check(smmMuseumDepositAmount($item[packet of tall grass seeds])==0,"a seed packet's deposit amount is 0");
    // Spores planted with the visit owed: the route offers no garden action of its own.
    string route=file_to_buffer("scripts/smmIotmRoute.ash").to_string()+file_to_buffer("scripts/smmIotmRouteCore.ash").to_string()+file_to_buffer("scripts/smmGardenPlanner.ash").to_string();
    check(length(route)>10000,"the route sources were read");
    string [int] gones={"\"route.mushroom\"", "\"route.gardenChange\"", "route.harvest.", "\"garden.switch\"", "\"garden.harvest\"", "smmIRGardenMayChange", "smmIRGardenShouldPick", "smmIRGardenGenerate"};
    foreach i, gone in gones
        check(!route.contains_text(gone),"the route no longer has "+gone);
    check(!route.contains_text("kind=\"garden.mushroom\""),"only the garden schedule builds a mushroom visit");
    string daily=file_to_buffer("scripts/smmDailyTasks.ash").to_string();
    check(daily.contains_text("if (!smmDTestMode) smmGardenEnsureGrass();\n\tint operatingBefore") || daily.contains_text("if (!smmDTestMode) smmGardenEnsureGrass();\r\n\tint operatingBefore"),"every garbo start plants tall grass first");
    check(daily.contains_text("void smmDTCrimboLabyrinth(){if (!smmDTestMode) smmGardenEnsureGrass();"),"so does crimbo.labyrinth");
    string legacy=file_to_buffer("scripts/smmDailyLegacy.ash").to_string();
    check(legacy.contains_text("void smmDLRoutePaid() {\n\tsmmGardenEnsureGrass();") || legacy.contains_text("void smmDLRoutePaid() {\r\n\tsmmGardenEnsureGrass();"),"so does route.paid");
}

// The grown rose maze (5.4, #597).
void maze(string kinds) {
    clear(smmGardenTestMaze);
    foreach i, kind in split_string(kinds,",") { smmGardenTestMaze[i]=point(kind,false); smmGardenTestMaze[i].id=i; }
}
string pass(string date, int age, int points, int fights, int items, int chests) {
    return date+":"+age+":"+points+":"+fights+":"+items+":"+chests;
}
void passTests() {
    // Off by default: a pass on hand is not used and nothing is said.
    fresh(); everything(); planted("rock",1); visited(); smmGardenFakePasses=2;
    smmGardenOpen();
    check(did().starts_with("plant black_rose|census") && smmGardenFakePasses==2 && count(smmGardenNotes)==0,"no approval: a held day pass is left alone ("+did()+")");
    // Approved: the pass first, before the held harvest, and no rose is planted.
    fresh(); everything(); planted("rock",3); visited(); smmGardenFakePasses=2; setp("smm.IR.gardenRosePasses","2");
    maze("monster,food,fountain,monster,booze"); smmGardenTestMaze[4].reachable=false; smmGardenFakeBehind[4]=3;
    smmGardenOpen();
    check(did()=="use pass|census|maze food 1|maze monster 0|maze monster 3|maze booze 4|"+kRockHarvest+"|plant grass","an approved pass: used first, its maze worked, the fountain left ("+did()+")");
    check(prop("smm.IR.gardenRosePassesUsed")=="1" && smmGardenFakePasses==1,"one pass a day, counted");
    check(prop("smm.IR.gardenPassHistory")==pass("20270110",1,5,2,2,0),"day one is recorded ("+prop("smm.IR.gardenPassHistory")+")");
    check(prop("_garbo_blackRoseFightsDone")=="true" && prop("_garbo_roseGardenLooted")=="true","garbo's two rose settings are set");
    clear(smmGardenFakeLog); smmGardenOpen();
    check(!did().contains_text("pass") && !did().contains_text("census"),"a second garden.open uses no second pass ("+did()+")");
    // Day two: growth shown, and the approval used up on day three.
    fresh(); everything(); planted("rock",1); visited(); smmGardenFakePasses=1; setp("smm.IR.gardenRosePasses","2"); setp("smm.IR.gardenRosePassesUsed","1");
    setp("smm.IR.gardenPassHistory",pass("20270109",1,4,2,1,0)); maze("monster,food,fountain,monster,booze,food");
    smmGardenOpen();
    check(prop("smm.IR.gardenPassHistory").ends_with(";"+pass("20270110",2,6,2,3,0)) && noted("day 2") && noted("grew from 4 points"),"day two: age 2 and the growth is noted ("+prop("smm.IR.gardenPassHistory")+")");
    fresh(); everything(); planted("rock",1); visited(); smmGardenFakePasses=5; setp("smm.IR.gardenRosePasses","2"); setp("smm.IR.gardenRosePassesUsed","2");
    smmGardenOpen();
    check(did().starts_with("plant black_rose") && noted("2 approved day passes are used") && smmGardenFakePasses==5,"the approved number is a hard stop ("+did()+")");
    // The guards: pause, stock, a planted rose, a held rose, a pass that is not consumed.
    fresh(); everything(); planted("rock",1); visited(); smmGardenFakePasses=2; setp("smm.IR.gardenRosePasses","2"); smmGardenFakePause="top10";
    smmGardenOpen();
    check(!did().contains_text("use pass") && noted("museumPause.12327=all"),"no pass without its full pause");
    fresh(); everything(); planted("rock",1); visited(); setp("smm.IR.gardenRosePasses","2");
    smmGardenOpen();
    check(did().starts_with("plant black_rose") && noted("none is on hand"),"approved with none on hand: a note, the usual rose, nothing bought");
    fresh(); everything(); planted("black_rose",1); visited(); smmGardenFakePasses=1; setp("smm.IR.gardenRosePasses","2");
    smmGardenOpen();
    check(did().starts_with("plant rock|use pass|census|"+kRockHarvest) && !did().contains_text("plant black_rose"),"a leftover rose is replaced before the pass ("+did()+")");
    fresh(); own("black_rose"); planted("black_rose",1); smmGardenFakePasses=1; setp("smm.IR.gardenRosePasses","2");
    smmGardenOpen();
    check(did()=="census" && smmGardenFakePasses==1,"only the rose owned: no pass ("+did()+")");
    fresh(); everything(); planted("black_rose",5); visited(); smmGardenFakePasses=1; setp("smm.IR.gardenRosePasses","2"); setp("smm.IR.gardenHeld","black_rose|absence|20270110"); maze("food,monster,chest");
    smmGardenOpen();
    check(did()=="census|maze food 0|maze monster 1|plant rock|"+kRockHarvest+"|plant grass" && smmGardenFakePasses==1,"a held rose: its maze is worked before any planting, no pass, no chest without a key ("+did()+")");
    fresh(); everything(); planted("rock",1); visited(); smmGardenFakePasses=1; smmGardenFakePassFails=true; setp("smm.IR.gardenRosePasses","2");
    smmGardenOpen();
    check(did().starts_with("use pass|plant black_rose|census") && prop("smm.IR.gardenRosePassesUsed")=="" && prop("smm.IR.gardenPassHistory")=="" && noted("not confirmed"),"a pass that is not consumed: tried once, not counted, the usual rose ("+did()+")");
    fresh(); everything(); planted("rock",1); smmGardenTestOverdrunk=true; smmGardenFakePasses=1; setp("smm.IR.gardenRosePasses","2");
    smmGardenOpen();
    check(did()=="","overdrunk: no pass is used");
    fresh(); everything(); planted("rock",0); visited(); setp("_smm.garden.harvested","true"); smmGardenFakePasses=1; setp("smm.IR.gardenRosePasses","2");
    smmGardenOpen();
    check(!did().contains_text("use pass") && smmGardenFakePasses==1 && noted("harvested before today's day pass"),"harvested already: the pass is kept ("+did()+")");
    // A pass used by hand while garden.open was missed: garbo is still told.
    fresh(); everything(); planted("grass",0); setp("_smm.garden.harvested","true"); setp("_blackRoseGardenToday","true");
    smmGardenEnsureGrass();
    check(prop("_garbo_blackRoseFightsDone")=="true","before garbo, an active pass sets its rose settings");
    // The gate: items are still taken, the fights are left with a note; a free heal first.
    fresh(); everything(); planted("rock",1); visited(); setp("_blackRoseGardenToday","true"); smmGardenTestGate=false; maze("monster,food");
    smmGardenOpen();
    check(did().contains_text("maze food 1") && !did().contains_text("maze monster") && noted("the rest of the maze is left"),"gate failed: the items only ("+did()+")");
    fresh(); everything(); planted("rock",1); visited(); setp("_blackRoseGardenToday","true"); smmGardenTestGate=false; smmGardenFakeCocoonCost=10; smmGardenFakeHeal="Cannelloni Cocoon";
    smmGardenFakeWings=true; maze("monster,food,monster");
    smmGardenOpen();
    check(did().contains_text("maze food 1|heal bat wings|heal Cannelloni Cocoon|maze monster 0|maze monster 2"),"a free heal, then the maze fight ("+did()+")");
    fresh(); everything(); planted("rock",1); visited(); setp("_blackRoseGardenToday","true"); maze("monster,monster"); smmGardenFakePointFails[0]=true;
    smmGardenOpen();
    check(did().contains_text("maze monster 0|maze monster 1|") && smmGardenOpenDone(),"a point that fails is tried once, and the day goes on ("+did()+")");
}

void passPhotoTests() {
    // A day-pass maze's missing locket monster is fought with the locket on first.
    fresh(); everything(); planted("rock",1); visited(); smmGardenFakePasses=1; setp("smm.IR.gardenRosePasses","2"); maze("monster,food,monster");
    smmGardenTestMaze[2].label="Fight giant flamingo statue"; smmGardenTestLocket[$monster[giant flamingo statue]]=true;
    smmGardenOpen();
    check(did().starts_with("use pass|census|photo rose golem|maze food 1|maze monster 2|"),"a pass maze: the missing monster with the locket on, then the rest ("+did()+")");
    // Behind a monster the locket settings leave alone: that one without the locket, the missing one with it.
    fresh(); everything(); planted("rock",1); visited(); setp("_blackRoseGardenToday","true"); setp("smm.daily.completionLocketExclude","giant flamingo statue"); maze("monster,monster,food");
    smmGardenTestMaze[1].label="Fight giant flamingo statue"; smmGardenTestMaze[0].reachable=false; smmGardenTestMaze[2].reachable=false; smmGardenFakeBehind[0]=1; smmGardenFakeBehind[2]=0; smmGardenTestLocket[$monster[fluffy bunny]]=true;
    smmGardenOpen();
    check(did().starts_with("census|maze monster 1|photo rose golem|maze food 2|") && prop("_smm.garden.mazeWorked")=="true","a missing monster freed by a plain fight still gets the locket ("+did()+")");
    // The ghost without a spell stays unfought.
    fresh(); everything(); planted("rock",1); visited(); setp("_blackRoseGardenToday","true"); smmGardenFakeNoSpell=true; maze("monster,monster");
    smmGardenTestMaze[0].label="Fight rose garden ghost"; smmGardenTestLocket[$monster[fluffy bunny]]=true; smmGardenTestLocket[$monster[rose golem]]=true;
    smmGardenOpen();
    check(!did().contains_text("photo") && !did().contains_text("maze monster 0") && did().contains_text("maze monster 1"),"a ghost no spell can finish is left alone ("+did()+")");
}

void chestTests() {
    // #794: point 7 awards one more crown even if both cached checks lag.
    fresh();
    int [item] before; int [item] after;
    item crown=$item[black thorn crown];
    before[crown]=2; after[crown]=3;
    item got=smmGardenChestReward(before,after);
    setp(smmGardenChestKey(7),"pending");
    check(got==crown && smmGardenChestReceipt(7,got,false,1,1),"a crown confirms the opening with stale point and key state");
    check(!smmGardenChestReceipt(7,got,true,1,0) && prop("smm.IR.gardenChests")=="20270110:black thorn crown","a late refresh cannot duplicate the receipt");
    after[$item[pressed black garden rose]]=1;
    check(smmGardenChestReward(before,after)==$item[none],"conflicting awards are ambiguous");
    after[crown]=2;
    check(smmGardenChestReward(before,after)==$item[pressed black garden rose],"a pressed rose is also a chest reward");
    setp(smmGardenChestKey(8),"pending");
    check(!smmGardenChestReceipt(8,smmGardenChestReward(before,before),true,2,1)
        && prop("smm.IR.gardenChests")=="20270110:black thorn crown","a key loss and done flag alone never invent contents");
    fresh(); maze("chest"); setp("smm.IR.gardenRosePasses","2"); smmGardenFakeKey=true;
    smmGardenFakePointFails[0]=true;
    smmGardenWorkMaze(); smmGardenWorkMaze();
    check(did()=="maze chest 0" && prop("smm.IR.gardenChests")=="" && smmGardenChestTried(0),"a refused opening stays blocked on re-entry without a receipt");
    fresh(); maze("chest"); setp("smm.IR.gardenRosePasses","2"); smmGardenFakeKey=true;
    smmGardenFakePointFails[0]=true; smmGardenFakeChest="black thorn crown";
    smmGardenWorkMaze(); smmGardenWorkMaze();
    check(did()=="maze chest 0" && prop("smm.IR.gardenChests")=="20270110:black thorn crown","a stale maze cannot resubmit a rewarded chest");
    // A chest: only with the Black Thorn work funded and a key that may be spent.
    fresh(); everything(); planted("rock",1); visited(); setp("_blackRoseGardenToday","true"); maze("monster,chest"); smmGardenTestMaze[1].reachable=false; smmGardenFakeBehind[1]=0; smmGardenFakeKey=true;
    smmGardenOpen();
    check(!did().contains_text("maze chest"),"no approval: a held key is not spent ("+did()+")");
    fresh(); everything(); planted("rock",1); visited(); smmGardenFakePasses=1; setp("smm.IR.gardenRosePasses","2"); maze("monster,chest"); smmGardenTestMaze[1].reachable=false; smmGardenFakeBehind[1]=0;
    smmGardenOpen();
    check(!did().contains_text("maze chest"),"approved without a key to spend: the chest stays shut");
    fresh(); everything(); planted("rock",1); visited(); smmGardenFakePasses=1; setp("smm.IR.gardenRosePasses","2"); maze("monster,chest"); smmGardenTestMaze[1].reachable=false; smmGardenFakeBehind[1]=0; smmGardenFakeKey=true; smmGardenFakeChest="black thorn whip";
    smmGardenOpen();
    check(did().contains_text("maze monster 0|maze chest 1") && prop("smm.IR.gardenChests")=="20270110:black thorn whip","the monster in the way first, then the chest, and what it held ("+prop("smm.IR.gardenChests")+")");
    // Pass history by age.
    string run=pass("20270108",1,4,2,1,0)+";"+pass("20270109",2,5,2,2,0);
    check(smmGardenPassAge(run,"20270110")==3 && smmGardenPassAge(run,"20270111")==1 && smmGardenPassAge("","20270110")==1 && smmGardenPassAge(run,"20270109")==2,"a consecutive day grows, a missed day is a restart");
    check(smmGardenPassAge(pass("20261231",4,4,2,1,0),"20270101")==5,"the age runs across the year's end");
    SmmIRGardenPoint [int] none;
    check(smmGardenPassRecord(run,"20270109",none)==run,"a second census the same day changes nothing");
    check(smmGardenPassStop(pass("20270110",5,8,4,1,0)).contains_text("no chest") && smmGardenPassStop(pass("20270110",5,8,4,1,1))=="" && smmGardenPassStop(pass("20270110",4,8,4,1,0))=="" && smmGardenPassStop(pass("20270110",6,8,3,1,0))=="","day five: a 4-fight maze with no chest stops the passes");
    check(smmGardenPassGrowth(pass("20270109",1,4,2,1,0)+";"+pass("20270110",2,4,2,1,0)).contains_text("NOT confirmed"),"no growth on day two is said plainly");
    check(smmGardenPassRefusal(40,10,5,"all","",false).contains_text("10 approved") && smmGardenPassRefusal(2,0,1,"","",false).contains_text("museumPause") && smmGardenPassRefusal(2,1,1,"all","",false)=="","ten passes at most, whatever the setting says");
    // The route's chest value and the statuary chunks.
    check(smmIRThornChestValue(4,1000,0)==1000.0 && smmIRThornChestValue(0,1000,0)==0.0 && smmIRThornChestValue(2,0,5000)==1000.0,"a chest: the outfit premium while a piece is missing, and a fifth of the pieces' Museum progress");
    float [item] products;
    products[$item[partial tombstone]]=9000; products[$item[wide-eyed cherub statue]]=11500;
    check(smmIRChunkValue(2000,products)==3000.0 && smmIRChunkValue(4000,products)==4000.0,"a chunk counts at its best use: a third of a tombstone, or its own sale");
    check(smmIRChunkShare(0,9000,2,3)==6000.0 && smmIRChunkShare(9000,18000,0,3)==9000.0 && smmIRChunkShare(9000,18000,2,3)==15000.0 && smmIRChunkShare(9000,9000,2,3)==9000.0,"leftover chunks count their share of the next product, and nothing once the market is full");
    smmIRMarketTestMode=true; clear(smmIRPrices); clear(smmIRMarkets);
    check(smmIRSurplusValue($item[statuary chunk],4)>=4*autosell_price($item[statuary chunk]) && smmIRSurplusValue($item[statuary chunk],4)>smmIRSurplusValue($item[statuary chunk],3),"four chunks are worth more than three");
    smmIRMarketTestMode=false; clear(smmIRPrices); clear(smmIRReplacementPrices); clear(smmIRMarkets);
}

void loamTests() {
    fresh(); everything(); planted("grass",0); roseDone(); visited(); smmGardenFakeLoam=2;
    smmGardenOpen();
    check(!did().contains_text("loam") && smmGardenFakeLoam==2,"no approval: a held loam is left alone");
    fresh(); everything(); planted("grass",0); roseDone(); visited(); smmGardenFakeLoam=2; setp("smm.IR.gardenLoamTrial","rock");
    smmGardenOpen();
    check(did()=="plant rock|use loam|"+kRockHarvest+"|plant grass" && smmGardenFakeLoam==1,"the approved trial: one loam on fresh rock, before the harvest ("+did()+")");
    check(prop("smm.IR.gardenLoamResult")=="rock:20270110:1:2" && prop("smm.IR.gardenLoamTrial")=="","the growth is recorded and the setting cleared");
    fresh(); everything(); planted("grass",0); roseDone(); visited(); setp("smm.IR.gardenLoamTrial","rock");
    smmGardenOpen();
    check(did()=="plant rock|"+kRockHarvest+"|plant grass" && noted("no homeowner's loam is on hand") && prop("smm.IR.gardenLoamTrial")=="rock","approved with none on hand: a note, nothing bought, the trial stays open");
    fresh(); everything(); planted("rock",3); roseDone(); visited(); smmGardenFakeLoam=1; setp("smm.IR.gardenLoamTrial","rock");
    smmGardenOpen();
    check(!did().contains_text("loam"),"standing rock harvested first: not a fresh crop, so no trial that day ("+did()+")");
}

// A stale route lock from an earlier session: the user's settings come back.
// Logged out, user settings do not read back, so the parts are tested apart.
void repairTests() {
    check(smmIRStaleLock("20270109:0","20270110:0",false),"a lock from an earlier day is stale");
    check(!smmIRStaleLock("20270110:0","20270110:0",false) && !smmIRStaleLock("","20270110:0",false),"a lock from today, or none, is left alone");
    check(!smmIRStaleLock("20270109:0","20270110:0",true),"not inside a fight or choice");
    string [string] saved=smmIRSavedSettings("betweenBattleScript="+url_encode("my between.ash")+"|autoBuyPriceLimit=12345|routeAutoAttack=0");
    check(saved["betweenBattleScript"]=="my between.ash" && saved["autoBuyPriceLimit"]=="12345" && (saved contains "routeAutoAttack") && count(saved)==3,"the saved settings unpack to the user's values");
    string src=file_to_buffer("scripts/smmIotmRoute.ash").to_string();
    int at=index_of(src,"void smmIRRepairInterrupted(boolean execute) {");
    string body=at<0 ? "" : substring(src,at,min(length(src),at+900));
    check(body.contains_text("smmIRRestorePendingGear()") && body.contains_text("smmIRRestoreSettings();") && body.contains_text("set_property(\"smm.IR.activeEpoch\",\"\")"),"the repair restores the outfit and the settings, then clears the lock");
    string open=file_to_buffer("scripts/smmGarden.ash").to_string();
    check(open.contains_text("smmIRRepairInterrupted(true);"),"garden.open repairs an interrupted route before its fights");
}

void main() {
    smmDTestMode=true;
    scheduleTests();
    photoTests();
    gateTests();
    reviewTests();
    swapTests();
    grassTests();
    heldTests();
    mushroomRuleTests();
    stockTests();
    nightTests();
    wiringTests();
    repairTests();
    passTests();
    passPhotoTests();
    chestTests();
    loamTests();
    smmGardenTestMode=false;
    if (failures==0) print("PASS smmGardenPlannerTest: "+checks+" checks","green");
    else print("FAIL smmGardenPlannerTest: "+failures+" of "+checks+" checks failed","red");
}
