// The most a sale (tiers 1 and 2) may be paid: the average less the discount.
int smmSpendSaleCap(float average, float minDiscount) {
	return average > 0 ? floor(average * (1.0 - min(0.95, max(0.2, minDiscount)))) : 0;
}
// The most a whole gap that is not on sale (tiers 3 and 4) may be paid.
int smmSpendRankCap(float average, int percent) {
	return average > 0 ? floor(average * (100 + min(10, max(0, percent))) / 100.0) : 0;
}

// Pure portfolio allocation. Listings never count as cash before a sale.
record SmmPortfolioOffer {
    item it;
    boolean sell;
    boolean toTen;
    boolean whole;
    int quantity;
    int limit;
    float discount;
    boolean craft;
    int craftId;
    int cashCost;
    int economicCost;
    boolean untradeable;
    int poolCharges;
    string poolKey;
    int [item] ownedUsed;
    int [int] depthUsed;
    string [int] depthIdentity;
    int tier;
    int missing;
    int yieldQty;
    int [item] recipe;
    int chargeValue;
    float average;
    int utility;
    boolean wholeOnly;
    boolean absent;
    int buyPrice;
};

int smmPortfolioTier(SmmPortfolioOffer offer) {
    if (offer.sell) return 0;
    if (offer.craft) return offer.tier;
    if (offer.discount >= 0.2) return offer.toTen ? 1 : 2;
    return offer.toTen ? 3 : 4;
}

SmmPortfolioOffer [int] smmPortfolioPlan(SmmPortfolioOffer [int] offers, int budget) {
    SmmPortfolioOffer [int] ordered;
    foreach i, offer in offers {
        if (offer.it==$item[none] || offer.quantity<=0 || offer.limit<=0) continue;
        ordered[count(ordered)]=offer;
    }
    // Stable sorts leave item ID as the deterministic final tie breaker.
    sort ordered by value.it.to_int();
    sort ordered by value.quantity*to_float(value.limit);
    sort ordered by -value.discount;
    sort ordered by smmPortfolioTier(value);
    SmmPortfolioOffer [int] selected;
    boolean [item] seen;
    int remaining=max(0,budget);
    foreach i, offer in ordered {
        if (seen[offer.it]) continue; // one physical direction per item
        int quantity=offer.sell ? offer.quantity : min(offer.quantity,remaining/offer.limit);
        if (quantity<=0 || (offer.whole && quantity<offer.quantity)) continue;
        SmmPortfolioOffer choice;
        choice.it=offer.it; choice.sell=offer.sell; choice.toTen=offer.toTen;
        choice.whole=offer.whole; choice.quantity=quantity; choice.limit=offer.limit;
        choice.discount=offer.discount;
        selected[count(selected)]=choice;
        seen[offer.it]=true;
        if (!offer.sell) remaining-=quantity*offer.limit;
    }
    return selected;
}

int smmPortfolioSurplus(int inventory, int keep, int held, int caseCopies, int stock, int first, boolean known) {
    if (!known || first<=0) return 0;
    return min(max(0,inventory-max(0,keep)-max(0,held)),max(0,caseCopies+stock-first));
}

// One row per verified item/store/price. Limits are shared across price rows.
record SmmPortfolioDepth { item it; int store; int price; int stock; };
record SmmPortfolioCraftState {
    int [string] poolLeft;
    int dailyCraftCashLeft;
    int untradeableCashLeft;
    int [item] ownedSpare;
    int [item] proceeds;
    int [item] ceiling;
    SmmPortfolioDepth [int] depth;
    int [int] used;
    int [item,int] storeLeft;
    int ingredientCap;
    float minDiscount;
    boolean rankPass;
    int rankPercent;
};

int smmPortfolioCraftCount(int missing, int yieldQty) {
    return missing < 1 || yieldQty < 1 ? 0 : 1 + (missing-1)/yieldQty;
}

