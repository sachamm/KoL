// #390/#392 PR-B1 tests.
import <smmDailyTasks.ash>
int checks,failures;
void ck(boolean ok,string w){checks++;if (!ok){failures++;print("FAIL: "+w);}}
void check(boolean ok,string w){ck(ok,w);}
boolean nr(float a,float b){return a - b<0.5&&b - a<0.5;}
boolean near(float a,float b){return nr(a,b);}
boolean nearRate(float a,float b){return a - b<0.0005&&b - a<0.0005;}
SmmDCSplit ts(float [int] v,int t,float voa,float ex,float tk){return smmDCSTurnSplitFrom(v,t,voa,ex,tk);}
SmmDCSplit t4(float [int] v,int t,float ex,float tk){return ts(v,t,4500,ex,tk);}
float e4(float [int] v,int t,float ex,float tk,int s){return smmDCSExtraValueFrom(v,t,4500,ex,tk,s);}
float [int] rk(float [int] p,boolean [int] g,float [int] v,float [int] r,int [int] c,int m,int o){return smmDCSRankedFrom(p,g,v,r,c,m,o);}
SmmDCLRoomCand rc(string p,string e,float b,float gm,float a,float r){return new SmmDCLRoomCand(p,e,b,gm,a,r);}
SmmDCLPile pl(string p,string e,float d,boolean g,float v,float gm){return new SmmDCLPile(p,e,d,g,v,gm);}
SmmDCLMapRow mr(int id,int x,int y,string e,boolean sp,float d){return new SmmDCLMapRow(id,x,y,d,e,"","","trial","Pile of "+e+" Gems",sp,false,false);}
void mp(string p,string e,float d){smmDCLMapCache[p]=mr(1,1,1,e,false,d);}
void mU(string p,string e,float d,int y){mp(p,e,d);smmDCLMarkUnknown(p,0,1);smmDCLNoteUnknownSeen(p,e,y);}
void clrT(){clear(smmDCLMapCache);clear(smmDCLGemValues);clear(smmDTestProps);clear(smmDCLTMNeed);clear(smmDCLTRepl);clear(smmDCLTPPrice);clear(smmDCLTEff);smmDCLHasTOut=false;}
void gv(string e,float a,int n,float r,int p){smmDCLGemValues[e]=a;smmDCLTMNeed[e]=n;if (r>0) smmDCLTRepl[e]=r;if (p>=0) smmDCLTPPrice[e]=p;}
void gv(string e,float a,int p){gv(e,a,0,0,p);}
float hcF(int u,int s){return smmDCSGemHaircutFrom(u,s,0.10,0.30);}
float flF(boolean sp,boolean ok,float o,string r){return smmDCSFloorFrom(sp,ok,o,r,5175,4500);}
SmmDCSplitState ps(string r,string e){return smmDCSParseSplitFrom(r,e);}
string fs(string e,string p,SmmDCSplit s,float x,float x5,int sp,int ti){return smmDCSFormatSplit(e,p,s,x,x5,sp,ti);}
string fs(string e,string p,SmmDCSplit s,float x,float x5,int sp){return smmDCSFormatSplit(e,p,s,x,x5,sp);}
void spP(string k,string v){smmDTestProps["smm.daily."+k]=v;}
void spT(string k,string v){smmDTestProps[k]=v;}
void setS(SmmDCSplit s,float x5,int sp,int ti){spT(kSmmDCLSplitKey,fs(smmDEpoch(),"labyrinth",s,0,x5,sp,ti));}
void initS(boolean rb,string cap){clrT();spP(kSmmDCSwitchTurnSplit,"true");if (rb) spP(kSmmDCSwitchResistBoost,"true");if (cap!="") spP("crimboResistBoostCap",cap);}
int adC(float [int] c,float [int] o,float [int] p,int m,int b,int f,int l,int u){return smmDCSPotionAdmitCountFrom(c,o,p,m,b,f,l,u);}
int adC(float [int] c,float [int] o,int m,int b,int f,int l,int u){return smmDCSPotionAdmitCountFrom(c,o,m,b,f,l,u);}
boolean pElg(float v,float f){return smmDCSPotionPileEligibleFrom(v,f);}
int rmT(int a,int b,int c,int d){return smmDCSRemTurnsFrom(a,b,c,d);}
int rmT(int a,int b,int c){return smmDCSRemTurnsFrom(a,b,c);}
float oDl(float a,float b){return smmDCSObjDeltaFrom(a,b);}
void nGS(SmmDCSGemShop [int] m,int id,int d,int b,int a){smmDCSNoteGemShopFrom(m,id,d,b,a);}
int oS(SmmDCSGemShop [int] m,int id){return smmDCSOwnSalesFrom(m,id);}
void nU(SmmDCSUnknownSeen [string] s,string p,string e,string d,int y){smmDCSNoteUnknownFrom(s,p,e,d,y);}
boolean pSF(int r,int c,int m,int b){return smmDCSPotionShouldFinishFrom(r,c,m,b);}
string dSE(int i,int c,float p,int m,int s,int k){return smmDCSDietStoreEntryFrom(i,c,p,m,s,k);}
float oTh(float [int] v,float [int] r,int [int] c,int o){return smmDCSOtherThresholdFrom(v,r,c,o);}
string rPt(string e){return smmDCSResistPotion(e);}
string sRR(string e,string s,int h,int c){return smmDCLShortRestoreReasonFrom(e,s,h,c);}
string [int] rV(string [int] v,float [int] vl,float f,boolean k){return smmDCSRankVeinsFrom(v,vl,f,k);}
string [int] pOr(string [int] e,float [string] g,int [string] c,int l){return smmDCSPotionOrderFrom(e,g,c,l);}
int lSt(int a,int b,int c){return smmDCSLabyrinthStopFrom(a,b,c);}
float tFl(boolean a,boolean b,float c,float d,string r){return smmDCSTargetFloorFrom(a,b,c,d,r);}
float [int] gPV,gVV,gRV,gBI,gJO,gJP,gHR;boolean [int] gPG,gHW;int [int] gRC;float [string] gJB;
void rJ(SmmDCLPile [int] p,string [int] v,float [string] a,int [string] n,float [string] r,SmmDCLRoomCand [int] c,int [string] pr,int oc,float orf,boolean sw){clear(gPV);clear(gPG);clear(gVV);clear(gRV);clear(gRC);clear(gBI);smmDCLJointMuseumAllocateFrom(p,v,a,n,r,c,pr,true,0.0,oc,gPV,gPG,gVV,gRV,gRC,gBI,orf,sw);}
SmmDCSplit hs(int t,SmmDCLOutside o){smmDCLSolvingSplit=true;SmmDCSplit s=smmDCLHorizonSplitNow(t,o,0,0,gHR,gHW);smmDCLSolvingSplit=false;return s;}
void rPA(string el,string [int] dp,boolean bnd,float fl){clear(gJB);clear(gJO);clear(gJP);smmDCLJointPotionAdmitNow(el,dp,bnd,0,fl,gJB,gJO,gJP);}
float [int] gRk(int m,int o){return rk(gPV,gPG,gVV,gRV,gRC,m,o);}
string [int] rPE(SmmDCLPile [int] d,int t,SmmDCLPile [int] bp,SmmDCLOutside o,float orf){smmDCLSolvingSplit=true;string [int] e=smmDCLRankedPotionElemsNow(false,d,t,bp,o,orf,0,true,true);smmDCLSolvingSplit=false;return e;}
boolean pEl(string e){return smmDCLPotElemSelectedNow(e,false,0);}
void te(string e,int n){smmDCLTEff[e]=n;}
int pR(SmmDCLRoomCand [int] c,int [string] r,int [string] n,int o,boolean s){return smmDCLPickRoomFrom(c,r,n,o,4700,4700,s);}

