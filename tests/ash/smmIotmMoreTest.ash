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

    // --- McHugeLarge duffel bag (more.duffel) ---
    check(!smmIRDuffelReady(),"logged-out duffel check refuses before unpacking");
    smmIRGenerateDuffel();
    check(count(smmIRActions)==0,"unowned duffel bag creates no unpack candidate");
    SmmIRWork duffel; duffel.kind="more.duffel"; duffel.product=$item[McHugeLarge left pole];
    check(!smmIRMoreDispatch(duffel),"logged-out duffel dispatch refuses without visiting inventory");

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
    SmmIRWork takerCraft; takerCraft.kind="more.create"; takerCraft.product=$item[golden pet rock]; takerCraft.choice_id=1537;
    check(!smmIRMoreDispatch(takerCraft),"logged-out TakerSpace craft refuses before creating");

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
    check(livePools contains "sword.loot",
        "smmIRResources exposes sword.loot so Sword-companion leaf fights remain feasible");

    // --- Burning Leaves crafting & jump (more.create choice 1510, more.leaves.jump) ---
    boolean [item] leafItems=smmIRLeafCraftItems();
    check(count(leafItems)==8,"shared Burning Leaves craft list models all 8 products");
    boolean leafItemsAllowed=true;
    foreach it in leafItems if (!smmIRLeafCraftAllowed(it,1,0,5)) leafItemsAllowed=false;
    check(leafItemsAllowed,"every product in the shared Burning Leaves craft list passes smmIRLeafCraftAllowed");
    check(smmIRLeafCraftAllowed($item[autumnic bomb],2,3,5) && !smmIRLeafCraftAllowed($item[autumnic bomb],3,3,5)
        && !smmIRLeafCraftAllowed($item[autumnic bomb],1,5,5) && !smmIRLeafCraftAllowed($item[autumnic bomb],1,-1,5),
        "Burning Leaves craft cap enforces remaining daily allowance and rejects negative usage");
    check(!smmIRLeafCraftAllowed($item[seal tooth],1,0,5) && !smmIRLeafCraftAllowed($item[autumnic bomb],0,0,5),
        "Burning Leaves craft check rejects non-leaf items and zero-copy batches");
    SmmIRWork leafCraft; leafCraft.kind="more.create"; leafCraft.product=$item[autumnic bomb]; leafCraft.choice_id=1510; leafCraft.counter="leafCrafts";
    check(!smmIRMoreDispatch(leafCraft),"logged-out leaf craft refuses before creating");
    SmmIRWork leafJump; leafJump.kind="more.leaves.jump"; leafJump.counter="_leavesJumped";
    check(!smmIRMoreDispatch(leafJump),"logged-out leaf jump refuses without opening campground");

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

    // --- Prismatic Beret reservation for garbo (#337) ---
    check(smmIRReserveBeretForGarbo("","") && smmIRReserveBeretForGarbo("","on"),
        "Prismatic Beret busks default to reserved for garbo when garbo is active");
    check(!smmIRReserveBeretForGarbo("","off") && !smmIRReserveBeretForGarbo("","dry") && !smmIRReserveBeretForGarbo(" "," dry "),
        "Prismatic Beret busks remain available to the route when garbo is off or dry");
    check(!smmIRReserveBeretForGarbo("false","on") && !smmIRReserveBeretForGarbo(" FALSE ","on") && smmIRReserveBeretForGarbo(" true ","off"),
        "explicit smm.IR.reserveBeretForGarbo overrides the garbo-task default");

    // --- Per-day counter helper & route pools ---
    check(smmIRDayCount("testMoreCounter")==0,"unset day counter starts at zero");
    check((livePools contains "route.leafCrafts") && livePools["route.leafCrafts"].remaining==5
        && (livePools contains "route.kiwiBuys") && livePools["route.kiwiBuys"].remaining==5,
        "smmIRResources exposes default daily caps for leafCrafts and kiwiBuys");

    // --- Legendary Acorndion & Meat Shield Maiden (#731) ---
    check(smmIRPlantEffect("indoor",4)=="BRIDGE_PARTS" && smmIRPlantEffect("outdoor",5)=="ITEM_DROPS"
        && smmIRPlantEffect("underground",3)=="SNIFF" && smmIRPlantEffect("underground",4)=="RESTORE"
        && smmIRPlantEffect("underwater",3)=="BANISH" && smmIRPlantEffect("unknown",0)=="" && smmIRPlantEffect("indoor",6)=="",
        "Acorndion terrain/column effect matrix maps all four terrains and rejects out-of-range inputs");
    check(smmIRPlantSlots($location[The Oasis])==3,
        "Acorndion zone with no plantings exposes all three persistent planting slots");
    check(smmIRReweightGain(1000.0,3000.0,0.25,false)>0.0
        && smmIRReweightGain(1000.0,200.0,0.25,true)>0.0
        && smmIRReweightGain(1000.0,3000.0,0.0,false)==0.0
        && smmIRReweightGain(1000.0,3000.0,1.0,true)==0.0,
        "Acorndion sniff/banish reweight helper values beneficial reweights and guards boundary fractions");
    clear(smmIRActions); clear(smmIRWorkers);
    smmIRGenerateAcorn();
    smmIRGenerateMoreAcorns();
    smmIRGenerateMaiden();
    check(count(smmIRActions)==0,
        "logged-out Acorndion and Maiden generators create zero candidates");
    SmmIRWork acornWork; acornWork.kind="extra.acorn"; acornWork.zone=$location[The Oasis];
    acornWork.cast=$skill[Line of Zydeco]; acornWork.parameters="ITEM_DROPS"; acornWork.allowed_turns=3;
    check(!smmIRExtraDispatch(acornWork),
        "logged-out Acorndion extra.acorn dispatch refuses before equipping or adventuring");
    // Unset blessingValue.<Type> (0) must not clobber a Museum goal on a Maiden carrier.
    boolean priorPropMode=smmIRPropTestMode;
    try {
        smmIRPropTestMode=true;
        clear(smmIRTestProps);
        clear(smmIRActions); clear(smmIRWorkers);
        string mId="2026-09.blessing.Physical.test";
        smmIRActions[mId]=smmRPNewAction("Maiden test",1,100);
        smmIRActions[mId].goal="museum."+mId; smmIRActions[mId].missing=1; smmIRActions[mId].collection_value=500.0;
        smmIRApplyMaidenBlessingGoal(mId,"Physical");
        check(smmIRActions[mId].goal=="museum."+mId && smmIRActions[mId].collection_value==500.0,
            "unset Maiden blessingValue preserves an existing Museum collection goal");
        smmIRTestProps["smm.IR.blessingValue.Physical"]="1200";
        smmIRApplyMaidenBlessingGoal(mId,"Physical");
        check(smmIRActions[mId].goal=="blessing.Physical" && smmIRActions[mId].collection_value==1200.0,
            "explicit positive Maiden blessingValue sets the blessing goal");
    } finally {
        clear(smmIRTestProps);
        smmIRPropTestMode=priorPropMode;
        clear(smmIRActions); clear(smmIRWorkers);
    }

    if (failures==0) print("PASS smmIotmMoreTest: "+checks+" checks");
    else print("FAILED smmIotmMoreTest: "+failures+" of "+checks);
}
