import <smmUtils.ash>
import <smmDailyPolicy.ash>
import <smmMuseumPolicy.ash>
import <smmSpend.ash>
import <smmTargets.ash>
import <smmMobius.ash>
import <smmConditionalDrops.ash>
import <smmCodpiece.ash>
import <smmBaseball.ash>

// Executable, incremental aftercore route. Prices are estimates, not booked sales.
string __smm_iotm_route_version = "1.1";

record SmmIRWork {
    string kind;
    item product;
    item ingredient1;
    item ingredient2;
    item ingredient3;
    skill cast;
    familiar companion;
    item companion_equipment;
    location zone;
    monster foe;
    string parameters;
    string counter;
    int choice_id;
    int option;
    int allowed_turns;
    int expected_adventures;
    string why;
    string expect;
    // Copies to make or buy in one worker call; 0 means a single copy.
    int batch;
};

record SmmIRGear {
    familiar companion;
    item [slot] gear;
    item [familiar] familiar_gear;
};

record SmmIRGardenPoint {
    int id;
    int x;
    int y;
    string kind;
    string label;
    boolean done;
    boolean reachable;
};

record SmmIRResult {
    boolean attempted;
    boolean success;
    int turns;
    int adventures_gained;
    int meat_delta;
    string reason;
    string displayed;
};

SmmRPAction [string] smmIRActions;
SmmIRWork [string] smmIRWorkers;
string [string] smmIRWhy;
string [string] smmIRExpect;
string [string] smmIRThen;
float [item] smmIRPrices;
float [item] smmIRReplacementPrices;
SmmNRMarket [item] smmIRMarkets;
boolean smmIRShopStockLoaded;
boolean smmIRMarketTestMode;
int [item] smmIRTestStock;
boolean smmIRPropTestMode;
string [string] smmIRTestProps;
boolean smmIRQuoteTestMode;
int [item] smmIRTestQuotes;
boolean [string] smmIRBlocked;
boolean [location] smmIRZones;
string [int] smmIRNotes;
SmmIRGardenPoint [int] smmIRGarden;
string smmIRInventory;
boolean smmIRDiscovered;
boolean smmIRBaseballLinkRefreshed;
string smmIRBaseballInventory;
boolean smmIRNoPaidTurns;
string smmIROwner = "iotm.route";
int smmIRQuotes;
// Read-only pool snapshot shared by the candidate generators of one planning
// pass. Valid only while smmIRGenerate runs; workers always read live state.
SmmRPResource [string] smmIRPoolSnapshot;
boolean smmIRPoolSnapshotValid;

SmmRPResource [string] smmIRPools() {
    if (smmIRPoolSnapshotValid) return smmIRPoolSnapshot;
    return smmRPLiveResources();
}
float smmIRSelectedLoss;
string smmIRChosenGarden;
boolean smmIRCandidatesPruned;

string smmIRGetProp(string key) {
    if (smmIRPropTestMode) return (smmIRTestProps contains key) ? smmIRTestProps[key] : "";
    return get_property(key);
}

float smmIRSetting(string name, float fallback) {
    string value=smmIRGetProp("smm.IR."+name);
    return value == "" ? fallback : value.to_float();
}

boolean smmIREnabled() { return get_property("smm.IR.enabled") != "false"; }

float smmIRTurnValue() { return max(0,kTurnValue.to_float()); }

int smmIRMPAvailable() {
    return max(0,smmRPSpendable("mp.current",smmIROwner,smmIRPools(),smmRPReservations())
        -max(0,smmIRSetting("mpReserve",30).to_int()));
}

int smmIRExplicitMP(SmmIRWork work) {
    if (work.cast==$skill[none]) return 0;
    // Dispatch casts once, or queues a combat intent cleared after its first
    // use. Ordinary kill/setup skills need an encounter-specific model.
    return max(0,mp_cost(work.cast));
}

int smmIRPaidRemaining() {
    int used=get_property("smm.IR.epoch")==smmRPEpoch() ? get_property("smm.IR.paidTurns").to_int() : 0;
    // The overdrunk pass allows item-started locket fights within the daily budget.
    if (smmIRNoPaidTurns && my_inebriety()<=inebriety_limit()) return 0;
    // No cap unless smm.IR.maxPaidTurns is set: the adventures left are the only limit.
    string cap=get_property("smm.IR.maxPaidTurns");
    int available=smmRPSpendable("turns.paid",smmIROwner,smmIRPools(),smmRPReservations());
    if (cap=="") return available;
    return min(available,max(0,cap.to_int()-used));
}

void smmIRAccountTurns(int turns) {
    if (get_property("smm.IR.epoch") != smmRPEpoch()) {
        set_property("smm.IR.epoch",smmRPEpoch()); set_property("smm.IR.paidTurns",0);
    }
    set_property("smm.IR.paidTurns",get_property("smm.IR.paidTurns").to_int()+max(0,turns));
}

// Wrappers are the boundary replaced by the isolated regression harness.
string smmIRVisit(string url) { return visit_url(url); }
boolean smmIRCast(skill sk) {
    return sk!=$skill[none] && have_skill(sk) && mp_cost(sk)<=smmIRMPAvailable() && smmRPUseSkill(1,sk);
}
int smmIRQuote(item it) {
    if (smmIRQuoteTestMode && (smmIRTestQuotes contains it)) return smmIRTestQuotes[it];
    return mall_price(it);
}
int smmIRTurns() { return my_turncount(); }
boolean smmIRWaterReady(location zone) {
    if (zone.environment!="underwater" && get_property("_seadentWaveZone")!=zone.to_string()) return true;
    return have_effect($effect[Fishy])>0 && breatheWaterTurns()>0
        && (my_familiar()==$familiar[none] || familiarBreatheWaterTurns(my_familiar())>0);
}
boolean smmIRAdventure(location zone) {
    if (!smmIRWaterReady(zone)) return false;
    string mobius=get_property("choiceAdventure1562");
    boolean went;
    try {
        set_property("choiceAdventure1562",0);
        went=adv1(zone,-1,"");
        // A ring noncombat is a free interruption. Resolve its exact offered
        // labels, then try the planned encounter once, never fish in a loop.
        if (handling_choice() && last_choice()==1562 && smmMobiusHandle()) went=adv1(zone,-1,"");
        if (handling_choice() && last_choice()==1562) smmMobiusHandle();
    } finally { set_property("choiceAdventure1562",mobius); }
    return went;
}
void smmIRSetAutoAttack(int attack) { set_auto_attack(attack); }
boolean smmIRCreate(int copies, item it) {
    string [string] saved;
    foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|buyScript|autoBuyPriceLimit","\\|")
        saved[prop]=get_property(prop);
    try {
        set_property("autoSatisfyWithMall","false");
        set_property("autoSatisfyWithNPCs","false");
        set_property("autoSatisfyWithCoinmasters","false");
        set_property("buyScript","");
        set_property("autoBuyPriceLimit","-1");
        return create(copies,it);
    } finally {
        foreach prop, value in saved set_property(prop,value);
    }
}

boolean smmIROwnedRetrieve(int copies, item it) {
    string [string] saved;
    foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|buyScript|autoBuyPriceLimit","\\|")
        saved[prop]=get_property(prop);
    try {
        set_property("autoSatisfyWithMall","false");
        set_property("autoSatisfyWithNPCs","false");
        set_property("autoSatisfyWithCoinmasters","false");
        set_property("buyScript","");
        set_property("autoBuyPriceLimit","-1");
        return retrieve_item(copies,it);
    } finally {
        foreach prop, value in saved set_property(prop,value);
    }
}

// buy_price() reports 0 for coinmasters defined by shop rows (Interesting Coin,
// knucklebones, embers). Fall back to the row's single currency cost.
int smmIRShopPrice(coinmaster shop, item it) {
    int price=buy_price(shop,it);
    if (price>0 || it==$item[none]) return price;
    int [item] costs=sell_cost(shop,it);
    if (count(costs)!=1) return 0; // mixed-currency rows are not priced here
    foreach currency, amount in costs price=amount;
    return price;
}

// Guard Museum replacement prices against troll mall listings (e.g. mermaid's
// purse listed at 666,666 vs verified Pricegun average / autosell). Explicit
// museumCopyValue.<id> overrides still win; otherwise cap live quotes by
// smmPriceCap(verifiedAvg) when a verified Pricegun average is available.
int smmIRReplacementPriceFrom(int quote, boolean hasOverride, int overrideVal, float verifiedAvg) {
    if (hasOverride) return max(0, overrideVal);
    int base = max(0, quote);
    if (base <= 0) return 0;
    if (verifiedAvg > 0.0) return min(base, smmPriceCap(verifiedAvg));
    return base;
}

// Production replacement-price resolver: honors explicit smm.IR.museumCopyValue.<id>
// overrides, else caps tradeable live quotes with smmPriceCap(verifiedAvg)
// from smmIRMarkets or already-cached smmPGResponses (zero new Pricegun calls).
int smmIRResolveReplacementPrice(item it, int quote, string explicitOverride) {
    if (it == $item[none]) return 0;
    string trimmedOv = replace_all(create_matcher("^\\s+|\\s+$", explicitOverride), "");
    boolean hasOv = trimmedOv != "";
    if (!hasOv && quote <= 0) return 0;
    int ovVal = hasOv ? trimmedOv.to_int() : 0;
    float verifiedAvg = 0.0;
    if (it.tradeable && !hasOv) {
        if (smmIRMarkets contains it && smmIRMarkets[it].valid && smmIRMarkets[it].price > 0) {
            verifiedAvg = smmIRMarkets[it].price.to_float();
        } else {
            smmPGLoad();
            int id = it.to_int();
            if (smmPGResponses contains id) verifiedAvg = smmPricegunParseAverage(smmPGResponses[id], id);
        }
    }
    return smmIRReplacementPriceFrom(quote, hasOv, ovVal, verifiedAvg);
}

int smmIRResolveReplacementPrice(item it, int quote) {
    if (it == $item[none]) return 0;
    return smmIRResolveReplacementPrice(it, quote, smmIRGetProp("smm.IR.museumCopyValue." + it.to_int()));
}

// Guard a tradeable live mall quote against troll listings using smmIRMarkets
// or already-cached smmPGResponses (zero new Pricegun HTTP fetches).
int smmIRGuardedMallQuote(item it, int quote) {
    if (it == $item[none] || !it.tradeable || quote <= 0) return 0;
    return smmIRResolveReplacementPrice(it, quote, "");
}

float smmIRSaleValue(item it) {
    if (it == $item[none]) return 0;
    if (smmIRPrices contains it) return smmIRPrices[it];
    if (smmIRMarketTestMode) { smmIRPrices[it]=max(0,autosell_price(it)); smmIRReplacementPrices[it]=0; return smmIRPrices[it]; }
    float value=max(0,autosell_price(it));
    int quote;
    int guardedQuote;
    // Conversion quotes remain opportunity costs for inputs. Surplus reward
    // valuation below does not book an unexecuted conversion as sale proceeds.
    if (!it.tradeable)
        value=max(value,smmItemLiquidValue(it)*min(1.0,max(0.0,smmIRSetting("saleDiscount",0.8))));
    if (it.tradeable) {
        if (smmIRQuotes<max(0,smmIRSetting("maxQuotes",150).to_int())) { quote=smmIRQuote(it); smmIRQuotes+=1; }
        guardedQuote = smmIRGuardedMallQuote(it, quote);
        // A minimum-price listing is not evidence that an unlimited amount sells.
        if (guardedQuote > max(100,2*autosell_price(it)))
            value=max(value,guardedQuote*min(1.0,max(0.0,smmIRSetting("saleDiscount",0.8))));
    }
    string explicitOv = replace_all(create_matcher("^\\s+|\\s+$", smmIRGetProp("smm.IR.museumCopyValue." + it.to_int())), "");
    if (explicitOv != "") smmIRReplacementPrices[it] = max(0, explicitOv.to_int());
    if (smmPricegunSkipMemo()) return value;
    if (explicitOv == "") smmIRReplacementPrices[it] = guardedQuote;
    smmIRPrices[it]=value;
    return value;
}

