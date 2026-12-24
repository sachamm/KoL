import <gbc.ash>
int checks;
int failures;
void check(boolean ok,string why) {
	checks+=1;
	if (!ok) { failures+=1; print("FAIL: "+why); }
}
void main() {
	check(smmGbcBuffCopies(30,30,10)==0,"a sufficient active buff needs no purchase");
	check(smmGbcBuffCopies(30,60,10)==0,"an overextended buff needs no purchase");
	check(smmGbcBuffCopies(30,21,10)==1,"only the missing duration is bought");
	check(smmGbcBuffCopies(30,0,10)==3,"an absent buff still buys its full duration");
	check(smmGbcBuffCopies(0,0,10)==0,"no pending turns need no buff");
	check(smmGbcBuffCopies(30,0,0)==0,"an unknown duration cannot divide by zero or buy");
	// #456: the order and the cigarettes are bought once a day, not on every start.
	check(starts_with(kGbcSuppliesKey,"_"),"the supplies claim resets at rollover");
	check(smmGbcSuppliesDue(""),"the first start of the day buys the supplies");
	check(!smmGbcSuppliesDue("true"),"a retried or rerun start buys nothing more");
	check(smmGbcSuppliesDue("false"),"an explicit false is not a claim");
	if (failures==0) print("PASS smmGbcTest: "+checks+" checks");
	else print("FAILED smmGbcTest: "+failures+" of "+checks);
}
