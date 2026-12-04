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
 if (failures==0) print("PASS smmConditionalDropsTest: "+checks+" checks"); else print("FAILED smmConditionalDropsTest: "+failures+" of "+checks);
}