SmmNRMarket smmIRMarket(item it) {
    if (smmIRMarkets contains it) return smmIRMarkets[it];
    SmmNRMarket market;
    if (!it.tradeable || smmIRMarketTestMode) { smmIRMarkets[it]=market; return market; }
    // Reuse a quote already fetched by spending policy. Otherwise the HTTP
    // request shares the route's existing lookup ceiling with mall quotes.
    // An answer Pricegun already gave today, as this runtime holds it (the day
    // file as loaded, plus later answers and re-reads), costs no request, so
    // only a likely live lookup counts against the ceiling. One saved by
    // another runtime since may still count: the safe side.
    smmPGLoad();
    boolean needsFetch = !(smmSpendAverages contains it) && !smmPricegunAnswered(it) && smmPricegunContext() != "cacheonly";
    if (needsFetch) {
        if (!smmPGAdmitNow(smmPricegunContext())) {
            // Reserve-floor / tier denial: never consume smmIRQuotes or sticky-memoize an empty market.
            string cached = (smmSpendMarketResponses contains it) ? smmSpendMarketResponses[it] : smmPricegunCachedResponse(it);
            if (cached == "") return market;
            int cachedAvg = floor(smmPricegunParseAverage(cached, it.to_int()));
            market = smmNRMarketFrom(cached, cachedAvg, now_to_int()/86400000);
            if (market.volume < smmSpendMinSales()) market.valid = false;
            return market;
        }
        if (smmIRQuotes >= max(0, smmIRSetting("maxQuotes", 150).to_int())) { smmIRMarkets[it]=market; return market; }
    }
    int reqBefore = smmPGRequests;
    int average = floor(smmSpendAveragePrice(it));
    boolean skipMemo = smmPricegunSkipMemo();
    if (smmPGRequests > reqBefore) smmIRQuotes += (smmPGRequests - reqBefore);
    string response = (smmSpendMarketResponses contains it) ? smmSpendMarketResponses[it] : smmPricegunCachedResponse(it);
    market = smmNRMarketFrom(response, average, now_to_int()/86400000);
    if (market.volume < smmSpendMinSales()) market.valid = false;
    if (!skipMemo) smmIRMarkets[it]=market;
    return market;
}

int smmIRResaleStock(item it) {
    if (smmIRMarketTestMode) return max(0,smmIRTestStock[it]);
    if (!smmIRShopStockLoaded) { int [item] listed=get_shop(); smmIRShopStockLoaded=true; }
    // Existing case copies do not compete for sales; worn and shop stock do.
    return max(0,item_amount(it)+closet_amount(it)+storage_amount(it)+shop_amount(it)+equipped_amount(it,true));
}

int smmIRSaleCapacity(item it) {
    SmmNRMarket market=smmIRMarket(it);
    if (!market.valid) return 0;
    return smmDailyLiquidCapacity(market.volume,smmEconLiquidHorizonDays(),smmEconMarketShare());
}

float smmIROwnSurplusValue(item it, int quantity) {
    if (it==$item[none] || quantity<=0) return 0;
    float quoted=smmIRSaleValue(it);
    // A conversion quote is input opportunity cost, not evidence that an
    // untradeable output has already been converted and sold.
    if (!it.tradeable) return quantity*max(0,autosell_price(it));
    SmmNRMarket market=smmIRMarket(it);
    int price=market.valid ? floor(min(quoted,market.price)) : autosell_price(it);
    return smmDailyLiquidValue(quantity,smmIRResaleStock(it),smmIRSaleCapacity(it),price,autosell_price(it));
}

// Statuary chunks, by themselves or combined (a free multi-use): the most one
// chunk brings. Products and the chunks each takes, from KoLmafia's concoctions.
int [item] kSmmIRChunkUses = {$item[partial tombstone]:3, $item[giant stonefruit]:5, $item[bed of stone roses]:11, $item[wide-eyed cherub statue]:23};
float smmIRChunkValue(float own, float [item] products) {
    float best=own;
    foreach it, chunks in kSmmIRChunkUses best=max(best,products[it]/chunks);
    return best;
}

// The whole products some chunks make, plus the leftover chunks' share of the next one.
float smmIRChunkShare(float whole, float withNext, int leftover, int chunks) {
    return whole+max(0,withNext-whole)*leftover/to_float(chunks);
}

float smmIRSurplusValue(item it, int quantity) {
    if (it==$item[none] || quantity<=0) return 0;
    if (it==$item[statuary chunk]) {
        float [item] products;
        foreach product, chunks in kSmmIRChunkUses {
            int whole=quantity/chunks;
            float worth=smmIRChunkShare(smmIRSurplusValue(product,whole),smmIRSurplusValue(product,whole+1),quantity%chunks,chunks);
            products[product]=worth*chunks/to_float(quantity);
        }
        return quantity*smmIRChunkValue(smmIROwnSurplusValue(it,quantity)/quantity,products);
    }
    return smmIROwnSurplusValue(it,quantity);
}

float smmIRRewardValue(item it, int quantity) {
    if (it==$item[none] || quantity<=0) return 0;
    float quoted=smmIRSaleValue(it);
    int direct;
    if (smmMuseumEnabled() && smmIRReplacementPrices[it]>0) {
        SmmMuseumGoal goal=smmMuseumGoal(it);
        if (goal.known) direct=min(quantity,smmMuseumMissing(it,goal));
    }
    return direct*max(quoted,smmIRReplacementPrices[it])+smmIRSurplusValue(it,quantity-direct);
}

float smmIRRewardValue(item it) { return smmIRRewardValue(it,1); }

float smmIRInputValue(item it, int quantity) {
    if (it==$item[none] || quantity<1) return 0;
    float sale=smmIRSaleValue(it);
    return smmMuseumInput(it,quantity,sale,smmIRReplacementPrices[it]);
}

float smmIRInputValue(item it) { return smmIRInputValue(it,1); }

// The copies the route keeps back before using an item: smm.IR.keepItem, the
// Museum's operating keep and copies held for an unranked deposit.
int smmIRConsumeKeep(item it) {
    int keep=max(0,smmIRSetting("keepItem."+it.to_int(),0).to_int());
    if (smmMuseumEnabled()) keep=max(keep,max(smmMuseumConsumptionReserve(it),smmMuseumKeep(it)));
    return max(keep,smmMuseumCraftHeld(it));
}
boolean smmIRMayConsume(item it, int amount) {
    if (it==$item[none]) return false;
    if (item_amount(it)-smmIRConsumeKeep(it)<amount) return false;
    // A copy the case still needs is used only when it can be bought back.
    // A paused item needs none past its pause (smmMuseumNeedsCopy, #590).
    if (smmMuseumNeedsCopy(it)) {
        smmIRSaleValue(it);
        if (smmIRReplacementPrices[it]<=0) return false;
    }
    return true;
}

// Owned familiars, listed once per route run (reset with smmIRDiscovered) so
// the per-step gear snapshot does not walk every familiar in the game.
familiar [int] smmIROwnedFamiliars;

familiar [int] smmIRFamiliars() {
    if (count(smmIROwnedFamiliars)==0)
        foreach fam in $familiars[] if (have_familiar(fam)) smmIROwnedFamiliars[count(smmIROwnedFamiliars)]=fam;
    return smmIROwnedFamiliars;
}

SmmIRGear smmIRSaveGear() {
    SmmIRGear state;
    state.companion=my_familiar();
    foreach sl in $slots[hat,weapon,off-hand,shirt,pants,back,acc1,acc2,acc3,familiar]
        state.gear[sl]=equipped_item(sl);
    foreach i, fam in smmIRFamiliars() state.familiar_gear[fam]=familiar_equipped_equipment(fam);
    return state;
}

boolean smmIRRestoreGear(SmmIRGear state) {
    boolean ok=true;
    if (my_familiar()!=state.companion) ok=use_familiar(state.companion) && ok;
    if (equipped_item($slot[weapon])!=state.gear[$slot[weapon]] || equipped_item($slot[off-hand])!=state.gear[$slot[off-hand]]) {
        ok=equip($slot[off-hand],$item[none]) && ok;
        ok=equip($slot[weapon],state.gear[$slot[weapon]]) && ok;
        ok=equip($slot[off-hand],state.gear[$slot[off-hand]]) && ok;
    }
    foreach sl in $slots[hat,shirt,pants,back,acc1,acc2,acc3,familiar]
        if (equipped_item(sl)!=state.gear[sl]) ok=equip(sl,state.gear[sl]) && ok;
    // Verify all companions because Mafia may migrate familiar equipment;
    // inactive companions in case a user hook moved something.
    // An idle companion's gear does not affect the next fight, so a refusal
    // there is a warning, not a failed restore. KoL refused to put the toy
    // Cupid bow back on the Stooper after the Cupid step (2026-12-04), which
    // stopped the route.
    foreach fam, it in state.familiar_gear if (fam!=state.companion && familiar_equipped_equipment(fam)!=it)
        if (!equip(fam,it)) print("IoTM route: could not put " + it + " back on " + fam + "; it stays where it is", "orange");
    return ok;
}

void smmIRStoreGear(SmmIRGear state) {
    string packed="active="+state.companion.to_int()+"|";
    foreach sl, it in state.gear packed+="slot."+sl+"="+it.to_int()+"|";
    foreach fam, it in state.familiar_gear packed+="fam."+fam.to_int()+"="+it.to_int()+"|";
    set_property("smm.IR.pendingGear",packed);
}

boolean smmIRRestorePendingGear() {
    string packed=get_property("smm.IR.pendingGear");
    if (packed=="") return true;
    if (handling_choice() || current_round()>0) return false;
    SmmIRGear state; boolean active;
    foreach i, entry in split_string(packed,"\\|") {
        string [int] fields=split_string(entry,"=");
        if (count(fields)!=2) continue;
        if (fields[0]=="active") { state.companion=to_familiar(fields[1].to_int()); active=true; }
        if (fields[0].starts_with("slot.")) state.gear[to_slot(substring(fields[0],5))]=to_item(fields[1].to_int());
        if (fields[0].starts_with("fam.")) state.familiar_gear[to_familiar(substring(fields[0],4).to_int())]=to_item(fields[1].to_int());
    }
    if (!active || count(state.gear)!=10) abort("Incomplete saved IoTM outfit; inspect smm.IR.pendingGear before restoring manually.");
    string [string] acquisition;
    foreach i, prop in split_string("autoSatisfyWithMall|autoSatisfyWithNPCs|autoSatisfyWithCoinmasters|autoSatisfyWithStash|autoSatisfyWithShop","\\|") {
        acquisition[prop]=get_property(prop); set_property(prop,false);
    }
    boolean restored;
    try { restored=smmIRRestoreGear(state); }
    finally { foreach prop, value in acquisition set_property(prop,value); }
    if (restored) set_property("smm.IR.pendingGear","");
    return restored;
}

// A copy in The Eternity Codpiece's gem slots is neither worn nor wearable (#642).
boolean smmIREquip(item it) {
    if (smmWornAmount(it)>0) return true;
    string held=smmCodpieceHeldNote(it);
    if (held!="") { print(held,"orange"); return false; }
    if (smmWearableAmount(it)<1 || !can_equip(it)) return false;
    return smmIROwnedRetrieve(1,it) && equip(it);
}

string smmIRHidden(string html, string name) {
    matcher inputs=create_matcher("(?is)<input\\b[^>]*>",html);
    while (inputs.find()) {
        string tag=inputs.group(0);
        matcher n=create_matcher("(?i)\\bname\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s>]+))",tag);
        if (!n.find()) continue;
        string key=n.group(1)+n.group(2)+n.group(3);
        if (key!=name) continue;
        matcher v=create_matcher("(?i)\\bvalue\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s>]+))",tag);
        return v.find() ? entity_decode(v.group(1)+v.group(2)+v.group(3)) : "";
    }
    return "";
}

