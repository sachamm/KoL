import <smmIotmRoute.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 float [string] before; float [string] after;
 before["Monster Level"]=10; after["Monster Level"]=10;
 before["Maximum HP"]=20; after["Maximum HP"]=30;
 before["Item Drop"]=100; after["Item Drop"]=80;
 check(smmIRPeridotSafe(before,after),"drop losses may be priced while defensive capacity improves");
 after["Monster Level"]=11;
 check(!smmIRPeridotSafe(before,after),"an unmodeled scaling-monster change cannot authorize a swap");
 after["Monster Level"]=10; after["Maximum HP"]=19;
 check(!smmIRPeridotSafe(before,after),"a defensive downgrade cannot be hidden in loot valuation");
 after["Maximum HP"]=30; after["Familiar Weight"]=1;
 check(!smmIRPeridotSafe(before,after),"a changed familiar production rate needs its own model");
 check(smmIRPeridotQuote($slot[acc1])=="" && smmIRPeridotQuote($slot[hat])=="","logged-out or invalid-slot speculation cannot produce executable swaps");
 location zone=$location[The Dire Warren];
 string id=zone.to_int().to_string();
 check(!smmIRPeridotUsed(zone,"") && smmIRPeridotUsed(zone,id),"each zone has its own daily selection");
 check(smmIRPeridotUsed(zone,"999,"+id+",1000"),"a zone token in the middle is recognized");
 check(!smmIRPeridotUsed(zone,id+"0,1"+id),"zone identifiers are exact tokens rather than substrings");
 check(smmIRPeridotUsed($location[none],""),"none never creates a new daily resource");
 check(smmIRPeridotZone($location[Noob Cave]) && !smmIRPeridotZone(zone) && !smmIRPeridotZone($location[The Briny Deeps]),"the first worker requires native wanderer support and land access without breathing equipment");
 monster foe=$monster[fluffy bunny]; string target=foe.to_int().to_string();
 check(smmIRPeridotOffered("<input type=\"hidden\" name=\"bandersnatch\" value=\""+target+"\">",foe),"native Peridot hidden target fields are recognized");
 check(smmIRPeridotOffered("<input value='"+target+"' name='bandersnatch' type='hidden'>",foe),"attribute order and single quotes do not change the target");
 check(smmIRPeridotOffered("<INPUT NAME=bandersnatch VALUE="+target+">",foe),"unquoted attributes and mixed case are accepted");
 check(!smmIRPeridotOffered("<input name='bandersnatch' value='"+target+"0'>",foe),"a different monster ID cannot satisfy the request");
 check(!smmIRPeridotOffered("bandersnatch="+target+"<input name='other' value='"+target+"'>",foe),"text and unrelated fields do not offer a target");
 check(!smmIRPeridotOffered("<input data-name='bandersnatch' value='"+target+"'>",foe) && !smmIRPeridotOffered("<input name='bandersnatch' data-value='"+target+"'>",foe),"data attributes do not impersonate native form fields");
 check(!smmIRPeridotOffered("<input name='bandersnatch' value='"+target+"'>",$monster[none]),"none is never an offered target");
 smmIRGeneratePeridot();
 check(count(smmIRActions)==0,"a logged-out unequipped Peridot creates no actions and acquires no accessory");
 SmmIRWork work; work.kind="peridot.target"; work.zone=zone; work.foe=foe; work.allowed_turns=1;
 check(!smmIRPeridotDispatch(work),"the worker refuses before entering a zone without the active source");
 SmmRPAction [string] actions;
 actions["first"]=smmRPNewAction("first target",1,100); actions["first"].costs["route.peridot."+id]=1;
 actions["second"]=smmRPNewAction("second target",1,80); actions["second"].costs["route.peridot."+id]=1;
 SmmRPResource [string] pools; pools["route.peridot."+id]=new SmmRPResource("one zone selection",1,true,"");
 SmmRPReservation [int] reserved; SmmRPContext context=new SmmRPContext("peridot.test",0,false,0,1000);
 SmmRPPlan plan=smmRPSolve(actions,pools,reserved,context);
 check(plan.valid && plan.quantity["first"]==1 && plan.quantity["second"]==0,"different targets cannot reuse the same zone's daily selection");
 if (failures==0) print("PASS smmIotmPeridotTest: "+checks+" checks");
 else print("FAILED smmIotmPeridotTest: "+failures+" of "+checks);
}