int smmPortfolioDraw(SmmPortfolioCraftState ctx, int [int] taken, item it, int limit) {
    int best=-1;
    foreach i, row in ctx.depth {
        if (i<0 || row.it!=it || row.price<1 || row.price>limit || row.stock<=ctx.used[i]+taken[i]) continue;
        int left=ctx.storeLeft[it,row.store];
        foreach j, n in taken if (ctx.depth[j].it==it && ctx.depth[j].store==row.store) left-=n;
        if (left>0 && (best<0 || row.price<ctx.depth[best].price)) best=i;
    }
    if (best<0) return 0;
    taken[best]+=1;
    return ctx.depth[best].price;
}

// Rebuild from immutable recipe inputs after each allocation. A failed step
// must not leak its partial debit into the preceding eligible prefix.
SmmPortfolioOffer smmPortfolioPrice(SmmPortfolioOffer src, SmmPortfolioCraftState ctx, int budget) {
    SmmPortfolioOffer best;
    int missing=src.missing;
    int steps=smmPortfolioCraftCount(missing,src.yieldQty);
    if (steps==0 || count(src.recipe)==0 || src.chargeValue<0 || src.poolKey=="") return best;
    int cap=smmSpendRankCap(src.average,ctx.rankPercent);
    if (src.untradeable) {
        if (src.utility<=0 || ctx.untradeableCashLeft<=0) return best;
    } else if (cap<=0 || (src.buyPrice<=0 && !src.absent)) return best;
    float totalValue=src.untradeable ? src.utility : to_float(missing)*(src.absent ? cap : min(cap,src.buyPrice));
    int charges=ctx.poolLeft[src.poolKey]+(src.poolKey=="general" ? 0 : ctx.poolLeft["general"]);
    int [item] owned;
    int [int] taken;
    int cash; int cost;
    int available=min(budget,ctx.dailyCraftCashLeft);
    if (src.untradeable) available=min(available,ctx.untradeableCashLeft);
    int step=0;
    while (step<steps && step<charges) {
        step+=1;
        float inputs=0.0;
        foreach it, qty in src.recipe {
            if (qty<=0) return best;
            int spare=min(qty,max(0,ctx.ownedSpare[it]-owned[it]));
            if (spare>0 && (!(ctx.proceeds contains it) || ctx.proceeds[it]<0)) return best;
            owned[it]+=spare;
            inputs+=spare*to_float(ctx.proceeds[it]);
            for n from 1 upto qty-spare {
                int price=smmPortfolioDraw(ctx,taken,it,ctx.ceiling[it]);
                if (price<1 || price>available-cash) return best;
                cash+=price;
                inputs+=price;
            }
        }
        if (inputs>ctx.ingredientCap || inputs+src.chargeValue>2147483647-cost) return best;
        cost+=inputs.to_int()+src.chargeValue;
        int credit=step==steps ? missing : step*src.yieldQty;
        if (cost>totalValue || cost>totalValue*credit/missing) break;
        boolean whole=credit==missing;
        if (!whole && src.wholeOnly) continue;
        boolean sale=!src.untradeable && cost<=to_float(credit)*smmSpendSaleCap(src.average,ctx.minDiscount);
        if (!sale && (!whole || (!src.untradeable && !ctx.rankPass))) continue;
        SmmPortfolioOffer result;
        result.it=src.it; result.toTen=src.toTen; result.whole=whole; result.quantity=credit;
        result.craft=true; result.craftId=src.craftId; result.cashCost=cash; result.economicCost=cost;
        result.untradeable=src.untradeable; result.poolKey=src.poolKey; result.poolCharges=step;
        result.discount=1.0-cost/(src.untradeable ? to_float(src.utility) : credit*src.average);
        if (sale) result.discount=max(result.discount,max(0.2,ctx.minDiscount));
        result.tier=(sale ? 1 : 3)+(src.toTen ? 0 : 1);
        foreach it, n in owned result.ownedUsed[it]=n;
        foreach i, n in taken {
            result.depthUsed[i]=n;
            SmmPortfolioDepth row=ctx.depth[i];
            result.depthIdentity[i]=row.it.to_int()+"/"+row.store+"/"+row.price;
        }
        // Prefer a qualifying sale prefix to a lower-priority rank fill.
        // Within one tier keep the longest affordable prefix.
        if (best.quantity==0 || result.tier<=best.tier) best=result;
    }
    return best;
}

