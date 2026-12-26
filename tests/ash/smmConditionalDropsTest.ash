import <smmIotmRoute.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 string [string] actual; actual["questFixture"]="step 2"; actual["_dailyFixture"]="false";
 check(smmCDConditions("questFixture=step+2&_dailyFixture=false",actual),"all explicit encoded conditions must match");
 check(!smmCDConditions("questFixture=step+2&_dailyFixture=true",actual),"one changed daily counter invalidates a reward");
 check(!smmCDConditions("questFixture=step+2&missing=",actual),"missing evidence is distinct from a known empty preference");
 check(!smmCDConditions("",actual) && !smmCDConditions("questFixture=step+2&questFixture=step+2",actual),"empty and duplicate condition sets refuse");
 check(!smmCDConditions("questFixture",actual) && !smmCDConditions("bad-key=x",actual),"malformed conditions cannot be interpreted as unconditional");
 SmmCDModel row; row.foe=$monster[party girl]; row.product=$item[runproof mascara]; row.source="locket";
 row.rate=50; row.conditions="questFixture=step+2&_dailyFixture=false"; row.measured=1000; row.evidence="offline fixture"; row.context="fixture"; row.complete=true;
 check(smmCDValid(row,"fixture",1100,30,actual),"a complete dated conditional model matches its native monster/item pair");
 check(!smmCDValid(row,"fixture",999,30,actual) && !smmCDValid(row,"changed",1100,30,actual),"future evidence and changed character contexts refuse");
 check(!smmCDValid(row,"fixture",3000000,30,actual),"stale rates cannot authorize a new route");
 row.complete=false; check(!smmCDValid(row,"fixture",1100,30,actual),"partial mechanics are never a full forecast"); row.complete=true;
 row.product=$item[seal tooth]; check(!smmCDValid(row,"fixture",1100,30,actual),"an unrelated item cannot invent a native conditional drop"); row.product=$item[runproof mascara];
 row.rate=101; check(!smmCDValid(row,"fixture",1100,30,actual),"invalid probabilities do not become guaranteed rewards"); row.rate=50;
 row.source="farm"; check(!smmCDValid(row,"fixture",1100,30,actual),"a locket model cannot leak into ordinary zone or replacement loot"); row.source="locket";
 row.context=smmCDContext(); row.measured=now_to_int()/1000; row.conditions="lastEncounter="+url_encode(get_property("lastEncounter"));
 smmCDRows["fixture"]=row;
 check(smmCDChances(row.foe,"locket",100)[row.product]==0.5,"a fixed conditional reward ignores item bonuses unless explicitly modeled");
 smmCDRows["fixture"].item_bonus=true;
 check(smmCDChances(row.foe,"locket",100)[row.product]==1 && smmCDChances(row.foe,"locket",-50)[row.product]==0.25,"an explicitly item-modified rate handles both positive and negative bonuses");
 smmCDRows["duplicate"]=row;
 check(count(smmCDChances(row.foe,"locket",0))==0,"ambiguous duplicate reward models refuse rather than summing the same drop");
 clear(smmCDRows);
 // #646: the Choir demons' foods and drinks, three of each a day.
 monster abd=$monster[abdominous demon]; monster hound=$monster[boozehound demon];
 int [item] all; foreach it in kSmmChoirFoods all[it]=1;
 string [string] caps=smmChoirCapChanges(0,0,all);
 check(count(caps)==2 && caps[kSmmChoirFoodDropsProp]=="3" && caps[kSmmChoirFoodCappedProp]=="true","three foods close the food cap and leave the drinks alone");
 int [item] one; one[$item[Discuit]]=1; one[$item[Vesperebus]]=1;
 caps=smmChoirCapChanges(1,2,one);
 check(caps[kSmmChoirFoodDropsProp]=="2" && !(caps contains kSmmChoirFoodCappedProp) && caps[kSmmChoirDrinkCappedProp]=="true","counts add to the day's, and only the third drop caps");
 int [item] nothing; check(count(smmChoirCapChanges(2,2,nothing))==0,"no drop changes nothing");
 int seconds=now_to_int()/1000;
 SmmCDModel [string] none; SmmCDModel [string] rows=smmChoirModelRows(none,abd,0,all,234,seconds,"20261227","ctx");
 string [string] open; open[kSmmChoirFoodDropsProp]=""; string [string] closed; closed[kSmmChoirFoodDropsProp]="1";
 boolean valid=count(rows)==3; boolean shut=true;
 foreach id, r in rows { valid=valid && r.rate==30 && r.item_bonus && smmCDValid(r,"ctx",seconds+60,30,open); shut=shut && !smmCDValid(r,"ctx",seconds+60,30,closed); }
 check(valid,"a repeat that drops all three gives three rows the route accepts, at KoLmafia's 30%");
 check(shut,"the rows stop counting once any of the day's three has dropped");
 int [item] two; two[$item[Discuit]]=1; two[$item[Sheolive bread]]=1;
 check(count(smmChoirModelRows(rows,abd,0,two,234,seconds,"20261228","ctx"))==2,"a repeat without an item takes its row out");
 check(count(smmChoirModelRows(rows,abd,1,two,234,seconds,"20261228","ctx"))==3,"unless the cap explains the missing one");
 check(count(smmChoirModelRows(rows,abd,0,two,233,seconds,"20261228","ctx"))==3,"or the drop was not certain at the item drop worn");
 int [item] drinks; foreach it in kSmmChoirDrinks drinks[it]=1;
 SmmCDModel [string] both=smmChoirModelRows(rows,hound,0,drinks,234,seconds,"20261227","ctx");
 check(count(both)==6 && count(rows)==3,"the boozehound's drinks join the foods, and the rows given are not changed");
 string [string] thirst; thirst[kSmmChoirDrinkDropsProp]=""; boolean drinkable=true;
 foreach id, r in both if (r.foe==hound) drinkable=drinkable && smmCDValid(r,"ctx",seconds+60,30,thirst);
 check(drinkable,"the drinks' rows test the drinks' own count");
 check(count(smmChoirCappedGoods($monster[overdressed demon]))==0 && count(smmChoirCappedGoods($monster[none]))==0,"no other monster has capped goods");
 string file="smm-conditional-drops-test.txt"; map_to_file(both,file); clear(smmCDRows);
 check(file_to_map(file,smmCDRows) && count(smmCDRows)==6 && smmCDValid(smmCDRows["choir."+abd.id+"."+$item[Discuit].to_int()],"ctx",seconds+60,30,open),"the rows survive the file the route reads");
 clear(smmCDRows); map_to_file(smmCDRows,file);
 if (failures==0) print("PASS smmConditionalDropsTest: "+checks+" checks"); else print("FAILED smmConditionalDropsTest: "+failures+" of "+checks);
}
