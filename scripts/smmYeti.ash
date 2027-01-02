import <smmUtils.ash>

int smmYetiCost(string mode) { return mode=="adventures" ? 400 : mode=="effect" ? 225 : 0; }
boolean smmYetiAffordable(int xp,int reserve,string mode) {
    int cost=smmYetiCost(mode);
    return cost>0 && xp>=cost && xp-cost>=max(400,reserve);
}

int smmYetiOption(string page,string mode) {
    string label=mode=="adventures" ? "Make my next drink impossibly cold!" : mode=="effect" ? "Can you make me look cool while I drink something?" : "";
    if (label=="" || page.contains_text("He's busy with")) return 0;
    matcher forms=create_matcher("(?is)<form\\b[^>]*>(.*?)</form>",page);
    int selected;
    while (forms.find()) {
        string form=forms.group(1);
        if (!form.contains_text(label) || !form.contains_text("Costs "+smmYetiCost(mode)+" familiar experience")) continue;
        matcher choice=create_matcher("(?i)name=[\"']?whichchoice[\"']?\\s+value=[\"']?1560(?=[\"'\\s>])",form);
        matcher option=create_matcher("(?i)name=[\"']?option[\"']?\\s+value=[\"']?(\\d+)(?=[\"'\\s>])",form);
        if (!choice.find() || !option.find() || selected!=0) return 0;
        selected=option.group(1).to_int();
    }
    return selected;
}

record SmmYetiState {
    boolean owned;
    boolean enabled;
    int xp;
    int reserve;
    int spendableXp;
    boolean adventuresUsed;
    string activeMode;
    int lookingCoolTurns;
    int adventuresRemaining;
    float turnValue;
    float drinkExtraAdv;
    float lookingCoolMeatPerTurn;

    boolean mayamOwned;
    boolean mayamFurReady;
    float mayamFurOppCost;

    boolean aprilingHelmetOwned;
    boolean piccoloOwned;
    int aprilingInstrumentsUsed;
    int piccoloUsesUsed;
    float piccoloSlotOppCost;
    float piccoloPlayOppCost;

    boolean heartstoneWearable;
    boolean heartstonePalsUnlocked;
    int heartstonePalsSpendable;
    int bestPalsTurns;
    int heartstonePalsMpCost;
    int availableMp;
    float mpValue;

    int compatibleFreeFights;
    int freeFightBaseFxp;
    float freeFightDisplacedMeat;
};

record SmmYetiSource {
    string id;
    int fxp;
    float cost;
    float costPerFxp;
    int units;
    boolean needAcquire;
    int priority;
    string reason;
};

record SmmYetiPlan {
    string mode;
    int targetXp;
    int deficit;
    float targetValue;
    float valuePerFxp;
    int plannedFxp;
    float plannedCost;
    float netValue;
    SmmYetiSource [int] picked;
    string [string] skipped;
    boolean admitAdventures;
    boolean admitEffect;
    string reason;
};

float smmYetiSettingFloat(string key,float fallback) {
    string raw=get_property(key);
    return raw=="" ? fallback : raw.to_float();
}

int smmYetiReserveNow() {
    string raw=get_property("smm.IR.yetiXpReserve");
    return max(400,raw=="" ? 400 : raw.to_int());
}

float smmYetiDefaultDrinkAdv() {
    return max(0.0,smmYetiSettingFloat("smm.yeti.defaultDrinkAdv",40.0));
}

float smmYetiAdventuresValue(float drinkExtraAdv,float turnValue) {
    return (drinkExtraAdv>0.0 && turnValue>0.0) ? drinkExtraAdv*turnValue : 0.0;
}

float smmYetiEffectValue(int lookingCoolTurns,int adventuresRemaining,float meatPerTurn) {
    if (lookingCoolTurns>=50 || adventuresRemaining<25 || meatPerTurn<=0.0) return 0.0;
    int incrementalTurns=min(100,max(0,adventuresRemaining-lookingCoolTurns));
    return incrementalTurns*meatPerTurn;
}

void smmYetiSortSources(SmmYetiSource [int] items) {
    int n=count(items);
    for i from 1 upto n-1 {
        SmmYetiSource cur=items[i];
        int j=i-1;
        while (j>=0 && (items[j].costPerFxp>cur.costPerFxp
            || (items[j].costPerFxp==cur.costPerFxp && items[j].priority>cur.priority))) {
            items[j+1]=items[j];
            j-=1;
        }
        items[j+1]=cur;
    }
}