// Plan v5 2.4 (#526): the Definitions' G(n), r and the split's choices at b = 3,000.
float [int] p6Tail(int piles,float pileV,int veins,float veinV){float [int] o;for (int i=0;i<piles;i++) o[count(o)]=pileV;for (int i=0;i<veins;i++) o[count(o)]=veinV;return o;}
// The interim (2.2 with 1.12(f)): every pile and vein at or above VOA, best first, no turns kept for garbo;
// garbo gets the rest only with Dinsey access or at least crimboGarboMinTurns (40) turns.
int p6InterimK(float [int] r,int t,float voa){int n=0;foreach i,v in r if (v>=voa) n+=1;return min(t,n);}
boolean p6InterimGarbo(int rest,boolean access){return rest>0&&(access||rest>=40);}
SmmDCSplit p6Split(float [int] r,int t,float rate,float ticket){
smmDCSGarboNow=smmDCSGarboModelFrom(3000.0,rate,0,0);SmmDCSplit s=smmDCSTurnSplitFrom(r,t,4500.0,50000.0,ticket);smmDCSGarboNow=new SmmDCSGarboModel();return s;
}
void p6Same(float [int] c,int t,float rt,string tag){
SmmDCSplit s=p6Split(c,t,rt,149000);int ki=p6InterimK(c,t,4500);
ck(s.k==ki&&s.k==t&&!p6InterimGarbo(t - ki,false),"split = interim: T "+t+" r "+rt+" "+tag+": k "+s.k+" vs "+ki);
}
void p6Tests(){
smmDCSGarboNow=new SmmDCSGarboModel(); // earlier live-path checks set it
// G(n): n x VOA + e(n) + b x min(r n, room) - ticket, e(n) linear to the extras at 10 turns.
ck(smmDCSGarboValueFrom(0,4500,50000,149000,3000,0.6,100,10)==0&&nr(smmDCSGarboValueFrom(5,4500,50000,0,0,0,100,10),47500)
&&nr(smmDCSGarboValueFrom(10,4500,50000,0,0,0,100,10),95000)&&nr(smmDCSGarboValueFrom(20,4500,50000,0,0,0,100,10),140000)
&&nr(smmDCSExtrasAtFrom(3,50000,10),15000)&&nr(smmDCSExtrasAtFrom(30,50000,10),50000)&&nr(smmDCSExtrasAtFrom(3,50000,0),50000)&&smmDCSExtrasAtFrom(0,50000,10)==0,"G(n) and e(n): ten turns earn 95k before bones");
// 115 turns, Skeleton (r 0.60), 149k ticket: 517,500 + 50,000 + 3,000 x 69 - 149,000 = 625,500 (5,439 a turn, plan 2.4's 5,400)
ck(nr(smmDCSGarboValueFrom(115,4500,50000,149000,3000,0.6,100,10),625500)&&nr(smmDCSGarboValueFrom(200,4500,50000,149000,3000,0.6,100,10),1101000)
&&nr(smmDCSGarboValueFrom(200,4500,50000,149000,3000,0.6,40,10),921000)&&nr(smmDCSBoneTermFrom(10,3000,0.6,100),18000)&&nr(smmDCSBoneTermFrom(10,3000,0.6,3),9000)
&&smmDCSBoneTermFrom(0,3000,0.6,100)==0&&smmDCSBoneTermFrom(10,-5,0.6,100)==0&&smmDCSBoneRoomFrom(30,0)==70&&smmDCSBoneRoomFrom(120,0)==0&&smmDCSBoneRoomFrom(30,80)==0&&smmDCSBoneRoomFrom(-4,0)==100,"bone term capped by the day's 100");
// 1.12(f)'s break-even: above 0 from 16 turns at a 149k ticket with the Skeleton (r 0.60), from 23 with no bones
ck(smmDCSGarboValueFrom(15,4500,50000,149000,3000,0.6,100,10)<0&&smmDCSGarboValueFrom(16,4500,50000,149000,3000,0.6,100,10)>0
&&smmDCSGarboValueFrom(22,4500,50000,149000,3000,0.0,100,10)<=0&&smmDCSGarboValueFrom(23,4500,50000,149000,3000,0.0,100,10)>0,"G(n) break-even turns");
// The four-argument form the split calls: the pre-P6 value until the labyrinth sets the model
SmmDCSGarboModel m=smmDCSGarboModelFrom(3000,0.6,30,0);
ck(!smmDCSGarboNow.on&&nr(smmDCSGarboValueFrom(2,4500,40000,120000),-71000)&&m.on&&m.room==70&&m.ramp==10&&nr(m.rate,0.6)&&nr(m.bone,3000)&&smmDCSBoneTermNow(10)==0,"model unset: pre-P6 G");
smmDCSGarboNow=smmDCSGarboModelFrom(3000,0.6,0,0);
float g115=smmDCSGarboValueFrom(115,4500,50000,149000);float g2=smmDCSGarboValueFrom(2,4500,40000,120000);float bt=smmDCSBoneTermNow(10);
smmDCSGarboNow=new SmmDCSGarboModel();
ck(nr(g115,625500)&&nr(g2,9000+8000+3600-120000)&&nr(bt,18000)&&!smmDCSGarboNow.on,"model set: the split's G is the Definitions' G");
// The split's choices at b = 3,000 without Dinsey access (149k ticket), with 2.2 and 1.12(f) live: the same turns
// as the interim while the best vein beats garbo's best average (about 5,700 a turn with the Skeleton out).
// (When the veins run out before T, garbo runs anyway and its Skeleton turns at 6,300 a turn rightly take the last
// 6,100 veins' place; the interim does not see that. Not the plan's case: the map has thousands of veins.)
float [int] post=p6Tail(150,20000,400,6100),dec23=p6Tail(0,0,600,7400),ruby=p6Tail(80,15000,500,5800),few=p6Tail(0,0,450,6100);
int [int] ts={0:300,1:447,2:120,3:30};float [int] rs={0:0.6,1:0.09,2:0.0};
foreach ti,t in ts foreach ri,rt in rs {p6Same(post,t,rt,"150 piles + 6,100 veins");p6Same(dec23,t,rt,"7,400 diamond veins");p6Same(ruby,t,rt,"80 piles + 5,800 ruby veins");p6Same(few,t,rt,"6,100 veins only");}
// Where they part (plan 2.4's swap test): a best vein of 5,000 against garbo with the Skeleton out. The split gives
// garbo the turns up to the day's 100 bones (167 at r 0.60) and more; the interim keeps mining veins over VOA.
float [int] low=p6Tail(0,0,600,5000);SmmDCSplit sl=p6Split(low,300,0.6,149000);SmmDCSplit sl0=p6Split(low,300,0.0,149000);
ck(p6InterimK(low,300,4500)==300&&sl.k<300 - 160&&sl0.k==300,"best vein 5,000: split gives garbo "+(300 - sl.k)+" turns with bones, none without");
// The ticket guard's case: 10 turns left, plenty of veins -> no garbo turns in either
SmmDCSplit s10=p6Split(few,10,0.6,149000);
ck(s10.k==10&&!p6InterimGarbo(10 - p6InterimK(few,10,4500),false)&&!smmDCSGarboProfitableFrom(0,s10),"10 turns: all to veins, no ticket");
// r: the last garbo.final of 30 turns or more
SmmDCSGarboBones gb=smmDCSParseGarboBonesFrom("20261222|40|24|Skeleton of Crimbo Past");SmmDCSGarboBones gs=smmDCSParseGarboBonesFrom("20261222|29|24|x");
ck(gb.ok&&gb.turns==40&&gb.bones==24&&gb.familiar=="Skeleton of Crimbo Past"&&nr(smmDCSBoneRateFrom(gb)*100,60)&&!gs.ok&&smmDCSBoneRateFrom(gs)==0
&&!smmDCSParseGarboBonesFrom("").ok&&!smmDCSParseGarboBonesFrom("20261222|x|1|f").ok&&!smmDCSParseGarboBonesFrom("20261222|40|1").ok
&&smmDCSFormatGarboBones("20261222",40,24,"a|b")=="20261222|40|24|a/b"&&smmDCSBoneRateDueFrom("garbo.final","garbo -40 nodiet",30)
&&!smmDCSBoneRateDueFrom("garbo.final","garbo -40 nodiet",29)&&!smmDCSBoneRateDueFrom("garbo.final","garbo nobarf",80)&&!smmDCSBoneRateDueFrom("diet.finish","garbo -40",80),"r stored and read");
// The live model and the note, through the property seam
smmDTestMode=true;clear(smmDTestProps);
SmmDCSGarboModel lm0=smmDCLGarboModelNow();
spT(kSmmDCLGarboBonesKey,"20261222|40|24|Skeleton of Crimbo Past");spT("_knuckleboneDrops","30");spP("crimboBoneValue","5000");
SmmDCSGarboModel lm=smmDCLGarboModelNow();
ck(smmDSetting("crimboBoneValue")=="5000"&&lm0.on&&nr(lm0.bone,3000)&&lm0.rate==0&&lm0.room==100&&lm.on&&nr(lm.bone,5000)&&nr(lm.rate*100,60)&&lm.room==70,"live model: crimboBoneValue (3,000 by default), r, _knuckleboneDrops");
spT("_knuckleboneDrops","54");smmDCLNoteGarboBonesNow("garbo.final","garbo -40 nodiet",40,30);string stored=smmDGet(kSmmDCLGarboBonesKey);
smmDCLNoteGarboBonesNow("garbo.final","garbo nobarf",80,0);smmDCLNoteGarboBonesNow("diet.finish","garbo -40",80,0);smmDCLNoteGarboBonesNow("garbo.final","garbo",12,0);
SmmDCSGarboBones nb=smmDCSParseGarboBonesFrom(smmDGet(kSmmDCLGarboBonesKey));
spT("_knuckleboneDrops","100");smmDCLNoteGarboBonesNow("garbo.final","garbo -60 nodiet",60,100);
ck(stored==smmDGet(kSmmDCLGarboBonesKey)&&nb.ok&&nb.turns==40&&nb.bones==24&&nb.familiar!=""&&nb.day==split_string(smmDEpoch(),":")[0],"garbo.final of 40 turns stores r; nobarf, diet.finish, short calls and a call begun at the day's 100 do not: "+stored);
// The split line's supply: live piles only (not spent, not the Giant Vein, not excluded today)
smmDCLMapLoaded=true;clear(smmDCLMapCache);mp("1,1","hot",10);mp("2,2","cold",20);smmDCLMapCache["3,3"]=mr(1,3,3,"hot",true,30);
SmmDCLMapRow gvr=mr(1,4,4,"physical",false,40);gvr.poiKey="gembonanza";gvr.poiTitle="Giant Vein";smmDCLMapCache["4,4"]=gvr;mU("5,5","hot",50,10);
int sup=smmDCLPileSupplyNow();smmDCLMapLoaded=false;int sup0=smmDCLPileSupplyNow();clear(smmDCLMapCache);
ck(sup==2&&sup0==0,"pile supply: "+sup+" live of 5 rows, "+sup0+" without a map");
// The split line's 2.4 fields
SmmDCSplit ls=p6Split(post,300,0.6,149000);ls.k=290;
string lg=smmDCSSplitBoneLogFrom(150,ls,lm,gb);string ln=smmDCSSplitBoneLogFrom(500,ls,new SmmDCSGarboModel(),new SmmDCSGarboBones());
ck(lg==" supply=150 tail=150 b=5000 r=0.60 (garbo.final 20261222: 24 bones in 40 turns) garbo=10 bones=30000 room=70 familiar=Skeleton of Crimbo Past"
&&ln==" supply=500 tail=0 b=0 r=0.00 (no bone model: garbo runs nobarf or the split is not solved) garbo=10 bones=0 room=0 familiar=unknown"
&&smmDCSSplitBoneLogFrom(0,ls,smmDCSGarboModelFrom(3000,0,0,0),new SmmDCSGarboBones()).contains_text(" r=0.00 (no garbo.final of 30+ turns stored) garbo=10 bones=0 room=100 "),lg+" / "+ln);
clear(smmDTestProps);smmDTestMode=false;smmDCSGarboNow=new SmmDCSGarboModel();
}
void main(){
string kE="20261221:1:1",kH="hot",kC="cold",kL="hall",kP="physical",kLb="labyrinth",k1="e:1:1",eN=smmDEpoch(),kD="2026-12-21",k6="60000",kN="nobarf",kS=kSmmDCSwitchTurnSplit;
int c4=4500,c1=10000,c2=20000,cX=40000,c5=50000,c6=60000,cT=120000,c9=9000,c3=3000,c8=6000,c7=5000,cF=4000,cL=5175,cM=100000;
float [int] eF;int [int] eI;boolean [int] eB;string [int] eS;float [string] eFS;int [string] eIS;SmmDCLPile [int] eP;SmmDCLRoomCand [int] eRC;
SmmDCSplit s0,s1,s2,s3;
float [int] v4={0:c5,1:c8,2:cF,3:c3},v4r={0:c3,1:c5,2:cF,3:c8},low={0:1000},sp={0:c5,1:c3,2:c3},v3={0:c5,1:c2,2:c8};
s0=t4(v4,4,cX,cT);s1=t4(v4,4,cX,smmDCSTicketFrom(false,true,cT));s2=t4(low,3,cX,0);s3=t4(sp,10,cX,cT);
ck(s0.k==4&&s0.turns - s0.k==0&&nr(s0.objective,63000)&&nr(s0.outside,c3)&&s1.k==2&&nr(s1.outside,c8)&&nr(s1.objective,105000)&&smmDCSTicketFrom(true,false,cT)==0&&smmDCSTicketFrom(false,false,cT)==cT&&smmDCSTicketFrom(false,false,0)>100000000.0,"na");
ck(t4(v4r,4,cX,0).k==2&&s2.k==0&&nr(s2.outside,c4)&&t4(eF,0,cX,cT).k==0&&ts(eF,0,-5,0,0).outside>=0&&smmDCSGarboValueFrom(0,c4,cX,cT)==0&&nr(smmDCSGarboValueFrom(2,c4,cX,cT),-71000)&&ts(v4,2,0,0,0).k==2&&ts(v4,9,0,0,0).k==4&&s3.k==3&&nr(s3.objective,56000)&&nr(e4(sp,10,cX,cT,5),0)&&!smmDCSGarboProfitableFrom(7,s3)&&smmDCSGarboProfitableFrom(20,s3),"eg");
float [int] ovV={0:c2,1:15000,2:c1},ov4={0:c3,1:c3,2:c3,3:c3};int [int] ovD={0:2,1:1,2:2},ovD4={0:2,1:2,2:2,3:2};
boolean [int] oK1=smmDCSPotionActiveSchedFrom(ovV,ovD,5),oK2=smmDCSPotionActiveSchedFrom(ov4,ovD4,5);
string [int] three={0:"1,1",1:"2,2",2:"3,3"};
ck(count(oK1)==2&&(oK1 contains 0)&&(oK1 contains 1)&&!(oK1 contains 2)&&count(oK2)==2&&t4(v3,5,0,0).k==3&&count(rV(three,v3,c4,false))==3&&nr(e4(v3,2,cX,cT,1),c8)&&nr(e4(v4,4,cX,0,1),c4)&&nr(e4(v4,4,cX,0,5),c4)&&nr(e4(v3,0,0,0,5),17000)&&smmDCSExtraValueFrom(v3,2,0,0,0,0)>=0,"oS");
ck(smmDCSTurnsFrom(120,30,10,true)==80&&smmDCSTurnsFrom(20,30,10,true)==0&&smmDCSTurnsFrom(120,30,10,false)==0&&smmDCSExtrasFrom(cX,true,true,0,0)==cX&&smmDCSExtrasFrom(cX,true,true,0,25)==0&&smmDCSExtrasFrom(cX,false,false,0,0)==0&&smmDCSExtrasFrom(cX,true,false,0,99)==cX&&smmDTGarboHasNoBarf(kN)&&smmDTGarboHasNoBarf("ascend NOBARF")&&!smmDTGarboHasNoBarf("ascend")&&smmDCSOutsideVoaFrom(c4,false)==0&&smmDCSOutsideVoaFrom(c4,true)==c4,"Te");
string wb=smmDCSWorkerBaseBeforeBarfFrom("",k1,0);
ck(smmDCSGarboStopFrom(10,5)==15&&smmDCSTurnsFrom(30,10,5,true)==15&&smmDTGarboFinalCommand(smmDCSGarboStopFrom(10,5),"",true)=="garbo -15 nodiet"&&wb==k1+"|0"&&smmDCSWorkerBaseBeforeBarfFrom(wb,k1,50)==k1+"|0"&&smmDCSWorkerBaseBeforeBarfFrom(wb,"e:2:1",5)=="e:2:1|5"&&lSt(100,20,30)==70&&lSt(100,20,80)==20&&lSt(100,20,500)==20&&smmDCSBudgetLeftFrom(30,5,5)==30&&smmDCSBudgetLeftFrom(30,5,25)==10&&smmDCSBudgetLeftFrom(30,5,50)==0,"gs");
ck(flF(false,true,c3,"")==cL&&flF(true,true,c3,"")==c3&&flF(true,false,0,"")==c4&&flF(true,true,c3,"6000")==c8&&smmDCSFloorOverrideFrom(true,true,c3,"6000",c4)&&flF(true,true,8000,"6000")==8000&&!smmDCSFloorOverrideFrom(true,true,8000,"6000",c4)&&flF(true,true,c3,"abc")==c3&&nr(tFl(true,false,c4,c4,""),0.01)&&nr(tFl(true,false,c4,c4,"3000"),c3)&&nr(tFl(true,true,c8,c4,""),c4)&&nr(tFl(false,false,cL,cL,""),cL),"fl");
smmDTestMode=true;clear(smmDTestProps);spP(kS,"true");spP("garboArgs",kN);
SmmDCLRoom [int] subR={0:new SmmDCLRoom("1,1","The Very Hot Hall",kH)};float [int] subV={0:3500.0};int [string] subC;subC[smmDCLPlaceKey("Hall")]=3;
ck(nr(smmDCLTargetFloorNow(),0.01)&&smmDCLUsefulRoomTurns(subR,subV,subC,eIS,ceil(tFl(true,false,c4,c4,"")))==3,"sR");
clear(smmDTestProps);smmDTestMode=false;
float [int] zfR={0:c8};s0=t4(zfR,rmT(1,0,0),0,0);s1=t4(v3,rmT(2,0,2,5),cX,cT);s2=t4(v3,0,cX,cT);s3=t4(v3,rmT(0,0,0,5),cX,cT);
ck(rmT(2,0,1)==1&&rmT(2,1,3)==0&&rmT(2,0,2,5)==5&&s0.k==1&&nr(s0.outside,c8)&&s1.k==3&&nr(s1.outside,c8)&&smmDCSMapDownSkipGarboFrom(true,10,c4,cX,cT)&&!smmDCSMapDownSkipGarboFrom(true,20,c4,cX,cT)&&!smmDCSMapDownSkipGarboFrom(false,10,c4,cX,cT)&&s2.k==0&&nr(smmDCLVaporNext5From(true,true,e4(v3,0,cX,cT,5),0),76000)&&s3.k==3&&count(rV(three,v3,s3.outside,false))==3,"zB");
string raw=fs(kE,kLb,t4(v4,4,cX,0),c4,c4,7);SmmDCSplitState st=ps(raw,kE);
float [int] frac={0:9000.4,1:6000.8};s0=t4(frac,2,0,0);SmmDCSplitState frSt=ps(fs(kE,kLb,s0,0,0,0),kE);float frFl=flF(true,frSt.ok,frSt.outside,"");
ck(st.ok&&st.phase==kLb&&st.turns==4&&st.k==2&&nr(st.outside,c8)&&nr(st.x5,c4)&&st.spentAtSolve==7&&!ps(raw,"20261222:1:1").ok&&s0.k==2&&frSt.ok&&6000.8>=frFl&&ceil(frFl)<=6000.8&&!ps(kE+"|labyrinth|4|9|1|1|1|1|1|1|1",kE).ok&&!ps("garbage",kE).ok&&!ps("",kE).ok&&hcF(0,10)==0&&hcF(10,10)==0&&nr(hcF(20,10)*100,10)&&nr(hcF(100,10)*100,30)&&nr(hcF(5,0)*100,30),"rt");
SmmDCSGemShop [int] shM=smmDCSParseGemShopFrom("");
nGS(shM,7,100,0,10);boolean g1=oS(shM,7)==0&&shM[7].sales==-1;nGS(shM,7,100,10,12);boolean g2=shM[7].shopAfter==12&&shM[7].sales==-1;
nGS(shM,7,101,5,15);boolean g3=oS(shM,7)==7;nGS(shM,7,103,9,9);nGS(shM,8,103,0,0);nGS(shM,8,104,0,0);nGS(shM,9,95,0,12);nGS(shM,9,0,4,10);
SmmDCSGemShop [int] shB=smmDCSParseGemShopFrom(smmDCSFormatGemShop(shM)+";junk;1:2:x:4");
ck(g1&&g2&&g3&&oS(shM,7)==3&&shM[8].sales==-1&&oS(shM,9)==8&&count(shB)==3&&shB[7].sales==3&&shB[7].day==103&&shB[8].sales==-1&&shB[9].sales==8&&nr(hcF(40,oS(shB,99))*100,30)&&nr(smmDCSGemAskFrom(2500,2221,2400,0),2221)&&nr(smmDCSGemAskFrom(0,2221,0,0.10),1998.9)&&smmDCSGemAskFrom(0,0,0,0)==0&&smmDCSGemShadowPriceFrom(1500,41,2221)==2221&&smmDCSGemShadowPriceFrom(1500,0,2221)==1500&&nr(smmDCSGemBatchValueFrom(700,41,2221,1500),41*2221+659*1500.0)&&nr(smmDCSGemBatchValueFrom(4,0,2221,1500),c8)&&nr(smmDCSGemBatchValueFrom(4,10,1000,1500),c8),"sR2");
// #404: sales between two store runs on one day count toward the next day's measurement.
SmmDCSGemShop [int] shS=smmDCSParseGemShopFrom("");nGS(shS,7,100,0,20);nGS(shS,7,100,14,20);boolean a1=shS[7].accrued==6&&shS[7].sales==-1&&shS[7].shopAfter==20;
string shSF=smmDCSFormatGemShop(shS);SmmDCSGemShop [int] shSR=smmDCSParseGemShopFrom(shSF);nGS(shSR,7,101,12,20);boolean a2=shSF=="7:100:20:-1:6"&&oS(shSR,7)==14&&shSR[7].accrued==0&&smmDCSFormatGemShop(shSR)=="7:101:20:14";
nGS(shSR,7,101,20,20);nGS(shSR,7,101,20,25);nGS(shSR,7,101,21,25);nGS(shSR,7,103,15,15);boolean a3=shSR[7].accrued==0&&oS(shSR,7)==7;
nGS(shSR,7,103,10,10);nGS(shSR,7,103,0,0);nGS(shSR,7,104,0,0);nGS(shSR,8,50,0,6);nGS(shSR,8,50,1,4);nGS(shSR,8,52,0,0);boolean a4=oS(shSR,7)==15&&shSR[7].accrued==0&&oS(shSR,8)==4;
SmmDCSGemShop [int] shO=smmDCSParseGemShopFrom("7:100:20:3;8:100:5:-1:2;9:100:5:1:2:3;10:100:5:1:-4");nGS(shO,7,101,15,15);nGS(shO,8,101,5,5);
ck(shM[7].accrued==0&&shM[8].accrued==0&&shM[9].accrued==0&&a1&&a2&&a3&&a4&&count(shO)==3&&shO[7].sales==5&&shO[7].accrued==0&&shO[8].sales==2&&shO[10].accrued==0&&shO[10].sales==1,"sR3 same-day gem-shop accrual (#404)");
string [int] vEl={0:"sleaze",1:kP,2:kP,3:"",4:"stench"},vp={0:"a",1:"b",2:"c",3:"manual",4:"e"};float [string] ask={"sleaze":375,kP:2221,"stench":1300},rpl={kP:2500};int [string] nd={kP:6};
float [int] vv=smmDCSVeinValuesFrom(vEl,ask,nd,rpl);string [int] rvK=rV(vp,vv,c4,true),rvD=rV(vp,vv,c4,false);
boolean [int] pg={0:true,1:true,2:false},mG={0:false};int [int] rcp={0:3},thC={0:3};
float [int] pv={0:900000,1:800000,2:12000},rv={0:c7},rAll=rk(pv,pg,vv,rv,rcp,6,100),mP={0:8000},mV={0:c1,1:c9},mx=rk(mP,mG,mV,eF,eI,2,1),thV={0:c9},thR={0:c5};s0=t4(mx,2,0,0);
ck(nr(vv[0],1500)&&nr(vv[1],c1)&&nr(vv[2],9442)&&vv[3]<0&&count(rvK)==4&&rvK[0]=="b"&&rvK[1]=="c"&&rvK[2]=="e"&&rvK[3]=="manual"&&count(rvD)==3&&rvD[2]=="e"&&count(rAll)==6&&rAll[0]==900000&&rAll[1]==12000&&count(rk(pv,pg,vv,rv,rcp,100,100))==9&&count(mx)==2&&mx[0]==c1&&mx[1]==8000&&s0.k==2&&nr(s0.outside,8000)&&count(rk(mP,mG,mV,rv,rcp,10,0))==1&&nr(oTh(thV,thR,thC,1),c5)&&nr(oTh(thV,thR,thC,4),0)&&oTh(thV,thR,thC,0)>100000000.0,"rv");
thV[1]=c6;float [int] ov={0:c2,1:c9,2:c9,3:c9,4:c9,5:c9,6:-500},ovAt=smmDCSRankedAtLeastFrom(ov,smmDCSExplicitMinFrom("10000"));
SmmDCLPile [int] pls={0:pl("10,10",kP,100,false,0,11),1:pl("50,50",kP,70,true,0,700),2:pl("20,20",kH,150,false,0,17)};
float [string] pA={kP:1500,kH:400},pR={kP:2221};int [string] pN={kP:41};
SmmDCLPile [int] sh=smmDCLPilesAtShadowPriceFrom(pls,pA,pN,pR);
ck(nr(oTh(thV,thR,thC,2),c5)&&count(ovAt)==1&&nr(e4(ovAt,1,0,0,5),c4)&&count(smmDCSRankedAtLeastFrom(ov,smmDCSExplicitMinFrom("")))==6&&smmDCSExplicitMinFrom("x")==0&&sh[0].giant&&nr(sh[0].value,41*2221+659*1500.0)&&nr(sh[1].value,16500)&&nr(sh[2].value,6800)&&nr(smmDCLVaporNext5From(true,true,c4,99999),22500)&&nr(smmDCLVaporNext5From(false,true,c4,99999),99999)&&nr(smmDCLVaporNext5From(true,false,c4,99999),99999),"sh");
ck(rPt("sleaze")=="sinful perfume"&&rPt("stench")=="ultraconcentrated patchouli oil"&&rPt("spooky")=="twice-burned ashes"&&rPt(kH)=="ice cube from Hell"&&rPt(kC)=="charred bunting"&&rPt(kP)==""&&!smmDCSPotionTestDueFrom(1,1)&&smmDCSPotionTestDueFrom(2,0)&&smmDCSPotionTestDueFrom(1,2)&&smmDCSPotionVerdictFrom(3,1,40)=="confirmed"&&smmDCSPotionVerdictFrom(3,0,51)=="negative"&&smmDCSPotionVerdictFrom(3,0,50)=="inconclusive"&&smmDCSPotionVerdictFrom(0,0,99)=="inconclusive"&&smmDCSShortNeedFrom(102)==51&&smmDCSShortNeedFrom(40)==20&&smmDCSShortNeedFrom(0)==1&&smmDCSPotionAffordableFrom(30000,c6,cM)&&!smmDCSPotionAffordableFrom(c5,c6,cM)&&!smmDCSPotionAffordableFrom(0,0,cM),"pA");
SmmDCSUnknownSeen [string] uSn,bk,mny;nU(uSn,"5,6",kH,"2026-12-20",80);nU(uSn,"5,6",kH,"2026-12-20",80);boolean u1=uSn["5,6"].days==1;
nU(uSn,"5,6",kH,kD,82);boolean u2=uSn["5,6"].days==2&&uSn["5,6"].yield==82;uSn["5,6"].status="short:41";nU(uSn,"7,8",kC,kD,60);
bk=smmDCSParseUnknownSeenFrom(smmDCSFormatUnknownSeen(uSn));nU(uSn,"9,9",kC,"2026-12-19",60);smmDCSPruneUnknownSeenFrom(uSn,kD,2);
mny["a"]=new SmmDCSUnknownSeen(kC,3,"2026-12-10",0,"",0,"","");mny["b"]=new SmmDCSUnknownSeen(kC,2,"2026-12-15",0,"neg",0,"","");mny["c"]=new SmmDCSUnknownSeen(kC,2,kD,0,"",0,"","");smmDCSPruneUnknownSeenFrom(mny,kD,2);
ck(u1&&u2&&count(bk)==2&&bk["5,6"].status=="short:41"&&smmDCSSeenShortNeedFrom(bk["5,6"].status)==41&&bk["7,8"].element==kC&&count(uSn)==2&&!(uSn contains "9,9")&&count(mny)==2&&!(mny contains "a")&&(mny contains "c")&&dSE(10001,10,1000,29997,35,12)=="10001:10000:3:12"&&dSE(10001,10,3500,29997,35,0)==""&&dSE(10001,10,1000,29997,9,0)==""&&dSE(10001,10,1000,0,10,-3)=="10001:10000:1:0"&&dSE(10001,10,0,29997,50,0)==""&&dSE(10001,5,1000,29997,35,0)==""&&smmDCSGemsForMarketFrom(25,true,true,10)==15&&smmDCSGemsForMarketFrom(8,true,true,10)==0&&smmDCSGemsForMarketFrom(25,true,false,10)==25&&smmDCSGemsForMarketFrom(25,false,true,10)==25,"uR");
float [int] tRk={0:c5,1:9000.4,2:c9},tV={0:c9,1:c9},tR={0:c5};int [int] tC={0:1};float tThr=oTh(tV,tR,tC,2);s0=t4(tRk,2,0,0);
clear(uSn);smmDCSNoteShortFrom(uSn,"3,4",kH,"20261221",40,30);boolean n1=(uSn contains "3,4")&&uSn["3,4"].status=="short:30"&&smmDCSSeenShortNeedFrom(uSn["3,4"].status)==30;smmDCSNoteShortFrom(uSn,"3,4",kH,"20261221",40,0);
int [int] pr1=smmDCSPotionProgressFrom("started:2:1:47"),pr0=smmDCSPotionProgressFrom("started");
ck(smmDCSTiesFrom(tRk,2,9000.4)==1&&smmDCSTiesFrom(tRk,3,c9)==2&&ps(fs("e",kLb,s0,0,0,0,1),"e").ties==1&&ps(fs("e",kLb,s0,0,0,0),"e").ties==-1&&nr(tThr,c9)&&smmDCSVeinSlotsFrom(tV,tR,tC,2,tThr)==1&&smmDCSVeinSlotsFrom(tV,tR,tC,5,oTh(tV,tR,tC,5))==1000000&&smmDCSGarboDoneFrom(13,13)&&smmDCSGarboDoneFrom(12,13)&&!smmDCSGarboDoneFrom(14,13)&&n1&&!(uSn contains "3,4")&&smmDCSTiesUsedFrom("e|labyrinth|7|2","e|labyrinth|7")==2&&smmDCSTiesUsedFrom("e|final|9|2","e|labyrinth|7")==0&&smmDCSTiesUsedFrom("","e|labyrinth|7")==0&&pr1[0]==2&&pr1[1]==1&&pr1[2]==47&&pr0[0]==0&&pr0[1]==0&&pr0[2]==0,"tF");
float qh=smmDCSGemHaircutFrom(10,6,0.10,0.30);float [string] hc={kH:0.3,kC:0.0,"sleaze":0.125,"spooky":qh};
string hcRaw=smmDCSFormatHaircutsFrom(k1+"|labyrinth|4",hc);float [string] hcB=smmDCSParseHaircutsFrom(hcRaw,k1+"|labyrinth|4");
float [int] pC={0:c1,1:9500},pO={0:c5},pT={0:c9,1:c9};
clear(uSn);smmDCSNoteShortFrom(uSn,"4,5",kH,"20261221",80,50,40,45);string bSt=uSn["4,5"].status;
SmmDCLMapRow [string] lcR={"1,1":mr(1,1,1,kH,false,10),"1,2":mr(2,1,2,kC,false,10),"1,3":mr(3,1,3,kH,true,10)};
string trR=smmDCSPotionTriedAddFrom(smmDCSPotionTriedAddFrom(smmDCSPotionTriedAddFrom("",k1,kC,"3,4",51,"unknown"),k1,kC,"5,6",51,"collected"),k1,kH,"7,8",40,"resistance_short");
SmmDCSPotionTry [string] ptM=smmDCSPotionTriedFrom(trR,k1,kC);int [int] trP=smmDCSPotionProgressFromTried(ptM);
string [int] zpV={0:kH};float [string] zpA={kH:0.0};float [int] zpVals=smmDCSVeinValuesFrom(zpV,zpA,eIS,eFS);
ck(count(hcB)==4&&hcB[kH]==0.3&&hcB[kC]==0.0&&hcB["sleaze"]==0.125&&hcB["spooky"]==qh&&smmDCSGemAskFrom(1500,1500,1500,qh)==smmDCSGemAskFrom(1500,1500,1500,hcB["spooky"])&&count(smmDCSParseHaircutsFrom(hcRaw,k1+"|final|9"))==0&&adC(pC,pO,3,1,c9,1,0)==0&&adC(pC,pO,3,2,c9,1,0)==1&&adC(pT,eF,3,5,c9,1,1)==0&&adC(pT,eF,3,5,c9,1,0)==1&&pSF(1,1,2,0)&&pSF(1,0,0,0)&&!pSF(1,0,2,0)&&!pSF(0,0,2,0)&&smmDCSSeenShortNeedFrom(bSt)==50&&smmDCSSeenShortHasBaseFrom(bSt)&&smmDCSSeenShortHaveFrom(bSt)==40&&smmDCSSeenShortCapFrom(bSt)==45&&sRR(kH,bSt,51,45)==""&&sRR(kH,bSt,40,55)==""&&sRR(kH,bSt,40,45)=="res;hot;50;40;45"&&sRR(kH,"short:50",51,51)==""&&smmDCLRowMatchesPile(lcR,"1,1",kH)&&!smmDCLRowMatchesPile(lcR,"1,2",kH)&&!smmDCLRowMatchesPile(lcR,"1,3",kH)&&!smmDCLRowMatchesPile(lcR,"9,9",kH)&&count(ptM)==2&&ptM["3,4"].have==51&&ptM["3,4"].outcome=="unknown"&&ptM["5,6"].outcome=="collected"&&trP[0]==2&&trP[1]==1&&trP[2]==51&&zpVals[0]<0&&count(rk(eF,eB,zpVals,eF,eI,5,5))==0&&t4(rk(eF,eB,zpVals,eF,eI,5,5),4,cX,cT).k==0,"hR");
int [string] nH4={kH:4},h5={kL:5},h10={kL:10},nH3={kH:3},h1={kL:1},sN={kH:1},hv1={kL:1,"vault":1},msRem={kL:2,"vault":1},msR2={kL:2,"vault":0},msR1={kL:1,"vault":0},nH10={kH:10},nH2={kH:2},vd5={kH:5};
SmmDCLRoomCand [int] rC1={0:rc(kL,kC,c8,1,500,500),1:rc(kL,kH,c7,1,1000,c3)},rC2={0:rc(kL,kH,cF,0.49,1000,c7)},jRm={0:rc(kL,kH,c4,0.49,700,1000)},rtRm={0:rc(kL,kH,c4,0.49,700,1150)},sRm={0:rc(kL,kH,4600,0.49,1000,2000),1:rc(kL,kC,4950,0,0,0)},msR={0:rc(kL,kH,4600,0.49,1000,2000),1:rc(kL,kC,4950,0,0,0),2:rc("vault",kH,c4,0.49,1000,2000)},potRmC={0:rc(kL,kH,7000,2,1000,c3)};
rJ(eP,eS,eFS,nH4,eFS,rC1,h5,-1,0,true);boolean j1=count(gRV)==2&&nr(gRV[0],7000)&&gRC[0]==4&&nr(gRV[1],c8)&&gRC[1]==1;
rJ(eP,eS,eFS,nH3,eFS,rC2,h10,-1,0,true);boolean j2=count(gRV)==3&&gRC[0]==6&&nr(gRV[0],5960)&&gRC[1]==1&&nr(gRV[1],cF+(3 - 6*0.49)*cF)&&gRC[2]==3&&nr(gRV[2],cF);
string [int] jV={0:kH};float [string] jA={kH:700},jR={kH:1000},rtR={kH:1150},sA={kH:1000},sR={kH:2000},jpA={kH:700,kC:500},r3k={kH:c3},prA={kH:500},prR={kH:2000},oHA={kH:400,kC:1000},oHR={kH:2000};
rJ(eP,jV,jA,nH4,jR,jRm,h1,-1,0,true);boolean j3=count(gRV)==1&&nr(gRV[0],4647)&&count(gVV)==1&&nr(gVV[0],2800+3.51*300)&&ts(gRk(2,2),1,4600,0,0).k==1;
SmmDCLPile [int] ocP={0:pl("3,3",kH,5,false,0,4)},unpP={0:pl("7,7",kH,5,false,0,10)},jpIn={0:pl("1,1",kH,5,false,0,4),1:pl("2,2",kC,5,false,0,9)},jpPot={0:pl("p,1",kH,5,false,0,20),1:pl("o,1",kH,5,false,0,15)},potRmP={0:pl("5,6",kH,5,false,0,4)},pr2={0:pl("5,7",kH,5,false,0,6)},oHP={0:pl("1,1",kH,5,false,0,10)};
rJ(ocP,jV,jA,nH4,jR,jRm,h1,0,0,true);boolean j4=count(gPV)==1&&nr(gPV[0],cF)&&count(gRV)==0&&gVV[0]<0&&ts(gRk(2,0),1,3900,0,0).k==1;
rJ(eP,jV,jA,nH4,rtR,rtRm,h1,1,0,true);boolean j5=count(gRV)==1&&nr(gRV[0],4720.5)&&gVV[0]<0;
rJ(eP,jV,sA,sN,sR,sRm,h1,2,4700,true);float sV0=gVV[0],sR0=gRV[0];int sRCn=count(gRV);float [int] sSw=gRk(6,2);
rJ(eP,jV,sA,sN,sR,sRm,h1,2,4700,false);float [int] sNo=gRk(6,2);
s0=smmDCSBestSplitPairFrom(sNo,sSw,2,4700,0,0);s1=smmDCSBestSplitPairFrom(sNo,sSw,1,4700,350,0);
sRm[2]=rc("vault",kC,4990,0,0,0);rJ(eP,jV,sA,sN,sR,sRm,hv1,2,4700,true);float [int] s2R=gRk(6,2);
rJ(eP,jV,sA,sN,sR,sRm,hv1,2,4700,false);s2=smmDCSBestSplitPairFrom(gRk(6,2),s2R,2,4700,0,0);
ck(j1&&j2&&j3&&j4&&j5&&nr(sV0,c7)&&sRCn==1&&nr(sR0,4950)&&s0.k==2&&nr(s0.objective,9950)&&s1.k==1&&nr(s1.objective,5090)&&s2.k==2&&nr(s2.objective,10080)&&nr(gRV[0],5090)&&nr(gRV[1],4990),"j7");
rJ(eP,eS,sA,sN,sR,msR,msRem,3,4700,true);s0=ts(gRk(3,3),3,4700,0,0);
rJ(unpP,eS,zpA,eIS,eFS,eRC,eIS,-1,0,true);
float [int] pt3={0:c9,1:8000,2:7000},pf0={0:c2,1:c8},pf1={0:c8},mpP={0:c2},mpV={0:c7,1:c7,2:c7,3:c7,4:c7},mpRk=rk(mpP,mG,mpV,eF,eI,5,5);
SmmDCLPile [int] jpOut=smmDCLJointPilesFrom(jpIn,eS,jpA,nH4,rtR,rtRm,h1,true,1,true),jpPO=smmDCLJointPilesFrom(jpPot,eS,sA,nH10,sR,eRC,eIS,true,-1,true);
s1=t4(mpRk,rmT(0,0,0,5),0,0);
ck(s0.k==3&&nr(s0.objective,15030)&&pR(msR,msRem,sN,3,true)==2&&pR(msR,msR2,sN,2,true)==0&&pR(msR,msR1,eIS,1,true)==1&&pR(msR,msR2,eIS,2,true)==1&&pR(msR,msRem,sN,3,false)==0&&pR(msR,msRem,sN,1,true)==0&&smmDCLPilesAtShadowPriceFrom(unpP,zpA,eIS,eFS)[0].value<0&&count(gPV)==0&&t4(smmDCSRankedAtLeastFrom(gRk(5,5),0),1,cX,cT).k==0&&adC(pt3,eF,3,1,c7,-1,0)==1&&!pSF(1,0,2,0)&&pSF(1,1,2,0)&&count(jpOut)==2&&jpOut[0].pos=="2,2"&&nr(jpOut[0].value,c4)&&jpOut[1].pos=="1,1"&&nr(jpOut[1].value,4379.5)&&count(jpPO)==2&&jpPO[0].pos=="p,1"&&nr(jpPO[0].value,30000)&&jpPO[1].pos=="o,1"&&nr(jpPO[1].value,15000)&&nr(t4(pf0,1,0,0).outside,c2)&&t4(pf1,rmT(1,0,0),0,0).k==1&&nr(t4(pf1,rmT(1,0,0),0,0).outside,c8)&&s1.k==5&&nr(s1.objective,cX)&&nr(s1.outside,c7)&&nr(mpRk[0],c2)&&!pElg(0,cL)&&!pElg(cF,cL)&&pElg(cL,cL),"jM");
string [int] pEl={0:kH,1:kC};float [string] pGn={kH:15000,kC:80000};int [string] pCs={kH:c6,kC:c6};
string [int] pO1=pOr(pEl,pGn,pCs,cM),pO2=pOr(pEl,pGn,pCs,cT);
float [int] pg2={0:20,1:20};float hGn=smmDCSPotionElemGainFrom(pg2,3,true,500,10,2000,0);float [string] pGn2={kH:hGn,kC:cX};
float [int] vpP={0:c8,1:c8,2:c8,3:c8,4:c8},rmD={0:5150,1:5150},rvW={0:5500,1:c7},ffP={0:cF,1:cF,2:cF,3:cF,4:cF};
s0=t4(vpP,rmT(1,0,1,5),0,0);s1=t4(rmD,rmT(3,0,1),0,0);s2=t4(rvW,rmT(2,0,1),0,0);
rJ(potRmP,eS,sA,nH2,r3k,potRmC,h1,2,c4,true);float pjR=gRV[0],pjB=gBI[0];
float ffPost=e4(ffP,0,0,0,5);ffP[5]=11000;
rJ(pr2,eS,prA,nH4,prR,eRC,eIS,2,c4,true);float p2V=gBI[0];
pr2[1]=pl("5,6",kH,5,false,0,10);rJ(pr2,eS,prA,nH4,prR,eRC,eIS,2,c4,true);
int np=0;for (int fi=0;fi<45;fi++) np=smmDCSNoProgressNextFrom(np,true);
int npB=np;for (int fi=0;fi<10;fi++) npB=smmDCSNoProgressNextFrom(npB,false);
float [int] eqP={0:c9},hiP={0:9500},fvV={0:c9};string [int] fvP={0:"1,1",1:"2,2"},vdE={0:kH,1:kH};boolean [string] fvEx={"1,1":true};string [int] fvR=smmDCSFilterExcludedFrom(fvP,fvEx);
float [int] vd0=smmDCSVeinValuesFrom(vdE,sA,vd5,sR),vdHi=smmDCSVeinValuesFrom(jV,sA,eIS,sR),vdLo=smmDCSVeinValuesFrom(jV,sA,nH2,sR);
ck(count(pO1)==1&&pO1[0]==kC&&count(pO2)==2&&pO2[0]==kC&&pO2[1]==kH&&nr(hGn,35000)&&pOr(pEl,pGn2,pCs,cM)[0]==kC&&s0.k==5&&nr(s0.outside,c8)&&s1.k==2&&nr(s1.outside,5150)&&s2.k==1&&nr(s2.outside,5500)&&nr(pjR,11000)&&nr(pjB,cF)&&!pElg(pjB,c7)&&smmDCSRefreshNeededFrom(0,0,0,true)&&!smmDCSRefreshNeededFrom(0,0,0,false)&&ffPost<e4(ffP,0,0,0,5)&&nr(p2V,c9)&&pElg(p2V,c8)&&nr(gBI[0],c3)&&!pElg(gBI[0],c8)&&np==0&&npB==10&&adC(eqP,eF,eqP,3,1,c9,1,0)==1&&adC(eqP,eF,eqP,3,2,c9,1,1)==0&&adC(eqP,eF,hiP,3,1,c7,-1,0)==0&&adC(eqP,eqP,eF,3,1,c7,-1,0)==0&&count(fvR)==1&&fvR[0]=="2,2"&&count(rV(fvR,fvV,c9,false))==1&&rV(fvR,fvV,c9,false)[0]=="2,2"&&nr(vd0[0],8000)&&nr(vd0[1],c7)&&t4(vdHi,1,0,0).k==0&&ts(vdLo,1,5500,0,0).k==1&&smmDCSRefreshNeededFrom(14,0,14,false)&&lSt(19,5,6)==13&&lSt(19,5,20)==5,"pC");
float [int] mH3={0:cF,1:cF,2:cF},mC1={0:c1},el2={0:c1,1:c1},ph2={0:c8,1:c8},hP3={0:c1,1:c1,2:c1},uT={0:c7,1:c2,2:c7};float bTk=t4(eF,100,cX,cT).objective;
float [string] mG1={kH:oDl(bTk,t4(mH3,100,cX,cT).objective),kC:oDl(bTk,t4(mC1,100,cX,cT).objective)};string [int] mO1=pOr(pEl,mG1,pCs,c6);
rJ(oHP,eS,oHA,nH10,oHR,eRC,eIS,2,0,true);float bJ=ts(gRk(2,2),2,0,0,0).objective;
oHP[1]=pl("2,2",kH,5,false,0,20);rJ(oHP,eS,oHA,nH10,oHR,eRC,eIS,2,0,true);float hJ=ts(gRk(2,2),2,0,0,0).objective;
oHP[1]=pl("3,3",kC,5,false,0,19);rJ(oHP,eS,oHA,nH10,oHR,eRC,eIS,2,0,true);float cJ=ts(gRk(2,2),2,0,0,0).objective;
float [string] mG2={kH:oDl(bJ,hJ),kC:oDl(bJ,cJ)};string [int] mO2=pOr(pEl,mG2,pCs,c6);
int p7=0;for(int fi=0;fi<7;fi++) p7=smmDCSNoProgressNextFrom(p7,true);s0=t4(mC1,1,0,0);s1=t4(hP3,6,0,0);
clear(uSn);nU(uSn,"9,9",kC,"20261220",40);uSn["9,9"].status="neg";nU(uSn,"9,9",kH,"20261221",40);
ck(count(mO1)==1&&mO1[0]==kC&&nr(mG1[kH],0)&&nr(mG1[kC],5500)&&count(mO2)==1&&mO2[0]==kC&&nr(mG2[kH],8000)&&nr(mG2[kC],19000)&&p7==0&&nr(t4(el2,2,0,0).outside,c1)&&t4(ph2,2,0,0).k==2&&nr(t4(ph2,2,0,0).outside,c8)&&nr(s0.outside,c1)&&nr(oDl(t4(eF,1,0,0).objective,s0.objective),5500)&&adC(mC1,eF,eF,3,1,c1,1,0)==1&&nr(smmDCSHorizonExtraFrom(s0.objective,s1.objective,5),6700)&&smmDCSTiesFrom(uT,2,c7)==1&&count(smmDCSPotionTriedFrom(trR,"e:2:1",kC))==0&&count(smmDCSPotionTriedFrom(smmDCSPotionTriedAddFrom(trR,"e:2:1",kC,"1,1",51,"x"),"e:2:1",kC))==1&&uSn["9,9"].element==kH&&uSn["9,9"].days==1&&uSn["9,9"].status==""&&smmDCSwitchOnFrom("true")&&!smmDCSwitchOnFrom("")&&!smmDCSwitchOnFrom("True")&&!smmDCSwitchOnFrom("false"),"pO");
smmDTestMode=true;clear(smmDTestProps);
boolean s0Ok=!smmDCLSplitOn()&&!smmDCLSwitch(kSmmDCSwitchDietGems)&&!smmDCLSwitch(kSmmDCSwitchResistBoost)&&!smmDCLSwitch(kSmmDCSwitchStorePricing)&&!smmDCLSwitch(kSmmDCSwitchArbitrage)&&!smmDCHoldVaporRubies();
spP("crimboStopValue","");boolean f0Ok=smmDCLFloorNow()==max(cL,smmDCEffectiveTurnValue());
spP(kS,"true");spT(kSmmDCLSplitKey,fs(eN,kLb,t4(v4,4,cX,0),c4,c4,0));
boolean fLOk=smmDCLSplitOn()&&smmDCLSplitStateNow().ok&&nr(smmDCLFloorNow(),c8)&&nr(smmDCLDietFloorNow(),smmDCEffectiveTurnValue().to_float());
spP(kSmmDCSwitchStorePricing,"true");spP("crimboVapor","true");boolean v1Ok=smmDCHoldVaporRubies();
spP(kS,"false");spP(kSmmDCSwitchResistBoost,"true");smmDCLMapLoaded=true;clear(smmDCLMapCache);
mU("5,6",kH,10,10);smmDCLGemValues[kH]=c7;smmDCLTPItem=to_item(2595);smmDCLPileTurnsCache=-1;
SmmDCLPile [int] potB=smmDCLExecutablePiles(),potW=smmDCLWithPotionDuePilesNow(potB,true),rU,poA,poP,cbD,pnD,ngD;
ck(s0Ok&&f0Ok&&fLOk&&v1Ok&&count(potB)==0&&count(potW)==1&&potW[0].pos=="5,6"&&smmDCLMapTargetCount()>=1,"pR0");
spP(kS,"true");smmDCLMapCache["5,6"].spent=true;mU("5,7",kH,10,10);mU("6,6",kC,10,10);smmDCLGemValues[kC]=c7;
string [int] jdP={0:"5,6",1:"5,7"};rPA(kH,jdP,true,100.0);
float [int] s1V={0:gJB["5,7"]};setS(t4(s1V,1,0,0),0,0,1);string [int] rOrd=smmDCLRankedPotionElemsLiveNow(rU,1,eP);
ck(!(gJB contains "5,6")&&(gJB contains "5,7")&&gJB["5,7"]>0&&count(gJP)==1&&count(gJO)==0&&!smmDCLCanRetryOtherVaporNow(eN)&&count(rOrd)>=1&&rOrd[0]==kH&&adC(s1V,gJO,gJP,3,1,smmDCLFloorIntNow(),smmDCLTieLimitNow(),0)==1,"pAS");
initS(true,"20000");spP("crimboFirst","false");spP("garboArgs",kN);spP("crimboTurns","10");spT(kSmmDCLTurnsKey,"10");spT(kSmmDCLPileSpentKey,"0");
mp("-1,1",kH,87);mU("-2,1",kH,174,20);mU("-3,1",kC,165,19);gv(kH,400,10,2000,15000);gv(kC,1000,0,0,15000);
SmmDCLOutside poO=smmDCLOutsideNow();s0=hs(2,poO);setS(s0,0,10,smmDCSTiesFrom(gHR,s0.k,s0.outside));smmDCLPileTurnsCache=-1;
poP=smmDCLJointPilesNow(0,2,poA);string [int] poE=smmDCLRankedPotionElemsLiveNow(rU,2,poP),poC={0:"-3,1"};
rPA(kC,poC,false,smmDCLFloorNow());float [int] poCV={0:gJB["-3,1"]};int fN=smmDCLFloorIntNow();
boolean pI1=s0.k==2&&nr(s0.outside,19000)&&smmDCLPileTurnsNow()==2&&smmDCLCapNow()==12&&count(poP)==1&&nr(poP[0].value,c2)&&smmDCLWorthPiles(poA,fN)==2&&count(poE)==1&&poE[0]==kC&&adC(poCV,gJO,gJP,3,smmDCLCapNow() - smmDCLSpent(),fN,smmDCLTieLimitNow(),0)==1;
smmDCLMapCache["-1,1"].spent=true;smmDCLTMNeed[kH]=0;spT(kSmmDCLTurnsKey,"11");spT(kSmmDCLPileSpentKey,"1");
s1=hs(1,poO);setS(s1,0,11,smmDCSTiesFrom(gHR,s1.k,s1.outside));smmDCLPileTurnsCache=-1;
poP=smmDCLJointPilesNow(0,1,poA);rPA(kC,poC,false,smmDCLFloorNow());poCV[0]=gJB["-3,1"];fN=smmDCLFloorIntNow();
ck(pI1&&s1.k==1&&nr(s1.outside,19000)&&smmDCLPileTurnsNow()==1&&count(poP)==0&&smmDCLWorthPiles(poA,fN)==1&&count(gJO)==0&&adC(poCV,gJO,gJP,3,smmDCLCapNow() - smmDCLSpent(),fN,smmDCLTieLimitNow(),0)==1,"pI");
initS(true,k6);mU("-4,1",kH,87,10);mU("-5,1",kH,87,10);mU("-6,1",kC,87,10);mU("-7,1",kC,87,10);gv(kH,300,0);gv(kC,300,0);
SmmDCLOutside cbO=new SmmDCLOutside(true,c4,cT,cX),ngO=new SmmDCLOutside(true,c4,0,0);
string [int] cbE=rPE(cbD,20,eP,cbO,0);s0=hs(20,cbO);
initS(true,k6);spP("garboArgs",kN);mU("-8,1",kC,87,10);mU("-9,1",kH,96,11);gv(kC,1000,0);gv(kH,1000,c5);
string [int] pnE=rPE(pnD,1,eP,poO,0);s1=hs(1,poO);
initS(true,k6);mU("-10,1",kC,87,10);gv(kC,1000,c5);
string [int] ngE=rPE(ngD,1,eP,ngO,c4);s2=hs(1,ngO);int ngC=smmDCLPotCost;
ck(count(cbE)==2&&count(cbD)==4&&s0.k==4&&nr(s0.outside,c3)&&nr(s0.objective,12000)&&!smmDCLSplitDayNow()&&count(pnE)==1&&pnE[0]==kC&&count(pnD)==1&&pnD[0].pos=="-8,1"&&s1.k==1&&nr(s1.outside,c1)&&count(ngE)==0&&ngC==0&&s2.k==0&&nr(s2.objective,c4),"pCN");
initS(true,k6);spP("garboArgs",kN);mp("-11,1",kH,87);mU("-12,1",kC,87,10);gv(kH,c8,-1);gv(kC,5100,c5);
s0=hs(1,poO);int pc1=smmDCLPotCost;s1=hs(6,poO);int pc6=smmDCLPotCost;
initS(false,"");mp("-13,1",kH,87);mp("-14,1",kC,87);mp("-15,1",kC,87);gv(kH,500,-1);gv(kC,400,-1);
s2=hs(20,cbO);smmDCLInvalidatePos("-13,1");s3=hs(20,cbO);
ck(s0.k==1&&nr(s0.objective,c6)&&pc1==0&&s1.k==2&&nr(s1.objective,61000)&&pc6==c5&&nr(smmDCSHorizonExtraFrom(s0.objective,s1.objective,5)*5,1000)&&s2.k==3&&nr(s2.objective,13000)&&smmDCLPileRefreshAfterFrom(true,"confirmed_spent",0,0)&&!smmDCLPileRefreshAfterFrom(true,"collected",0,0)&&smmDCLPileRefreshAfterFrom(true,"collected",10,0)&&!smmDCLPileRefreshAfterFrom(true,"collected",10,10)&&s3.k==0&&nr(s3.outside,c4)&&nr(s3.objective,c1)&&smmDCSBudgetLeftFrom(s3.k,0,0)==0,"pXF");
initS(true,k6);smmDCLHasTOut=true;smmDCLTOut=cbO;mp("-16,1",kP,87);mU("-17,1",kH,87,10);mU("-18,1",kH,87,10);mU("-19,1",kC,87,10);mU("-20,1",kC,87,10);gv(kP,1000,-1);gv(kH,400,0);gv(kC,400,c3);
s0=hs(20,cbO);setS(s0,0,0,-1);boolean p2B=pEl(kC);
smmDCLInvalidatePos("-17,1");smmDCLInvalidatePos("-18,1");s1=hs(20,cbO);setS(s1,0,0,-1);string [int] p2C={0:"-19,1",1:"-20,1"};rPA(kC,p2C,false,smmDCLFloorNow());
boolean p2Ok=s0.k==5&&nr(s0.objective,23000)&&p2B&&s1.k==1&&nr(s1.objective,15500)&&!pEl(kC)&&count(gJB)==0;
initS(true,k6);mU("-21,1",kC,87,10);mU("-22,1",kC,87,10);mU("-23,1",kC,87,10);gv(kC,400,c5);
te(kC,1);s0=hs(20,cbO);te(kC,3);s1=hs(20,cbO);
initS(true,k6);spP("garboArgs",kN);mp("-26,1",kH,87);mU("-27,1",kC,87,10);gv(kH,600,-1);gv(kC,1000,c5);te(kC,1);
s2=hs(2,poO);setS(s2,0,0,-1);string [int] acP={0:"-27,1"};rPA(kC,acP,false,smmDCLFloorNow());float [int] acV={0:gJB["-27,1"]};
boolean ac1=smmDCLHasActivePotNow()&&s2.k==2&&adC(acV,gJO,gJP,3,2,smmDCLFloorIntNow(),smmDCLTieLimitNow(),0)==1;te(kC,0);boolean ac0=!smmDCLHasActivePotNow();
initS(true,k6);spP("garboArgs",kN);mU("-28,1",kC,87,10);gv(kC,1900,15000);s2=hs(1,poO);setS(s2,0,0,-1);
int ap0=pEl(kC)?smmDCLPotApp[kC]:0,bc0=smmDCSPotionBuyCapFrom(true,ap0,15000,0,cM),bcH=smmDCSPotionBuyCapFrom(true,ap0,c5,0,cM);
smmDCLTPPrice[kC]=c5;s2=hs(1,poO);setS(s2,0,0,-1);boolean prN=!pEl(kC);
initS(false,"");mp("-24,1",kH,87);mp("-25,1",kH,87);gv(kH,300,15,2000,-1);s3=hs(2,ngO);smmDCLMapCache["-24,1"].spent=true;smmDCLTMNeed[kH]=0;SmmDCSplit md1=hs(1,ngO);
ck(p2Ok&&smmDCSPotionRevisitCapFrom(20,0,1)==1&&smmDCSPotionRevisitCapFrom(20,0,10)==3&&s0.k==0&&nr(s0.objective,c1)&&s1.k==3&&nr(s1.objective,12000)&&ac1&&ac0&&ap0==15000&&bc0==15000&&bcH==0&&prN&&s2.k==0&&s3.k==2&&md1.k==0&&nr(md1.outside,c4),"p2E");
initS(true,k6);smmDCLHasTOut=true;smmDCLTOut=cbO;mU("-29,1",kH,87,10);mU("-30,1",kH,87,10);mU("-31,1",kC,87,10);mU("-32,1",kC,87,10);gv(kH,350,c5);gv(kC,350,c5);te(kH,2);te(kC,2);
clear(cbD);clear(pnD);string [int] ovE=rPE(cbD,20,eP,cbO,0);s0=hs(20,cbO);
initS(true,k6);spP("garboArgs",kN);mU("-33,1",kH,87,10);mU("-34,1",kC,87,10);mU("-35,1",kC,87,10);gv(kH,1500,c5);gv(kC,2000,c5);te(kH,1);te(kC,2);
string [int] ovE2=rPE(pnD,5,eP,poO,0);s1=hs(5,poO);
initS(true,k6);spP("garboArgs",kN);mp("-36,1",kC,87);mU("-37,1",kH,87,10);gv(kC,800,-1);gv(kH,2000,0);
smmDTCrimboLabyrinthSolveNow(1);float rs0=smmDCLFloorNow();spP(kSmmDCSwitchResistBoost,"false");smmDTCrimboLabyrinthSolveNow(1);float rs1=smmDCLFloorNow();
ck(count(ovE)==0&&count(cbD)==0&&s0.k==0&&nr(s0.objective,c1)&&count(ovE2)==1&&ovE2[0]==kC&&count(pnD)==2&&s1.k==2&&nr(s1.objective,cX)&&nr(rs0,c2)&&nr(rs1,8000),"pOR");
initS(false,"");smmDCLMapCache["1,1"]=new SmmDCLMapRow(13,1,1,10,kP,"","The Terrific Cold Hall","","",false,false,false);
string hPk=smmDCLPlaceKey("Hall");gv(kP,c3*3.0/smmDCLGemDropRate(10.0),-1);spT("_smm.daily.crimboRoomCap."+hPk,"1");spT("_smm.daily.crimboFights."+hPk,"0");
s0=hs(15,cbO);s1=hs(20,cbO);float x50=smmDCSHorizonExtraFrom(s0.objective,s1.objective,5);setS(s0,x50,0,-1);
boolean rfOk=smmDCLRoomRefreshAfterFightFrom(false,false,false,c3,c3,true,true)&&!smmDCLRoomRefreshAfterFightFrom(false,false,false,c3,c3,false,false);
spT("_smm.daily.crimboFights."+hPk,"1");spT(kSmmDCLTurnsKey,"1");int r14=rmT(15,0,1,0);
s2=hs(r14,cbO);s3=hs(r14+5,cbO);setS(s2,smmDCSHorizonExtraFrom(s2.objective,s3.objective,5),1,-1);
ck(s0.k==1&&nr(x50*5,7000)&&rfOk&&smmDCSRefreshNeededFrom(r14,0,0,true)&&s2.k==0&&nr(smmDCLVaporNext5Now(99999),5500),"fXL");
	// --- PR-C: 2.1 to 2.3 and 5.3 ------------------------------------------
	SmmDCSUnknownSeen [string] old6 = smmDCSParseUnknownSeenFrom("1,1;cold;2;20261220;60;neg");
	check(count(old6) == 1 && old6["1,1"].status == "neg" && old6["1,1"].daysAt51 == 0 && old6["1,1"].rowSig == "", "6-field unknown-seen reads");
	SmmDCSUnknownSeen [string] dd;
	string sigA = smmDCSRowSigFrom("trial", "cold;gems|x", "cold");
	check(!sigA.contains_text(";") && !sigA.contains_text("|"), "rowSig has no field separators");
	smmDCSNoteUnknownFrom(dd, "5,5", "cold", "20261219", 60, 55, sigA);
	smmDCSNoteUnknownFrom(dd, "5,5", "cold", "20261219", 60, 58, sigA);
	check(dd["5,5"].daysAt51 == 1, "day at 51+ counts once");
	smmDCSNoteUnknownFrom(dd, "5,5", "cold", "20261220", 60, 40, sigA);
	check(dd["5,5"].daysAt51 == 1 && dd["5,5"].days == 2 && !smmDCSConfirmedDeadFrom(dd["5,5"]), "day under 51 is not evidence");
	smmDCSNoteUnknownFrom(dd, "5,5", "cold", "20261221", 60, 51, sigA);
	check(dd["5,5"].daysAt51 == 2 && !smmDCSConfirmedDeadFrom(dd["5,5"]), "two days at 51+ not yet dead");
	smmDCSNoteUnknownFrom(dd, "5,5", "cold", "20261222", 60, 60, sigA);
	check(smmDCSConfirmedDeadFrom(dd["5,5"]), "3 days at 51+: confirmed_dead");
	SmmDCSUnknownSeen [string] ddBack = smmDCSParseUnknownSeenFrom(smmDCSFormatUnknownSeen(dd));
	check(ddBack["5,5"].daysAt51 == 3 && ddBack["5,5"].lastDay51 == "20261222" && ddBack["5,5"].rowSig == sigA, "2.3 evidence round-trips");
	check(!smmDCSDeadExcludedFrom(dd["5,5"], sigA, "20261222") && smmDCSDeadExcludedFrom(dd["5,5"], sigA, "20261223"), "confirmed_dead excluded on later days");
	check(!smmDCSDeadExcludedFrom(dd["5,5"], smmDCSRowSigFrom("trial", "new pile", "cold"), "20261223"), "until feed changes row");
	SmmDCSUnknownSeen legacyNeg = smmDCSParseUnknownSeenFrom("6,6;cold;2;20261219;60;neg")["6,6"];
	check(smmDCSConfirmedDeadFrom(legacyNeg) && !smmDCSDeadExcludedFrom(legacyNeg, smmDCSRowSigFrom("trial", "hot gems", "hot"), "20261223") && !smmDCSDeadExcludedFrom(legacyNeg, "", "20261223"), "legacy neg without row blocks nothing");
	SmmDCSUnknownSeen [string] legacyMap = smmDCSParseUnknownSeenFrom("6,6;cold;2;20261219;60;neg");
	smmDCSNoteUnknownFrom(legacyMap, "6,6", "cold", "20261223", 60, 40, sigA);
	check(legacyMap["6,6"].status == "" && legacyMap["6,6"].days == 1 && legacyMap["6,6"].rowSig == sigA && !smmDCSConfirmedDeadFrom(legacyMap["6,6"]) && !smmDCSDeadExcludedFrom(legacyMap["6,6"], sigA, "20261224"), "legacy verdict meeting signed row starts over");
	smmDCSNoteUnknownFrom(dd, "5,5", "cold", "20261223", 60, 60, smmDCSRowSigFrom("trial", "new pile", "cold"));
	check(dd["5,5"].daysAt51 == 1 && dd["5,5"].days == 1 && !smmDCSConfirmedDeadFrom(dd["5,5"]), "changed row starts over");
	SmmDCSUnknownSeen negE = new SmmDCSUnknownSeen("cold", 1, "20261221", 60, "neg", 0, "", "");
	check(smmDCSConfirmedDeadFrom(negE), "neg potion test: confirmed_dead");
	check(smmDCSCeilingSkipFrom(80, 30) && !smmDCSCeilingSkipFrom(50, 30) && !smmDCSCeilingSkipFrom(200, 0) && !smmDCSCeilingSkipFrom(200, 51), "ceiling skip");
	check(smmDCSBoostUnlocksFrom(42, 9, 51) && !smmDCSBoostUnlocksFrom(41, 9, 51) && !smmDCSBoostUnlocksFrom(51, 9, 51) && !smmDCSBoostUnlocksFrom(30, 9, 0), "boost unlocks");
	float [int] unl = {0:30000, 1:20000, 2:10000};
	check(near(smmDCSBoostUnlockValueFrom(unl, 2), 50000) && smmDCSBoostWorthFrom(unl, 50, 40000, 1.2) && !smmDCSBoostWorthFrom(unl, 50, 50000, 1.2) && !smmDCSBoostWorthFrom(unl, 50, 0, 1.2), "boost worth");
	float [int] one = {0:10500};
	float incr = smmDCSBoostIncrementalFrom(one, 1, 10000);
	check(smmDCSBoostWorthFrom(one, 1, 8000, 1.2) && near(incr, 500) && smmDCSBoostPriceCapFrom(10500, incr, 1.2, 100000) == 499, "incremental cap");
	check(near(smmDCSBoostIncrementalFrom(unl, 2, 15000), 20000) && smmDCSBoostPriceCapFrom(50000, 20000, 1.2, 100000) == 19999 && smmDCSBoostPriceCapFrom(50000, 20000, 1.2, 5000) == 5000 && smmDCSBoostPriceCapFrom(50000, 0, 1.2, 5000) == 0, "cap min");
	check(smmDCSBoostStateFrom(false, "", false, 0) == "" && smmDCSBoostStateFrom(false, "", false, 3) == "noboost" && smmDCSBoostStateFrom(false, "", true, 0) == "active" && smmDCSBoostStateFrom(true, "used", true, 0) == "used" && smmDCSBoostStateFrom(true, "used", false, 0) == "used-done" && smmDCSBoostStateFrom(true, "active", false, 3) == "active-done", "boost state");
	check(smmDCSBoostUncertainFrom("using") && !smmDCSBoostUncertainFrom("used") && !smmDCSBoostResumeFrom("using-done") && !smmDCSBoostUncertainFrom("using-done"), "using resumable");
	check(!smmDCSRefreshDueFrom(49, 0, 50) && smmDCSRefreshDueFrom(50, 0, 50) && !smmDCSRefreshDueFrom(80, 50, 50) && smmDCSRefreshDueFrom(100, 50, 50), "refresh cap 50");
	check(near(smmDCSStaleRateFrom(3, 10, 20, 0.25), 0.25) && near(smmDCSStaleRateFrom(10, 40, 20, 0.25), 0.25) && near(smmDCSStaleRateFrom(4, 40, 20, 0.25), 0.10) && near(smmDCSStaleRateFrom(40, 40, 20, 0.25), 0.9), "stale rate");
	check(smmDCSCaptureDueFrom("unknown", 19, 20) && !smmDCSCaptureDueFrom("unknown", 20, 20) && !smmDCSCaptureDueFrom("collected", 0, 20), "capture due");
	SmmDCLPile [int] rp = {0:pl("1,1","cold",10,false,9000,30), 1:pl("2,2","cold",11,false,8000,30), 2:pl("3,3","cold",12,false,7000,30), 3:pl("4,4","cold",13,false,6000,30), 4:pl("5,5","hot",14,false,5000,120)};
	boolean [string] stale3 = {"1,1":true, "2,2":true, "3,3":true}; int [string] noCeil;
	SmmDCLPile [int] rebuilt = smmDCLPrFilterFrom(rp, stale3, noCeil);
	check(count(rebuilt) == 2 && rebuilt[0].pos == "4,4" && rebuilt[1].pos == "5,5", "refresh skips stale3");
	int [string] ceilM = {"hot":40};
	check(count(smmDCLPrFilterFrom(rp, stale3, ceilM)) == 1, "ceiling filters hot");
	clear(smmDTestProps); smmDCLRunReset();
	smmDCLRunVisited["7,7"] = true; smmDCLRunUnknown["8,8"] = true;
	SmmDCSUnknownSeen [string] deadSeen; string sig99 = smmDCSRowSigFrom("trial", "cold gems", "cold");
	deadSeen["9,9"] = new SmmDCSUnknownSeen("cold", 3, "20000101", 60, "dead", 3, "20000101", sig99);
	deadSeen["9,8"] = new SmmDCSUnknownSeen("cold", 3, "20000101", 60, "dead", 3, "20000101", sig99);
	smmDTestProps[kSmmDCLUnknownSeenKey] = smmDCSFormatUnknownSeen(deadSeen);
	SmmDCLMapRow [string] liveRows = {"9,9":new SmmDCLMapRow(1,9,9,10.0,"cold","","","trial","cold gems",false,false,false), "9,8":new SmmDCLMapRow(2,9,8,10.0,"hot","","","trial","hot gems",false,false,false)};
	boolean [string] skipNow = smmDCLPrSkipNow(liveRows);
	check((skipNow contains "7,7") && (skipNow contains "8,8") && (skipNow contains "9,9") && count(skipNow) == 3, "prSkipNow");
	SmmDCSUnknownSeen [string] negSeen; negSeen["4,4"] = new SmmDCSUnknownSeen("cold", 1, smmGameDate(), 60, "neg", 0, "", sig99);
	smmDCLDeadTransition(negSeen, "4,4", 55); check(negSeen["4,4"].status == "dead", "dead transition once");
	smmDCLDeadTransition(negSeen, "4,4", 55); check(negSeen["4,4"].status == "dead", "dead transition idempotent");
	smmDCLRunReset(); check(count(smmDCLRunVisited) == 0 && smmDCLRunPileVisits == 0, "run reset");
	smmDTestProps[kSmmDCLResCeilingKey] = smmDEpoch() + "|cold:33,hot:x"; smmDCLSetResCeiling("hot", 40);
	int [string] ceilNow = smmDCLResCeilings(); check(ceilNow["cold"] == 33 && ceilNow["hot"] == 40 && count(ceilNow) == 2, "ceilings round-trip");
	smmDCLCapturePage("1,1", "unknown", "<html/>"); smmDCLCapturePage("1,2", "collected", "<html/>");
	check(smmDTestProps[kSmmDCLPageCapturesKey] == smmDEpoch() + "|1", "page capture count");
	smmDCLMarkBoost("cold", "used"); check(smmDCLBoostDoneFor("cold") && !smmDCLBoostDoneFor("hot"), "boost per element");
	smmDCLMarkBoost("hot", "used"); check(smmDCLBoostStatusFor("hot") == "used" && smmDCSBoostResumeFrom(smmDCLBoostStatusFor("hot")), "boost resume");
	smmDCLMarkBoost("hot", "used-done");
	check(smmDCLBoostStatusFor("hot") == "used-done" && !smmDCSBoostResumeFrom("used-done") && smmDCLBoostStatusFor("cold") == "used", "boost done");
	check(!smmDCSBoostResumeFrom("notworth") && !smmDCSBoostResumeFrom("budget") && !smmDCSBoostResumeFrom(""), "no other resumes");
	string hx = "0123456789abcdef0123456789abcdef";
	string kept = smmDCLRedactPage("<a href='choice.php?pwd=" + hx + "&x=1'>x</a> var pwdhash = \"" + hx + "\"; {\"pwdhash\":\"" + hx.to_upper_case() + "\"} <input type=hidden name=\"pwd\" value = \"" + hx + "\">", "");
	check(!kept.to_lower_case().contains_text("0123456789abcdef") && kept.contains_text("pwd=REDACTED") && smmDCLRedactPage("hash a1b2c3d4e5 kept", "a1b2c3d4e5") == "hash REDACTED kept", "redaction");
	check(smmDCSBoostMaxPriceFrom(12000, 1.2) == 9999 && smmDCSBoostMaxPriceFrom(0, 1.2) == 0 && smmDCLDeferHaveAtFrom("res;cold;51;42;60") == 42 && smmDCLDeferHaveAtFrom("short;hot;30;50") == 30 && smmDCLDeferHaveAtFrom("hp;1;2;3") == -1, "max price & defer haveAt");
	SmmDCLTurn [string] tlog;
	for (int i = 0; i < 30; i++) { SmmDCLTurn t; t.kind = i < 6 ? "skip" : "pile"; t.outcome = i == 0 ? "resistance_short" : ""; tlog["20261221:1:1|" + i + "|p" + i] = t; }
	SmmDCLTurn oldT; oldT.kind = "skip"; for (int i = 0; i < 30; i++) tlog["20261218:1:1|" + i + "|q" + i] = oldT;
	SmmDCLTurn fightT; fightT.kind = "fight"; tlog["20261220:1:1|1|f"] = fightT;
	check(nearRate(smmDCLStaleRateFrom(tlog, "20261221"), 5.0 / 29.0), "stale rate from turns log");
	SmmDCSUnknownSeen [string] prMap; prMap["0,0"] = new SmmDCSUnknownSeen("cold", 3, "20261201", 60, "dead", 3, "20261201", "trial/x/cold");
	for (int i = 1; i <= 401; i++) prMap["1," + i] = new SmmDCSUnknownSeen("cold", 2, "20261210", 60, "", 0, "", "");
	smmDCSPruneUnknownSeenFrom(prMap, "20261221", 400); check((prMap contains "0,0") && count(prMap) == 401, "signed dead survives ordinary prune");
	SmmDCSUnknownSeen [string] pdMap; for (int i = 1; i <= 3; i++) pdMap["2," + i] = new SmmDCSUnknownSeen("cold", 3, "2026120" + i, 60, "dead", 3, "", "sig");
	smmDCSPruneUnknownSeenFrom(pdMap, "20261221", 2); check(count(pdMap) == 2 && !(pdMap contains "2,1"), "dead prune bound");
	SmmDCLTurn [string] klog; SmmDCLTurn kt;
	check(smmDCLFreeKeyFrom(klog, "e|5|1,1") == "e|5|1,1", "plain key");
	klog["e|5|1,1"] = kt; klog["e|5|1,1|2"] = kt;
	check(smmDCLFreeKeyFrom(klog, "e|5|1,1") == "e|5|1,1|3" && smmDCLLogTurn("e|5|1,1|3") == 5, "free key + log turn");
	check(smmDCSBoostBoughtFrom("bought") && !smmDCSBoostBoughtFrom("using") && !smmDCSBoostBoughtFrom("used"), "bought resume state");
	float [int] bPiles = {0:15000, 1:15000}, bRooms = {0:20000, 1:10000}, bHiRooms = {0:20000, 1:18000}, bMidRooms = {0:20000, 1:14000}, bOne = {0:15000};
	int bAdmit = smmDCSPotionAdmitCountFrom(bPiles, bRooms, 2, 2, 10000, -1, 0);
	float [int] bAdmitted; for (int bi = 0; bi < bAdmit; bi++) bAdmitted[bi] = bPiles[bi];
	check(bAdmit == 1 && near(smmDCSBoostIncrementalAgainstFrom(bAdmitted, bRooms, 2, 2, 10000), 5000), "boost displacement 5k");
	check(smmDCSPotionAdmitCountFrom(bPiles, bHiRooms, 2, 2, 10000, -1, 0) == 0 && near(smmDCSBoostIncrementalAgainstFrom(bOne, bMidRooms, 2, 2, 10000), 1000), "boost displacement 0 and 1k");
	float [int] noOther;
	check(smmDCSBoostRetryAdmitFrom(12000, noOther, 1, 5000, -1, 0) && smmDCSBoostRetryAdmitFrom(11000, noOther, 1, 5000, -1, 0) && !smmDCSBoostRetryAdmitFrom(14000, noOther, 0, 5000, -1, 0), "zero-turn miss recomputes retry admission");
	check(smmDCSBoostRetryAdmitFrom(15000, noOther, 1, 5000, -1, 0) && smmDCSBoostRetryAdmitFrom(14000, noOther, 1, 5000, -1, 0), "boosted retries recompute admission");
	string buyPend = smmDCSBoostBuyingStateFrom(1); string bought1 = smmDCSBoostResolveBuyingFrom(buyPend, 2);
	check(buyPend == "buying:1" && smmDCSBoostBuyingFrom(buyPend) && smmDCSBoostBuyingHaveFrom(buyPend) == 1 && !smmDCSBoostBuyingFrom("bought") && !smmDCSBoostBuyingFrom("buying:abc") && bought1 == "bought:1" && smmDCSBoostBoughtFrom(bought1) && smmDCSBoostBoughtBaseFrom(bought1) == 1 && smmDCSBoostBoughtConsumableFrom(bought1, 2, 0) && !smmDCSBoostBoughtConsumableFrom(bought1, 1, 0) && smmDCSBoostBoughtConsumableFrom(bought1, 1, 1) && smmDCSBoostResolveBuyingFrom(buyPend, 1) == "nobuy", "buying:<base> -> bought:<base> protection");
	int resExpired = 49, resRenewed = 51;
	check(51 > resExpired && 51 <= resRenewed && !smmDCSBoostUnlocksFrom(42, 9, 42) && smmDCSBoostUnlocksFrom(42, 9, 51), "renew res buffs before reachability");
	// --- PR-B2: P(e) (b), 3.2 to 3.5, 2.7, unified pile+vein executor ------
	SmmDCSSink [int] sinks = smmDCSParseSinksFrom("Hell diamond:Hellish tattoo:10000:10000:completion|Hell ruby:x:0:5:resale|bad|Hell ruby:charred marionette:100:300:resale");
	check(count(sinks) == 2 && sinks[0].completion && sinks[0].gemCost == 10000 && !sinks[1].completion && sinks[1].item == "charred marionette" && count(smmDCSParseSinksFrom("")) == 0, "approved sinks parse");
	check(near(smmDCSSinkGemValueFrom(1000000, 100), 9500) && smmDCSSinkEligibleFrom(true, 0) && !smmDCSSinkEligibleFrom(false, 0.5) && smmDCSSinkEligibleFrom(false, 1), "sink value and eligibility");
	check(smmDCSSinkCapacityFrom(300, 100, 100, 1) == 0 && smmDCSSinkCapacityFrom(300, 50, 100, 1) == 50 && smmDCSSinkCapacityFrom(10000, 2000, 10000, 1) == 8000 && smmDCSSinkCapacityFrom(300, 0, 100, 2) == 200 && smmDCSSinkCapacityFrom(300, 400, 100, 2) == 0, "sink capacity");
	check(near(smmDCSSinkFactorFrom(400, 100, 10, 0.01), 0.99 * 0.99 * 0.99 * 0.99) && smmDCSSinkFactorFrom(400, 100, 3, 0.01) == 0 && smmDCSSinkFactorFrom(400, 0, 10, 0.01) == 0 && smmDCSSinkFactorFrom(0, 100, 10, 0.01) == 0, "sink factor");
	check(near(smmDCSGemBatchValueFrom(10, 2, 9000, 3, 5000, 2000), 2 * 9000 + 3 * 5000 + 5 * 2000) && near(smmDCSGemBatchValueFrom(10, 0, 0, 0, 5000, 2000), 10 * 2000) && near(smmDCSGemBatchValueFrom(10, 0, 0, 5, 1500, 2000), 10 * 2000), "batch with sink");
	int [string] vCap = {"physical": 3}; float [string] vVal = {"physical": 3000};
	float [int] sv = smmDCSVeinValuesFrom(vEl, ask, nd, rpl, vCap, vVal);
	check(near(sv[1], 4 * 2500) && near(sv[2], 4 * 2500) && near(sv[4], 4 * 1300) && near(sv[0], 1500) && sv[3] < 0, "vein values with sink");
	vCap["physical"] = 1; sv = smmDCSVeinValuesFrom(vEl, ask, nd, rpl, vCap, vVal);
	check(near(sv[1], 4 * 2500) && near(sv[2], 4 * 2500), "vein past sink capacity");
	check(smmDCSStoreAskFrom(5000, 4000, 10, 3, 3700) == 3999 && smmDCSStoreAskFrom(3000, 4000, 10, 3, 3700) == 3600 && smmDCSStoreAskFrom(3500, 4000, 2, 3, 3700) == 3700 && smmDCSStoreAskFrom(4500, 4000, 0, 0, 3700) == 3999 && smmDCSStoreListOkFrom(3600, 3500) && !smmDCSStoreListOkFrom(3600, 4000) && !smmDCSStoreListOkFrom(0, 0), "3.2 store pricing");
	check(smmDCSArbitrageOkFrom(11500, 10, 1000, 0, 0.15) && !smmDCSArbitrageOkFrom(11400, 10, 1000, 0, 0.15) && !smmDCSArbitrageOkFrom(11500, 10, 1000, 0.05, 0.15) && smmDCSArbitrageCapFrom(40, 10) == 10 && smmDCSArbitrageCapFrom(40, 1000) == 1 && smmDCSArbitrageCapFrom(3, 10000) == 0, "3.3 arbitrage");
	check(smmDCSDaysBetweenFrom("20261221", "20261231") == 10 && smmDCSDaysBetweenFrom("20261231", "20270102") == 2 && smmDCSDaysBetweenFrom("x", "20261231") == 0 && !smmDCSEventEndedFrom("20261221", "20261231", false) && smmDCSEventEndedFrom("20261231", "20261231", false) && smmDCSEventEndedFrom("20261221", "20261231", true) && smmDCSSinkReserveFrom(12000, 10000, false) == 10000 && smmDCSSinkReserveFrom(500, 10000, false) == 500 && smmDCSSinkReserveFrom(12000, 10000, true) == 0, "3.4 and 3.5 event end");
	check(smmDCSFkBaselineFrom(4592, 0, 100, 0.2) == 4592 && smmDCSFkBaselineFrom(4592, 9000, 4600, 0.2) == 4592 && smmDCSFkBaselineFrom(4592, 12000, 4600, 0.2) == 7400 && smmDCSFkBaselineFrom(4592, 4000, 4600, 0.2) == 0 && smmDCSFkBaselineFrom(4592, 4600, 4600, 0.2) == 0 && smmDCSNobarfFenceFrom("garbo nobarf", true) && !smmDCSNobarfFenceFrom("garbo nobarf", false) && !smmDCSNobarfFenceFrom("garbo", true), "2.7 free-kill baseline & nobarf fence");
	SmmDCLTurn [string] ylog; SmmDCLTurn y1, y2, y3; y1.items = "Hell ruby:34,Hell sapphire:2"; y2.items = "Hell ruby:6"; y3.items = "Hell ruby:50";
	ylog["20261221:1:1|1|a"] = y1; ylog["20261221:1:1|2|b"] = y2; ylog["20261220:1:1|2|b"] = y3;
	check(near(smmDCLGemYieldTodayFrom(ylog, "20261221", "Hell ruby"), 40), "today gem yield");
	SmmDCLPile [int] spB2 = {0:pl("1,1","hot",10,false,0,80), 1:pl("2,2","hot",11,false,0,40)};
	float [string] spAsk = {"hot":1000}, spRepl = {"hot":3000}, spVal = {"hot":2000}; int [string] spNeed = {"hot":10}, spCap = {"hot":100};
	SmmDCLPile [int] spOut = smmDCLPilesAtShadowPriceFrom(spB2, spAsk, spNeed, spRepl, spCap, spVal);
	check(near(spOut[0].value, 10 * 3000 + 70 * 2000) && near(spOut[1].value, 30 * 2000 + 10 * 1000), "piles with sink");
	int [int] sTargets = {0:10, 1:10}; int [int] sHeld = smmDCSSinkHeldFrom(25, 10, sTargets);
	check(sHeld[0] == 10 && sHeld[1] == 5, "sink held allocation");
	sHeld = smmDCSSinkHeldFrom(8, 10, sTargets); check(sHeld[0] == 0 && sHeld[1] == 0, "vapor rubies excluded from sink");
	int [string] vol; vol["20261220"] = 4; for d from 13 to 19 vol["202612" + d] = 0;
	check(near(smmDCSWeekDailyVolumeFrom(vol, "20261221"), 4 / 7.0) && !smmDCSSinkEligibleFrom(false, smmDCSWeekDailyVolumeFrom(vol, "20261221")), "7-day vol under 1");
	clear(vol); vol["20261220"] = 0; for d from 14 to 19 vol["202612" + d] = 2; vol["20261201"] = 500;
	check(near(smmDCSWeekDailyVolumeFrom(vol, "20261221"), 12 / 7.0) && smmDCSSinkEligibleFrom(false, smmDCSWeekDailyVolumeFrom(vol, "20261221")), "7-day vol eligible");
	clear(vol); vol["20261201"] = 28; check(smmDCSWeekDailyVolumeFrom(vol, "20261221") == 0 && near(smmDCSWeekDailyVolumeFrom(vol, ""), 4), "7-day vol anchor");
	SmmDCMarket wk = smmDCParseMarket("{\"history\":[{\"date\":\"2026-12-19T00:00:00.000Z\",\"volume\":3,\"price\":{\"__decimal__\":\"10\"}},{\"date\":\"2026-12-20T00:00:00.000Z\",\"volume\":4,\"price\":{\"__decimal__\":\"11\"}},{\"date\":\"2026-12-10T00:00:00.000Z\",\"volume\":70,\"price\":{\"__decimal__\":\"9\"}}]}", 1, "20261221");
	check(wk.lastDayVolume == 4 && near(wk.weekDailyVolume, 1.0), "market 7-day volume");
	int [int] spT = {0:100, 1:50}; float [int] spV = {0:3000, 1:500};
	check(near(smmDCSSpendValueFrom(200, 0, spT, spV, 10, 1000), 1000) && near(smmDCSSpendValueFrom(100, 0, spT, spV, 10, 1000), 3000) && near(smmDCSSpendValueFrom(155, 0, spT, spV, 10, 1000), 1000) && near(smmDCSSpendValueFrom(105, 0, spT, spV, 10, 1000), 2000) && near(smmDCSSpendValueFrom(115, 10, spT, spV, 10, 1000), 2000), "spend value");
	SmmDCLPile [int] tp = {0:pl("1,1","physical",10,false,0,9), 1:pl("2,2","physical",3,false,0,2)};
	int [string] tNeed = {"physical":6}; int [string, int] tCap; tCap["physical", 0] = 3; float [string, int] tVal; tVal["physical", 0] = 3000;
	float [int] tvB2; boolean [int] tSel;
	smmDCLJointValuesFrom(tp, vEl, ask, tNeed, rpl, tCap, tVal, kSmmDCSPlanCautious, tvB2, tSel);
	check(near(tvB2[0], 6 * 2500 + 3 * 3000) && near(tvB2[kSmmDCLVeinCode + 1], 4 * 2221) && near(tvB2[kSmmDCLVeinCode + 2], 4 * 2221) && tvB2[kSmmDCLVeinCode + 3] < 0 && near(tvB2[kSmmDCLVeinCode], 1500) && count(tSel) == 0 && near(tvB2[1], 2 * 2221), "joint cautious sequence");
	SmmDCLPile [int] cpP = {0:pl("9,9","physical",3,false,0,2)}; string [int] cpE = {0:"physical", 1:"physical"}; float [string] cpAsk = {"physical":2221};
	int [string] cpNeed; float [string] cpRepl; int [string, int] cpC; float [string, int] cpV; float [int] cpRooms; int [int] cpRoomCaps; float [int] cpRanked;
	smmDCLPlanBestFrom(cpP, cpE, cpAsk, cpNeed, cpRepl, cpC, cpV, cpRooms, cpRoomCaps, 6, 10, 0, 1, 5000, 0, 0, cpRanked);
	SmmDCSplit cpS = smmDCSTurnSplitFrom(cpRanked, 1, 5000, 0, 0);
	check(cpS.k == 1 && near(cpS.objective, 8884), "vein beats small pile");
	SmmDCLPile [int] eoP = {0:pl("5,5","hot",3,false,0,4), 1:pl("6,6","hot",90,false,0,10)}; string [int] noVeins; float [string] eoAsk = {"hot":500};
	int [string] eoNeed; float [string] eoRepl; int [string, int] eoC; eoC["hot", 0] = 10; eoC["hot", 1] = 100; float [string, int] eoV; eoV["hot", 0] = 0; eoV["hot", 1] = 3000;
	SmmDCLPile [int] eoOut = smmDCLPilesAtShadowPricePlanFrom(eoP, noVeins, eoAsk, eoNeed, eoRepl, eoC, eoV, kSmmDCSPlanCautious);
	check(eoOut[0].pos == "6,6" && near(eoOut[0].value, 5000) && near(eoOut[1].value, 5000), "equal values keep production order");
	SmmDCLPile [int] gvP = {0:pl("7,7","hot",1,true,0,10), 1:pl("8,8","hot",2,true,0,10)}; float [int] gvV; boolean [int] gvS;
	smmDCLJointValuesFrom(gvP, noVeins, eoAsk, eoNeed, eoRepl, eoC, eoV, kSmmDCSPlanCautious, gvV, gvS);
	check(near(gvV[0], 5000) && near(gvV[1], 5000), "duplicate Giant Vein capped");
	clear(smmDTestProps); spP("crimboApprovedSinks", "Hell ruby:charred marionette:100:300:resale"); spP("crimboVapor", "true"); spP("crimboEventEnd", "29991231");
	check(!smmDCHoldVaporRubies() && !smmDCStorePricingOn(), "store pricing switch off");
	spP("crimboStorePricing", "true"); check(smmDCStorePricingOn() && !smmDCEventEnded() && smmDCHoldVaporRubies() && count(smmDCSParseSinksFrom(smmDSetting("crimboApprovedSinks"))) == 1, "store pricing switch on");
	spP("crimboEventEnd", "20000101"); check(smmDCEventEnded() && !smmDCHoldVaporRubies() && smmDCSSinkReserveFrom(300, 300, smmDCEventEnded()) == 0, "event end releases reserves");
	spP("crimboEventEnd", "29991231"); spT("smm.crimbo.storeClosed", "20261230"); check(smmDCEventEnded(), "closed store ends event");
	clear(smmDTestProps);
	int [int] sgC = {0:1, 1:100}; float [int] sgV = {0:5000, 1:6000};
	check(near(smmDCSGemBatchSegFrom(4, 0, 0, sgC, sgV, 1000), 5000 + 3 * 6000), "batch crossing two sinks");
	int [int] vpC = {0:10, 1:10}; float [int] vpV = {0:0, 1:3000};
	check(near(smmDCSGemBatchSegFrom(10, 0, 0, vpC, vpV, 1000), 10000) && near(smmDCSGemBatchSegFrom(20, 0, 0, vpC, vpV, 1000), 40000), "vapor rubies before sink");
	int [string, int] tk; tk["hot", 0] = 3; tk["hot", 1] = 5; smmDCSSegTakeFrom(tk, "hot", 6);
	check(tk["hot", 0] == 0 && tk["hot", 1] == 2 && smmDCSResaleCopiesFrom(2, 10, 100) == 5 && smmDCSResaleCopiesFrom(2, 1, 100) == 0 && smmDCSResaleCopiesFrom(40, 3, 1000) == 3 && smmDCSResaleCopiesFrom(1.5, 8, 100) == 3, "segTake & resale copies");
	int [string, int] vsC; vsC["physical", 0] = 1; vsC["physical", 1] = 100; float [string, int] vsVals; vsVals["physical", 0] = 5000; vsVals["physical", 1] = 6000; int [string] noNeed;
	float [int] vsOut = smmDCSVeinValuesSegFrom(vEl, ask, noNeed, rpl, vsC, vsVals);
	check(near(vsOut[1], 5000 + 3 * 6000) && near(vsOut[2], vsOut[1]) && near(vsOut[4], 4 * 1300), "veins ordered sink caps");
	string [int] twoHot = {0:"hot", 1:"hot"}; float [string] hotAsk = {"hot":1000}; float [string] noRepl;
	int [string, int] rbC; rbC["hot", 0] = 4; rbC["hot", 1] = 100; float [string, int] rbV; rbV["hot", 0] = 0; rbV["hot", 1] = 3000;
	float [int] rbOut = smmDCSVeinValuesSegFrom(twoHot, hotAsk, noNeed, noRepl, rbC, rbV);
	check(near(rbOut[0], 4000) && near(rbOut[1], 4000) && count(smmDCSRankVeinsFrom(twoHot, rbOut, 9000, false)) == 0 && count(smmDCSRankVeinsFrom(twoHot, rbOut, 7000, false)) == 0, "cautious rising marginal");
	float [int] irIn = {0:50, 1:10, 2:30, 3:20, 4:40}; float [int] irOut = smmDCSSafeSeqFrom(irIn);
	boolean prefixOk = true; float rawSum = 0, safeSum = 0;
	for (int q = 0; q < 5; q++) { rawSum += irIn[q]; safeSum += irOut[q]; if (safeSum > rawSum + 0.001 || (q > 0 && irOut[q] > irOut[q - 1] + 0.001)) prefixOk = false; }
	float [int] slk = {0:10, 1:30, 2:5};
	check(prefixOk && near(irOut[0], 50) && near(irOut[1], 10) && near(irOut[4], 10) && near(smmDCSSafeSeqFrom(slk)[2], 10), "safeSeq monotonicity");
	SmmDCLPile [int] rbP = {0:pl("1,1","hot",5,false,0,4), 1:pl("2,2","hot",6,false,0,4)};
	SmmDCLPile [int] rbPOut = smmDCLPilesAtShadowPriceSegFrom(rbP, hotAsk, noNeed, noRepl, rbC, rbV);
	check(near(rbPOut[0].value, 4000) && near(rbPOut[1].value, 4000), "cautious piles");
	SmmDCLPile [int] rjP = {0:pl("3,3","hot",5,false,0,10)}; string [int] rjE = {0:"hot"}; float [string] rjAsk = {"hot":500};
	int [string, int] rjC; rjC["hot", 0] = 10; rjC["hot", 1] = 100; float [string, int] rjV; rjV["hot", 0] = 0; rjV["hot", 1] = 3000;
	float [int] rjOut; boolean [int] rjSel;
	smmDCLJointValuesFrom(rjP, rjE, rjAsk, noNeed, noRepl, rjC, rjV, kSmmDCSPlanCautious, rjOut, rjSel);
	float [int] rjVein = {0:rjOut[kSmmDCLVeinCode]};
	check(near(rjOut[0], 5000) && near(rjVein[0], 5000) && count(smmDCSRankVeinsFrom(rjE, rjVein, 9000, false)) == 0, "cautious vein behind pile");
	clear(rjOut); clear(rjSel); smmDCLJointValuesFrom(rjP, rjE, rjAsk, noNeed, noRepl, rjC, rjV, 8500, rjOut, rjSel);
	check(near(rjOut[0], 8500) && near(rjOut[kSmmDCLVeinCode], 8500) && count(rjSel) == 2, "planned at 8500");
	int [int] ssC; float [int] ssV; int ssAhead = smmDCSSinkSegAddFrom(ssC, ssV, 300, 0, 0) + smmDCSSinkSegAddFrom(ssC, ssV, 100, 100, 2500);
	check(ssAhead == 400 && count(ssC) == 2 && ssC[0] == 300 && near(ssV[0], 0) && ssC[1] == 100 && near(ssV[1], 2500), "zero-cap earlier reserve");
	clear(ssC); clear(ssV); ssAhead = smmDCSSinkSegAddFrom(ssC, ssV, 300, 100, 2000);
	check(ssAhead == 300 && ssC[0] == 100 && near(ssV[0], 2000) && ssC[1] == 200 && near(ssV[1], 0), "partial sellable reserve");
	string shopOk = "<html><b>A Demonic Store</b><form action=shop.php><input type=hidden name=whichshop value=crimbo26></form>nothing for sale</html>";
	check(smmDCSStorePageEmptyFrom(shopOk, "A Demonic Store", "crimbo26") && !smmDCSStorePageEmptyFrom("", "A Demonic Store", "crimbo26") && !smmDCSStorePageEmptyFrom("<html><b>A Demonic Store</b><input name=whichshop value=crimbo26>", "A Demonic Store", "crimbo26") && !smmDCSStorePageEmptyFrom("<html><b>A Demonic Store</b> You can't get there from here.</html>", "A Demonic Store", "crimbo26") && !smmDCSStorePageEmptyFrom("<html><b>A Demonic Store</b> nothing</html>", "A Demonic Store", "crimbo26") && !smmDCSStorePageEmptyFrom("<html><b>A Demonic Store</b><input name=whichshop value=crimbo26><input name=whichrow value=1></html>", "A Demonic Store", "crimbo26") && !smmDCSStorePageEmptyFrom("<html><a href=\"shop.php?whichshop=crimbo26\">A Demonic Store</a></html>", "A Demonic Store", "crimbo26") && smmDCSStorePageEmptyFrom("<html><b>A Demonic Store</b><input type=\"hidden\" value=\"crimbo26\" name=\"whichshop\" /></html>", "A Demonic Store", "crimbo26"), "store page empty checks");
	check(smmDCSArbitrageSalesFrom(1, 3, 1, true) == 0 && smmDCSArbitrageSalesFrom(1, 3, 1, false) == 1 && smmDCSArbitrageSalesFrom(3, 40, 10, true) == 3 && smmDCSArbitrageSalesFrom(3, 8, 10, true) == 2 && smmDCSMakeWantFrom(1, 0, 0, 0) == 0 && smmDCSMakeWantFrom(1, 0, 0, 1) == 1 && smmDCSMakeWantFrom(4, 3, 0, 1) == 4 && smmDCSMakeWantFrom(4, 3, 1, 0) == 2 && smmDCSMakeWantFrom(4, 3, 0, 0) == 3 && smmDCSMakeWantFrom(4, 3, 3, 0) == 0 && smmDCSMakeWantFrom(4, 3, 4, 0) == 0 && smmDCSMakeWantFrom(4, 3, 2, 1) == 2, "arbitrage sales & makeWant");
	check(!smmDCSEventEndedFrom("20261221", "2026-12-31", false) && !smmDCSEventEndedFrom("20261221", "20261331", false) && !smmDCSEventEndedFrom("20261221", "", false) && smmDCSEventEndedFrom("20270101", "20261231", false) && smmDCSValidDateFrom("20261231") && !smmDCSValidDateFrom("20261200") && !smmDCSValidDateFrom("20261131") && !smmDCSValidDateFrom("20260229") && smmDCSValidDateFrom("20280229") && !smmDCSValidDateFrom("21000229") && smmDCSValidDateFrom("20000229") && !smmDCSEventEndedFrom("20261221", "20261131", false), "calendar date checks");
	float [int] pq = {0:10, 1:30, 2:5}; float [int] pqOut = smmDCSPlanSeqFrom(pq, 15);
	check(near(pqOut[0], 20) && near(pqOut[1], 20) && near(pqOut[2], 5), "plan seq at 15");
	pqOut = smmDCSPlanSeqFrom(pq, 25); check(near(pqOut[0], 10) && near(pqOut[1], 10) && near(pqOut[2], 10), "plan seq at 25");
	float [int] pqS; int [int] pqI = {0:0, 1:1, 2:2}; smmDCSPlanSlopesFrom(pq, pqI, pqS);
	check(count(pqS) == 1 && near(pqS[0], 20), "plan slopes");
	check(smmDCSFormatPlanFrom("e|labyrinth|3", 8000.5) == "e|labyrinth|3|8000500" && near(smmDCSParsePlanFrom("e|labyrinth|3|8000500", "e|labyrinth|3"), 8000.5) && smmDCSPlanCautiousFrom(smmDCSParsePlanFrom("e|labyrinth|3|8000500", "e|final|3")) && smmDCSPlanCautiousFrom(smmDCSParsePlanFrom(smmDCSFormatPlanFrom("e|labyrinth|3", kSmmDCSPlanCautious), "e|labyrinth|3")) && smmDCSPlanCautiousFrom(smmDCSParsePlanFrom("e|labyrinth|3|x", "e|labyrinth|3")) && smmDCSPlanCautiousFrom(smmDCSParsePlanFrom("", "")) && near(smmDCSPlanRoundFrom(8000.0004), 8000) && near(smmDCSPlanRoundFrom(1234.5678), 1234.567) && smmDCSParsePlanFrom(smmDCSFormatPlanFrom("e|f|1", smmDCSPlanRoundFrom(1234.5678)), "e|f|1") == smmDCSPlanRoundFrom(1234.5678) && smmDCSPlanCautiousFrom(smmDCSPlanRoundFrom(kSmmDCSPlanCautious)), "plan persistence & rounding");
	SmmDCLPile [int] plP = {0:pl("4,4","hot",5,false,0,4)}; string [int] plE = {0:"hot"}; float [int] plRooms; int [int] plRoomCaps; float [int] plRanked;
	float plL = smmDCLPlanBestFrom(plP, plE, hotAsk, noNeed, noRepl, rbC, rbV, plRooms, plRoomCaps, 7, 10, 0, 2, 5000, 0, 0, plRanked);
	check(near(plL, 8000) && count(plRanked) == 2 && near(plRanked[0], 8000) && near(plRanked[1], 8000) && smmDCSTurnSplitFrom(plRanked, 2, 5000, 0, 0).k == 2, "plan takes pair on 2 turns");
	plL = smmDCLPlanBestFrom(plP, plE, hotAsk, noNeed, noRepl, rbC, rbV, plRooms, plRoomCaps, 6, 10, 0, 1, 5000, 0, 0, plRanked);
	check(smmDCSPlanCautiousFrom(plL) && smmDCSTurnSplitFrom(plRanked, 1, 5000, 0, 0).k == 0, "1 turn stays cautious");
	check(near(smmDCLPlanExtraFrom(plP, plE, hotAsk, noNeed, noRepl, rbC, rbV, plRooms, plRoomCaps, 7, 10, 0, 1, 5000, 0, 0, 1), 11000) && near(smmDCLPlanExtraFrom(plP, plE, hotAsk, noNeed, noRepl, rbC, rbV, plRooms, plRoomCaps, 7, 10, 0, 1, 5000, 0, 0, 5), 6200), "X and X5 re-plan");
	float [int] bfV; boolean [int] bfS; int [int] bfR; int [int] bfD;
	smmDCLJointValuesBudgetFrom(plP, plE, hotAsk, noNeed, noRepl, rbC, rbV, 8000, 1, bfV, bfS, bfR, bfD);
	check(count(bfS) == 0 && near(bfV[0], 4000) && near(bfV[kSmmDCLVeinCode], 4000), "budget 1 falls back to cautious");
	clear(bfV); clear(bfS); clear(bfR); clear(bfD); smmDCLJointValuesBudgetFrom(plP, plE, hotAsk, noNeed, noRepl, rbC, rbV, 8000, 2, bfV, bfS, bfR, bfD);
	check(count(bfS) == 2 && near(bfV[0], 8000), "budget 2 keeps pooled values");
	plL = smmDCLPlanBestFrom(plP, plE, hotAsk, noNeed, noRepl, rbC, rbV, plRooms, plRoomCaps, 7, 0, 0, 2, 5000, 0, 0, plRanked);
	check(smmDCSPlanCautiousFrom(plL), "otherCap 0 stays cautious");
	plRooms[0] = 8000; plRoomCaps[0] = 1;
	plL = smmDCLPlanBestFrom(plP, plE, hotAsk, noNeed, noRepl, rbC, rbV, plRooms, plRoomCaps, 7, 10, 0, 2, 5000, 0, 0, plRanked);
	check(smmDCSPlanCautiousFrom(plL) && smmDCSTurnSplitFrom(plRanked, 2, 5000, 0, 0).k == 1, "cutoff tie room stays cautious");
	plL = smmDCLPlanBestFrom(plP, plE, hotAsk, noNeed, noRepl, rbC, rbV, plRooms, plRoomCaps, 8, 10, 0, 3, 5000, 0, 0, plRanked);
	check(near(plL, 8000) && smmDCSTurnSplitFrom(plRanked, 3, 5000, 0, 0).k == 3, "3 turns fits room + pair");
	check(!smmDCSStorePageEmptyFrom("<html><form><input name='whichshop' value='crimbo26'></form>A Demonic Store is not available right now.</html>", "A Demonic Store", "crimbo26"), "store closure rejects error");
	SmmDCLPile [int] smP = {0:pl("1,2","hot",5,false,0,2)}; string [int] smVPos = {0:"9,9"}, smVElem = {0:"hot"}; float [int] noRoomsB2; int [int] noCapsB2;
	SmmDCLAction [int] zeroOtherActs = smmDCLUnifiedActionsFrom(smP, smVPos, smVElem, hotAsk, noNeed, noRepl, rbC, rbV, noRoomsB2, noCapsB2, kSmmDCSPlanCautious, 2, 0, 0.0);
	check(count(zeroOtherActs) == 1 && !zeroOtherActs[0].isVein && near(zeroOtherActs[0].value, 2000), "otherCap 0 excludes vein before allocation");
	SmmDCLAction [int] seqActs = smmDCLUnifiedActionsFrom(smP, smVPos, smVElem, hotAsk, noNeed, noRepl, rbC, rbV, noRoomsB2, noCapsB2, 5000.0, 2, 1, 0.0);
	check(count(seqActs) == 2 && seqActs[0].isVein && seqActs[0].pos == "9,9" && !seqActs[1].isVein && seqActs[1].pos == "1,2" && near(seqActs[0].value, 5000) && near(seqActs[1].value, 5000), "unified executor orders vein before small pile");
	float [int] bigRooms = {0:50000}; int [int] bigRoomCaps = {0:1};
	SmmDCLAction [int] displacedActs = smmDCLUnifiedActionsFrom(smP, smVPos, smVElem, hotAsk, noNeed, noRepl, rbC, rbV, bigRooms, bigRoomCaps, 5000.0, 2, 1, 0.0);
	check(count(displacedActs) == 1 && !displacedActs[0].isVein && !displacedActs[0].planned && near(displacedActs[0].value, 2000), "50k room drops pooled plan");
	SmmDCLPile [int] gvBestP = {0:pl("1,1","sleaze",10,true,0,700), 1:pl("50,50","physical",500,true,0,700)}; float [string] gvBestAsk = {"sleaze":100, "physical":1000}; int [string, int] noSegC; float [string, int] noSegV; string [int] noVPos, noVElem;
	SmmDCLAction [int] gvActs = smmDCLUnifiedActionsFrom(gvBestP, noVPos, noVElem, gvBestAsk, noNeed, noRepl, noSegC, noSegV, noRoomsB2, noCapsB2, kSmmDCSPlanCautious, 2, 1, 0.0);
	check(count(gvActs) == 2 && gvActs[0].pos == "50,50" && near(gvActs[0].value, 700000) && gvActs[1].pos == "1,1" && near(gvActs[1].value, 70000), "best Giant Vein selected");
	int [string, int] cautSegC; float [string, int] cautSegV; cautSegC["hot", 0] = 10; cautSegV["hot", 0] = 0.0; cautSegC["hot", 1] = 20; cautSegV["hot", 1] = 3000.0; float [string] ask500 = {"hot":500.0};
	SmmDCLPile [int] cautP = {0:pl("2,2","hot",5,false,0,10)}, noPilesCaut;
	SmmDCLAction [int] cautBefore = smmDCLUnifiedActionsFrom(cautP, smVPos, smVElem, ask500, noNeed, noRepl, cautSegC, cautSegV, noRoomsB2, noCapsB2, kSmmDCSPlanCautious, 2, 1, 4500.0);
	SmmDCLAction [int] cautAfterFail = smmDCLUnifiedActionsFrom(noPilesCaut, smVPos, smVElem, ask500, noNeed, noRepl, cautSegC, cautSegV, noRoomsB2, noCapsB2, kSmmDCSPlanCautious, 2, 1, 4500.0);
	check(count(cautBefore) == 2 && near(cautBefore[0].value, 5000) && near(cautBefore[1].value, 5000) && count(cautAfterFail) == 1 && near(cautAfterFail[0].value, 2000), "failed cautious pile drops vein");
	SmmDCLAction [int] dispBoth = smmDCLUnifiedActionsFrom(smP, smVPos, smVElem, hotAsk, noNeed, noRepl, rbC, rbV, bigRooms, bigRoomCaps, 5000.0, 2, 2, 0.0);
	check(count(dispBoth) == 1 && !dispBoth[0].planned && near(dispBoth[0].value, 4000), "50k room reserves turn");
	SmmDCLPile [int] dispP = {0:pl("5,5","cold",5,false,0,8)}; string [int] dispVPos = {0:"6,6"}, dispVElem = {0:"hot"}; float [string] dispAsk = {"cold":1000.0, "hot":1750.0};
	SmmDCLAction [int] dispRoomActs = smmDCLUnifiedActionsFrom(dispP, dispVPos, dispVElem, dispAsk, noNeed, noRepl, noSegC, noSegV, bigRooms, bigRoomCaps, kSmmDCSPlanCautious, 2, 2, 0.0);
	check(count(dispRoomActs) == 1 && !dispRoomActs[0].isVein && dispRoomActs[0].pos == "5,5" && near(dispRoomActs[0].value, 8000), "50k room drops 7k vein");
	int [string, int] truncC; float [string, int] truncV; truncC["hot", 0] = 4; truncV["hot", 0] = 0.0; truncC["hot", 1] = 20; truncV["hot", 1] = 3000.0;
	SmmDCLPile [int] truncP = {0:pl("1,1","hot",5,false,0,4), 1:pl("1,2","hot",5,false,0,4), 2:pl("1,3","hot",5,false,0,4)}; float [int] truncRanked; int [int] truncCapOut;
	float truncL = smmDCLPlanBestCapFrom(truncP, noVElem, hotAsk, noNeed, noRepl, truncC, truncV, noRoomsB2, noCapsB2, 10, 10, 0.0, 2, 5000.0, 0.0, 0.0, truncRanked, truncCapOut);
	string truncFmt = smmDCSFormatPlanFrom("e|f|1", truncL, truncCapOut[0]);
	SmmDCLAction [int] truncActs = smmDCLUnifiedActionsFrom(truncP, noVPos, noVElem, hotAsk, noNeed, noRepl, truncC, truncV, noRoomsB2, noCapsB2, smmDCSParsePlanFrom(truncFmt, "e|f|1"), smmDCSParsePlanCapFrom(truncFmt, "e|f|1"), 2, 10, 5000.0, 5000.0, -1);
	check(near(truncL, 8000) && truncCapOut[0] == 2 && smmDCSTurnSplitFrom(truncRanked, 2, 5000.0, 0.0, 0.0).k == 2 && count(truncActs) == 2 && truncActs[0].planned && truncActs[1].planned && near(truncActs[0].value, 8000) && near(truncActs[1].value, 8000), "budget-truncated prefix");
	SmmDCLPile [int] noPilesV; string [int] maskVPos = {0:"1,1", 1:"1,2", 2:"2,1"}, maskVElem = {0:"hot", 1:"hot", 2:"cold"}; float [string] maskAsk = {"hot":1000.0, "cold":1750.0};
	SmmDCLAction [int] maskActs = smmDCLUnifiedActionsFrom(noPilesV, maskVPos, maskVElem, maskAsk, noNeed, noRepl, truncC, truncV, noRoomsB2, noCapsB2, 8000.0, 1, 1, 0.0);
	check(count(maskActs) == 1 && maskActs[0].isVein && maskActs[0].element == "cold" && near(maskActs[0].value, 7000), "vein mask reconsideration");
	SmmDCLPile [int] tieP = {0:pl("1,2","hot",5,false,0,2), 1:pl("3,3","cold",5,false,0,5)}; float [string] hcAsk = {"hot":1000.0, "cold":1000.0};
	SmmDCLAction [int] tieFail = smmDCLUnifiedActionsFrom(tieP, smVPos, smVElem, hcAsk, noNeed, noRepl, rbC, rbV, noRoomsB2, noCapsB2, 5000.0, 3, 2, 5000.0, 5000.0, 2);
	SmmDCLAction [int] tieOk = smmDCLUnifiedActionsFrom(tieP, smVPos, smVElem, hcAsk, noNeed, noRepl, rbC, rbV, noRoomsB2, noCapsB2, 5000.0, 3, 2, 5000.0, 5000.0, 3);
	check(count(tieFail) == 3 && !tieFail[0].planned && !tieFail[1].planned && !tieFail[2].planned && near(tieFail[0].value, 5000) && near(tieFail[1].value, 4000) && count(tieOk) == 3 && (tieOk[0].planned || tieOk[1].planned || tieOk[2].planned) && near(tieOk[2].value, 5000), "tie allowance validation");
	int [string, int] mkC; float [string, int] mkV; mkC["hot", 0] = 2; mkV["hot", 0] = 0.0; mkC["hot", 1] = 10; mkV["hot", 1] = 3000.0;
	SmmDCLPile [int] mkP = {0:pl("1,1","hot",5,false,0,2), 1:pl("1,2","hot",5,false,0,2)}; float [int] mkRanked;
	float mkL = smmDCLPlanBestFrom(mkP, smVElem, hotAsk, noNeed, noRepl, mkC, mkV, bigRooms, bigRoomCaps, 10, 1, 0.0, 3, 3000.0, 0.0, 0.0, mkRanked);
	check(near(mkL, 4000) && count(mkRanked) == 3 && near(mkRanked[0], 50000) && near(mkRanked[1], 4000) && near(mkRanked[2], 4000) && smmDCSTurnSplitFrom(mkRanked, 3, 3000.0, 0.0, 0.0).k == 3, "masked-vein slopes");
	int [int] spUsableT = {0:300}, spUsableU = {0:100}; float [int] spUsableV = {0:5000.0};
	check(near(smmDCSSpendValueFrom(300, 0, spUsableT, spUsableU, spUsableV, 10, 1000.0), 1000.0) && near(smmDCSSpendValueFrom(105, 0, spUsableT, spUsableU, spUsableV, 10, 1000.0), 3000.0), "arbitrage usable capacity");
	check(!smmDCSStorePageEmptyFrom("<html><form><input value='crimbo26alt' name='whichshop'></form>A Demonic Store</html>", "A Demonic Store", "crimbo26") && !smmDCSStorePageEmptyFrom("<html><form><input name='whichshop2' value='crimbo26'></form>A Demonic Store</html>", "A Demonic Store", "crimbo26") && !smmDCSStorePageEmptyFrom("<html><form><input name='whichshop' value='crimbo26'>WHICHROW=99</form>A Demonic Store</html>", "A Demonic Store", "crimbo26") && smmDCSStorePageEmptyFrom("<html><form><input value=\"crimbo26\" name=\"whichshop\"></form>A Demonic Store</html>", "A Demonic Store", "crimbo26"), "exact shop regex");
	clear(smmDTestProps); check(smmDCSPlanCautiousFrom(smmDCLPlanLambdaNow()), "split off -> cautious");
	SmmDCLTurn [string] yrLog; SmmDCLTurn yr1, yr2, yr3, yr4, yrOld;
	yr1.items = "Hell ruby:40"; yr2.items = "Hell ruby:60"; yr3.items = "Hell sapphire:20"; yr4.items = "Hell ruby:5"; yrOld.items = "Hell ruby:700";
	yrLog["20261220:1:1|1|a"] = yr1; yrLog["20261219:1:1|1|a"] = yr2; yrLog["20261218:1:1|1|a"] = yr3;
	float rateAtSolve = smmDCLGemYieldRateFrom(yrLog, "20261221", "Hell ruby", 0.0);
	yrLog["20261221:1:1|1|a"] = yr4;
	float rateMidDay = smmDCLGemYieldRateFrom(yrLog, "20261221", "Hell ruby", 0.0);
	check(near(rateAtSolve, 100.0 / 3.0) && near(rateMidDay, rateAtSolve) && smmDCSSinkFactorFrom(100, rateAtSolve, 10, 0.01) > 0.9, "solve yield rate uses prior log and stays stationary");
	SmmDCLTurn [string] yr8; yr8["20261210:1:1|1|a"] = yrOld;
	for d from 14 to 20 { SmmDCLTurn yd; yd.items = (d == 20 ? "Hell ruby:14" : "Hell sapphire:1"); yr8["202612" + d + ":1:1|1|a"] = yd; }
	check(near(smmDCLGemYieldRateFrom(yr8, "20261221", "Hell ruby", 99.0), 2.0), "yield rate caps at 7 newest prior days");
	SmmDCLTurn [string] emptyLog; SmmDCLMapRow [string] potRows;
	SmmDCLMapRow mpRow1, mpRow2, mpRow3, mpRow4, mpRow5;
	mpRow1.element = "hot"; mpRow1.distance = 100.0; mpRow1.poiKey = "trial"; mpRow1.poiTitle = "A Pile of Hot Gems"; potRows["1,1"] = mpRow1;
	mpRow2.element = "hot"; mpRow2.distance = 50.0; mpRow2.poiKey = "vein"; mpRow2.poiTitle = "A Vein of Gems"; potRows["2,2"] = mpRow2;
	mpRow3.element = "hot"; mpRow3.distance = 20.0; mpRow3.poiKey = "gembonanza"; mpRow3.poiTitle = "A Giant Vein of Gems"; potRows["3,3"] = mpRow3;
	mpRow4.element = "hot"; mpRow4.distance = 30.0; mpRow4.poiKey = "gembonanza"; mpRow4.poiTitle = "A Giant Vein of Gems"; potRows["4,4"] = mpRow4;
	mpRow5.element = "hot"; mpRow5.distance = 100.0; mpRow5.poiKey = "trial"; mpRow5.poiTitle = "A Pile of Hot Gems"; potRows["5,5"] = mpRow5;
	boolean [string] potSkip = {"5,5":true};
	float potDay1 = smmDCLMapGemPotentialFrom(potRows, false, "hot", 2, potSkip);
	float rateDay1 = smmDCLGemYieldRateFrom(emptyLog, "20261221", "Hell ruby", potDay1);
	check(near(potDay1, smmDCLGiantVeinGems() + smmDCLPileGems("1,1", 100.0)) && near(rateDay1, potDay1) && smmDCSSinkFactorFrom(100, rateDay1, 10, 0.01) > 0.9, "day-1 fallback uses map potential");
	SmmDCLPile [int] jmP = {0:pl("1,1","hot",5,false,0,10), 1:pl("2,2","cold",5,false,0,4.5)}; string [int] jmV;
	float [string] jmAsk = {"hot":1000.0, "cold":1000.0}, jmRepl = {"hot":5000.0}; int [string] jmNeed = {"hot":10}, jmPR = {"plA":3};
	int [string, int] jmSegC; float [string, int] jmSegV; float [int] jmNoRV; int [int] jmNoRC;
	SmmDCLRoomCand [int] jmRC = {0:new SmmDCLRoomCand("plA","hot",4000.0,1.0,1000.0,5000.0)};
	float [int] jmRk; int [int] jmCap;
	smmDCLPlanBestCapRoomsFrom(jmP, jmV, jmAsk, jmNeed, jmRepl, jmSegC, jmSegV, jmNoRV, jmNoRC, jmRC, jmPR, 3, 3, 0.0, 2, 3000.0, 0.0, 0.0, jmRk, jmCap);
	check(count(jmRk) == 3 && near(jmRk[0], 50000.0) && near(jmRk[1], 4500.0) && near(jmRk[2], 4000.0), "pile consumes Museum gap ahead of room without double-counting");
	SmmDCLPile [int] revP1 = {0:pl("1,1","hot",5,false,0,4)}; float [string] revAsk = {"hot":1000.0}, revRepl = {"hot":1200.0}; int [string] revNeed = {"hot":4};
	int [string, int] revSegC; float [string, int] revSegV; revSegC["hot", 0] = 20; revSegV["hot", 0] = 5000.0;
	SmmDCLRoomCand [int] revRC = {0:new SmmDCLRoomCand("plA","hot",6000.0,1.0,1000.0,1200.0)};
	float [int] revRk1; int [int] revCap1;
	float revL1 = smmDCLPlanBestCapRoomsFrom(revP1, jmV, revAsk, revNeed, revRepl, revSegC, revSegV, jmNoRV, jmNoRC, revRC, jmPR, 1, 1, 0.0, 1, 3000.0, 0.0, 0.0, revRk1, revCap1);
	check(smmDCSPlanCautiousFrom(revL1) && count(revRk1) == 1 && near(revRk1[0], 6200.0), "unselected room never unlocks sink premium on 1 turn");
	SmmDCLPile [int] revP2 = {0:pl("1,1","hot",5,false,0,4), 1:pl("1,2","hot",5,false,0,4)};
	float [int] revRk2; int [int] revCap2;
	float revL2 = smmDCLPlanBestCapRoomsFrom(revP2, jmV, revAsk, revNeed, revRepl, revSegC, revSegV, jmNoRV, jmNoRC, revRC, jmPR, 3, 3, 0.0, 3, 3000.0, 0.0, 0.0, revRk2, revCap2);
	check(near(revL2, 12400.0) && count(revRk2) == 3 && near(revRk2[0], 12400.0) && near(revRk2[1], 12400.0) && near(revRk2[2], 6000.0), "sink premium reverses preliminary room-vs-pile ranking and strips room Museum premium");
	SmmDCLPile [int] hiRmP = {0:pl("1,1","hot",5,false,0,1)}; float [string] hiRmAsk = {"hot":1000.0}, hiRmRepl = {"hot":5000.0}; int [string] hiRmNeed = {"hot":2}, hiRmPR = {"plA":2};
	SmmDCLRoomCand [int] hiRmRC = {0:new SmmDCLRoomCand("plA","hot",9000.0,1.0,1000.0,5000.0)};
	float [int] hiRmRk3, hiRmRk2, hiRmRkV; int [int] hiRmCap;
	smmDCLPlanBestCapRoomsFrom(hiRmP, jmV, hiRmAsk, hiRmNeed, hiRmRepl, jmSegC, jmSegV, jmNoRV, jmNoRC, hiRmRC, hiRmPR, 3, 3, 0.0, 3, 3000.0, 0.0, 0.0, hiRmRk3, hiRmCap);
	smmDCLPlanBestCapRoomsFrom(hiRmP, jmV, hiRmAsk, hiRmNeed, hiRmRepl, jmSegC, jmSegV, jmNoRV, jmNoRC, hiRmRC, hiRmPR, 2, 2, 0.0, 2, 3000.0, 0.0, 0.0, hiRmRk2, hiRmCap);
	smmDCLPlanBestCapRoomsFrom(hiRmP, jmV, hiRmAsk, hiRmNeed, hiRmRepl, jmSegC, jmSegV, jmNoRV, jmNoRC, hiRmRC, hiRmPR, 3, 3, 0.0, 3, 8000.0, 0.0, 0.0, hiRmRkV, hiRmCap);
	check(count(hiRmRk3) == 3 && near(hiRmRk3[0], 13000.0) && near(hiRmRk3[1], 9000.0) && near(hiRmRk3[2], 5000.0)
		&& count(hiRmRk2) == 2 && near(hiRmRk2[0], 13000.0) && near(hiRmRk2[1], 13000.0)
		&& near(hiRmRkV[0], 13000.0) && near(hiRmRkV[1], 13000.0), "higher-value room only gets residual Museum gap after selected lower-value pile");
	clear(smmDTestProps); clrT(); smmDCLMapLoaded = true; clear(smmDCLMapCache);
	mU("10,10", "hot", 200, 10);
	spP("crimboTurnSplit", "true"); spP("crimboResistBoost", "true"); spP("crimboResistBoostCap", "10000");
	spP("crimboApprovedSinks", "Hell ruby:charred marionette:100:300:resale");
	smmDCLGemValues["hot"] = 1000.0; smmDCLTPItem = to_item(2595); smmDCLTPPrice["hot"] = 2000;
	SmmDCLOutside potOut = new SmmDCLOutside(false, 5000.0, 0.0, 0.0);
	float [int] potRk; int [int] potCapO; float [int] potLamO;
	smmDCLSolvingSplit = true;
	SmmDCSplit potS = smmDCLPlanHorizonNow(2, potOut, 0.0, 0.0, potRk, potCapO, potLamO);
	smmDCLSolvingSplit = false;
	string [int] potDuePos = {0:"10,10"}; float [string] potAdmitV; float [int] potAdmitO, potAdmitP;
	smmDCLJointPotionAdmitNow("hot", potDuePos, false, 0, 5000.0, potAdmitV, potAdmitO, potAdmitP);
	SmmDCLPile [int] sinkPotP = {0:pl("10,10","hot",100,false,0,10)}; float [string] sinkPotAsk = {"hot":500.0};
	int [string, int] sinkPotC; float [string, int] sinkPotV; sinkPotC["hot", 0] = 20; sinkPotV["hot", 0] = 2000.0;
	float [int] spVals, spOutRV; boolean [int] spSel; int [int] spRk, spDup, spOutRC; string [int] spUsedV; SmmDCLRoomCand [int] spNoRC; int [string] spNoPR;
	smmDCLJointValuesRuntimeRoomsFrom(sinkPotP, jmV, sinkPotAsk, noNeed, noRepl, sinkPotC, sinkPotV, jmNoRV, jmNoRC, spNoRC, spNoPR, kSmmDCSPlanCautious, 0, 1, 1, 1, 10000.0, 10000.0, 10000.0, -1, spVals, spSel, spRk, spDup, spUsedV, spOutRV, spOutRC);
	check(potS.k == 1 && count(potRk) == 1 && near(potRk[0], smmDCLPileGems("10,10", 200.0) * 1000.0) && near(potS.objective, smmDCLPileGems("10,10", 200.0) * 1000.0 + 5000.0 - 2000.0)
		&& (potAdmitV contains "10,10") && near(potAdmitV["10,10"], smmDCLPileGems("10,10", 200.0) * 1000.0)
		&& (spVals contains 0) && near(spVals[0], 20000.0) && smmDCSPotionPileEligibleFrom(spVals[0], 10000.0), "sink-aware turn plan and potion admission include sink-valued potion piles");
	SmmDCLPile [int] fracP = {0:pl("1,1","hot",5,false,0,3.6)}; string [int] fracVE = {0:"hot"}; float [string] fracAsk = {"hot":1000.0};
	float [int] fracVals; boolean [int] fracSel; int [int] fracRk, fracDup;
	smmDCLJointValuesFrom(fracP, fracVE, fracAsk, noNeed, noRepl, noSegC, noSegV, kSmmDCSPlanCautious, fracVals, fracSel, fracRk, fracDup);
	check(fracRk[kSmmDCLVeinCode] < fracRk[0] && near(fracVals[kSmmDCLVeinCode], 4000.0) && near(fracVals[0], 3600.0), "4-gem vein beats 3.6-gem pile in lexicographic order");
	check(smmDCSMakeWantFrom(3, 1, 2, 0, 0) == 1 && smmDCSMakeWantFrom(3, 1, 3, 1, 0) == 0 && smmDCSMakeWantFrom(4, 3, 2, 1, 0) == 2 && smmDCSMakeWantFrom(4, 3, 0, 0, 0) == 3, "Museum copies do not consume sales allowance on resume");
smmDCLTPItem=$item[none];clrT();smmDCLMapLoaded=false;smmDCLPileTurnsCache=-1;smmDTestMode=false;
p6Tests();
if (failures==0) print("PASS smmDailyCrimboSplitTest: "+checks+" checks");
else print("FAILED smmDailyCrimboSplitTest: "+failures+" of "+checks);
}
