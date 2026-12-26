// Offline tests for the IoTM package lookup in scripts/smmTargets.ash.
import <smmTargets.ash>

int checks = 0;
int failures = 0;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) {
		failures += 1;
		print("FAIL " + what, "red");
	}
}

void main() {
	item tote = $item[January's Garbage Tote];
	item box = $item[January's Garbage Tote (unopened)];
	check(count(iotmItems()) > 100, "the IoTM map is shared: " + count(iotmItems()) + " packages");
	check(smmTGPackage(tote) == box, "an opened IoTM names its package");
	check(smmTGPackage(box) == $item[none], "a package is not its own product");
	check(smmTGPackage($item[seal tooth]) == $item[none], "an ordinary item has no package");
	check(!is_tradeable(tote) && is_tradeable(box), "the tote cannot be traded, its package can");
	check(smmTGAcquire(tote) == "package-buy" && smmTGBuyable(tote), "so Meat can get the tote: " + smmTGAcquire(tote));
	check(smmTGKind(tote) == "buyable", "and the register leaves it out: " + smmTGKind(tote));
	check(smmTGSource(tote).contains_text("Garbage Tote (unopened)"), "its source is the package: " + smmTGSource(tote));
	check(smmTGAcquire($item[seal tooth]) == "mall", "a tradeable item is still a mall item");
	foreach piece in $items[governor's daughter's pearl hairpin, governor's daughter's petticoats, governor's daughter's lace collar]
		check(smmTGKind(piece) == "repeatable" && smmTGSource(piece).contains_text("luxury garment"), piece + " is a target from luxury garments, not hidden with the TakerSpace package");

	check(smmTGDaysTo(0, 0, 0) == 0, "no shortfall takes no days");
	check(smmTGDaysTo(10, 0, 5) == -1 && smmTGDaysTo(10, 4, 0) == -1, "nothing measured, no estimate");
	check(smmTGDaysTo(10, 4, 2) == 5, "ten short at two a day is five days");
	check(smmTGDayGain(3, 5) == 2 && smmTGDayGain(5, 3) == 0 && smmTGDayGain(4, 4) == 0, "a day's net gain, never negative");
	check(smmTGDayAdd(2, 0) == 2 && smmTGDayAdd(3, 2) == 1 && smmTGDayAdd(2, 2) == 0 && smmTGDayAdd(1, 2) == 0, "a second close books only the new gain");
	check(smmTGDayClose("no-such-epoch") == 0, "no opening snapshot: nothing booked");
	check(smmTGDaysTo(10, 3, 1) == 4, "a part day counts as a day");
	check(smmTGMeasured($item[seal tooth]) == "", "an item never logged has no measured line");
	SmmTargetObservation [int] observations;
	int [item] before; int [item] after;
	item token=$item[fat loot token]; before[token]=2; after[token]=2;
	smmTargetObserve("20261204:1","route.fixture",1,token,before,after,observations);
	check(count(observations)==1 && observations[0].gained==0,"a target attempt without a drop remains production evidence");
	after[token]=3;
	smmTargetObserve("20261204:1","grind.fixture",2,token,before,after,observations);
	int [string] totals=smmTargetTotals(token,"",observations);
	check(totals["days"]==1 && totals["gained"]==1 && totals["turns"]==3 && totals["attempts"]==2,"two sources on one date count one measured day");
	smmTargetObserve("20261204:2","route.fixture",0,token,after,after,observations);
	smmTargetObserve("20261205:2","route.fixture",1,token,before,after,observations);
	totals=smmTargetTotals(token,"route.fixture",observations);
	check(totals["days"]==2 && totals["gained"]==1 && totals["turns"]==2,"source filters and ascensions preserve date-based rates");
	clear(observations); after[token]=before[token];
	smmTargetObserve("20261204:1","deposit.fixture",0,$item[none],before,after,observations);
	check(count(observations)==0,"a conserved inventory-to-case movement cannot create production");
	after[token]=1;
	smmTargetObserve("20261204:1","consume.fixture",1,token,before,after,observations);
	check(observations[0].gained==0,"consumed stock cannot become a negative or invented acquisition");
	smmTargetObserve("20261204:1","consume.fixture",2,token,before,after,observations);
	check(count(observations)==1 && observations[0].attempts==2 && observations[0].turns==3,"repeated same-day observations aggregate without losing attempts or growing per fight");
	clear(observations); boolean [item] intended; intended[token]=true; intended[$item[seal tooth]]=true;
	smmTargetObserve("20261204:1","multi.fixture",1,intended,before,before,observations);
	check(count(observations)==2 && smmTargetTotals(token,"",observations)["attempts"]==1,"all modeled outputs retain zero-drop observations rather than sampling only successful production");
 check(smmTargetRowsValid(observations),"valid zero-reward observations remain readable history");
 observations[0].attempts=0;
 check(!smmTargetRowsValid(observations),"a malformed zero-attempt row cannot replace persisted history");
 observations[0].attempts=1; observations[1]=observations[0];
 check(!smmTargetRowsValid(observations),"duplicate epoch/source/target evidence cannot inflate measured rates");
 string serialized="0\t20261204:1\tfixture\tseal tooth\t1\t0\t1";
 check(smmTargetTextValid(serialized) && !smmTargetTextValid(serialized+"\n"+serialized),"duplicate serialized map keys refuse before Mafia can overwrite a row");
 check(!smmTargetTextValid("malformed evidence") && !smmTargetTextValid("# no observations"),"nonempty corrupt files do not masquerade as a new empty history");
 clear(observations); observations[0]=new SmmTargetObservation("20261204:1","fixture",$item[seal tooth],1,0,1);
 string fixture="smm-target-offline-format-fixture.txt";
 check(map_to_file(observations,fixture) && smmTargetTextValid(file_to_buffer(fixture).to_string()),"Mafia's real observation serialization passes the strict file preflight");

	if (failures == 0) print("PASS smmTargetsTest: " + checks + " checks", "green");
	else print("FAIL smmTargetsTest: " + failures + " of " + checks + " checks failed", "red");
}
