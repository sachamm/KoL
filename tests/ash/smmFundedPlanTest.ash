import <resources.ash>
int checks; int failures;
void check(boolean ok,string why) { checks+=1; if (!ok) { failures+=1; print("FAIL: "+why); } }
void main() {
 SmmRPSetupRequest request;
 request.description="offline paid restoration"; request.known=true; request.opportunity=150;
 request.cash=50; request.paid_turns=1; request.gains="mp.current=10"; request.caps="mp.current=10";
 SmmRPPreparation model=smmRPSetupModel(request);
 check(model.cash==50 && model.paid_turns==1 && model.opportunity==150 && model.gains["mp.current"]==10,"the flat preparation schema preserves cash, paid turns and capped output");
 check(count(model.costs)==0 && smmRPSetupUnits("mayam.meat=1,mp.current=1000",1000000)["mayam.meat"]==1,"a paid-only setup needs no fictional input charge and resource names remain typed");
 SmmRPSetupRequest [string] setup; setup["restore"]=request;
 check(map_to_file(setup,"smm-funded-setup-fixture.txt"),"the offline setup file is reviewable TSV");
 SmmRPSetupRequest [string] loaded;
 check(file_to_map("smm-funded-setup-fixture.txt",loaded) && loaded["restore"].cash==50 && loaded["restore"].gains=="mp.current=10","the documented setup fields round-trip through native map files");
 SmmRPRequest [string] actions;
 actions["cast"].description="enabled reward"; actions["cast"].limit=1; actions["cast"].eligible=true; actions["cast"].valued=true;
 actions["cast"].direct_meat=300; actions["cast"].costs="mp.current=10";
 SmmRPResource [string] pools;
 pools["mp.current"]=new SmmRPResource("physical MP",0,true,"");
 pools["meat.current"]=new SmmRPResource("existing cash",100,true,"");
 pools["budget.setup"]=new SmmRPResource("funded allowance",100,true,"");
 pools["turns.paid"]=new SmmRPResource("remaining horizon",2,true,"");
 check(map_to_file(actions,"smm-funded-actions-fixture.txt") && map_to_file(pools,"smm-funded-pools-fixture.txt"),"the forecast uses explicit action and physical-state files");
 SmmRPAction [string] readActions=smmRPReadRequests("smm-funded-actions-fixture.txt");
 SmmRPReservation [int] holds;
 SmmRPPreparation [string] preparations; preparations["restore"]=smmRPSetupModel(loaded["restore"]);
 SmmRPPreparedPlan plan=smmRPSolveFundedPrepared(readActions,preparations,pools,holds,new SmmRPContext("offline.fixture",100,false,0,20000));
 check(plan.valid && plan.optimal && plan.economic==150 && plan.allocation.quantity["cast"]==1,"the decoded scenario compares full setup cost against its enabled reward");
 check(cli_execute("resources funded-setup-plan smm-funded-actions-fixture.txt smm-funded-setup-fixture.txt smm-funded-pools-fixture.txt - offline.fixture 100 0"),"the read-only command completes entirely from supplied logged-out files");
 check(pools["mp.current"].remaining==0 && pools["meat.current"].remaining==100 && count(holds)==0,"forecasting leaves the caller's physical state and reservation ledger unchanged");
 if (failures==0) print("PASS smmFundedPlanTest: "+checks+" checks"); else print("FAILED smmFundedPlanTest: "+failures+" of "+checks);
}
