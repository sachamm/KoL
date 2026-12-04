import <smmMuseumValues.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 SmmMVQuote quote=smmMVCombine(true,0,7,5,10,100,false,5000);
 check(quote.known && quote.value==100 && quote.utility==0,"needed-copy replacement does not invent a Meat price for rank utility");
 quote=smmMVCombine(true,0,7,5,10,100,true,5000);
 check(quote.value==5100 && quote.sale==10 && quote.replacement==100 && quote.utility==5000,"an explicit rank weight remains visible separately from sale value");
 quote=smmMVCombine(true,0,7,0,10,100,true,5000);
 check(quote.value==10 && quote.utility==0 && quote.replacement==0,"completed collection tiers use the next copy's bounded sale value");
 check(!smmMVCombine(false,0,7,5,10,100,true,5000).known && !smmMVCombine(true,8,7,5,10,100,true,5000).known,"unknown and stale rankings cannot authorize a static override");
 check(!smmMVCombine(true,0,7,5,10,0,false,0).known,"unknown retained-copy value is omitted rather than treated as disposable surplus");
 SmmMVQuote [item] rows; rows[$item[seal tooth]]=smmMVCombine(true,0,7,0,10,0,false,0);
 rows[$item[helmet turtle]]=smmMVCombine(false,0,7,0,100,0,false,0);
 string json=smmMVJson(rows);
 check(json=="{\""+$item[seal tooth].to_int()+"\":10.0}" || json=="{\""+$item[seal tooth].to_int()+"\":10}","garbo JSON uses canonical numeric item keys and omits unknown rows");
 clear(rows);
 check(smmMVJson(rows)=="{}","an empty preview is valid JSON without invented values");
 if (failures==0) print("PASS smmMuseumValuesTest: "+checks+" checks"); else print("FAILED smmMuseumValuesTest: "+failures+" of "+checks);
}
