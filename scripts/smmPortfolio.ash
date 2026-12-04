// Pure portfolio allocation. Listings never count as cash before a sale.
record SmmPortfolioOffer {
    item it;
    boolean sell;
    boolean toTen;
    boolean whole;
    int quantity;
    int limit;
    float discount;
};

int smmPortfolioTier(SmmPortfolioOffer offer) {
    if (offer.sell) return 0;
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
