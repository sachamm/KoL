import <smmIotmRouteMore.ash>
int checks;
int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
    coinmaster shop=$coinmaster[Kiwi Kwiki Mart];
    int [item] recipe=sell_cost(shop,$item[mini kiwitini]);
    check(count(recipe)==2 && recipe[$item[mini kiwi]]==1 && recipe[$item[bottle of vodka]]==1,"the native kiwitini row charges both ingredients");
    string key=smmIRKiwiCostKey(recipe);
    check(key.contains_text($item[mini kiwi].to_int()+":1;") && key.contains_text($item[bottle of vodka].to_int()+":1;"),"both ingredient quantities are frozen in the plan");
    recipe[$item[bottle of vodka]]=2;
    check(smmIRKiwiCostKey(recipe)!=key,"a changed secondary ingredient invalidates the recipe");
    remove recipe[$item[bottle of vodka]];
    check(smmIRKiwiCostKey(recipe)!=key,"a removed ingredient also invalidates the recipe");
    recipe=sell_cost(shop,$item[mini kiwi bikini]);
    check(recipe[$item[mini kiwi]]==2 && smmIRKiwiCostKey(recipe)!="","ordinary single-currency rows still work");
    recipe[$item[mini kiwi]]=0;
    check(smmIRKiwiCostKey(recipe)=="","a zero-price recipe cannot consume unmodeled ingredients");
    clear(recipe);
    recipe[$item[bottle of vodka]]=1;
    check(smmIRKiwiCostKey(recipe)=="","a row without kiwis is not a Kiwi trade");
    recipe[$item[mini kiwi]]=1;
    recipe[$item[none]]=1;
    check(smmIRKiwiCostKey(recipe)=="","an invalid currency is rejected");
    recipe=sell_cost(shop,$item[mini kiwitini]);
    check(!smmIRKiwiMayPay(recipe,1),"logged-out missing inventory cannot trigger implicit ingredient acquisition");
    check(!smmIRKiwiMayPay(recipe,0),"a zero batch never passes the payment boundary");
    check(smmIRKiwiDailyAllowed($item[mini kiwitini],2,3,5,false),"a batch may exactly fill the shared daily cap");
    check(!smmIRKiwiDailyAllowed($item[mini kiwitini],3,3,5,false),"a stale batch cannot exceed the remaining cap");
    check(!smmIRKiwiDailyAllowed($item[mini kiwitini],1,5,5,false),"an exhausted cap prevents a further trade");
    check(smmIRKiwiDailyAllowed($item[mini kiwi intoxicating spirits],1,0,5,false),"the first single spirits purchase remains available");
    check(!smmIRKiwiDailyAllowed($item[mini kiwi intoxicating spirits],2,0,5,false),"spirits cannot be batched past their native daily limit");
    check(!smmIRKiwiDailyAllowed($item[mini kiwi intoxicating spirits],1,0,5,true),"already-bought spirits cannot be requested again");
    SmmIRWork work; work.kind="more.kiwi"; work.product=$item[mini kiwitini]; work.parameters="stale";
    check(!smmIRMoreDispatch(work),"a stale recipe is refused before a shop request");
    if (failures==0) print("PASS smmIotmKiwiTest: "+checks+" checks");
    else print("FAILED smmIotmKiwiTest: "+failures+" of "+checks);
}