SmmPortfolioOffer [int] smmPortfolioPlan(SmmPortfolioOffer [int] offers, int budget, SmmPortfolioCraftState initial) {
    SmmPortfolioCraftState ctx;
    ctx.dailyCraftCashLeft=initial.dailyCraftCashLeft;
    ctx.untradeableCashLeft=initial.untradeableCashLeft;
    ctx.depth=initial.depth; ctx.proceeds=initial.proceeds; ctx.ceiling=initial.ceiling;
    ctx.ingredientCap=initial.ingredientCap; ctx.minDiscount=initial.minDiscount;
    ctx.rankPass=initial.rankPass; ctx.rankPercent=initial.rankPercent;
    foreach k,v in initial.poolLeft ctx.poolLeft[k]=v;
    foreach it,v in initial.ownedSpare ctx.ownedSpare[it]=v;
    foreach i,v in initial.used ctx.used[i]=v;
    foreach it,store,v in initial.storeLeft ctx.storeLeft[it,store]=v;
    SmmPortfolioOffer [int] plan;
    boolean [item] seen;
    int remaining=max(0,budget);
    while (count(plan)<count(offers)) {
        SmmPortfolioOffer [int] candidates;
        foreach i, src in offers {
            if (src.it==$item[none] || seen[src.it]) continue;
            SmmPortfolioOffer o;
            if (src.craft) o=smmPortfolioPrice(src,ctx,remaining);
            else {
                if (src.limit<=0 || src.quantity<=0) continue;
                o.it=src.it; o.sell=src.sell; o.whole=src.whole; o.toTen=src.toTen;
                o.limit=src.limit; o.discount=src.discount;
                o.quantity=o.sell ? src.quantity : min(src.quantity,remaining/src.limit);
                if (o.sell && ctx.ownedSpare contains o.it) o.quantity=min(o.quantity,ctx.ownedSpare[o.it]);
                if (!o.sell && ctx.ceiling contains o.it) {
                    int n=0;
                    while (n<o.quantity && smmPortfolioDraw(ctx,o.depthUsed,o.it,o.limit)>0) n+=1;
                    o.quantity=n;
                }
                if (o.whole && o.quantity<src.quantity) continue;
                if (!o.sell) o.cashCost=o.quantity*o.limit;
            }
            if (o.quantity>0) candidates[count(candidates)]=o;
        }
        if (count(candidates)==0) break;
        sort candidates by value.it.to_int();
        sort candidates by (value.craft ? to_float(value.economicCost) : value.quantity*to_float(value.limit));
        sort candidates by -value.discount;
        sort candidates by smmPortfolioTier(value);
        SmmPortfolioOffer choice=candidates[0];
        plan[count(plan)]=choice;
        seen[choice.it]=true;
        remaining-=choice.cashCost;
        if (choice.sell) ctx.ownedSpare[choice.it]=max(0,ctx.ownedSpare[choice.it]-choice.quantity);
        if (choice.craft) {
            ctx.dailyCraftCashLeft-=choice.cashCost;
            if (choice.untradeable) ctx.untradeableCashLeft-=choice.cashCost;
            int dedicated=min(ctx.poolLeft[choice.poolKey],choice.poolCharges);
            ctx.poolLeft[choice.poolKey]-=dedicated;
            ctx.poolLeft["general"]-=choice.poolCharges-dedicated;
            foreach it,n in choice.ownedUsed ctx.ownedSpare[it]-=n;
        }
        foreach i,n in choice.depthUsed {
            ctx.used[i]+=n;
            ctx.storeLeft[ctx.depth[i].it,ctx.depth[i].store]-=n;
        }
    }
    return plan;
}