SmmYetiPlan smmYetiPlan(SmmYetiState s) {
    SmmYetiPlan plan;
    plan.mode="skip";
    if (!s.owned) { plan.reason="Cooler Yeti not owned"; return plan; }
    if (!s.enabled) { plan.reason="Cooler Yeti disabled (smm.IR.yeti=false)"; return plan; }
    if (s.activeMode!="") { plan.reason="Cooler Yeti already prepared ("+s.activeMode+")"; return plan; }

    int reserve=max(400,s.reserve);
    int effectiveXp=max(0,min(s.xp,s.spendableXp));
    float advVal=smmYetiAdventuresValue(s.drinkExtraAdv,s.turnValue);
    float effVal=smmYetiEffectValue(s.lookingCoolTurns,s.adventuresRemaining,s.lookingCoolMeatPerTurn);
    boolean advEligible=!s.adventuresUsed && advVal>0.0;
    boolean effEligible=effVal>0.0;
    float advRate=advVal>0.0 ? advVal/400.0 : 0.0;
    float advPerFxp=advEligible ? advRate : 0.0;
    float effPerFxp=effEligible ? effVal/225.0 : 0.0;

    string desiredMode="";
    if (advEligible && advPerFxp>=effPerFxp) {
        desiredMode="adventures";
        plan.targetXp=400+reserve;
        plan.targetValue=advVal;
        plan.valuePerFxp=advPerFxp;
    } else if (effEligible) {
        desiredMode="effect";
        plan.targetValue=effVal;
        plan.valuePerFxp=effPerFxp;
        // After today's booze is already doubled, preserve the next-day doubling threshold
        // (400 + reserve) and daily XP supply whenever booze doubling beats Looking Cool per fxp.
        if (s.adventuresUsed && advVal>0.0 && advRate>=effPerFxp) {
            plan.targetXp=225+400+reserve;
            plan.deficit=max(0,plan.targetXp-effectiveXp);
            if (plan.deficit==0) {
                plan.mode="effect";
                plan.admitEffect=true;
                plan.netValue=plan.targetValue;
                plan.reason="surplus spendable XP ("+effectiveXp+" >= "+plan.targetXp+") after doubling";
            } else {
                plan.reason="preserving XP and daily supply for next-day booze doubling (need "+plan.targetXp+" surplus for Looking Cool)";
            }
            return plan;
        }
        plan.targetXp=225+reserve;
    } else {
        plan.reason=s.adventuresUsed ? "Cooler Yeti adventures already used and Looking Cool not eligible"
            : "neither adventures nor Looking Cool is eligible";
        return plan;
    }

    plan.deficit=max(0,plan.targetXp-effectiveXp);
    if (plan.deficit==0) {
        plan.mode=desiredMode;
        plan.admitAdventures=(desiredMode=="adventures");
        plan.admitEffect=(desiredMode=="effect");
        plan.netValue=plan.targetValue;
        plan.reason="sufficient spendable XP ("+effectiveXp+" >= "+plan.targetXp+")";
        return plan;
    }

    // Build 0-turn candidate sources first (Mayam fur, Apriling piccolo) and sort cheapest cost/fxp first.
    SmmYetiSource [int] zeroTurn;

    if (!s.mayamOwned) {
        plan.skipped["mayam.fur"]="Mayam Calendar not owned";
    } else if (!s.mayamFurReady) {
        plan.skipped["mayam.fur"]="Mayam fur/meat/wall/yam4 unavailable or reserved in planner";
    } else {
        float cost=max(0.0,s.mayamFurOppCost);
        float cpf=cost/100.0;
        if (cpf<plan.valuePerFxp) {
            zeroTurn[count(zeroTurn)]=new SmmYetiSource("mayam.fur",100,cost,cpf,1,false,1,"");
        } else {
            plan.skipped["mayam.fur"]="opportunity cost exceeds marginal fxp value";
        }
    }

    int playsLeft=max(0,3-s.piccoloUsesUsed);
    if (playsLeft<=0) {
        plan.skipped["apriling.piccolo"]="Apriling band piccolo uses exhausted today";
    } else if (s.piccoloOwned) {
        float perPlay=max(0.0,s.piccoloPlayOppCost);
        float cpf=perPlay/40.0;
        if (cpf<plan.valuePerFxp) {
            zeroTurn[count(zeroTurn)]=new SmmYetiSource("apriling.piccolo",playsLeft*40,playsLeft*perPlay,cpf,playsLeft,false,2,"");
        } else {
            plan.skipped["apriling.piccolo"]="opportunity cost exceeds marginal fxp value";
        }
    } else if (!s.aprilingHelmetOwned) {
        plan.skipped["apriling.piccolo"]="Apriling band helmet not owned";
    } else if (s.aprilingInstrumentsUsed>=2) {
        plan.skipped["apriling.piccolo"]="Apriling band instrument slots exhausted today";
    } else {
        float totalCost=max(0.0,s.piccoloSlotOppCost)+playsLeft*max(0.0,s.piccoloPlayOppCost);
        int totalFxp=playsLeft*40;
        float cpf=totalCost/totalFxp;
        if (cpf<plan.valuePerFxp) {
            zeroTurn[count(zeroTurn)]=new SmmYetiSource("apriling.piccolo",totalFxp,totalCost,cpf,playsLeft,true,2,"");
        } else {
            plan.skipped["apriling.piccolo"]="opportunity cost exceeds marginal fxp value";
        }
    }

    smmYetiSortSources(zeroTurn);

    int rem=plan.deficit;
    foreach i, src in zeroTurn {
        if (rem<=0) {
            plan.skipped[src.id]="deficit already covered by cheaper sources";
            continue;
        }
        SmmYetiSource chosen=src;
        if (chosen.id=="apriling.piccolo" && !chosen.needAcquire) {
            int needPlays=min(chosen.units,(rem+39)/40);
            chosen.units=needPlays;
            chosen.fxp=needPlays*40;
            chosen.cost=needPlays*max(0.0,s.piccoloPlayOppCost);
            chosen.costPerFxp=chosen.fxp>0 ? chosen.cost/chosen.fxp : 0.0;
        }
        plan.picked[count(plan.picked)]=chosen;
        plan.plannedFxp+=chosen.fxp;
        plan.plannedCost+=chosen.cost;
        rem=max(0,rem-chosen.fxp);
    }

    // Combat-based sources: compatible free fights + Heartstone: BUDS (+1 fxp/fight for 25 fights).
    if (rem<=0) {
        plan.skipped["heartstone.buds"]="deficit already covered by 0-turn sources";
        plan.skipped["free.fights"]="deficit already covered by 0-turn sources";
    } else if (s.compatibleFreeFights<=0 || s.freeFightBaseFxp<=0) {
        plan.skipped["free.fights"]="no compatible free fights available";
        plan.skipped["heartstone.buds"]="no compatible free fights to pair with Best Pals";
    } else {
        boolean budsReady=s.heartstoneWearable && s.heartstonePalsUnlocked
            && s.heartstonePalsSpendable>0 && s.bestPalsTurns==0 && s.availableMp>=s.heartstonePalsMpCost;
        float ffOpp=max(0.0,s.freeFightDisplacedMeat);
        float budsCost=max(0.0,s.heartstonePalsMpCost*max(0.0,s.mpValue));
        int unboostedPerFight=s.freeFightBaseFxp;
        int boostedPerFight=s.freeFightBaseFxp+1;
        float unboostedCpf=ffOpp/unboostedPerFight;
        boolean unboostedNetPos=(unboostedCpf<plan.valuePerFxp);

        if (budsReady) {
            int maxBoostedFights=min(25,s.compatibleFreeFights);
            int boostedFights=min(maxBoostedFights,(rem+boostedPerFight-1)/boostedPerFight);
            int boostedFxp=boostedFights*boostedPerFight;
            int extraFights=0;
            if (rem>boostedFxp && unboostedNetPos && s.compatibleFreeFights>maxBoostedFights) {
                int extraRem=rem-boostedFxp;
                extraFights=min(s.compatibleFreeFights-maxBoostedFights,(extraRem+unboostedPerFight-1)/unboostedPerFight);
            }
            int fightsUsed=boostedFights+extraFights;
            int totalFxp=boostedFxp+extraFights*unboostedPerFight;
            int budsFxp=boostedFights;
            int baseFxpTotal=totalFxp-budsFxp;
            float combinedCost=budsCost+fightsUsed*ffOpp;
            float combinedCpf=totalFxp>0 ? combinedCost/totalFxp : 1000000000.0;
            float budsOnlyCpf=budsFxp>0 ? budsCost/budsFxp : 1000000000.0;
            int noBudsFights=min(s.compatibleFreeFights,(rem+unboostedPerFight-1)/unboostedPerFight);
            int noBudsFxp=noBudsFights*unboostedPerFight;
            float noBudsCost=noBudsFights*ffOpp;
            boolean unboostedCheaperForDeficit=(unboostedNetPos && noBudsFxp>=rem && noBudsCost<=combinedCost);

            if (!unboostedCheaperForDeficit && combinedCpf<plan.valuePerFxp && budsOnlyCpf<plan.valuePerFxp) {
                plan.picked[count(plan.picked)]=new SmmYetiSource("heartstone.buds",budsFxp,budsCost,budsOnlyCpf,1,false,3,"");
                plan.picked[count(plan.picked)]=new SmmYetiSource("free.fights",baseFxpTotal,fightsUsed*ffOpp,baseFxpTotal>0 ? (fightsUsed*ffOpp)/baseFxpTotal : 0.0,fightsUsed,false,4,"");
                plan.plannedFxp+=totalFxp;
                plan.plannedCost+=combinedCost;
                rem=max(0,rem-totalFxp);
            } else if (unboostedNetPos) {
                plan.skipped["heartstone.buds"]=unboostedCheaperForDeficit ? "unboosted free fights cover deficit at lower cost" : "MP cost exceeds marginal fxp value";
                plan.picked[count(plan.picked)]=new SmmYetiSource("free.fights",noBudsFxp,noBudsCost,unboostedCpf,noBudsFights,false,4,"");
                plan.plannedFxp+=noBudsFxp;
                plan.plannedCost+=noBudsCost;
                rem=max(0,rem-noBudsFxp);
            } else {
                plan.skipped["heartstone.buds"]="no net-positive free fights to pair with Best Pals";
                plan.skipped["free.fights"]="opportunity cost exceeds marginal fxp value";
            }
        } else {
            if (!s.heartstoneWearable) plan.skipped["heartstone.buds"]="Heartstone not wearable";
            else if (!s.heartstonePalsUnlocked) plan.skipped["heartstone.buds"]="Heartstone: BUDS not unlocked";
            else if (s.bestPalsTurns>0) plan.skipped["heartstone.buds"]="Best Pals already active";
            else if (s.heartstonePalsSpendable<=0) plan.skipped["heartstone.buds"]="heart.pals exhausted or reserved in planner";
            else plan.skipped["heartstone.buds"]="insufficient MP for Heartstone: BUDS";

            int activeBoostedCap=min(max(0,s.bestPalsTurns),s.compatibleFreeFights);
            float boostedCpf=ffOpp/boostedPerFight;
            boolean boostedNetPos=(activeBoostedCap>0 && boostedCpf<plan.valuePerFxp);
            int fightsUsed=0;
            int totalFxp=0;
            if (boostedNetPos) {
                int boostedFights=min(activeBoostedCap,(rem+boostedPerFight-1)/boostedPerFight);
                fightsUsed+=boostedFights;
                totalFxp+=boostedFights*boostedPerFight;
            }
            int remAfterBoosted=max(0,rem-totalFxp);
            if (remAfterBoosted>0 && unboostedNetPos && s.compatibleFreeFights>fightsUsed) {
                int extraFights=min(s.compatibleFreeFights-fightsUsed,(remAfterBoosted+unboostedPerFight-1)/unboostedPerFight);
                fightsUsed+=extraFights;
                totalFxp+=extraFights*unboostedPerFight;
            }
            if (fightsUsed>0) {
                float ffCost=fightsUsed*ffOpp;
                plan.picked[count(plan.picked)]=new SmmYetiSource("free.fights",totalFxp,ffCost,ffCost/totalFxp,fightsUsed,false,4,"");
                plan.plannedFxp+=totalFxp;
                plan.plannedCost+=ffCost;
                rem=max(0,rem-totalFxp);
            } else {
                plan.skipped["free.fights"]="opportunity cost exceeds marginal fxp value";
            }
        }
    }

    int projectedXp=effectiveXp+plan.plannedFxp;
    plan.netValue=plan.plannedFxp*plan.valuePerFxp-plan.plannedCost;
    if (smmYetiAffordable(projectedXp,reserve,desiredMode)) {
        plan.mode=desiredMode;
        plan.admitAdventures=(desiredMode=="adventures");
        plan.admitEffect=(desiredMode=="effect");
        plan.reason="admitted "+desiredMode+" (projected "+projectedXp+" >= "+plan.targetXp+", +"+plan.plannedFxp+" fxp)";
    } else if (plan.plannedFxp>0) {
        plan.mode="climb";
        plan.admitAdventures=false;
        plan.admitEffect=false;
        plan.reason="climbing toward "+desiredMode+" ("+effectiveXp+" + "+plan.plannedFxp+" < "+plan.targetXp+")";
    } else {
        plan.mode="skip";
        plan.admitAdventures=false;
        plan.admitEffect=false;
        plan.reason="insufficient spendable XP ("+effectiveXp+" < "+plan.targetXp+") and no net-positive sources available";
    }
    return plan;
}

