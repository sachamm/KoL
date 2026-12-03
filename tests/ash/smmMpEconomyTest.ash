import <smmEcon.ash>
int checks;
int failures;
void check(boolean ok,string why) {
	checks+=1;
	if (!ok) { failures+=1; print("FAIL: "+why); }
}
void main() {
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
