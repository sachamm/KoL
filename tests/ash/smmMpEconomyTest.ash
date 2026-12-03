import <smmEcon.ash>
int checks;
int failures;
void check(boolean ok,string why) {
	checks+=1;
	if (!ok) { failures+=1; print("FAIL: "+why); }
}
void main() {
	check(smmWarMeatPerToken(150,4)==37.5,"war output quotes retain fractional Meat per token");
	check(smmWarMeatPerToken(0,4)==0 && smmWarMeatPerToken(150,0)==0,"missing quotes and non-trades cannot divide by zero");
	check(sells_item($coinmaster[Dimemaster],$item[filthy poultice]) && sell_price($coinmaster[Dimemaster],$item[filthy poultice])>0,"war output costs come from the native coinmaster catalogue");
	check(smmAutumnatonDropExpectation(10,"",0)==0.2,"below-cutoff drops receive only the two raw rolls");
	check(smmAutumnatonDropExpectation(10,"",1)==1.0,"one acuity upgrade includes ten-percent drops in all ten rolls");
	check(smmAutumnatonDropExpectation(5,"",2)==0.5,"both acuity upgrades include five-percent drops");
	check(smmAutumnatonDropExpectation(15,"",0)==1.5,"the base cutoff includes its boundary");
	check(smmAutumnatonDropExpectation(100,"p",2)==0 && smmAutumnatonDropExpectation(100,"n",2)==0,"pickpocket-only and nonstandard drops are excluded");
	check(smmAutumnatonDropExpectation(0,"0",2)==0,"an unknown rate is never invented as five percent");
	check(smmAutumnatonCappedValue(10,1000,3)==300,"expected drops are bounded by available arms' slots");
	check(smmAutumnatonCappedValue(2,200,3)==200,"unsaturated expeditions are not inflated to fill every slot");
	check(smmAutumnatonCappedValue(0,0,3)==0 && smmAutumnatonCappedValue(10,1000,0)==0,"empty zones and zero slots remain safe");
	check(smmAutumnatonSeasonalItem($location[Noob Cave])==$item[autumn sweater-weather sweater],"zone difficulty and environment determine the seasonal reward");
	check(smmAutumnatonSeasonalValue($item[autumn leaf],100,false,50,false)==100,"ordinary seasonal drops contribute their quote");
	check(smmAutumnatonSeasonalValue($item[autumn leaf],100,false,50,true)==150,"the cowcatcher adds a random seasonal drop");
	check(smmAutumnatonSeasonalValue($item[autumn leaf pendant],999,false,50,false)==0,"new untradeable collectibles receive no invented liquidation value");
	check(smmAutumnatonSeasonalValue($item[autumn leaf pendant],999,true,50,true)==100,"an owned meltable and cowcatcher each yield a random seasonal drop");
	check(smmAutumnatonSeasonalValue($item[none],0,false,50,true)==50,"zones without a unique still receive the cowcatcher reward");
	string row=mpCostHTML($item[carbonated water lily],130);
	check(row.contains_text("65.0 immediately") && row.contains_text("2.000"),"instant recovery uses the quoted price and native MP range");
	check(row.ends_with("</tr>"),"item rows close correctly");
	row=mpCostHTML($item[irradiated turtle],135);
	check(row.contains_text("4.5 per adventure for 15 adventures") && row.contains_text("2.000"),"delayed fractional regeneration is labelled and priced without truncation");
	row=mpCostHTML($item[philter of phorce],100);
	check(row.contains_text("n/a"),"an effect without MP recovery has no invented ratio");
	row=mpCostHTML($item[carbonated water lily],0);
	check(row.contains_text("unknown") && row.contains_text("n/a"),"missing quotes do not appear as free restores");
	row=smmMPRecoveryRow("logged-out source",0,0,0,0);
	check(row.contains_text("n/a") && !row.contains_text("NaN"),"zero MP and zero price are safe when logged out");
	row=mpCostHTML($item[magical mystery juice],123);
	check(row.contains_text("123.0"),"mystery juice no longer has a hardcoded 45-Meat quote");
	if (failures==0) print("PASS smmMpEconomyTest: "+checks+" checks");
	else print("FAILED smmMpEconomyTest: "+failures+" of "+checks);
}