boolean smmYetiMayamFurReady(string usedSymbols,SmmRPResource [string] pools,SmmRPReservation [int] holds,string owner) {
    string used=","+usedSymbols+",";
    foreach sym in $strings[fur,meat,wall,yam4] {
        if (used.contains_text(","+sym+",")) return false;
        if (smmRPSpendable("mayam."+sym,owner,pools,holds)<1) return false;
    }
    return true;
}

boolean smmYetiMayamFurReady(SmmRPResource [string] pools,SmmRPReservation [int] holds,string owner) {
    return smmYetiMayamFurReady(get_property("_mayamSymbolsUsed"),pools,holds,owner);
}

SmmYetiState smmYetiLiveState(float drinkExtraAdv) {
    SmmYetiState s;
    if (my_id()<1) return s;
    familiar yeti=$familiar[Cooler Yeti];
    s.owned=have_familiar(yeti);
    s.enabled=get_property("smm.IR.yeti")!="false";
    s.xp=s.owned ? yeti.experience : 0;
    s.reserve=smmYetiReserveNow();
    SmmRPResource [string] pools=smmRPLiveResources();
    SmmRPReservation [int] holds=smmRPReservations();
    string owner=smmRPOwner();
    s.spendableXp=smmRPSpendable("yeti.xp",owner,pools,holds);
    s.adventuresUsed=get_property("_coolerYetiAdventures").to_boolean();
    s.activeMode=get_property("coolerYetiMode");
    s.lookingCoolTurns=have_effect($effect[Looking Cool]);
    s.adventuresRemaining=my_adventures();
    s.turnValue=max(0.0,smmYetiSettingFloat("smm.TurnValue",6000.0));
    s.drinkExtraAdv=drinkExtraAdv;
    s.lookingCoolMeatPerTurn=max(0.0,smmYetiSettingFloat("smm.yeti.lookingCoolMeatPerTurn",250.0));

    s.mayamOwned=(item_amount($item[Mayam Calendar])+equipped_amount($item[Mayam Calendar]))>0;
    s.mayamFurReady=s.mayamOwned && smmYetiMayamFurReady(pools,holds,owner);
    s.mayamFurOppCost=max(0.0,smmYetiSettingFloat("smm.yeti.mayamOppCost",0.0));

    s.aprilingHelmetOwned=available_amount($item[Apriling band helmet])>0;
    s.piccoloOwned=available_amount($item[Apriling band piccolo])>0;
    s.aprilingInstrumentsUsed=get_property("_aprilBandInstruments").to_int();
    s.piccoloUsesUsed=get_property("_aprilBandPiccoloUses").to_int();
    s.piccoloSlotOppCost=max(0.0,smmYetiSettingFloat("smm.yeti.piccoloSlotOppCost",20000.0));
    s.piccoloPlayOppCost=max(0.0,smmYetiSettingFloat("smm.yeti.piccoloPlayOppCost",0.0));

    s.heartstoneWearable=available_amount($item[Heartstone])>0 && can_equip($item[Heartstone]);
    s.heartstonePalsUnlocked=get_property("heartstonePalsUnlocked").to_boolean();
    s.heartstonePalsSpendable=smmRPSpendable("heart.pals",owner,pools,holds);
    s.bestPalsTurns=have_effect($effect[Best Pals]);
    s.heartstonePalsMpCost=mp_cost(to_skill(7590));
    s.availableMp=my_mp();
    s.mpValue=max(0.0,smmYetiSettingFloat("smm.IR.mpValue",1.0));

    // Diet-time live supply is strictly 0-turn (Mayam fur + Apriling piccolo, up to 220 fxp/day);
    // combat-based free-fight + Heartstone: BUDS planning is modeled in smmYetiPlan() for combat callers.
    s.compatibleFreeFights=0;
    s.freeFightBaseFxp=2;
    s.freeFightDisplacedMeat=max(0.0,smmYetiSettingFloat("smm.yeti.freeFightDisplacedMeat",1200.0));
    return s;
}

