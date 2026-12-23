// Offline only: smmHallo puts the Backup outfit back on when it saved it (#458).
import <smmHallo.ash>
int checks;
int failures;
void check(boolean ok,string why) {
	checks+=1;
	if (!ok) { failures+=1; print("FAIL: "+why); }
}
void main() {
	check(smmHalloRestoresBackup(true,false),"a saved Backup outfit is put back on at the end of the run");
	check(!smmHalloRestoresBackup(false,false),"a run that stopped before saving it does not wear an old Backup outfit");
	check(!smmHalloRestoresBackup(true,true),"equipment is not changed from inside a fight");
	if (failures==0) print("PASS smmHalloTest: "+checks+" checks");
	else print("FAILED smmHalloTest: "+failures+" of "+checks);
}
