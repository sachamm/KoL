import <smmMayam.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 string plan="yam lightning yam clock;vessel yam cheese explosion;fur meat wall yam";
 check(smmMayamPlanValid(plan,"",true),"a complete plan can use distinct yam symbols on their native rings");
 check(!smmMayamPlanValid("yam lightning yam clock","",true),"a fragment cannot be compared against a complete remaining-day baseline");
 check(!smmMayamPlanValid("yam lightning yam clock;vessel yam cheese clock;fur meat wall yam","",true),"two combinations cannot reuse the clock");
 check(!smmMayamPlanValid(plan+";","",true) && !smmMayamPlanValid("eye fur yam clock;vessel yam cheese explosion;fur meat wall yam","",true),"extra commands and wrong-ring symbols refuse");
 string used="yam1,lightning,yam3,clock";
 check(smmMayamPlanValid("vessel yam cheese explosion;fur meat wall yam",used,true),"a previous clock use leaves a complete two-combination comparison without demanding another clock");
 check(!smmMayamPlanValid(plan,used,true) && !smmMayamPlanValid(plan,"unknown",false),"already used and unknown native symbols are not additional capacity");
 int [string] costs=smmMayamPlanCosts(plan);
 check(count(costs)==12 && costs["mayam.yam1"]==1 && costs["mayam.yam4"]==1 && costs["mayam.clock"]==1,"the full plan exposes twelve distinct shared symbol costs");
 SmmRPResource [string] pools; foreach pool in costs pools[pool]=new SmmRPResource(pool,1,true,"");
 SmmRPReservation [int] holds; holds[0]=new SmmRPReservation("mayam.clock","another.task",1);
 check(smmRPAllowedUses(1,costs,"mayam.test",pools,holds)==0,"another owner's clock reservation protects the whole joint plan");
 check(!smmMayamReceiptSpec("0=1",false) && !smmMayamReceiptSpec("2=1,2=1",false) && !smmMayamReceiptSpec("2=-1",false),"invalid or duplicate reward minima cannot authorize a plan");
 SmmMayamValue [string] rows;
 rows["baseline"].net=100; rows["baseline"].complete=true; rows["baseline"].measured=1000; rows["baseline"].evidence="fixture baseline"; rows["baseline"].context="fixture";
 rows["better"]=new SmmMayamValue(plan,101,$familiar[Robortender],"",0,"",1000,"complete fixture","fixture",true);
 check(smmMayamPick(rows,"fixture","",true,$familiar[Robortender],1100,7)=="better","a strictly better complete full-chain plan beats the evidenced baseline");
 check(smmMayamPick(rows,"changed","",true,$familiar[Robortender],1100,7)=="" && smmMayamPick(rows,"fixture","",true,$familiar[Mini Kiwi],1100,7)=="","changed context or XP destination cannot reuse the comparison");
 remove rows["baseline"];
 check(smmMayamPick(rows,"fixture","",true,$familiar[Robortender],1100,7)=="","missing baseline evidence preserves the established policy");
 check(smmMayamMpConfirmed(plan,100,1100) && smmMayamMpConfirmed(plan,100,100) && !smmMayamMpConfirmed(plan,100,99),"the documented plan's vessel may restore MP, and never explains a loss");
 check(smmMayamMpConfirmed("vessel yam cheese explosion",100,600) && smmMayamMpConfirmed("fur meat wall yam",100,100),"the vessel is found on the first ring of any combination");
 check(!smmMayamMpConfirmed("fur meat wall yam",100,600) && !smmMayamMpConfirmed("yam lightning yam clock;fur meat wall yam",100,99),"without the vessel MP must be unchanged");
 check(smmMayamXpConfirmed(0,100,100) && smmMayamXpConfirmed(0,150,100) && !smmMayamXpConfirmed(0,99,100),"fur must show its familiar experience below the cap");
 check(smmMayamXpConfirmed(400,400,100) && smmMayamXpConfirmed(350,400,100) && !smmMayamXpConfirmed(350,399,100),"a familiar at or near the 400-experience cap cannot show the whole gain");
 check(smmMayamXpConfirmed(250,250,0) && !smmMayamXpConfirmed(250,249,0),"a plan without fur expects no experience change");
 check(!smmMayamOptimize(true),"logged-out Mayam planning cannot open the calendar or spend symbols");
 if (failures==0) print("PASS smmMayamTest: "+checks+" checks"); else print("FAILED smmMayamTest: "+failures+" of "+checks);
}