boolean smmYetiWantsAprilingPiccolo() {
    if (my_id()<1) return false;
    SmmYetiState s=smmYetiLiveState(smmYetiDefaultDrinkAdv());
    if (!s.owned || !s.enabled || s.piccoloOwned || s.adventuresUsed) return false;
    SmmYetiPlan plan=smmYetiPlan(s);
    foreach i, src in plan.picked if (src.id=="apriling.piccolo" && src.needAcquire) return true;
    return false;
}

// Evening Mayam banking: even after today's booze is doubled (e.g., 800 -> 400 XP),
// redirect fur (+100 fxp) to Cooler Yeti instead of a capped Pocket Professor whenever
// Yeti is below its next-day 400 + reserve target and fur's opp cost is net-positive.
boolean smmYetiWantsMayamFur() {
    if (my_id()<1) return false;
    SmmYetiState s=smmYetiLiveState(smmYetiDefaultDrinkAdv());
    if (!s.owned || !s.enabled || !s.mayamOwned || !s.mayamFurReady) return false;
    int target=400+max(400,s.reserve);
    if (s.xp>=target) return false;
    float advPerFxp=smmYetiAdventuresValue(s.drinkExtraAdv,s.turnValue)/400.0;
    return advPerFxp>0.0 && (max(0.0,s.mayamFurOppCost)/100.0)<advPerFxp;
}