string smmIRUseLink(string inventory, item it) {
    matcher row=create_matcher("(?is)\\bid\\s*=\\s*[\"']?ic"+it.to_int()+"\\b(.*?)(?=\\bid\\s*=\\s*[\"']?ic[0-9]+\\b|$)",inventory);
    if (!row.find()) return "";
    matcher link=create_matcher("(?is)<a\\b[^>]*href\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)'|([^\\s>]+))[^>]*>\\s*(?:use|play ball|dig|shower|drink)\\s*</a>",row.group(1));
    while (link.find()) {
        string url=entity_decode(link.group(1)+link.group(2)+link.group(3));
        if (create_matcher("^(?:/?inventory|/?inv_use|/?main|/?choice)\\.php\\?",url).find()) return url;
    }
    return "";
}

SmmIRGardenPoint [int] smmIRParseGarden(string html) {
    SmmIRGardenPoint [int] points;
    matcher rows=create_matcher("(?s)\\{\"i\":([0-9]+),\"x\":([0-9]+),\"y\":([0-9]+),\"k\":\"([^\"]+)\",\"d\":([01]),\"label\":\"([^\"]*)\"",html);
    while (rows.find()) {
        SmmIRGardenPoint p;
        p.id=rows.group(1).to_int(); p.x=rows.group(2).to_int(); p.y=rows.group(3).to_int();
        p.kind=rows.group(4); p.done=rows.group(5)=="1"; p.label=rows.group(6);
        p.reachable=true; points[p.id]=p;
    }
    matcher forms=create_matcher("(?is)<form\\b[^>]*>.*?</form>",html);
    while (forms.find()) {
        string form=forms.group(0); string id=smmIRHidden(form,"rgpoi");
        if (id!="" && (points contains id.to_int())) points[id.to_int()].reachable=!create_matcher("(?i)\\bdisabled\\b",form).find();
    }
    return points;
}

void smmIRLeaveChoice(int id, int option) {
    if (handling_choice() && last_choice()==id) run_choice(option);
}

int smmIRSkeletonExitOption(string [int] options) {
    // Native SkeletonOfCrimboPastRequest.unequip exits with option 5. The
    // actual button says "Let's talk later", so searching for "leave" fails.
    string label=entity_decode(options[5]).to_lower_case();
    label=replace_all(create_matcher("^\\s+|\\s+$",label),"");
    return label=="let's talk later" ? 5 : 0;
}

