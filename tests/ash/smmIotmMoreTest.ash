import <smmIotmRoute.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
    // --- Blood Cubic Zirconia (more.cast) ---
    check(smmIRZirconiaEstimate(0)==11.0 && smmIRZirconiaEstimate(1)==23.0 && smmIRZirconiaEstimate(2)==37.0,
        "BCZ tier-0 substat estimates follow 11, 23, 37");
    check(smmIRZirconiaEstimate(3)==110.0 && smmIRZirconiaEstimate(4)==230.0 && smmIRZirconiaEstimate(5)==370.0 && smmIRZirconiaEstimate(6)==1100.0,
        "BCZ substat estimates scale tenfold every three casts");
    check(smmIRZirconiaEstimate(-1)==0.0,"negative BCZ cast counters do not index invalid base tiers");
    check(smmIRZirconiaAllowed(0,3) && smmIRZirconiaAllowed(2,3) && !smmIRZirconiaAllowed(3,3),
        "BCZ cast allowance stops at the configured daily cap");
    check(!smmIRZirconiaAllowed(-1,3) && !smmIRZirconiaAllowed(0,0) && !smmIRZirconiaAllowed(22,30),
        "BCZ cast allowance rejects negative counters, zero caps, and casts past the hard ceiling of 22");
    check(smmIRZirconiaSpecValid(to_skill(7577),$item[blood thinner],"_bczBloodThinnerCasts")
        && smmIRZirconiaSpecValid(to_skill(7578),$item[spinal tapas],"_bczSpinalTapasCasts")
        && smmIRZirconiaSpecValid(to_skill(7579),$item[pheromone cocktail],"_bczPheromoneCocktailCasts"),
        "all three BCZ item-making skill/product/counter tuples validate");
    check(!smmIRZirconiaSpecValid(to_skill(7577),$item[spinal tapas],"_bczBloodThinnerCasts")
        && !smmIRZirconiaSpecValid(to_skill(7577),$item[blood thinner],"_bczSpinalTapasCasts")
        && !smmIRZirconiaSpecValid($skill[Leash of Linguini],$item[blood thinner],"_bczBloodThinnerCasts"),
        "mismatched BCZ skill, product, or counter specs are rejected");
    clear(smmIRActions); clear(smmIRWorkers);
    smmIRGenerateZirconia();
    check(count(smmIRActions)==0,"logged-out BCZ generator creates no cast candidates");
    SmmIRWork bcz; bcz.kind="more.cast"; bcz.cast=to_skill(7577); bcz.product=$item[blood thinner]; bcz.counter="_bczBloodThinnerCasts"; bcz.option=11;
    check(!smmIRMoreDispatch(bcz),"logged-out BCZ dispatch refuses before equipping or casting");
    bcz.batch=2; check(!smmIRMoreDispatch(bcz),"batched BCZ cast is refused");
    bcz.batch=0; bcz.allowed_turns=1; check(!smmIRMoreDispatch(bcz),"paid-turn BCZ cast is refused");
    bcz.allowed_turns=0; bcz.option=0; check(!smmIRMoreDispatch(bcz),"zero-cost-plan BCZ cast is refused");

    // --- McHugeLarge duffel bag (more.duffel) ---
    check(!smmIRDuffelReady(),"logged-out duffel check refuses before unpacking");
    smmIRGenerateDuffel();
    check(count(smmIRActions)==0,"unowned duffel bag creates no unpack candidate");
    SmmIRWork duffel; duffel.kind="more.duffel"; duffel.product=$item[McHugeLarge left pole];
    check(!smmIRMoreDispatch(duffel),"logged-out duffel dispatch refuses without visiting inventory");
    duffel.product=$item[McHugeLarge right pole];
    check(!smmIRMoreDispatch(duffel),"duffel dispatch rejects unexpected product");
    duffel.product=$item[McHugeLarge left pole]; duffel.batch=2;
    check(!smmIRMoreDispatch(duffel),"duffel dispatch rejects batch > 1");

    // --- TakerSpace (more.taker.collect & more.create choice 1537) ---
    string [item] taker=smmIRTakerRecipes();
    check(count(taker)==16,"TakerSpace models all 16 permanent/collection recipes");
    check(!(taker contains $item[pirate dinghy]) && !(taker contains $item[jolly roger tattoo kit]),
        "one-time TakerSpace unlocks are excluded from collection stock recipes");
    boolean takerRowsOk=true;
    foreach it, row in taker {
        string [int] cols=split_string(row,",");
        if (count(cols)!=6) takerRowsOk=false;
    }
    check(takerRowsOk,"every TakerSpace recipe specifies all six supply columns");
    check(!smmIRTakerCollectReady(),"logged-out TakerSpace collection refuses before visiting workshed");
    check(!smmIRTakerSupplyReady($item[golden pet rock],1) && !smmIRTakerSupplyReady($item[golden pet rock],0)
        && !smmIRTakerSupplyReady($item[seal tooth],1),"TakerSpace supply check refuses missing supplies, zero copies, and unknown items");
    smmIRGenerateTaker();
    check(count(smmIRActions)==0,"missing TakerSpace workshed creates no delivery or craft candidates");
    SmmIRWork takerCollect; takerCollect.kind="more.taker.collect"; takerCollect.counter="_takerSpaceSuppliesDelivered";
    check(!smmIRMoreDispatch(takerCollect),"logged-out TakerSpace collection refuses before visiting workshed");
    takerCollect.counter="wrong"; check(!smmIRMoreDispatch(takerCollect),"TakerSpace collection rejects unexpected counter");
    SmmIRWork takerCraft; takerCraft.kind="more.create"; takerCraft.product=$item[golden pet rock]; takerCraft.choice_id=1537;
    check(!smmIRMoreDispatch(takerCraft),"logged-out TakerSpace craft refuses before creating");
    takerCraft.choice_id=9999; check(!smmIRMoreDispatch(takerCraft),"more.create rejects unknown choice IDs");

    // --- Sept-Ember Censer (more.buy) ---
    coinmaster emberShop=$coinmaster[Sept-Ember Censer];
    int emberItems;
    foreach it in $items[bembershoot,blade of dismemberment,embers-only jacket,hat of remembering,wheel of camembert,
        Mmm-brr! brand mouthwash,head of emberg lettuce,Septapus summoning charm,throwin' ember,structural ember,miniature Embering Hulk] {
        emberItems+=1;
        check(smmIRShopPrice(emberShop,it)>0,"native Sept-Ember Censer row is priced: "+it);
    }
    check(emberItems==11,"all 11 Sept-Ember Censer products are modeled");
    check(smmIREmbersSpendable()==0,"logged-out ember balance exposes zero spendable embers");
    smmIRGenerateEmbers();
    check(count(smmIRActions)==0,"unowned or unchecked Sept-Ember Censer creates no purchase candidates");
    SmmIRWork emberBuy; emberBuy.kind="more.buy"; emberBuy.product=$item[bembershoot]; emberBuy.option=smmIRShopPrice(emberShop,$item[bembershoot]);
    check(!smmIRMoreDispatch(emberBuy),"logged-out Sept-Ember purchase refuses before buying");
    emberBuy.product=$item[seal tooth]; check(!smmIRMoreDispatch(emberBuy),"Sept-Ember purchase rejects non-shop items");
    emberBuy.product=$item[bembershoot]; emberBuy.batch=-1; check(!smmIRMoreDispatch(emberBuy),"Sept-Ember purchase rejects negative batch");
    // Verify route.embers enforces emberReserve jointly across competing products
    SmmRPAction [string] emberActions;
    emberActions["a"]=smmRPNewAction("ember item A",1,300); emberActions["a"].costs["embers"]=3; emberActions["a"].costs["route.embers"]=3;
    emberActions["b"]=smmRPNewAction("ember item B",2,180); emberActions["b"].costs["embers"]=2; emberActions["b"].costs["route.embers"]=2;
    SmmRPResource [string] emberPools;
    emberPools["embers"]=new SmmRPResource("Sept-Embers",7,true,"");
    emberPools["route.embers"]=new SmmRPResource("Embers above reserve",4,true,"");
    SmmRPReservation [int] emberHolds;
    SmmRPContext ctx=new SmmRPContext(smmIROwner,0,false,0,1000);
    SmmRPPlan emberPlan=smmRPSolve(emberActions,emberPools,emberHolds,ctx);
    check(emberPlan.valid && emberPlan.quantity["a"]==0 && emberPlan.quantity["b"]==2,
        "route.embers enforces emberReserve jointly across competing products (4 spendable of 7 total)");
    emberHolds[0]=new SmmRPReservation("embers","other.task",5);
    emberPlan=smmRPSolve(emberActions,emberPools,emberHolds,ctx);
    check(emberPlan.valid && emberPlan.quantity["a"]==0 && emberPlan.quantity["b"]==1,
        "external reservations on embers also bound Sept-Ember spending");
    SmmRPResource [string] livePools=smmIRResources();
    check((livePools contains "route.embers") && livePools["route.embers"].remaining==0,
        "smmIRResources exposes route.embers with zero capacity when logged out");

    // --- Burning Leaves crafting & jump (more.create choice 1510, more.leaves.jump) ---
    check(smmIRLeafCraftAllowed($item[autumnic bomb],2,3,5) && !smmIRLeafCraftAllowed($item[autumnic bomb],3,3,5)
        && !smmIRLeafCraftAllowed($item[autumnic bomb],1,5,5) && !smmIRLeafCraftAllowed($item[autumnic bomb],1,-1,5),
        "Burning Leaves craft cap enforces remaining daily allowance and rejects negative usage");
    check(!smmIRLeafCraftAllowed($item[seal tooth],1,0,5) && !smmIRLeafCraftAllowed($item[autumnic bomb],0,0,5),
        "Burning Leaves craft check rejects non-leaf items and zero-copy batches");
    SmmIRWork leafCraft; leafCraft.kind="more.create"; leafCraft.product=$item[autumnic bomb]; leafCraft.choice_id=1510; leafCraft.counter="leafCrafts";
    check(!smmIRMoreDispatch(leafCraft),"logged-out leaf craft refuses before creating");
    leafCraft.counter="wrong"; check(!smmIRMoreDispatch(leafCraft),"leaf craft rejects unexpected counter");
    SmmIRWork leafJump; leafJump.kind="more.leaves.jump"; leafJump.counter="_leavesJumped";
    check(!smmIRMoreDispatch(leafJump),"logged-out leaf jump refuses without opening campground");
    leafJump.counter="wrong"; check(!smmIRMoreDispatch(leafJump),"leaf jump rejects unexpected counter");

    // --- Cross-worker boundary checks (more.kiwi, more.catalogue, more.photo, more.shopgear) ---
    SmmIRWork kiwi; kiwi.kind="more.kiwi"; kiwi.product=$item[seal tooth]; kiwi.counter="kiwiBuys"; kiwi.parameters="1:1;";
    check(!smmIRMoreDispatch(kiwi),"more.kiwi rejects non-shop items");
    kiwi.product=$item[mini kiwi bikini]; kiwi.batch=-1;
    check(!smmIRMoreDispatch(kiwi),"more.kiwi rejects negative batch");
    SmmIRWork cat; cat.kind="more.catalogue"; cat.product=$item[Crimbo cookie sheet]; cat.option=1; cat.counter="availableMrStore2002Credits"; cat.allowed_turns=1;
    check(!smmIRMoreDispatch(cat),"more.catalogue rejects paid-turn work");
    SmmIRWork photo; photo.kind="more.photo"; photo.product=$item[photo booth supply list]; photo.option=1; photo.counter="_photoBoothEquipment"; photo.allowed_turns=1;
    check(!smmIRMoreDispatch(photo),"more.photo rejects paid-turn work");
    SmmIRWork gear; gear.kind="more.shopgear"; gear.product=$item[Spacegate scientist's insignia]; gear.counter="spacegate"; gear.allowed_turns=1;
    check(!smmIRMoreDispatch(gear),"more.shopgear rejects paid-turn work");

    // --- TakerSpace shared supply pool allocation ---
    SmmRPAction [string] takerActions;
    takerActions["rock"]=smmRPNewAction("golden pet rock",1,500); takerActions["rock"].costs["taker.gold"]=7;
    takerActions["garment"]=smmRPNewAction("packaged luxury garment",1,300); takerActions["garment"].costs["taker.silk"]=3; takerActions["garment"].costs["taker.gold"]=2;
    SmmRPResource [string] takerPools;
    takerPools["taker.gold"]=new SmmRPResource("TakerSpace gold",7,true,"");
    takerPools["taker.silk"]=new SmmRPResource("TakerSpace silk",3,true,"");
    SmmRPReservation [int] takerHolds;
    SmmRPPlan takerPlan=smmRPSolve(takerActions,takerPools,takerHolds,ctx);
    check(takerPlan.valid && takerPlan.quantity["rock"]==1 && takerPlan.quantity["garment"]==0,
        "TakerSpace crafts compete for shared taker.gold supply");
    takerHolds[0]=new SmmRPReservation("taker.gold","other.task",5);
    takerPlan=smmRPSolve(takerActions,takerPools,takerHolds,ctx);
    check(takerPlan.valid && takerPlan.quantity["rock"]==0 && takerPlan.quantity["garment"]==1,
        "external reservations on taker.gold leave only the affordable craft");

    // --- Per-day counter helper & route pools ---
    check(smmIRDayCount("testMoreCounter")==0,"unset day counter starts at zero");
    check((livePools contains "route.leafCrafts") && livePools["route.leafCrafts"].remaining==5
        && (livePools contains "route.kiwiBuys") && livePools["route.kiwiBuys"].remaining==5,
        "smmIRResources exposes default daily caps for leafCrafts and kiwiBuys");

    if (failures==0) print("PASS smmIotmMoreTest: "+checks+" checks");
    else print("FAILED smmIotmMoreTest: "+failures+" of "+checks);
}