SmmYetiPlan smmYetiSupply(float drinkExtraAdv) {
    SmmYetiState state=smmYetiLiveState(drinkExtraAdv);
    SmmYetiPlan plan=smmYetiPlan(state);
    if (my_id()<1 || current_round()>0 || handling_choice() || count(plan.picked)==0) {
        if (plan.deficit>0) { plan.admitAdventures=false; plan.admitEffect=false; }
        return plan;
    }

    familiar yeti=$familiar[Cooler Yeti];
    familiar previous=my_familiar();
    item previousGear=equipped_item($slot[familiar]);
    string script=get_property("familiarScript");
    boolean ranAny;
    SmmRPLease lease=smmRPBegin(smmRPOwner());
    try {
        set_property("familiarScript","");
        foreach i, src in plan.picked {
            if (current_round()>0 || handling_choice()) break;
            if (src.id=="mayam.fur") {
                SmmRPResource [string] pools=smmRPLiveResources();
                SmmRPReservation [int] holds=smmRPReservations();
                if (!smmYetiMayamFurReady(pools,holds,smmRPOwner())) continue;
                if (use_familiar(yeti) && my_familiar()==yeti && cli_execute("mayam rings fur meat wall yam")) {
                    visit_url("familiar.php");
                    ranAny=true;
                }
            } else if (src.id=="apriling.piccolo") {
                if (src.needAcquire && !have_item($item[Apriling band piccolo]) && get_property("_aprilBandInstruments").to_int()<2) {
                    cli_execute("apriling piccolo");
                }
                if (!have_item($item[Apriling band piccolo])) continue;
                if (!use_familiar(yeti) || my_familiar()!=yeti) continue;
                int playsWanted=src.units;
                for p from 1 upto playsWanted {
                    int beforeUses=get_property("_aprilBandPiccoloUses").to_int();
                    if (beforeUses>=3 || current_round()>0 || handling_choice()) break;
                    visit_url("inventory.php?pwd="+my_hash()+"&iid="+$item[Apriling band piccolo].to_int()+"&action=aprilplay",false,false);
                    if (get_property("_aprilBandPiccoloUses").to_int()<=beforeUses) break;
                    ranAny=true;
                }
                visit_url("familiar.php");
            } else if (src.id=="heartstone.buds") {
                if (available_amount($item[Heartstone])>0 && can_equip($item[Heartstone])
                    && get_property("heartstonePalsUnlocked").to_boolean()
                    && have_effect($effect[Best Pals])==0
                    && smmRPSpendable("heart.pals",smmRPOwner(),smmRPLiveResources(),smmRPReservations())>0) {
                    if (smmRPUseSkill(1,to_skill(7590))) ranAny=true;
                }
            }
        }
    } finally {
        try {
            if (current_round()==0 && !handling_choice()) {
                boolean restored=use_familiar(previous);
                if (restored && equipped_item($slot[familiar])!=previousGear) equip($slot[familiar],previousGear);
                if (!restored || equipped_item($slot[familiar])!=previousGear)
                    abort("Cooler Yeti: could not restore the previous familiar and gear after XP supply.");
            }
        } finally {
            set_property("familiarScript",script);
            smmRPFinish(lease);
        }
    }
    SmmYetiPlan finalPlan=ranAny ? smmYetiPlan(smmYetiLiveState(drinkExtraAdv)) : plan;
    // Admission for immediate smmYetiPrepare() must reflect actual post-supply spendable XP,
    // never pre-execution projectedXp (e.g., if a source failed or only partially ran).
    if (finalPlan.deficit>0) {
        finalPlan.admitAdventures=false;
        finalPlan.admitEffect=false;
    }
    return finalPlan;
}