boolean smmIROpenItem(item it, int choice) {
    if (handling_choice()) return last_choice()==choice;
    if (available_amount(it)<1 || !smmIROwnedRetrieve(1,it)) return false;
    string link=smmIRUseLink(smmIRInventory,it);
    if (link=="") {
        smmIRInventory=smmIRVisit("inventory.php?which=2");
        link=smmIRUseLink(smmIRInventory,it);
    }
    // Spade is an actual reusable item; other special links must come from the server.
    if (link=="" && it==$item[Archaeologist's Spade]) link="inv_use.php?whichitem="+it.to_int();
    if (link=="") return false;
    smmIRVisit(link);
    return handling_choice() && last_choice()==choice;
}

string smmIRAcornEffects(location zone) {
    foreach i, part in split_string(get_property("legendaryAcornsPlanted"),"\\|") {
        int colon=index_of(part,":");
        if (colon>=0 && substring(part,0,colon)==zone.to_string()) return substring(part,colon+1);
    }
    return "";
}

int smmIRAcornsToday(location zone) {
    foreach i, part in split_string(get_property("_legendaryAcornZonesToday"),"\\|") {
        int colon=index_of(part,":");
        if (colon>=0 && substring(part,0,colon)==zone.to_string()) return substring(part,colon+1).to_int();
    }
    return 0;
}

void smmIRNote(string message) {
    foreach i, text in smmIRNotes if (text==message) return;
    smmIRNotes[count(smmIRNotes)]=message;
}

void smmIRDiscover() {
    if (smmIRDiscovered) return;
    smmIRDiscovered=true;
    if (handling_choice() || current_round()>0) abort("Finish the current encounter before planning an IoTM route.");
    smmIRInventory=smmIRVisit("inventory.php?which=2");
    if (smmMuseumEnabled() && have_display()) smmIRVisit("managecollectionshelves.php");
    smmIRVisit("campground.php");
    if (item_amount($item[Interesting Coin])>smmIRSetting("coinReserve",10000000)) smmIRVisit("shop.php?whichshop=interesting");
    if (available_amount($item[combat lover's locket])>0) { smmIRVisit("inventory.php?reminisce=1"); smmIRLeaveChoice(1463,2); }
    location [int] choices={$location[The Oasis],$location[The Skeleton Store],$location[The Haunted Library],
        $location[The Haunted Ballroom],$location[The Haunted Wine Cellar],$location[The Haunted Laboratory]};
    string configured=get_property("smm.IR.locations");
    if (configured!="") {
        clear(choices);
        foreach i, name in split_string(configured,"\\|") choices[count(choices)]=to_location(name);
    }
    foreach i, zone in choices if (zone!=$location[none] && can_adventure(zone)) smmIRZones[zone]=true;
    if (my_location()!=$location[none] && can_adventure(my_location())) smmIRZones[my_location()]=true;
    if (available_amount($item[legendary acorndion])>0)
        smmIRVisit("desc_item.php?whichitem="+$item[legendary acorndion].descid);
    // Discover the existing garden only; never plant or replace a crop here.
    int [item] camp=get_campground();
    // A day pass opens a maze beside any other crop (garden.md R11, #597).
    if (((camp contains $item[black garden rose]) || get_property("_blackRoseGardenToday").to_boolean()) && my_inebriety()<=inebriety_limit()) {
        string page=smmIRVisit("campground.php?action=rosegarden");
        if (handling_choice() && last_choice()==1637) {
            smmIRGarden=smmIRParseGarden(page);
            smmIRLeaveChoice(1637,2);
        }
    }
    if (have_familiar($familiar[Skeleton of Crimbo Past])) {
        // Visiting through the coinmaster refreshes the rotating special in Mafia.
        smmIRVisit("main.php?talktosocp=1");
        if (handling_choice() && last_choice()==1567) {
            int exitOption=smmIRSkeletonExitOption(available_choice_options());
            if (exitOption>0) run_choice(exitOption);
        }
    }
}

boolean smmIRSkeleton(monster foe) { return foe.attributes.contains_text("SKELETON"); }

// KoLmafia's data gives the rose golem a "black rose key" (10565, an old quest
// item). The golem drops the black thorn key, which opens the maze's chests
// (docs/slot-plans/garden.md R10, #596).
item smmIRDropItem(monster foe, item listed) {
    return foe==$monster[rose golem] && listed==$item[black rose key] ? $item[black thorn key] : listed;
}

boolean smmIRSimpleLoot(monster foe) {
    foreach i, drop in item_drops_array(foe)
        if (drop.type=="c" || drop.type=="0" || drop.rate<=0) return false;
    return true;
}

float smmIRLoot(monster foe, float bonus, boolean forced) {
    float value;
    foreach i, drop in item_drops_array(foe) {
        if (drop.type=="p" || drop.type=="b" || drop.type=="a" || drop.type=="c" || drop.type=="0") continue;
        if (drop.type!="" && drop.type!="n" && drop.type!="f") continue;
        float chance=forced ? 1.0 : min(1.0,max(0.0,drop.rate*(drop.type=="f" ? 1 : 1+bonus/100.0)/100.0));
        value += chance*smmIRRewardValue(smmIRDropItem(foe,drop.drop));
    }
    return value;
}

float smmIRCashLoot(monster foe, float bonus) {
    float result;
    foreach i, drop in item_drops_array(foe) {
        if (drop.rate<=0 || (drop.type!="" && drop.type!="n" && drop.type!="f")) continue;
        float chance=min(1.0,drop.rate*(drop.type=="f" ? 1 : 1+bonus/100.0)/100.0);
        result+=chance*smmIRSurplusValue(smmIRDropItem(foe,drop.drop),1);
    }
    return result;
}

float smmIRBoneValue() {
    if (my_id()<1 || !have_familiar($familiar[Skeleton of Crimbo Past])) return 0;
    coinmaster shop=$coinmaster[Skeleton of Crimbo Past];
    item [int] goods={$item[Smoking Pope],$item[prize turkey],$item[medicinal gruel],to_item(get_property("_crimboPastDailySpecialItem").to_int())};
    string [int] flags={"_crimboPastSmokingPope","_crimboPastPrizeTurkey","_crimboPastMedicalGruel","_crimboPastDailySpecial"};
    int reserve=max(0,smmIRSetting("boneReserve",0).to_int());
    int demand; float floor=1000000000.0;
    foreach i, it in goods if (it!=$item[none] && !get_property(flags[i]).to_boolean()) {
        int cost=smmIRShopPrice(shop,it);
        if (cost>0) { demand+=cost; floor=min(floor,smmIRRewardValue(it)/cost); }
    }
    return demand>max(0,item_amount($item[knucklebone])-reserve) ? floor : 0;
}

float smmIRTurkeyRate(int weight) { return min(1.0,(24.0+max(0,weight)**0.5)/100.0); }
item smmIRTurkeyProduct(int index) {
    if (index==0 || index==4) return $item[whirled peas];
    if (index==5) return $item[piece of cake];
    if (index==7) return $item[peace shooter];
    return $item[none]; // random olives/drinks, HP/MP and buff get no invented cash premium
}

record SmmIRFamiliarQuote { boolean known; float items; float meat; int weight; };
SmmIRFamiliarQuote [string] smmIRFamiliarQuotes;
SmmIRFamiliarQuote smmIRFamiliarQuote(familiar fam,item eq) {
 SmmIRFamiliarQuote quote;
 if (fam==my_familiar() && eq==equipped_item($slot[familiar]))
  return new SmmIRFamiliarQuote(true,item_drop_modifier(),meat_drop_modifier(),familiar_weight(fam)+weight_adjustment());
 string key=fam.to_int()+":"+eq.to_int();
 if (smmIRPoolSnapshotValid && (smmIRFamiliarQuotes contains key)) return smmIRFamiliarQuotes[key];
 if (my_id()<1 || !have_familiar(fam) || numeric_modifier("Familiar Weight Percent")!=0) return quote;
 string equipment=eq==$item[none] ? "unequip familiar" : "equip familiar "+eq;
 if (!cli_execute("speculate familiar "+fam+";"+equipment+";quiet")) return quote;
 if (numeric_modifier("_spec","Familiar Weight Percent")!=0) return quote;
 quote.known=true; quote.items=numeric_modifier("_spec","Item Drop"); quote.meat=numeric_modifier("_spec","Meat Drop");
 quote.weight=max(1,familiar_weight(fam)+weight_adjustment()
     +numeric_modifier("_spec","Familiar Weight")-numeric_modifier("Familiar Weight")
     +numeric_modifier("_spec","Hidden Familiar Weight")-numeric_modifier("Hidden Familiar Weight"));
 if (smmIRPoolSnapshotValid) smmIRFamiliarQuotes[key]=quote;
 return quote;
}

// Feel Envy (Emotion Chip, three a day) makes a monster drop every item it has.
// The route's combat script skips the consult's own cast, so the route casts it
// itself, and only in the locket fight with the overdressed demon, whose ten
// pieces are all left to chance (workshed plan 3.4, #646). With the Sword of S
// Words out the drops are its target's, so it gets no cast.
boolean smmIREnvyWanted(monster foe, string source, familiar fam, boolean known, int used) {
    return source=="locket" && foe==$monster[overdressed demon] && fam!=$familiar[Sword of S Words] && known && used>=0 && used<3;
}
boolean smmIREnvyWanted(monster foe, string source, familiar fam) {
    return smmIREnvyWanted(foe,source,fam,have_skill($skill[Feel Envy]),get_property("_feelEnvyUsed").to_int());
}

float smmIRFamiliarBonus(monster foe, familiar fam, item eq,string source) {
    SmmIRFamiliarQuote quote=smmIRFamiliarQuote(fam,eq);
    if (!quote.known) return 0;
    int weight=quote.weight;
    float result=smmIRLoot(foe,quote.items,smmIREnvyWanted(foe,source,fam))+meat_drop(foe)*(1+quote.meat/100.0);
    float prospective=quote.items;
    foreach product, chance in smmCDChances(foe,source,prospective) result+=chance*smmIRRewardValue(product);
    monster target=to_monster(get_property("swordOfSWordsMonster").to_int());
    if (fam==$familiar[Sword of S Words] && target!=$monster[none] && target.copyable && foe.copyable && !foe.boss
        && get_property("_swordOfSWordsKills").to_int()<100) {
        if (!smmIRSimpleLoot(foe) || !smmIRSimpleLoot(target)) return 0;
        float item_bonus=quote.items;
        result-=smmIRLoot(foe,item_bonus,false); result+=smmIRLoot(target,item_bonus,false);
    }
    if (fam==$familiar[Robortender]) {
        // Price only the actual raw drop. Potential cocktail sales would also
        // require ingredients and crafting, which this familiar comparison lacks.
        item [phylum] drops=kRobortenderDrops();
        result+=roboDropChance()*smmIRRewardValue(drops[foe.phylum]);
    }
    if (fam==$familiar[Mini Kiwi]) result += min(1.0,weight*(eq==$item[aviator goggles] ? 0.0075 : 0.005))*smmIRRewardValue($item[mini kiwi]);
    if (fam==$familiar[Peace Turkey]) result+=smmIRTurkeyRate(weight)*smmIRRewardValue(smmIRTurkeyProduct(get_property("peaceTurkeyIndex").to_int()));
    if (fam==$familiar[Skeleton of Crimbo Past] && get_property("_knuckleboneDrops").to_int()<100 && smmIRSkeleton(foe))
        result += (eq==$item[small peppermint-flavored sugar walking crook] ? 1.0 : 0.9)*smmIRBoneValue();
    return result;
}

float smmIRFamiliarBonus(monster foe, familiar fam, item eq) { return smmIRFamiliarBonus(foe,fam,eq,""); }

SmmIRWork smmIRCombatLoadout(monster foe,string source,boolean replacements) {
    SmmIRWork work;
    work.companion=my_familiar(); work.companion_equipment=equipped_item($slot[familiar]);
    if (!replacements && work.companion==$familiar[Sword of S Words]) { work.companion=$familiar[none]; work.companion_equipment=$item[none]; }
    float best=smmIRFamiliarBonus(foe,work.companion,work.companion_equipment,source);
    familiar [int] families={$familiar[Robortender],$familiar[Mini Kiwi],$familiar[Skeleton of Crimbo Past],$familiar[Meat Shield Maiden],$familiar[Cooler Yeti],$familiar[Peace Turkey]};
    foreach i, fam in families if (have_familiar(fam)) {
        item eq=familiar_equipped_equipment(fam);
        float value=smmIRFamiliarBonus(foe,fam,eq,source);
        if (value>best) { best=value; work.companion=fam; work.companion_equipment=eq; }
    }
    if (replacements && have_familiar($familiar[Sword of S Words]) && get_property("_swordOfSWordsKills").to_int()<100
        && smmRPSpendable("sword.loot",smmIROwner,smmIRPools(),smmRPReservations())>0) {
        familiar fam=$familiar[Sword of S Words]; item eq=familiar_equipped_equipment(fam);
        float value=smmIRFamiliarBonus(foe,fam,eq,source);
        if (value>best) { work.companion=fam; work.companion_equipment=eq; }
    }
    return work;
}
SmmIRWork smmIRCombatLoadout(monster foe,string source) { return smmIRCombatLoadout(foe,source,true); }
SmmIRWork smmIRCombatLoadout(monster foe) { return smmIRCombatLoadout(foe,""); }

float smmIRCombatValue(monster foe, SmmIRWork gear) {
    return smmIRFamiliarBonus(foe,gear.companion,gear.companion_equipment,gear.kind);
}

SmmIRWork smmIRCopyWork(SmmIRWork source) {
    return new SmmIRWork(source.kind,source.product,source.ingredient1,source.ingredient2,source.ingredient3,
        source.cast,source.companion,source.companion_equipment,source.zone,source.foe,source.parameters,
        source.counter,source.choice_id,source.option,source.allowed_turns,source.expected_adventures,source.why,source.expect,source.batch);
}

boolean [item] smmIRExpectedOutputs(SmmIRWork work) {
    boolean [item] result;
    foreach product, chance in smmCDChances(work.foe,work.kind,0) if (chance>0) result[product]=true;
    if (work.kind=="ember.hulk") result[$item[embering hunk]]=true;
    boolean [monster] foes;
    if (work.foe!=$monster[none]) foes[work.foe]=true;
    if (work.kind=="farm" || work.kind=="acorn.block" || work.kind=="extra.acorn" || work.kind=="collection.farm")
        foreach foe, rate in appearance_rates(work.zone) if (foe!=$monster[none] && rate>0) foes[foe]=true;
    familiar companion=work.companion==$familiar[none] ? my_familiar() : work.companion;
    foreach foe in foes {
        monster loot=foe;
        if (work.kind!="sword.seed" && companion==$familiar[Sword of S Words] && foe.copyable && !foe.boss
            && get_property("_swordOfSWordsKills").to_int()<100 && to_monster(get_property("swordOfSWordsMonster").to_int())!=$monster[none])
            loot=to_monster(get_property("swordOfSWordsMonster").to_int());
        foreach i, drop in item_drops_array(loot) if (drop.rate>0 && (drop.type=="" || drop.type=="n" || drop.type=="f")) result[smmIRDropItem(loot,drop.drop)]=true;
        if (companion==$familiar[Robortender] && kRobortenderDrops()[foe.phylum]!=$item[none]) result[kRobortenderDrops()[foe.phylum]]=true;
        if (companion==$familiar[Mini Kiwi]) result[$item[mini kiwi]]=true;
        if (companion==$familiar[Peace Turkey]) {
            item product=smmIRTurkeyProduct(get_property("peaceTurkeyIndex").to_int());
            if (product!=$item[none]) result[product]=true;
        }
        if (companion==$familiar[Skeleton of Crimbo Past] && smmIRSkeleton(foe)) result[$item[knucklebone]]=true;
    }
    if (work.kind=="collection.farm" || work.kind=="pasta.summon" || work.kind=="garden.mushroom"
        || work.kind=="coin.buy" || work.kind=="bones.buy" || work.kind=="craft" || work.kind=="cupid.collect"
        || work.kind=="extra.coin.sale" || work.kind=="extra.coin.unique" || work.kind=="extra.coin.collection"
        || work.kind=="more.cast" || work.kind=="more.buy" || work.kind=="more.kiwi" || work.kind=="more.create"
        || work.kind=="more.photo" || work.kind=="more.catalogue" || work.kind=="more.shopgear" || (work.kind=="garden" && work.foe==$monster[none]))
        if (work.product!=$item[none]) result[work.product]=true;
    return result;
}

float smmIRMonsterProgress(monster foe, boolean forced) {
    float bonus;
    foreach i, drop in item_drops_array(foe) {
        if (drop.rate<=0 || (drop.type!="" && drop.type!="n" && drop.type!="f")) continue;
        float chance=forced ? 1.0 : min(1.0,drop.rate*(drop.type=="f" ? 1 : 1+item_drop_modifier()/100.0)/100.0);
        bonus+=chance*smmMuseumProgress(smmIRDropItem(foe,drop.drop),1);
    }
    return bonus;
}
float smmIRMonsterProgress(monster foe) { return smmIRMonsterProgress(foe,false); }

float smmIRWorkProgress(SmmIRWork work) {
    if (!smmMuseumEnabled()) return 0;
    if (work.kind=="ember.hulk") return smmMuseumProgress($item[embering hunk],1);
    if (work.kind=="collection.farm") return work.option/1000000.0*smmMuseumProgress(work.product,1);
    if (work.kind=="pasta.summon") return smmMuseumProgress(work.product,work.option);
    if (work.kind=="garden.mushroom") return smmIRMonsterProgress($monster[piranha plant])+smmMuseumProgress(work.product,work.choice_id);
    if (work.kind=="coin.buy" || work.kind=="bones.buy" || work.kind=="craft"
        || work.kind=="extra.coin.sale" || work.kind=="extra.coin.unique" || work.kind=="extra.coin.collection"
        || work.kind=="more.cast" || work.kind=="more.buy" || work.kind=="more.kiwi" || work.kind=="more.create" || work.kind=="more.photo" || work.kind=="more.catalogue"
        || work.kind=="more.shopgear" || work.kind=="cupid.collect" || (work.kind=="garden" && work.foe==$monster[none])) return smmMuseumProgress(work.product,1);
    if (work.kind=="locket" || work.kind=="sword.seed" || work.kind=="peridot.target" || work.kind=="more.leaves.fight" || (work.kind=="garden" && work.foe!=$monster[none])) {
        monster loot=work.foe;
        if (work.kind!="sword.seed" && work.companion==$familiar[Sword of S Words] && work.foe.copyable && !work.foe.boss && get_property("_swordOfSWordsKills").to_int()<100) {
            monster target=to_monster(get_property("swordOfSWordsMonster").to_int()); if (target!=$monster[none]) loot=target;
        }
        float bonus;
        if (loot==work.foe) foreach product, chance in smmCDChances(loot,work.kind,item_drop_modifier()) bonus+=chance*smmMuseumProgress(product,1);
        return bonus+smmIRMonsterProgress(loot,smmIREnvyWanted(loot,work.kind,work.companion));
    }
    return 0;
}


// Plain-language valuation of an item: what a copy sells for and what the
// Museum objective says about keeping it, so the plan can state its reasoning.
string smmIRValueNote(item it) {
    if (it==$item[none]) return "";
    float sale=smmIRSurplusValue(it,1);
    string note=it+" has a marginal surplus sale estimate of "+round(sale)+" Meat (not realized proceeds)";
    if (it.tradeable) note+="; "+smmIRResaleStock(it)+" existing non-case copies compete for "+smmIRSaleCapacity(it)+" forecast sale copies";
    if (smmMuseumEnabled() && is_displayable(it)) {
        SmmMuseumGoal goal=smmMuseumGoal(it);
        if (!goal.known) note+="; Museum ranking is unavailable, so copies are reserved for the Display Case until it is known";
        else if (smmMuseumMissing(it,goal)>0) note+="; "+smmMuseumMissing(it,goal)+" more are needed for Museum #1, so it is valued at its replacement price of "+round(smmIRReplacementPrices[it])+" Meat";
        else note+="; the Museum goal is already met, so extra copies are surplus";
    }
    return note;
}

// What the route intends for the product once it exists: display, keep to use,
// or leave for sale. The route values items at sale price but never sells them.
string smmIRUseNote(item it) {
    string type=item_type(it);
    if (it.fullness>0) return "food ("+it.fullness+" fullness), usable in the diet";
    if (it.inebriety>0) return "booze ("+it.inebriety+" drunkenness), usable in the diet";
    if (it.spleen>0) return "spleen item ("+it.spleen+" spleen), usable in the diet";
    if (type=="potion") return "potion, usable for its effect";
    if (type.starts_with("combat")) return "combat item, useful in fights";
    if (to_slot(it)!=$slot[none]) return "equipment ("+to_slot(it)+"), wearable if it beats your current gear";
    return "";
}

string smmIRDisposition(item it) {
    if (it==$item[none]) return "";
    string text; string use=smmIRUseNote(it);
    int reserved=max(0,smmIRSetting("keepItem."+it.to_int(),0).to_int());
    if (smmMuseumEnabled() && is_displayable(it)) {
        SmmMuseumGoal goal=smmMuseumGoal(it);
        if (!goal.known) text="Hold it: Museum ranking is unknown, so the copy is reserved for the Display Case and will not be sold or consumed until rankings load.";
        else if (smmMuseumMissing(it,goal)>0) text="Display Case: "+smmMuseumDisplay(it)+" on display against "+goal.first+" needed for #1, so the museum deposit step places it there for rank.";
        else text="Not needed for the Display Case (goal "+goal.first+" already met), so it is surplus: left in inventory with a marginal sale estimate of "+round(smmIRSurplusValue(it,1))+" Meat.";
    } else {
        text="Not sold automatically; it stays in inventory with a marginal sale estimate of "+round(smmIRSurplusValue(it,1))+" Meat.";
    }
    if (use!="") text+=" It is also a "+use+"; set smm.IR.keepItem."+it.to_int()+" to hold copies back for that.";
    if (reserved>0) text+=" "+reserved+" are already reserved on hand.";
    return text;
}

string smmIRAutoWhy(SmmIRWork work, float benefits, float costs, string resource, int units) {
    string text="Gain valued at "+round(benefits)+" Meat";
    if (work.product!=$item[none]) text+=" ("+smmIRValueNote(work.product)+")";
    text+=", against "+round(costs)+" Meat of inputs/opportunity cost";
    if (resource!="" && units>0) text+=" plus "+units+" from the shared pool '"+resource+"'";
    if (work.allowed_turns>0) text+=" and up to "+work.allowed_turns+" paid turns";
    if (benefits<=0 && costs<=0) text+=". Free daily action taken for its non-Meat benefit";
    return text+".";
}

string smmIRAutoExpect(SmmIRWork work) {
    if (work.kind=="pasta.summon") return "Inventory of "+work.product+" should rise by "+work.option+" (verified after the action).";
    if (work.product!=$item[none] && (work.kind=="bones.buy" || work.kind=="coin.buy" || work.kind=="craft"))
        return "Inventory of "+work.product+" should rise by 1 per copy (verified after the action).";
    return "The action's state change is verified after it runs; the route stops on a mismatch.";
}

// Beaten Up counts as a worker's defeat only when it grew during that worker:
// a defeat adds turns, so turns left over from before the action never do.
boolean smmIRNewDefeat(int before, int after) { return after>before; }

// Workers that can start a fight name their monster or zone, or carry paid
// turns. A spade item dig only reads the zone it was last in.
boolean smmIRMayFight(SmmIRWork work) {
    return work.foe!=$monster[none] || work.allowed_turns>0 || (work.zone!=$location[none] && work.kind!="spade");
}

// Beaten Up left over from before the route must not stop its free actions,
// and must not send the character into a fight either: several fight receipts
// require its absence. Such candidates wait for a pass after it is gone.
boolean smmIRFightDeferred(SmmIRWork work, int beaten) { return beaten>0 && smmIRMayFight(work); }

void smmIRAdd(string id, string description, SmmIRWork work, float benefits, float costs, string resource, int units) {
    if (smmIRBlocked[id]) return;
    if (smmIRFightDeferred(work,have_effect($effect[Beaten Up]))) {
        smmIRNote("Beaten Up was already there before this pass: actions that can fight wait until it is gone, and the others run.");
        return;
    }
    // Reminiscing supplies a monster, not a free combat. Apply the same
    // one-adventure budget and opportunity cost to ordinary fights, Sword
    // seeds and Maiden carriers. Record actual usage after execution, even
    // if the monster or a combat effect happens to make the fight free.
    boolean locket=work.kind=="locket" || work.kind=="sword.seed" || (work.kind=="extra.maiden" && work.choice_id==1463);
    if (my_inebriety()>inebriety_limit() && work.allowed_turns>0 && !locket) return;
    if (locket) {
        if (smmIRPaidRemaining()<1 || my_adventures()<1) return;
        work=smmIRCopyWork(work);
        work.allowed_turns=1;
        costs+=smmIRTurnValue()+max(0,smmIRSetting("combatCost",50));
    }
    SmmRPAction action=smmRPNewAction(description,1,benefits);
    action.input_cost=costs;
    if (resource!="") action.costs[resource]=units;
    if (work.allowed_turns>0) {
        action.costs["route.paid"]=work.allowed_turns;
        action.costs["turns.paid"]=work.allowed_turns;
    }
    int mp=smmIRExplicitMP(work);
    if (mp>0) { action.costs["mp.current"]=mp; action.costs["route.mp"]=mp; }
    if (work.kind=="locket" || work.kind=="sword.seed") {
        action.choice_group="locket."+work.foe.to_int(); action.choice=work.kind;
    }
    if ((work.kind=="farm" || work.kind=="acorn.block") && my_familiar()==$familiar[Sword of S Words]) action.costs["sword.loot"]=work.allowed_turns;
    if (work.kind=="cup") {
        action.costs["route.item."+work.ingredient1.to_int()]+=1;
        action.costs["route.item."+work.ingredient2.to_int()]+=1;
        action.costs["route.item."+work.ingredient3.to_int()]+=1;
        action.costs["route.liver"]=1;
        action.costs["organ.liver"]=1;
    }
    if (work.kind=="craft") {
        foreach it, quantity in get_ingredients(work.product) action.costs["route.item."+it.to_int()]=quantity;
    }
    if (work.kind=="garden" || work.kind=="extra.garden" || (work.kind=="extra.maiden" && work.choice_id==1637)) action.costs["route.garden."+work.option]=1;
    if (work.kind=="museum.deposit") action.costs["route.item."+work.product.to_int()]=1;
    if (work.kind=="locket" || work.kind=="sword.seed") action.costs["route.foe."+work.foe.to_int()]=1;
    if (work.kind=="acorn.block" || work.kind=="extra.acorn") action.costs["route.acornZone."+work.zone.to_int()]=1;
    if (resource=="route.coins" || resource=="route.coinWallet") action.costs["route.coinWallet"]=units;
    float museum_progress=smmIRWorkProgress(work);
    if (museum_progress>0) { action.goal="museum."+id; action.missing=1; action.collection_value=museum_progress; }
    smmIRActions[id]=action; smmIRWorkers[id]=smmIRCopyWork(work);
    smmIRWhy[id]=work.why!="" ? work.why : smmIRAutoWhy(work,benefits,costs,resource,units);
    smmIRExpect[id]=work.expect!="" ? work.expect : smmIRAutoExpect(work);
    smmIRThen[id]=work.product!=$item[none] && work.kind!="museum.deposit" ? smmIRDisposition(work.product) : "";
}

int smmIRGuaranteedCopies(SmmIRWork work) {
    if (work.product==$item[none]) return 0;
    if (work.kind=="pasta.summon") return max(0,work.option);
    if (($strings[coin.buy,bones.buy,craft,extra.coin.sale,extra.coin.unique,extra.coin.collection,more.cast,more.buy,more.kiwi,more.create,more.photo,more.catalogue,more.shopgear,cupid.collect,ember.hulk]) contains work.kind) return 1;
    return 0;
}

int [string] smmIRProductionDemand(SmmIRWork work,int missing,int milestone) {
    int [string] costs;
    int copies=smmIRGuaranteedCopies(work);
    if (copies<1) return costs;
    if (missing>0) costs["route.need."+work.product.to_int()]=min(copies,missing);
    if (milestone>0) costs["route.rank."+work.product.to_int()]=min(copies,milestone);
    return costs;
}

int [int] smmIRProductionNeeds(SmmMuseumGoal goal,int owned) {
    int [int] needs;
    if (!goal.known) return needs;
    needs[0]=max(0,goal.first-owned);
    needs[1]=max(0,(owned<goal.tenth ? goal.tenth : goal.first_minimum)-owned);
    return needs;
}

void smmIRConstrainProduction() {
    if (!smmMuseumEnabled()) return;
    foreach id, work in smmIRWorkers if ((smmIRActions contains id) && smmIRGuaranteedCopies(work)>0) {
        SmmMuseumGoal goal=smmMuseumGoal(work.product);
        int [int] needs=smmIRProductionNeeds(goal,smmMuseumDisplay(work.product)+smmMuseumStock(work.product));
        foreach pool, units in smmIRProductionDemand(work,needs[0],needs[1]) smmIRActions[id].costs[pool]=units;
    }
}

void smmIRUtility(string id) {
    if (!(smmIRActions contains id) || smmIRActions[id].goal!="") return;
    // A one-point preference for a free, non-Meat bonus. No negative-EV utility
    // action can pass the default zero collection-loss budget.
    smmIRActions[id].goal="free.utility"; smmIRActions[id].missing=1; smmIRActions[id].collection_value=1;
}

// Batching. The solver values every unit of an action alike, so one action may
// only cover copies that really are worth the same. Museum pricing is tiered:
// copies still needed for a rank are worth their replacement price and the rest
// their sale price, and ingredients are cheap while surplus and dear once they
// eat into Museum stock. A batch therefore stops at the first tier boundary;
// the copies beyond it are planned at their own value by the next planning pass.
boolean smmIRSame(float a, float b) {
    return max(a-b,b-a)<=0.01+0.000001*max(b,-b);
}

boolean smmIRGainUniform(item it, int copies) {
    return smmIRSame(smmIRRewardValue(it,copies),copies*smmIRRewardValue(it,1))
        && smmIRSame(smmMuseumProgress(it,copies),copies*smmMuseumProgress(it,1));
}

// Largest number of copies, up to cap, each worth as much as the first.
// Gains are concave, so the equal-value copies form a prefix.
int smmIRGainRun(item it, int cap) {
    if (cap<2 || it==$item[none]) return max(0,cap);
    int low=1; int high=cap;
    while (low<high) {
        int mid=(low+high+1)/2;
        if (smmIRGainUniform(it,mid)) low=mid; else high=mid-1;
    }
    return low;
}

boolean smmIRInputUniform(item it, int each, int uses) {
    return smmIRMayConsume(it,each*uses) && smmIRSame(smmIRInputValue(it,each*uses),uses*smmIRInputValue(it,each));
}

// Largest number of uses, up to cap, that may each consume `each` of an
// ingredient at the cost of the first use.
int smmIRInputRun(item it, int each, int cap) {
    if (cap<2 || each<1 || it==$item[none]) return max(0,cap);
    int low=1; int high=cap;
    while (low<high) {
        int mid=(low+high+1)/2;
        if (smmIRInputUniform(it,each,mid)) low=mid; else high=mid-1;
    }
    return low;
}

// Let one planned action stand for up to `cap` identical copies, made by a
// single worker call. The caller supplies the physical cap (free crafts, daily
// limits, stock); shared pools still bound the total across actions.
void smmIRBatch(string id, int cap) {
    if (!(smmIRActions contains id) || cap<2) return;
    int limit=smmIRGainRun(smmIRWorkers[id].product,cap);
    foreach pool, cost in smmIRActions[id].costs if (pool.starts_with("route.item."))
        limit=min(limit,smmIRInputRun(to_item(substring(pool,11).to_int()),cost,limit));
    if (limit<2) return;
    smmIRActions[id].limit=limit;
    if (smmIRActions[id].goal.starts_with("museum.")) smmIRActions[id].missing=limit;
}

// Make a planned batch. One request for the whole quantity is tried first;
// some recipes only make one copy per request (or stop short), so whatever is
// still missing is then made one copy at a time until a request adds nothing.
// Returns the number of copies that actually arrived.
int smmIRCreateBatch(int copies, item it) {
    int start=item_amount(it);
    if (copies>1) smmIRCreate(copies,it);
    while (item_amount(it)-start<copies && !handling_choice() && current_round()==0) {
        int before=item_amount(it);
        smmIRCreate(1,it);
        if (item_amount(it)<=before) break;
    }
    return item_amount(it)-start;
}

float smmIRLocalDigFloor(location zone) {
    float lowest=1000000000.0; boolean found;
    foreach foe, ignored in get_location_monsters(zone) foreach i, drop in item_drops_array(foe) {
        if (drop.type!="") continue;
        found=true; lowest=min(lowest,smmIRRewardValue(drop.drop));
    }
    return found ? lowest : 0;
}

void smmIRGenerateGarden() {
    if (my_inebriety()>inebriety_limit() || (smmIRChosenGarden!="" && smmIRChosenGarden!=my_garden_type())) return;
    foreach id, point in smmIRGarden {
        if (point.done || !point.reachable) continue;
        SmmIRWork work;
        work.kind="garden"; work.option=point.id;
        work.parameters="rgpoi="+point.id+"&rgx="+point.x+"&rgy="+point.y+"&rgf=0";
        float value;
        if (point.kind=="monster") {
            work.foe=to_monster(replace_string(point.label,"Fight ",""));
            if (my_adventures()<1 || work.foe==$monster[none] || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30) continue;
            SmmIRWork gear=smmIRCombatLoadout(work.foe);
            work.companion=gear.companion; work.companion_equipment=gear.companion_equipment;
            value=smmIRCombatValue(work.foe,work);
        } else if (point.kind=="food") { work.product=$item[black rose bowl]; value=smmIRRewardValue(work.product); }
        else if (point.kind=="booze") { work.product=to_item("black garden rosé"); value=smmIRRewardValue(work.product); }
        else if ((point.kind=="incense" || point.kind=="spleen")) { work.product=$item[clove incense]; value=smmIRRewardValue(work.product); }
        else { smmIRNote("Garden chests, fountain and puzzle are evaluated by the shared garden/collection adapters."); continue; }
        string key="2026-10.garden."+point.id;
        smmIRAdd(key,point.label,work,value,0,"",0);
        if (value==0) smmIRUtility(key);
        if (work.companion==$familiar[Sword of S Words] && (smmIRActions contains key)) smmIRActions[key].costs["sword.loot"]=1;
    }
}

void smmIRGenerateCoins() {
    int coins=item_amount($item[Interesting Coin]);
    int reserve=smmIRSetting("coinReserve",10000000).to_int();
    int surplus=max(0,coins-max(1,reserve));
    if (surplus<=0) { if (coins>0) smmIRNote("Interesting Coins are accumulating toward the configured reserve (default 10,000,000); no daily liquidation of capital."); return; }
    coinmaster shop=$coinmaster[Spend your Interesting Coins];
    item [int] products={$item[liquid asset],$item[intangible asset],$item[toxic asset],$item[invisible hand],
        $item[circle of overdraft protection scroll],$item[mint],$item[solvent],$item[Roth IPA],$item[savings bondo],$item[soybean futures]};
    foreach i, it in products {
        int cost=smmIRShopPrice(shop,it);
        if (cost<=0 || cost>surplus || get_property("_itemBoughtPerDay"+it.to_int()).to_int()>=3) continue;
        SmmIRWork work; work.kind="coin.buy"; work.product=it;
        float shadow=max(0,smmIRSetting("coinValue",0));
        smmIRAdd("2026-08.coin."+it.to_int(),"Convert surplus coins to "+it,work,smmIRRewardValue(it),cost*shadow,"route.coins",cost);
    }
}

void smmIRGenerateCup() {
    if (available_amount($item[Cup of 13s])<1 || !can_drink() || my_inebriety()>=inebriety_limit()) return;
    int jewels=get_property("_cupOf13sJewels").to_int();
    if (jewels<1 || smmIRUseLink(smmIRInventory,$item[Cup of 13s])=="") return;
    item [int] best; float [int] cost;
    // Only tradeable, physically owned inputs. Never destroy an untradeable unlock.
    // The tier test is free; smmIRMayConsume may ask the Museum and the mall.
    foreach it, amount in get_inventory() if (it.tradeable) {
        int tier=cup_of_13s_tier(it);
        if (tier<1 || tier>5 || !smmIRMayConsume(it,1)) continue;
        float price=smmIRInputValue(it);
        if (!(best contains tier) || price<cost[tier]) { best[tier]=it; cost[tier]=price; }
    }
    float best_net; SmmIRWork selected; int best_adventures;
    foreach a, it1 in best foreach b, it2 in best foreach c, it3 in best {
        int [item] quantities; quantities[it1]+=1; quantities[it2]+=1; quantities[it3]+=1;
        boolean available=true;
        foreach it, amount in quantities if (!smmIRMayConsume(it,amount)) available=false;
        if (!available) continue;
        int adventures=min(jewels,a+b+c);
        float input_cost;
        foreach it, amount in quantities input_cost+=smmIRInputValue(it,amount);
        float net=adventures*smmIRTurnValue()-input_cost-max(0,smmIRSetting("liverValue",6.17*smmIRTurnValue()-2850));
        if (net>best_net) {
            best_net=net; selected.kind="cup"; selected.ingredient1=it1; selected.ingredient2=it2; selected.ingredient3=it3;
            selected.expected_adventures=adventures; best_adventures=adventures;
        }
    }
    if (best_net>0) smmIRAdd("2026-07.cup","Cup drink after ingredients and liver opportunity cost",selected,best_net,0,"cup.jewels",best_adventures);
}

// Ordinary cooking has no free-cook cost. Recompute the physical cap at
// dispatch as stock or protected quantities may have changed since planning.
int smmIRPastaCapFrom(string method, int turns, int [item] ingredients, int [item] spare) {
    if (method!="Cooking" || turns!=0 || !(ingredients contains $item[legendary noodles])) return 0;
    int cap=spare[$item[legendary noodles]];
    foreach it, amount in ingredients {
        if (amount<=0) return 0;
        cap=min(cap,spare[it]/amount);
    }
    return max(0,cap);
}

int smmIRPastaCap(item product, int copies, int [item] ingredients) {
    if (!(ingredients contains $item[legendary noodles])) return 0;
    int [item] spare;
    foreach it, amount in ingredients spare[it]=max(0,item_amount(it)-smmIRConsumeKeep(it));
    return smmIRPastaCapFrom(craft_type(product),creatable_turns(product,copies,false),ingredients,spare);
}

void smmIRGeneratePasta() {
    if (available_amount($item[legendary pasta wand])<1) return;
    skill sk=have_skill($skill[Pastamastery]) ? $skill[Pastamastery] : $skill[Wave your Pasta Wand];
    // dailylimit is Mafia's remaining cast count. One cast supplies all three
    // legendary noodles; noodleSummons counts casts, not individual noodles.
    if (sk.dailylimit>0) {
        if (my_mp()>=mp_cost(sk)) {
            SmmIRWork work; work.kind="pasta.summon"; work.cast=sk; work.product=$item[legendary noodles]; work.option=3;
            smmIRAdd("2026-05.noodles","Summon legendary noodles",work,smmIRRewardValue(work.product,work.option),mp_cost(sk)*max(0,smmIRSetting("mpValue",1)),"",0);
        }
    }
    if (item_amount($item[legendary noodles])<1) return;
    foreach it in $items[] {
        if (it.fullness!=1 || !it.tradeable) continue;
        int [item] ingredients=get_ingredients(it);
        int cap=smmIRPastaCap(it,1,ingredients);
        if (cap<1) continue;
        boolean owned=true; float input;
        foreach ingredient, amount in ingredients {
            if (!smmIRMayConsume(ingredient,amount)) { owned=false; break; }
            input += smmIRInputValue(ingredient,amount);
        }
        if (!owned) continue;
        SmmIRWork work; work.kind="craft"; work.product=it;
        smmIRAdd("2026-05.craft."+it.to_int(),"Cook profitable legendary pasta: "+it,work,smmIRRewardValue(it),input,"pasta.crafts",1);
        smmIRBatch("2026-05.craft."+it.to_int(),cap);
    }
}

// lastAdventure can be restored after a failed visit. Keep evidence only from
// this execution, including garden.open, which uses the same worker boundary.
location smmIRDigZone;
int smmIRDigTurn;
string smmIRDigCombat;

void smmIRRecordDigZone(SmmIRWork work, boolean success, int zoneTurns, int turn) {
    if (work.kind=="spade" || !smmIRMayFight(work)) return;
    smmIRDigZone=$location[none];
    if (!success) return;
    if (work.kind=="garden.mushroom" && smmIRGetProp("_mushroomGardenVisited").to_boolean())
        smmIRDigZone=$location[Your Mushroom Garden];
    else if (zoneTurns>0) smmIRDigZone=work.zone;
    if (smmIRDigZone!=to_location(smmIRGetProp("lastAdventure"))) smmIRDigZone=$location[none];
    smmIRDigTurn=turn;
    smmIRDigCombat=smmIRGetProp("_lastCombatStarted");
}

boolean smmIRDigReady(location zone, int turn) {
    return zone!=$location[none] && zone==smmIRDigZone && turn==smmIRDigTurn
        && zone==to_location(smmIRGetProp("lastAdventure")) && smmIRDigCombat==smmIRGetProp("_lastCombatStarted")
        && !smmIRGetProp("_smm.IR.digPending").to_boolean() && smmIRGetProp("_archSpadeDigs").to_int()<11;
}

void smmIRGenerateSpade() {
    if (available_amount($item[Archaeologist's Spade])<1 || get_property("_archSpadeDigs").to_int()>=11) return;
    location zone=to_location(get_property("lastAdventure"));
    if (!smmIRDigReady(zone,smmIRTurns())) {
        smmIRNote("Spade deferred to a confirmed visit or garbo: unverified location ("+zone+") or unresolved dig.");
        return;
    }
    SmmIRWork work; work.kind="spade"; work.zone=zone; work.option=1; work.counter="_archSpadeDigs";
    float value=smmIRLocalDigFloor(zone);
    float ancient=min(smmIRRewardValue($item[dinosaur bone fragment]),min(smmIRRewardValue($item[ancient Pork Elf pottery shard]),smmIRRewardValue($item[2015 landfill detritus])));
    if (ancient>value) { value=ancient; work.option=2; }
    if (value>0) smmIRAdd("2026-03.dig","Spade dig with conservative known output value",work,value,0,"spade.digs",1);
    if (my_adventures()<1 || my_inebriety()>inebriety_limit() || my_mp()<30 || !smmDailyHpHealthy(my_hp(),my_maxhp())) return;
    monster best; float best_value;
    foreach foe, ignored in get_location_monsters(zone) if (smmIRSkeleton(foe) && !foe.boss) {
        SmmIRWork gear=smmIRCombatLoadout(foe);
        float amount=smmIRCombatValue(foe,gear);
        if (amount>best_value) { best=foe; best_value=amount; }
    }
    // The actual skeleton is random. Use the minimum native payout, not the best.
    if (best!=$monster[none]) {
        float floor=best_value;
        SmmIRWork gear=smmIRCombatLoadout(best);
        foreach foe, ignored in get_location_monsters(zone) if (smmIRSkeleton(foe) && !foe.boss)
            floor=min(floor,smmIRCombatValue(foe,gear));
        work.option=3; work.foe=best; work.companion=gear.companion; work.companion_equipment=gear.companion_equipment;
        smmIRAdd("2026-03.skeleton","Spade free skeleton (competes with an item dig)",work,floor,0,"spade.digs",1);
        // Unknown skeleton mixes cannot safely preselect a replacement-loot target.
        if (work.companion==$familiar[Sword of S Words] && (smmIRActions contains "2026-03.skeleton")) smmIRActions["2026-03.skeleton"].costs["sword.loot"]=1;
    }
}

float smmIRZoneIncome(location zone) {
    if (!smmIRWaterReady(zone)) return 0;
    float value;
    SmmIRWork gear; gear.companion=my_familiar(); gear.companion_equipment=equipped_item($slot[familiar]);
    foreach foe, rate in appearance_rates(zone) if (foe!=$monster[none] && rate>0) {
        if (gear.companion==$familiar[Sword of S Words] && (!foe.copyable || !smmIRSimpleLoot(foe)
            || get_property("_swordOfSWordsKills").to_int()>=100 || to_monster(get_property("swordOfSWordsMonster").to_int())==$monster[none])) return 0;
        value += rate/100.0*smmIRCombatValue(foe,gear);
    }
    return value*min(1.0,max(0.0,zone.combat_percent/100.0));
}


void smmIRGenerateHeart() {
    if (smmWearableAmount($item[Heartstone])<1 || my_adventures()<1) return;
    if (get_property("heartstonePalsUnlocked").to_boolean() && have_effect($effect[Best Pals])<min(25,my_adventures()) && my_mp()>=mp_cost(to_skill(7590))) {
        float gain;
        familiar fam=my_familiar(); item eq=equipped_item($slot[familiar]);
        int weight=familiar_weight(fam)+weight_adjustment();
        float delta=numeric_modifier(fam,"Meat Drop",weight+5,eq)-numeric_modifier(fam,"Meat Drop",weight,eq);
        float base=1000000000.0; boolean scheduled;
        foreach zone, ignored in smmIRZones if (smmIRZoneIncome(zone)>smmIRTurnValue()+max(0,smmIRSetting("combatCost",50))) {
            foreach foe, rate in appearance_rates(zone) if (rate>0 && foe!=$monster[none]) base=min(base,meat_drop(foe));
            scheduled=true;
        }
        gain=scheduled ? max(0,base*delta/100.0)*min(25,smmIRPaidRemaining()) : 0;
        SmmIRWork work; work.kind="buff"; work.cast=to_skill(7590); work.product=$item[Heartstone]; work.counter="_heartstonePalsUsed";
        smmIRAdd("2026-02.pals","Heartstone familiar-weight buff",work,gain,mp_cost(work.cast)*max(0,smmIRSetting("mpValue",1)),"heart.pals",1);
    }
    if (!get_property("heartstoneLuckUnlocked").to_boolean() || get_property("_heartstoneLuckUsed").to_boolean() || smmIRPaidRemaining()<1 || have_effect($effect[Lucky!])>0) return;
    foreach place, prize in smmLuckyPrizes() if (can_adventure(place)) {
        float value=smmIRRewardValue(prize,smmLuckyQuantity(place));
        SmmIRWork work; work.kind="heart.lucky"; work.cast=to_skill(7589); work.zone=place; work.product=$item[Heartstone]; work.allowed_turns=1;
        smmIRAdd("2026-02.lucky."+place.to_int(),"Heartstone Lucky at "+place,work,value,smmIRTurnValue()+mp_cost(work.cast)*max(0,smmIRSetting("mpValue",1)),"heart.luck",1);
    }
}


void smmIRGenerateAcorn() {
    if (!can_equip($item[legendary acorndion]) || available_amount($item[legendary acorndion])<1 || get_property("_legendaryAcornsUsed").to_int()>=12
        || smmIRPaidRemaining()<3 || my_adventures()<3 || my_inebriety()>inebriety_limit()) return;
    foreach zone, ignored in smmIRZones {
        string effects=smmIRAcornEffects(zone);
        // Never evict an older planting. Its unpriced future value belongs to the user.
        if ((effects!="" && count(split_string(effects,","))>=3) || smmIRAcornsToday(zone)>=3) continue;
        SmmIRWork work; work.kind="acorn.block"; work.zone=zone;
        work.allowed_turns=min(10,min(my_adventures(),smmIRPaidRemaining()));
        float extra;
        if (zone.environment=="outdoor" && get_property("_seadentWaveZone")!=zone.to_string() && !effects.contains_text("ITEM_DROPS")) {
            work.cast=have_skill($skill[Cone of Zydeco]) ? $skill[Cone of Zydeco] : $skill[Line of Zydeco]; work.parameters="ITEM_DROPS";
            foreach foe, rate in appearance_rates(zone) if (foe!=$monster[none] && rate>0)
                extra += rate/100.0*max(0,smmIRLoot(foe,item_drop_modifier()+30,false)-smmIRLoot(foe,item_drop_modifier(),false));
        } else if (zone.environment=="indoor" && get_property("_seadentWaveZone")!=zone.to_string() && !effects.contains_text("BRIDGE_PARTS") && get_property("_legendaryAcornBridgeParts").to_int()<10) {
            work.cast=have_skill($skill[Bawdy Refrain]) ? $skill[Bawdy Refrain] : $skill[Juvenile Refrain]; work.parameters="BRIDGE_PARTS";
            float wood=min(smmIRRewardValue($item[thick caulk]),min(smmIRRewardValue($item[long hard screw]),smmIRRewardValue($item[messy butt joint])));
            float fastener=min(smmIRRewardValue($item[raging hardwood plank]),min(smmIRRewardValue($item[weirdwood plank]),smmIRRewardValue($item[morningwood plank])));
            extra=0.05*(wood+fastener); // deliberately use the last possible proc rate
        } else continue;
        if (my_mp()<max(30,mp_cost(work.cast))) continue;
        // Commit to the block whose future benefit paid for planting. It is not
        // credited against hypothetical fights in a zone we never visit again.
        float native=smmIRZoneIncome(zone)*work.allowed_turns;
        if (native<=work.allowed_turns*(smmIRTurnValue()+max(0,smmIRSetting("combatCost",50)))) continue;
        float benefit=extra*max(0,work.allowed_turns-2)*zone.combat_percent/100.0;
        float weapon_loss=numeric_modifier(equipped_item($slot[weapon]),"Item Drop")+numeric_modifier(equipped_item($slot[off-hand]),"Item Drop");
        float meat_loss=numeric_modifier(equipped_item($slot[weapon]),"Meat Drop")+numeric_modifier(equipped_item($slot[off-hand]),"Meat Drop");
        foreach foe, rate in appearance_rates(zone) if (foe!=$monster[none] && rate>0) benefit-=rate/100.0*meat_drop(foe)*max(0.0,meat_loss)/100.0*work.allowed_turns;
        if (weapon_loss>0) {
            foreach foe, rate in appearance_rates(zone) if (foe!=$monster[none] && rate>0)
                benefit -= rate/100.0*max(0,smmIRLoot(foe,item_drop_modifier(),false)-smmIRLoot(foe,item_drop_modifier()-weapon_loss,false))*work.allowed_turns;
        }
        if (native+min(0.0,benefit)<=work.allowed_turns*(smmIRTurnValue()+max(0,smmIRSetting("combatCost",50)))) continue;
        smmIRAdd("2026-11.acorn."+zone.to_int(),"Plant a persistent bonus and farm "+zone,work,native+benefit,
            work.allowed_turns*(smmIRTurnValue()+max(0,smmIRSetting("combatCost",50)))+mp_cost(work.cast)*max(0,smmIRSetting("mpValue",1)),"acorn.plants",1);
    }
}

void smmIRGenerateBaseballFor(int wearable, int innings, string rawTeam, string inventory) {
    if (wearable<1 || innings>=kSmmBaseballMaxInnings
        || smmBaseballTeamCount(rawTeam)<kSmmBaseballTeamSize
        || smmIRUseLink(inventory,$item[Baseball Diamond])=="") return;
    SmmIRWork work; work.kind="baseball"; work.product=$item[Baseball Diamond]; work.counter="_baseballInnings";
    smmIRAdd("2026-04.baseball","Play a ready inning; choose useful pitches without harmful banishes",work,0,0,"baseball.innings",1);
    smmIRUtility("2026-04.baseball");
    int left=max(1,kSmmBaseballMaxInnings-innings);
    if (smmIRActions contains "2026-04.baseball") {
        smmIRActions["2026-04.baseball"].limit=left;
        smmIRActions["2026-04.baseball"].goal="baseball.innings.utility";
        smmIRActions["2026-04.baseball"].missing=left;
    }
}

string smmIRBaseballSelectInventory(string primaryInv, string cachedInv) {
    return smmIRUseLink(primaryInv,$item[Baseball Diamond])!="" ? primaryInv : cachedInv;
}

void smmIRGenerateBaseballWithRefresh(int wearable, int innings, string rawTeam, boolean allowRefresh, string refreshedEquipHtml) {
    if (wearable<1 || innings>=kSmmBaseballMaxInnings
        || smmBaseballTeamCount(rawTeam)<kSmmBaseballTeamSize) return;
    string inv=smmIRBaseballSelectInventory(smmIRInventory,smmIRBaseballInventory);
    if (smmIRUseLink(inv,$item[Baseball Diamond])=="" && allowRefresh && !smmIRBaseballLinkRefreshed) {
        smmIRBaseballLinkRefreshed=true;
        smmIRBaseballInventory=refreshedEquipHtml;
        inv=smmIRBaseballSelectInventory(smmIRInventory,smmIRBaseballInventory);
    }
    smmIRGenerateBaseballFor(wearable,innings,rawTeam,inv);
}

void smmIRGenerateBaseball() {
    int wearable=smmWearableAmount($item[Baseball Diamond]);
    int innings=get_property("_baseballInnings").to_int();
    string rawTeam=get_property("baseballTeam");
    if (wearable<1 || innings>=kSmmBaseballMaxInnings
        || smmBaseballTeamCount(rawTeam)<kSmmBaseballTeamSize) return;
    boolean needsRefresh=smmIRUseLink(smmIRBaseballSelectInventory(smmIRInventory,smmIRBaseballInventory),$item[Baseball Diamond])=="";
    boolean canRefresh=needsRefresh && my_id()>0 && !handling_choice() && current_round()==0 && !smmIRBaseballLinkRefreshed;
    string refreshed=canRefresh ? smmIRVisit("inventory.php?which=2") : "";
    smmIRGenerateBaseballWithRefresh(wearable,innings,rawTeam,canRefresh,refreshed);
}

float smmIRTargetChance(item target,location zone) {
    if (target==$item[none] || zone==$location[none] || zone.combat_percent!=100) return 0;
    float chance;
    foreach foe, rate in appearance_rates(zone) if (foe!=$monster[none] && rate>0)
        foreach i, drop in item_drops_array(foe) if (drop.drop==target && drop.rate>0
            && (drop.type=="" || drop.type=="n" || drop.type=="f"))
            chance+=rate/100.0*min(1.0,drop.rate*(drop.type=="f" ? 1 : max(0,1+item_drop_modifier()/100.0))/100.0);
    return min(1.0,max(0,chance));
}

boolean smmIRCollectionFarmReady(SmmIRWork work) {
    if (work.kind!="collection.farm" || work.allowed_turns!=1 || smmIRPaidRemaining()<1
        || my_inebriety()>inebriety_limit() || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30
        || my_familiar()==$familiar[Sword of S Words] || have_effect($effect[Lucky!])>0
        || get_property("noncombatForcers")!="" || have_effect($effect[Beaten Up])>0
        || current_round()>0 || handling_choice() || !can_adventure(work.zone)
        || work.zone.environment=="underwater" || get_property("_seadentWaveZone")==work.zone.to_string()) return false;
    string [string] accessEffects={"Astral":"Half-Astral","Shape of Mole":"Shape of...Mole!","Rabbit Hole":"Down the Rabbit Hole",
        "Suburbs":"Dis Abled","Wormwood":"Absinthe-Minded","Spaaace":"Transpondent","Deep Machine Tunnels":"Inside The Snowglobe"};
    if ((accessEffects contains work.zone.zone) && have_effect(to_effect(accessEffects[work.zone.zone]))<1) return false;
    if (!smmTGIsTarget(work.product) || !smmMuseumStored(work.product) || smmTGRow(work.product).short1<=0) return false;
    return smmIRTargetChance(work.product,work.zone)>0;
}

void smmIRGenerateCollectionFarming() {
    if (!smmMuseumEnabled() || smmIRPaidRemaining()<1) return;
    foreach zone, ignored in smmIRZones {
        if (zone.combat_percent!=100) continue;
        boolean [item] outputs;
        foreach foe, rate in appearance_rates(zone) if (foe!=$monster[none] && rate>0)
            foreach i, drop in item_drops_array(foe) if (!drop.drop.tradeable && drop.rate>0) outputs[drop.drop]=true;
        foreach target in outputs {
            SmmIRWork work; work.kind="collection.farm"; work.zone=zone; work.product=target; work.allowed_turns=1;
            if (!smmIRCollectionFarmReady(work)) continue;
            float chance=smmIRTargetChance(target,zone);
            work.option=round(chance*1000000);
            work.why="Target register: "+target+", short "+smmTGRow(target).short10+" of top ten and "+smmTGRow(target).short1+" of first. One bounded attempt at a known ordinary drop ("+round(chance*100)+"% per fight), funded from the route collection-loss budget. No conditional drops or item-opened zones assumed.";
            work.expect="One resolved encounter, at most one paid turn; acquisition is measured even when the random drop is absent.";
            smmIRAdd("collection.target."+zone.to_int()+"."+target.to_int(),"Collect "+target+" at "+zone,work,
                smmIRZoneIncome(zone),smmIRTurnValue()+max(0,smmIRSetting("combatCost",50)),"",0);
        }
    }
}

void smmIRGenerateFarming() {
    if (smmIRPaidRemaining()<1 || my_adventures()<1 || my_inebriety()>inebriety_limit()
        || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30) return;
    foreach zone, ignored in smmIRZones {
        float income=smmIRZoneIncome(zone);
        if (income<=smmIRTurnValue()) continue;
        SmmIRWork work; work.kind="farm"; work.zone=zone; work.allowed_turns=1;
        string id="2026-01.farm."+zone.to_int();
        smmIRAdd(id,"Profitable native/Sword farming at "+zone,work,income,smmIRTurnValue()+max(0,smmIRSetting("combatCost",50)),"",0);
        // One candidate covers every remaining paid turn: the solver allocates
        // the turns in a single pass and the worker rechecks income each turn.
        if (smmIRActions contains id) smmIRActions[id].limit=max(1,min(my_adventures(),smmIRPaidRemaining()));
    }
}

// Available, copyable, non-boss locket monsters, best loot first. Built once
// per planning pass and shared by the locket and Sword-seed generators.
monster [int] smmIRLocketRanking;
boolean smmIRLocketRankingValid;

monster [int] smmIRLocketRanked() {
    if (smmIRPoolSnapshotValid && smmIRLocketRankingValid) return smmIRLocketRanking;
    monster [int] ranked;
    foreach foe, available in get_locket_monsters() if (available && foe.copyable && !foe.boss) ranked[count(ranked)]=foe;
    sort ranked by -monsterItemMeatValue(value,false,item_drop_modifier());
    smmIRLocketRanking=ranked; smmIRLocketRankingValid=smmIRPoolSnapshotValid;
    return ranked;
}

// Locket fights cost an adventure but need no zone, so they work overdrunk. By default they
// wait for the overdrunk pass after the nightcap (good_night_adv): adventures spent there
// are ones that would otherwise roll over past the cap. smm.IR.locketWhenSober=true fights
// them in the sober runs instead. (Sword seeds and Maiden carriers still use the locket
// while sober: they pay off in the fights that follow.)
void smmIRGenerateLocket() {
    if (available_amount($item[combat lover's locket])<1 || my_adventures()<1
        || count(cllMonstersFought(false))>=3 || !smmDailyHpHealthy(my_hp(),my_maxhp()) || my_mp()<30) return;
    if (my_inebriety()<=inebriety_limit() && !get_property("smm.IR.locketWhenSober").to_boolean()) {
        smmIRNote("Locket fights wait for the overdrunk pass after the nightcap (smm.IR.locketWhenSober=true to fight them now).");
        return;
    }
    // Locket is an older dependency: these paid carriers feed newer abilities.
    monster [int] shortlist=smmIRLocketRanked();
    foreach i, foe in shortlist {
        SmmIRWork work=smmIRCombatLoadout(foe,"locket");
        work.kind="locket"; work.foe=foe; work.parameters=smmCDKey(foe,"locket");
        float value=smmIRCombatValue(foe,work);
        smmIRAdd("2022-02.locket."+foe.to_int(),"Locket fight: "+foe,work,value,0,"route.locket",1);
        if (work.companion==$familiar[Sword of S Words] && (smmIRActions contains ("2022-02.locket."+foe.to_int())))
            smmIRActions["2022-02.locket."+foe.to_int()].costs["sword.loot"]=1;
    }
}

boolean smmIRSkipSwordSeed;
boolean smmIRReserveSwordSeed;
boolean smmIRSwordSeedOnly;
// The seed-only pass (sword.seed) is a 1-turn task: once a locket fight or a
// target change has happened since it began, it plans no further seed.
int smmIRSeedOnlyStartChanged = -1;
int smmIRSeedOnlyStartLocket = -1;
boolean smmIRSeedOnlySpent(int startChanged, int startLocket, int changed, int locketUsed) {
    return startChanged >= 0 && (changed > startChanged || (startLocket >= 0 && locketUsed > startLocket));
}

// The guards of smmIRGenerateSwordSeed() that do not depend on turns or MP:
// whether a Sword seed can still happen today.
boolean smmIRSwordSeedEligible() {
    return have_familiar($familiar[Sword of S Words]) && get_property("_swordOfSWordsMonsterChanged").to_int()<3
        && get_property("_swordOfSWordsKills").to_int()<100 && count(cllMonstersFought(false))<3
        && available_amount($item[combat lover's locket])>0 && my_inebriety()<=inebriety_limit();
}

// What a route pass run with smmIRSkipSwordSeed (route.paid, before the later
// sword.seed task) leaves for the seed: 1 locket fight and 1 paid turn.
int smmIRSwordSeedReserve(boolean skipping, boolean eligible) { return skipping && eligible ? 1 : 0; }

// The paid pass holds the solver's pick until the next replan. Resource
// snapshots before and after each worker must use the same reservation.
monster smmIRSeedReservation;
monster smmIRReservedSeedFoe() {
    return smmIRSkipSwordSeed && smmIRReserveSwordSeed ? smmIRSeedReservation : $monster[none];
}

// MP the seed fight needs on hand: the seed skill's 30 above the route's own
// MP reserve, which smmIRMPAvailable() keeps back.
int smmIRSwordSeedMPNeeded() { return 30+max(0,smmIRSetting("mpReserve",30).to_int()); }

int smmIRLocketCapacity(int used, int reserved, boolean seedOnly) {
    int left=max(0,3-used-reserved);
    return seedOnly ? min(1,left) : left;
}

// A dedicated seed can use owned restores after the solver selects a fight.
// Standalone routes still require MP on hand.
boolean smmIRSeedMPReady(boolean dedicated, int mp, int capacity, int needed) {
    return dedicated ? max(mp,capacity)>=needed : mp>=30;
}

// smm.IR.swordSeedExclude: monster numbers, separated by commas, that the Sword
// must not be seeded with (workshed plan 3.4, #646). An excluded current target
// counts as worth nothing, so any other target beats it and the Sword moves off
// it. A word that is not a number excludes nothing.
boolean [int] smmIRSeedExcluded(string setting) {
    boolean [int] result;
    foreach i, entry in setting.split_string("[,\\s]+")
        if (create_matcher("^[0-9]+$",entry).find() && entry.to_int()>0) result[entry.to_int()]=true;
    return result;
}
float smmIRSeedOldValue(monster old, boolean [int] excluded) {
    return old==$monster[none] || excluded[old.to_int()] ? 0 : smmIRLoot(old,item_drop_modifier(),false);
}

void smmIRGenerateSwordSeed(boolean dedicated) {
    if (!smmIRSwordSeedEligible() || my_adventures()<1
        || !smmIRSeedMPReady(dedicated,my_mp(),my_maxmp(),smmIRSwordSeedMPNeeded())) return;
    if (smmIRSwordSeedOnly && smmIRSeedOnlySpent(smmIRSeedOnlyStartChanged, smmIRSeedOnlyStartLocket,
        get_property("_swordOfSWordsMonsterChanged").to_int(), count(cllMonstersFought(false)))) return;
    monster old=to_monster(get_property("swordOfSWordsMonster").to_int());
    boolean [int] excluded=smmIRSeedExcluded(get_property("smm.IR.swordSeedExclude"));
    float old_value=smmIRSeedOldValue(old,excluded);
    // Filter the shared ranking; its order is preserved.
    monster [int] shortlist;
    foreach i, foe in smmIRLocketRanked() if (foe!=old && !excluded[foe.to_int()] && smmIRSimpleLoot(foe)) shortlist[count(shortlist)]=foe;
    // Let the solver choose among all feasible improvements. The seed-only
    // pool permits one fight, including when a blocked foe needs a fallback.
    foreach i, foe in shortlist {
        float value=smmIRLoot(foe,item_drop_modifier(),false);
        // Value only the guaranteed seed fight here; subsequent fights are
        // independently replanned. No credit for 100 uncreated carriers.
        SmmIRWork work; work.kind="sword.seed"; work.foe=foe; work.companion=$familiar[Sword of S Words];
        work.companion_equipment=familiar_equipped_equipment(work.companion);
        
        if (value<=old_value) continue;
        smmIRAdd("2026-06.seed."+foe.to_int(),"Seed improved Sword target in a locket fight: "+foe,work,
            value+meat_drop(foe),0,"sword.targets",1);
        if (smmIRActions contains ("2026-06.seed."+foe.to_int())) smmIRActions["2026-06.seed."+foe.to_int()].costs["route.locket"]=1;
    }
}

int smmIRArmorPower() {
    int tao=have_skill($skill[Tao of the Terrapin]) ? 1 : 0;
    int hammer=have_effect($effect[Hammertime])>0 ? 3 : 0;
    return get_power(equipped_item($slot[hat]))*(1+tao)+get_power(equipped_item($slot[pants]))*(1+tao+hammer)+get_power(equipped_item($slot[shirt]));
}

string smmIRTrim(string s) {
    matcher m = create_matcher("^\\s*(.*?)\\s*$", s);
    return m.find() ? m.group(1) : s;
}

boolean smmIRReserveBeretForGarbo(string setting, string garboTaskMode) {
    string clean = to_lower_case(smmIRTrim(setting));
    if (clean == "true") return true;
    if (clean == "false") return false;
    string mode = to_lower_case(smmIRTrim(garboTaskMode));
    return mode != "off" && mode != "dry";
}

boolean smmIRReserveBeretForGarbo() {
    return smmIRReserveBeretForGarbo(get_property("smm.IR.reserveBeretForGarbo"), get_property("smm.daily.task.garbo"));
}

void smmIRGenerate2025() {
    if (have_familiar($familiar[Skeleton of Crimbo Past])) {
        coinmaster shop=$coinmaster[Skeleton of Crimbo Past];
        item [int] goods={$item[Smoking Pope],$item[prize turkey],$item[medicinal gruel],to_item(get_property("_crimboPastDailySpecialItem").to_int())};
        string [int] flags={"_crimboPastSmokingPope","_crimboPastPrizeTurkey","_crimboPastMedicalGruel","_crimboPastDailySpecial"};
        int reserve=max(0,smmIRSetting("boneReserve",0).to_int());
        foreach i, it in goods if (it!=$item[none] && !get_property(flags[i]).to_boolean()) {
            int cost=smmIRShopPrice(shop,it);
            if (cost<1 || item_amount($item[knucklebone])-reserve<cost) continue;
            SmmIRWork work; work.kind="bones.buy"; work.product=it; work.counter=flags[i];
            smmIRAdd("2025-12.shop."+it.to_int(),"Redeem knucklebones for "+it,work,smmIRRewardValue(it),0,"route.bones",cost);
        }
    }
    if (!smmIRReserveBeretForGarbo() && available_amount($item[prismatic beret])>0 && get_property("_beretBuskingUses").to_int()<5) {
        // The no-argument API predicts the actual current outfit. Only the hat
        // is temporarily changed by the worker, so evaluate that exact power.
        int power=smmIRArmorPower()-get_power(equipped_item($slot[hat]))*(have_skill($skill[Tao of the Terrapin]) ? 2 : 1)
            +get_power($item[prismatic beret])*(have_skill($skill[Tao of the Terrapin]) ? 2 : 1);
        int [effect] results=beret_busking_effects(power,get_property("_beretBuskingUses").to_int());
        SmmIRWork work; work.kind="beret"; work.product=$item[prismatic beret]; work.cast=$skill[Beret Busking]; work.counter="_beretBuskingUses";
        // Guaranteed Meat alone pays. Valuable effects remain a conservative bonus.
        smmIRAdd("2025-06.beret","Busk with the beret (predicted actual outfit)",work,results[$effect[none]],0,"beret.busking",1);
    }
    if (available_amount($item[April Shower Thoughts shield])>0 && !get_property("_aprilShowerGlobsCollected").to_boolean()) {
        SmmIRWork work; work.kind="shower"; work.product=$item[April Shower Thoughts shield]; work.counter="_aprilShowerGlobsCollected";
        smmIRAdd("2025-04.shower","Collect daily Shower Thoughts currency",work,0,0,"",0); smmIRUtility("2025-04.shower");
    }
}

void smmIRGenerateRecovery() {
    if (available_amount($item[bat wings])<1 || get_property("_batWingsRestUsed").to_int()>=11) return;
    int mp=min(1000,my_maxmp()-my_mp()); int hp=min(1000,my_maxhp()-my_hp());
    if (mp<100 && hp<my_maxhp()/3) return;
    SmmIRWork work; work.kind="buff"; work.product=$item[bat wings]; work.cast=$skill[Rest upside down]; work.counter="_batWingsRestUsed";
    smmIRAdd("2024-10.recovery","Free bat-wing recovery before buying restoration",work,mp*max(0,smmIRSetting("mpValue",1)),0,"bat.rest",1);
    if (mp==0 && hp>0) smmIRUtility("2024-10.recovery");
}

