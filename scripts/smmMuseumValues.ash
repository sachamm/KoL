import <smmIotmRouteCore.ash>

record SmmMVQuote { boolean known; float value; float sale; float replacement; float utility; string reason; };

SmmMVQuote smmMVCombine(boolean rankKnown,int rankAge,int maxAge,int missing,float sale,float replacement,boolean explicitRankWeight,float utility) {
 SmmMVQuote result;
 if (!rankKnown || rankAge<0 || maxAge<0 || rankAge>maxAge || sale<0 || replacement<0 || utility<0) { result.reason="unknown or stale valuation inputs"; return result; }
 result.sale=sale; result.replacement=missing>0 ? replacement : 0;
 result.utility=explicitRankWeight && missing>0 ? utility : 0;
 if (missing>0 && replacement<=0 && result.utility<=0) { result.reason="a needed copy has no known replacement price or explicit rank weight"; return result; }
 result.value=max(sale,result.replacement)+result.utility;
 if (result.value>1000000000.0) { result.reason="valuation exceeds the supported bound"; return result; }
 result.known=true; result.reason="one-copy marginal snapshot; sale, retained value and rank utility are separate";
 return result;
}

SmmMVQuote smmMVQuote(item it,int maxAge) {
 SmmMVQuote unknown; unknown.reason="no fresh cached Museum evidence";
 if (!is_displayable(it) || !smmMuseumStored(it) || smmMuseumAgeDays(it)>maxAge || smmMuseumAgeDays(it)<0) return unknown;
 SmmMuseumEntry entry=smmMuseumEntry(it);
 if (entry.checked<=0 || entry.checked>smmMuseumNow() || entry.mine!=smmMuseumDisplay(it)) return unknown;
 SmmMuseumGoal goal=smmMuseumGoal(it);
 if (!goal.known) return unknown;
 float sale=smmIRSurplusValue(it,1); float replacement;
 string explicit=get_property("smm.IR.museumCopyValue."+it.to_int());
 if (explicit!="") replacement=max(0,explicit.to_float());
 else if (it.tradeable && smmIRMarkets[it].valid) replacement=min(smmIRReplacementPrices[it],smmPriceCap(smmIRMarkets[it].price));
 return smmMVCombine(goal.known,smmMuseumAgeDays(it),maxAge,smmMuseumMissing(it,goal),sale,replacement,
     get_property("smm.IR.museumRankValue")!="",smmMuseumProgress(it,1));
}

string smmMVJson(SmmMVQuote [item] quotes) {
 string result="{"; boolean any;
 foreach it, quote in quotes if (it!=$item[none] && quote.known && quote.value>=0 && quote.value<=1000000000.0) {
  result+=(any ? "," : "")+"\""+it.to_int()+"\":"+quote.value; any=true;
 }
 return result+"}";
}

void smmMVExport(boolean [item] requested,string output) {
 if (my_id()<1 || !smmMuseumEnabled()) abort("Museum value export requires an active character and collection policy.");
 if (!create_matcher("^smm-[A-Za-z0-9_.-]+\\.json$",output).find() || output.contains_text("..")) abort("Use a new smm-*.json preview filename without directories.");
 if (file_to_buffer(output).length()>0 || file_to_buffer(output+".tsv").length()>0) abort("Preview already exists; preserve it and choose a new filename.");
 int age=get_property("smm.IR.valueExportMaxRankAgeDays")=="" ? 7 : get_property("smm.IR.valueExportMaxRankAgeDays").to_int();
 if (age<0 || age>30) abort("Value export rank age must be from 0 to 30 days.");
 SmmMVQuote [item] quotes; int known;
 buffer evidence;
 evidence.append("item\tknown\tvalue\tsale\treplacement\trank_utility\tobserved\tcontext\treason\n");
 string context=my_id()+":"+my_ascensions()+":"+my_turncount()+":"+my_adventures();
 foreach it, include in requested if (include && it!=$item[none]) {
  SmmMVQuote quote=smmMVQuote(it,age); quotes[it]=quote;
  if (quote.known) known+=1;
  evidence.append(it.to_int()+"\t"+quote.known+"\t"+quote.value+"\t"+quote.sale+"\t"+quote.replacement+"\t"+quote.utility+"\t"+now_to_int()/1000+"\t"+context+"\t"+quote.reason+"\n");
 }
 if (known<1) abort("No requested item has a complete fresh marginal valuation; no preview written.");
 if (!evidence.buffer_to_file(output+".tsv")) abort("Could not write the valuation evidence; JSON not written.");
 buffer json; json.append(smmMVJson(quotes));
 if (!json.buffer_to_file(output)) abort("Could not write the JSON preview; evidence retained.");
 print("Wrote "+known+" marginal values to data/"+output+" and its evidence TSV. Review both before installing values as garbo_item_values.json; values change as stock, ranks and liquidity change.","blue");
}