boolean smmYetiPrepare(string mode) {
    familiar yeti=$familiar[Cooler Yeti];
    int reserve=smmYetiReserveNow();
    if (my_id()<1 || get_property("smm.IR.yeti")=="false" || !have_familiar(yeti)
        || current_round()>0 || handling_choice() || get_property("coolerYetiMode")!=""
        || (mode=="adventures" && get_property("_coolerYetiAdventures").to_boolean())) return false;
    int spendable=smmRPSpendable("yeti.xp",smmRPOwner(),smmRPLiveResources(),smmRPReservations());
    if (!smmYetiAffordable(min(yeti.experience,spendable),reserve,mode)) return false;
    familiar previous=my_familiar(); item previousGear=equipped_item($slot[familiar]);
    string script=get_property("familiarScript");
    int turns=total_turns_played(); int adv=my_adventures(); int meat=my_meat(); int xp=yeti.experience;
    boolean prepared;
    try {
        set_property("familiarScript","");
        if (use_familiar(yeti)) {
            string page=visit_url("main.php?talktoyeti=1");
            int option=smmYetiOption(page,mode);
            int spendableNow=smmRPSpendable("yeti.xp",smmRPOwner(),smmRPLiveResources(),smmRPReservations());
            if (handling_choice() && last_choice()==1560 && option>0
                && smmYetiAffordable(min(yeti.experience,spendableNow),reserve,mode)) {
                run_choice(option);
                visit_url("familiar.php"); // refresh the XP spent, not just the mode flag
                prepared=get_property("coolerYetiMode")==mode && yeti.experience==xp-smmYetiCost(mode)
                    && (mode!="adventures" || get_property("_coolerYetiAdventures").to_boolean());
            }
        }
    } finally {
        try {
            if (handling_choice() && last_choice()==1560) run_choice(1);
            if (current_round()==0 && !handling_choice()) {
                if (!use_familiar(previous) || equipped_item($slot[familiar])!=previousGear)
                    abort("Cooler Yeti: could not restore the previous familiar and gear.");
            }
        } finally { set_property("familiarScript",script); }
    }
    if (total_turns_played()!=turns || my_adventures()!=adv || my_meat()!=meat || current_round()>0 || handling_choice())
        abort("Cooler Yeti: unexpected resource change or unfinished encounter.");
    if (!prepared && yeti.experience!=xp) abort("Cooler Yeti: XP was spent without the expected preparation receipt.");
    return prepared;
}
