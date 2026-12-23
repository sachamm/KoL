// #390/#392 PR-B1 tests.
import <smmDailyTasks.ash>
int checks;int failures;
void ck(boolean ok,string w){checks++;if (!ok){failures++;print("FAIL: "+w);}}
boolean nr(float a,float b){return a - b<0.5&&b - a<0.5;}
SmmDCSplit ts(float [int] v,int t,float voa,float ex,float tk){return smmDCSTurnSplitFrom(v,t,voa,ex,tk);}
SmmDCSplit t4(float [int] v,int t,float ex,float tk){return ts(v,t,4500,ex,tk);}
float ev(float [int] v,int t,float voa,float ex,float tk,int s){return smmDCSExtraValueFrom(v,t,voa,ex,tk,s);}
float e4(float [int] v,int t,float ex,float tk,int s){return ev(v,t,4500,ex,tk,s);}
float [int] rk(float [int] p,boolean [int] g,float [int] v,float [int] r,int [int] c,int m,int o){return smmDCSRankedFrom(p,g,v,r,c,m,o);}
SmmDCLRoomCand rc(string p,string e,float b,float gm,float a,float r){return new SmmDCLRoomCand(p,e,b,gm,a,r);}
SmmDCLPile pl(string p,string e,float d,boolean g,float v,float gm){return new SmmDCLPile(p,e,d,g,v,gm);}
SmmDCLMapRow mr(int id,int x,int y,string e,boolean sp,float d){return new SmmDCLMapRow(id,x,y,d,e,"","","trial","Pile of "+e+" Gems",sp,false,false);}
SmmDCLMapRow mr(int id,int x,int y,string e,boolean sp){return mr(id,x,y,e,sp,10);}
void mkU(string p,string e,int y){smmDCLMarkUnknown(p,0,1);smmDCLNoteUnknownSeen(p,e,y);}
void clrT(){clear(smmDCLMapCache);clear(smmDCLGemValues);clear(smmDTestProps);clear(smmDCLTMNeed);clear(smmDCLTRepl);clear(smmDCLTPPrice);}
void gv(string e,float a,int n,float r,int p){smmDCLGemValues[e]=a;smmDCLTMNeed[e]=n;if (r>0) smmDCLTRepl[e]=r;if (p>=0) smmDCLTPPrice[e]=p;}
float hcF(int u,int s){return smmDCSGemHaircutFrom(u,s,0.10,0.30);}
float flF(boolean sp,boolean ok,float o,string r){return smmDCSFloorFrom(sp,ok,o,r,5175,4500);}
SmmDCSplitState ps(string r,string e){return smmDCSParseSplitFrom(r,e);}
string fs(string e,string p,SmmDCSplit s,float x,float x5,int sp){return smmDCSFormatSplit(e,p,s,x,x5,sp);}
void spP(string k,string v){smmDTestProps["smm.daily."+k]=v;}
void spT(string k,string v){smmDTestProps[k]=v;}
void mp(string p,int id,int x,int y,string e,float d){smmDCLMapCache[p]=mr(id,x,y,e,false,d);}
int adC(float [int] c,float [int] o,float [int] p,int m,int b,int f,int l,int u){return smmDCSPotionAdmitCountFrom(c,o,p,m,b,f,l,u);}
int adC(float [int] c,float [int] o,int m,int b,int f,int l,int u){return smmDCSPotionAdmitCountFrom(c,o,m,b,f,l,u);}
int pkR(SmmDCLRoomCand [int] c,int [string] r,int [string] n,int o,float f,float rf,boolean sw){return smmDCLPickRoomFrom(c,r,n,o,f,rf,sw);}
string [int] pOr(string [int] e,float [string] g,int [string] c,int l){return smmDCSPotionOrderFrom(e,g,c,l);}
boolean pElg(float v,float f){return smmDCSPotionPileEligibleFrom(v,f);}
int rmT(int a,int b,int c,int d){return smmDCSRemTurnsFrom(a,b,c,d);}
int rmT(int a,int b,int c){return smmDCSRemTurnsFrom(a,b,c);}
float oDl(float a,float b){return smmDCSObjDeltaFrom(a,b);}
int npN(int a,boolean b){return smmDCSNoProgressNextFrom(a,b);}
void nGS(SmmDCSGemShop [int] m,int id,int d,int b,int a){smmDCSNoteGemShopFrom(m,id,d,b,a);}
int oS(SmmDCSGemShop [int] m,int id){return smmDCSOwnSalesFrom(m,id);}
void nU(SmmDCSUnknownSeen [string] s,string p,string e,string d,int y){smmDCSNoteUnknownFrom(s,p,e,d,y);}
boolean pSF(int r,int c,int m,int b){return smmDCSPotionShouldFinishFrom(r,c,m,b);}
string dSE(int i,int c,float p,int m,int s,int k){return smmDCSDietStoreEntryFrom(i,c,p,m,s,k);}
int gFM(int s,boolean r,boolean h,int p){return smmDCSGemsForMarketFrom(s,r,h,p);}
float oTh(float [int] v,float [int] r,int [int] c,int o){return smmDCSOtherThresholdFrom(v,r,c,o);}
float tFl(boolean a,boolean b,float c,float d,string e){return smmDCSTargetFloorFrom(a,b,c,d,e);}
int lSt(int a,int b,int c){return smmDCSLabyrinthStopFrom(a,b,c);}
string rPt(string e){return smmDCSResistPotion(e);}
string sRR(string e,string s,int h,int c){return smmDCLShortRestoreReasonFrom(e,s,h,c);}
boolean rMP(SmmDCLMapRow [string] r,string p,string e){return smmDCLRowMatchesPile(r,p,e);}
float xtr(int c,boolean p,boolean k,int b,int n){return smmDCSExtrasFrom(c,p,k,b,n);}
int tnF(int a,int s,int p,boolean ok){return smmDCSTurnsFrom(a,s,p,ok);}
float [int] gPV;boolean [int] gPG;float [int] gVV;float [int] gRV;int [int] gRC;float [int] gBI;
void runJM(SmmDCLPile [int] p,string [int] v,float [string] a,int [string] n,float [string] r,SmmDCLRoomCand [int] rcs,int [string] pr,int oc,float oref,boolean sw){clear(gPV);clear(gPG);clear(gVV);clear(gRV);clear(gRC);clear(gBI);smmDCLJointMuseumAllocateFrom(p,v,a,n,r,rcs,pr,true,0.0,oc,gPV,gPG,gVV,gRV,gRC,gBI,oref,sw);}
SmmDCSplit hs(int t,SmmDCLOutside o,float [int] r,boolean [int] w){smmDCLSolvingSplit=true;SmmDCSplit s=smmDCLHorizonSplitNow(t,o,0,0,r,w);smmDCLSolvingSplit=false;return s;}
void main(){
string kE="20261221:1:1";string kH="hot";string kC="cold";string kL="hall";string kP="physical";string kLb="labyrinth";string k1="e:1:1";
float [int] eF;int [int] eI;boolean [int] eB;string [int] eS;float [string] eFS;int [string] eIS;SmmDCLPile [int] eP;SmmDCLRoomCand [int] eRC;
float [int] v4={0:50000,1:6000,2:4000,3:3000};
SmmDCSplit na=t4(v4,4,40000,120000);SmmDCSplit ac=t4(v4,4,40000,smmDCSTicketFrom(false,true,120000));
ck(na.k==4&&na.turns - na.k==0&&nr(na.objective,63000)&&nr(na.outside,3000)&&ac.k==2&&nr(ac.outside,6000)&&nr(ac.objective,105000),"naAc");
ck(smmDCSTicketFrom(true,false,120000)==0&&smmDCSTicketFrom(false,false,120000)==120000&&smmDCSTicketFrom(false,false,0)>100000000.0,"tk");
float [int] v4r={0:3000,1:50000,2:4000,3:6000};float [int] low={0:1000};SmmDCSplit go=t4(low,3,40000,0);
ck(t4(v4r,4,40000,0).k==2&&go.k==0&&nr(go.outside,4500)&&t4(eF,0,40000,120000).k==0&&ts(eF,0,-5,0,0).outside>=0
&&smmDCSGarboValueFrom(0,4500,40000,120000)==0&&nr(smmDCSGarboValueFrom(2,4500,40000,120000),-71000)&&ts(v4,2,0,0,0).k==2&&ts(v4,9,0,0,0).k==4,"edge");
float [int] sp={0:50000,1:3000,2:3000};SmmDCSplit spS=t4(sp,10,40000,120000);
ck(spS.k==3&&nr(spS.objective,56000)&&nr(e4(sp,10,40000,120000,5),0)&&!smmDCSGarboProfitableFrom(7,spS)&&smmDCSGarboProfitableFrom(20,spS),"sp");
ck(!smmDCSNeedsLabyrinthSolveFrom(ps(fs("e",kLb,spS,0,0,0),"e"))&&smmDCSNeedsLabyrinthSolveFrom(ps(fs("e","final",spS,0,0,0),"e"))&&smmDCSNeedsLabyrinthSolveFrom(ps(fs("e","finish",spS,0,0,0),"e")),"ph");
float [int] v3={0:50000,1:20000,2:6000};string [int] three={0:"1,1",1:"2,2",2:"3,3"};
ck(t4(v3,5,0,0).k==3&&count(smmDCSRankVeinsFrom(three,v3,4500,false))==3,"v3");
ck(nr(e4(v3,2,40000,120000,1),6000)&&nr(e4(v4,4,40000,0,1),4500)&&nr(e4(v4,4,40000,0,5),4500)&&nr(e4(v3,0,0,0,5),17000)&&ev(v3,2,0,0,0,0)>=0,"X");
ck(tnF(120,30,10,true)==80&&tnF(20,30,10,true)==0&&tnF(120,30,10,false)==0,"T");
ck(xtr(40000,true,true,0,0)==40000&&xtr(40000,true,true,0,25)==0&&xtr(40000,false,false,0,0)==0&&xtr(40000,true,false,0,99)==40000,"ex");
ck(smmDTGarboHasNoBarf("nobarf")&&smmDTGarboHasNoBarf("ascend NOBARF")&&!smmDTGarboHasNoBarf("ascend")&&smmDCSOutsideVoaFrom(4500,false)==0&&smmDCSOutsideVoaFrom(4500,true)==4500,"nb");
ck(smmDCSGarboStopFrom(10,5)==15&&tnF(30,10,5,true)==15&&smmDTGarboFinalCommand("garbo",smmDCSGarboStopFrom(10,5),"",true)=="garbo -15 nodiet","gs");
string wb=smmDCSWorkerBaseBeforeBarfFrom("",k1,0);
ck(wb==k1+"|0"&&smmDCSWorkerBaseBeforeBarfFrom(wb,k1,50)==k1+"|0"&&smmDCSWorkerBaseBeforeBarfFrom(wb,"e:2:1",5)=="e:2:1|5","wb");
ck(lSt(100,20,30)==70&&lSt(100,20,80)==20&&lSt(100,20,500)==20,"ls");
ck(smmDCSBudgetLeftFrom(30,5,5)==30&&smmDCSBudgetLeftFrom(30,5,25)==10&&smmDCSBudgetLeftFrom(30,5,50)==0,"bd");
ck(flF(false,true,3000,"")==5175&&flF(true,true,3000,"")==3000&&flF(true,false,0,"")==4500&&flF(true,true,3000,"6000")==6000&&smmDCSFloorOverrideFrom(true,true,3000,"6000",4500)&&flF(true,true,8000,"6000")==8000&&!smmDCSFloorOverrideFrom(true,true,8000,"6000",4500)&&flF(true,true,3000,"abc")==3000,"fl");
ck(nr(tFl(true,false,4500,4500,""),0.01)&&nr(tFl(true,false,4500,4500,"3000"),3000)&&nr(tFl(true,true,6000,4500,""),4500)&&nr(tFl(false,false,5175,5175,""),5175),"tfl");
smmDTestMode=true;clear(smmDTestProps);spP(kSmmDCSwitchTurnSplit,"true");spP("garboArgs","nobarf");
ck(nr(smmDCLTargetFloorNow(),0.01),"nbTfl");
SmmDCLRoom [int] subR={0:new SmmDCLRoom("1,1","The Very Hot Hall",kH)};float [int] subV={0:3500.0};int [string] subC;subC[smmDCLPlaceKey("Hall")]=3;
ck(smmDCLUsefulRoomTurns(subR,subV,subC,eIS,ceil(tFl(true,false,4500,4500,"")))==3,"subRm");
clear(smmDTestProps);smmDTestMode=false;
ck(rmT(2,0,1)==1&&rmT(2,1,3)==0&&rmT(2,0,2,5)==5,"remT");
float [int] zfR={0:6000};SmmDCSplit zfS=t4(zfR,rmT(1,0,0),0,0);SmmDCSplit vpS=t4(v3,rmT(2,0,2,5),40000,120000);
ck(zfS.k==1&&nr(zfS.outside,6000)&&vpS.k==3&&nr(vpS.outside,6000),"zfVp");
ck(smmDCSMapDownSkipGarboFrom(true,10,4500,40000,120000)&&!smmDCSMapDownSkipGarboFrom(true,20,4500,40000,120000)&&!smmDCSMapDownSkipGarboFrom(false,10,4500,40000,120000),"mdS");
SmmDCSplit zb0=t4(v3,0,40000,120000);SmmDCSplit zb5=t4(v3,rmT(0,0,0,5),40000,120000);
ck(zb0.k==0&&nr(smmDCLVaporNext5From(true,true,e4(v3,0,40000,120000,5),0),76000)&&zb5.k==3&&count(smmDCSRankVeinsFrom(three,v3,zb5.outside,false))==3,"zbV");
string raw=fs(kE,kLb,t4(v4,4,40000,0),4500,4500,7);SmmDCSplitState st=ps(raw,kE);
ck(st.ok&&st.phase==kLb&&st.turns==4&&st.k==2&&nr(st.outside,6000)&&nr(st.x5,4500)&&st.spentAtSolve==7&&!ps(raw,"20261222:1:1").ok,"rt");
float [int] frac={0:9000.4,1:6000.8};SmmDCSplit frS=t4(frac,2,0,0);SmmDCSplitState frSt=ps(fs(kE,kLb,frS,0,0,0),kE);float frFl=flF(true,frSt.ok,frSt.outside,"");
ck(frS.k==2&&frSt.ok&&6000.8>=frFl&&ceil(frFl)<=6000.8,"frac");
ck(!ps(kE+"|labyrinth|4|9|1|1|1|1|1|1|1",kE).ok&&!ps("garbage",kE).ok&&!ps("",kE).ok,"bad");
ck(hcF(0,10)==0&&hcF(10,10)==0&&nr(hcF(20,10)*100,10)&&nr(hcF(100,10)*100,30)&&nr(hcF(5,0)*100,30),"hc");
SmmDCSGemShop [int] shM=smmDCSParseGemShopFrom("");
nGS(shM,7,100,0,10);ck(oS(shM,7)==0&&shM[7].sales==-1,"sh1");
nGS(shM,7,100,10,12);ck(shM[7].shopAfter==12&&shM[7].sales==-1,"sh2");
nGS(shM,7,101,5,15);ck(oS(shM,7)==7,"sh3");
nGS(shM,7,103,9,9);ck(oS(shM,7)==3,"sh4");
nGS(shM,8,103,0,0);nGS(shM,8,104,0,0);ck(shM[8].sales==-1,"sh5");
nGS(shM,9,95,0,12);nGS(shM,9,0,4,10);ck(oS(shM,9)==8,"shW");
SmmDCSGemShop [int] shB=smmDCSParseGemShopFrom(smmDCSFormatGemShop(shM)+";junk;1:2:x:4");
ck(count(shB)==3&&shB[7].sales==3&&shB[7].day==103&&shB[8].sales==-1&&shB[9].sales==8&&nr(hcF(40,oS(shB,99))*100,30),"shRT");
ck(nr(smmDCSGemAskFrom(2500,2221,2400,0),2221)&&nr(smmDCSGemAskFrom(0,2221,0,0.10),1998.9)&&smmDCSGemAskFrom(0,0,0,0)==0,"ask");
ck(smmDCSGemShadowPriceFrom(1500,41,2221)==2221&&smmDCSGemShadowPriceFrom(1500,0,2221)==1500,"shP");
ck(nr(smmDCSGemBatchValueFrom(700,41,2221,1500),41*2221+659*1500.0)&&nr(smmDCSGemBatchValueFrom(4,0,2221,1500),6000)&&nr(smmDCSGemBatchValueFrom(4,10,1000,1500),6000),"bGV");
string [int] vEl={0:"sleaze",1:kP,2:kP,3:"",4:"stench"};float [string] ask={"sleaze":375,kP:2221,"stench":1300};
int [string] nd={kP:6};float [string] rpl={kP:2500};float [int] vv=smmDCSVeinValuesFrom(vEl,ask,nd,rpl);
ck(nr(vv[0],1500)&&nr(vv[1],10000)&&nr(vv[2],9442)&&vv[3]<0,"vv");
string [int] vp={0:"a",1:"b",2:"c",3:"manual",4:"e"};string [int] rvK=smmDCSRankVeinsFrom(vp,vv,4500,true);string [int] rvD=smmDCSRankVeinsFrom(vp,vv,4500,false);
ck(count(rvK)==4&&rvK[0]=="b"&&rvK[1]=="c"&&rvK[2]=="e"&&rvK[3]=="manual"&&count(rvD)==3&&rvD[2]=="e","rv");
float [int] pv={0:900000,1:800000,2:12000};boolean [int] pg={0:true,1:true,2:false};float [int] rv={0:5000};int [int] rcp={0:3};
float [int] rAll=rk(pv,pg,vv,rv,rcp,6,100);
ck(count(rAll)==6&&rAll[0]==900000&&rAll[1]==12000&&count(rk(pv,pg,vv,rv,rcp,100,100))==9,"rk");
float [int] mP={0:8000};boolean [int] mG={0:false};float [int] mV={0:10000,1:9000};
float [int] mx=rk(mP,mG,mV,eF,eI,2,1);SmmDCSplit mxS=t4(mx,2,0,0);
ck(count(mx)==2&&mx[0]==10000&&mx[1]==8000&&mxS.k==2&&nr(mxS.outside,8000)&&count(rk(mP,mG,mV,rv,rcp,10,0))==1,"npc");
float [int] thV={0:9000};float [int] thR={0:50000};int [int] thC={0:3};
ck(nr(oTh(thV,thR,thC,1),50000)&&nr(oTh(thV,thR,thC,4),0)&&oTh(thV,thR,thC,0)>100000000.0,"ot");
thV[1]=60000;ck(nr(oTh(thV,thR,thC,2),50000),"ot2");
float [int] ov={0:20000,1:9000,2:9000,3:9000,4:9000,5:9000,6:-500};float [int] ovAt=smmDCSRankedAtLeastFrom(ov,smmDCSExplicitMinFrom("10000"));
ck(count(ovAt)==1&&nr(e4(ovAt,1,0,0,5),4500)&&count(smmDCSRankedAtLeastFrom(ov,smmDCSExplicitMinFrom("")))==6&&smmDCSExplicitMinFrom("x")==0,"em");
SmmDCLPile [int] pls={0:pl("10,10",kP,100,false,0,11),1:pl("50,50",kP,70,true,0,700),2:pl("20,20",kH,150,false,0,17)};
float [string] pA={kP:1500,kH:400};int [string] pN={kP:41};float [string] pR={kP:2221};
SmmDCLPile [int] sh=smmDCLPilesAtShadowPriceFrom(pls,pA,pN,pR);
ck(sh[0].giant&&nr(sh[0].value,41*2221+659*1500.0)&&nr(sh[1].value,16500)&&nr(sh[2].value,6800),"sh");
ck(nr(smmDCLVaporNext5From(true,true,4500,99999),22500)&&nr(smmDCLVaporNext5From(false,true,4500,99999),99999)&&nr(smmDCLVaporNext5From(true,false,4500,99999),99999),"v5");
ck(rPt("sleaze")=="sinful perfume"&&rPt("stench")=="ultraconcentrated patchouli oil"&&rPt("spooky")=="twice-burned ashes"&&rPt(kH)=="ice cube from Hell"&&rPt(kC)=="charred bunting"&&rPt(kP)==""
&&!smmDCSPotionTestDueFrom(1,1)&&smmDCSPotionTestDueFrom(2,0)&&smmDCSPotionTestDueFrom(1,2)
&&smmDCSPotionVerdictFrom(3,1,40)=="confirmed"&&smmDCSPotionVerdictFrom(3,0,51)=="negative"&&smmDCSPotionVerdictFrom(3,0,50)=="inconclusive"&&smmDCSPotionVerdictFrom(0,0,99)=="inconclusive"
&&smmDCSShortNeedFrom(102)==51&&smmDCSShortNeedFrom(40)==20&&smmDCSShortNeedFrom(0)==1
&&smmDCSPotionAffordableFrom(30000,60000,100000)&&!smmDCSPotionAffordableFrom(50000,60000,100000)&&!smmDCSPotionAffordableFrom(0,0,100000),"potAll");
SmmDCSUnknownSeen [string] uSn;
nU(uSn,"5,6",kH,"2026-12-20",80);nU(uSn,"5,6",kH,"2026-12-20",80);ck(uSn["5,6"].days==1,"u1");
nU(uSn,"5,6",kH,"2026-12-21",82);ck(uSn["5,6"].days==2&&uSn["5,6"].yield==82,"u2");
uSn["5,6"].status="short:41";nU(uSn,"7,8",kC,"2026-12-21",60);
SmmDCSUnknownSeen [string] bk=smmDCSParseUnknownSeenFrom(smmDCSFormatUnknownSeen(uSn));
ck(count(bk)==2&&bk["5,6"].status=="short:41"&&smmDCSSeenShortNeedFrom(bk["5,6"].status)==41&&bk["7,8"].element==kC,"uRT");
nU(uSn,"9,9",kC,"2026-12-19",60);smmDCSPruneUnknownSeenFrom(uSn,"2026-12-21",2);ck(count(uSn)==2&&!(uSn contains "9,9"),"pr1");
SmmDCSUnknownSeen [string] mny={"a":new SmmDCSUnknownSeen(kC,3,"2026-12-10",0,""),"b":new SmmDCSUnknownSeen(kC,2,"2026-12-15",0,"neg"),"c":new SmmDCSUnknownSeen(kC,2,"2026-12-21",0,"")};
smmDCSPruneUnknownSeenFrom(mny,"2026-12-21",2);ck(count(mny)==2&&!(mny contains "a")&&(mny contains "c"),"pr2");
ck(dSE(10001,10,1000,29997,35,12)=="10001:10000:3:12"&&dSE(10001,10,3500,29997,35,0)==""&&dSE(10001,10,1000,29997,9,0)==""&&dSE(10001,10,1000,0,10,-3)=="10001:10000:1:0"&&dSE(10001,10,0,29997,50,0)==""&&dSE(10001,5,1000,29997,35,0)=="","se");
ck(gFM(25,true,true,10)==15&&gFM(8,true,true,10)==0&&gFM(25,true,false,10)==25&&gFM(25,false,true,10)==25,"vr");
float [int] tRk={0:50000,1:9000.4,2:9000};ck(smmDCSTiesFrom(tRk,2,9000.4)==1&&smmDCSTiesFrom(tRk,3,9000)==2,"tf");
SmmDCSplit tieS=t4(tRk,2,0,0);ck(ps(smmDCSFormatSplit("e",kLb,tieS,0,0,0,1),"e").ties==1&&ps(fs("e",kLb,tieS,0,0,0),"e").ties==-1,"t1");
float [int] tV={0:9000,1:9000};float [int] tR={0:50000};int [int] tC={0:1};float tThr=oTh(tV,tR,tC,2);
ck(nr(tThr,9000)&&smmDCSVeinSlotsFrom(tV,tR,tC,2,tThr)==1&&smmDCSVeinSlotsFrom(tV,tR,tC,5,oTh(tV,tR,tC,5))==1000000,"vs");
ck(smmDCSGarboDoneFrom(13,13)&&smmDCSGarboDoneFrom(12,13)&&!smmDCSGarboDoneFrom(14,13),"gd");
SmmDCSUnknownSeen [string] ss;smmDCSNoteShortFrom(ss,"3,4",kH,"20261221",40,30);
ck((ss contains "3,4")&&ss["3,4"].status=="short:30"&&smmDCSSeenShortNeedFrom(ss["3,4"].status)==30,"ns1");
smmDCSNoteShortFrom(ss,"3,4",kH,"20261221",40,0);ck(!(ss contains "3,4"),"ns0");
ck(smmDCSTiesUsedFrom("e|labyrinth|7|2","e|labyrinth|7")==2&&smmDCSTiesUsedFrom("e|final|9|2","e|labyrinth|7")==0&&smmDCSTiesUsedFrom("","e|labyrinth|7")==0,"tu");
int [int] pr1=smmDCSPotionProgressFrom("started:2:1:47");int [int] pr0=smmDCSPotionProgressFrom("started");
ck(pr1[0]==2&&pr1[1]==1&&pr1[2]==47&&pr0[0]==0&&pr0[1]==0&&pr0[2]==0,"pp");
float qh=smmDCSGemHaircutFrom(10,6,0.10,0.30);float [string] hc={kH:0.3,kC:0.0,"sleaze":0.125,"spooky":qh};
string hcRaw=smmDCSFormatHaircutsFrom(k1+"|labyrinth|4",hc);float [string] hcB=smmDCSParseHaircutsFrom(hcRaw,k1+"|labyrinth|4");
ck(count(hcB)==4&&hcB[kH]==0.3&&hcB[kC]==0.0&&hcB["sleaze"]==0.125&&hcB["spooky"]==qh&&smmDCSGemAskFrom(1500,1500,1500,qh)==smmDCSGemAskFrom(1500,1500,1500,hcB["spooky"])&&count(smmDCSParseHaircutsFrom(hcRaw,k1+"|final|9"))==0,"hcRT");
float [int] pC={0:10000,1:9500};float [int] pO={0:50000};float [int] pT={0:9000,1:9000};
ck(adC(pC,pO,3,1,9000,1,0)==0&&adC(pC,pO,3,2,9000,1,0)==1&&adC(pT,eF,3,5,9000,1,1)==0&&adC(pT,eF,3,5,9000,1,0)==1,"ad");
ck(pSF(1,1,2,0)&&pSF(1,0,0,0)&&!pSF(1,0,2,0)&&!pSF(0,0,2,0),"sf");
SmmDCSUnknownSeen [string] bS;smmDCSNoteShortFrom(bS,"4,5",kH,"20261221",80,50,40,45);string bSt=bS["4,5"].status;
ck(smmDCSSeenShortNeedFrom(bSt)==50&&smmDCSSeenShortHasBaseFrom(bSt)&&smmDCSSeenShortHaveFrom(bSt)==40&&smmDCSSeenShortCapFrom(bSt)==45,"sb");
ck(sRR(kH,bSt,51,45)==""&&sRR(kH,bSt,40,55)==""&&sRR(kH,bSt,40,45)=="res;hot;50;40;45"&&sRR(kH,"short:50",51,51)=="","sr");
SmmDCLMapRow [string] lcR={"1,1":mr(1,1,1,kH,false),"1,2":mr(2,1,2,kC,false),"1,3":mr(3,1,3,kH,true)};
ck(rMP(lcR,"1,1",kH)&&!rMP(lcR,"1,2",kH)&&!rMP(lcR,"1,3",kH)&&!rMP(lcR,"9,9",kH),"rmp");
string trR=smmDCSPotionTriedAddFrom(smmDCSPotionTriedAddFrom(smmDCSPotionTriedAddFrom("",k1,kC,"3,4",51,"unknown"),k1,kC,"5,6",51,"collected"),k1,kH,"7,8",40,"resistance_short");
SmmDCSPotionTry [string] ptM=smmDCSPotionTriedFrom(trR,k1,kC);int [int] trP=smmDCSPotionProgressFromTried(ptM);
ck(count(ptM)==2&&ptM["3,4"].have==51&&ptM["3,4"].outcome=="unknown"&&ptM["5,6"].outcome=="collected"&&trP[0]==2&&trP[1]==1&&trP[2]==51,"pt");
string [int] zpV={0:kH};float [string] zpA={kH:0.0};float [int] zpVals=smmDCSVeinValuesFrom(zpV,zpA,eIS,eFS);
ck(zpVals[0]<0&&count(rk(eF,eB,zpVals,eF,eI,5,5))==0&&t4(rk(eF,eB,zpVals,eF,eI,5,5),4,40000,120000).k==0,"unpV");
int [string] nH4={kH:4};int [string] h5={kL:5};SmmDCLRoomCand [int] rC1={0:rc(kL,kC,6000,1,500,500),1:rc(kL,kH,5000,1,1000,3000)};
runJM(eP,eS,eFS,nH4,eFS,rC1,h5,-1,0,true);
ck(count(gRV)==2&&nr(gRV[0],7000)&&gRC[0]==4&&nr(gRV[1],6000)&&gRC[1]==1,"jm1");
SmmDCLRoomCand [int] rC2={0:rc(kL,kH,4000,0.49,1000,5000)};int [string] h10={kL:10};int [string] nH3={kH:3};
runJM(eP,eS,eFS,nH3,eFS,rC2,h10,-1,0,true);
ck(count(gRV)==3&&gRC[0]==6&&nr(gRV[0],5960)&&gRC[1]==1&&nr(gRV[1],4000+(3 - 6*0.49)*4000)&&gRC[2]==3&&nr(gRV[2],4000),"jm2");
string [int] jV={0:kH};float [string] jA={kH:700};float [string] jR={kH:1000};int [string] h1={kL:1};
SmmDCLRoomCand [int] jRm={0:rc(kL,kH,4500,0.49,700,1000)};
runJM(eP,jV,jA,nH4,jR,jRm,h1,-1,0,true);
ck(count(gRV)==1&&nr(gRV[0],4647)&&count(gVV)==1&&nr(gVV[0],2800+3.51*300)&&ts(rk(gPV,gPG,gVV,gRV,gRC,2,2),1,4600,0,0).k==1,"jm3");
SmmDCLPile [int] ocP={0:pl("3,3",kH,5,false,0,4)};runJM(ocP,jV,jA,nH4,jR,jRm,h1,0,0,true);
ck(count(gPV)==1&&nr(gPV[0],4000)&&count(gRV)==0&&gVV[0]<0&&ts(rk(gPV,gPG,gVV,gRV,gRC,2,0),1,3900,0,0).k==1,"jm4");
float [string] rtR={kH:1150};SmmDCLRoomCand [int] rtRm={0:rc(kL,kH,4500,0.49,700,1150)};
runJM(eP,jV,jA,nH4,rtR,rtRm,h1,1,0,true);ck(count(gRV)==1&&nr(gRV[0],4720.5)&&gVV[0]<0,"jm5");
float [string] sA={kH:1000};int [string] sN={kH:1};float [string] sR={kH:2000};
SmmDCLRoomCand [int] sRm={0:rc(kL,kH,4600,0.49,1000,2000),1:rc(kL,kC,4950,0,0,0)};
runJM(eP,jV,sA,sN,sR,sRm,h1,2,4700,true);float sV0=gVV[0];int sRCn=count(gRV);float sR0=gRV[0];float [int] sSw=rk(gPV,gPG,gVV,gRV,gRC,6,2);
runJM(eP,jV,sA,sN,sR,sRm,h1,2,4700,false);float [int] sNo=rk(gPV,gPG,gVV,gRV,gRC,6,2);
SmmDCSplit sp2=smmDCSBestSplitPairFrom(sNo,sSw,2,4700,0,0);SmmDCSplit sp1=smmDCSBestSplitPairFrom(sNo,sSw,1,4700,350,0);
ck(nr(sV0,5000)&&sRCn==1&&nr(sR0,4950)&&sp2.k==2&&nr(sp2.objective,9950)&&sp1.k==1&&nr(sp1.objective,5090),"jm6");
sRm[2]=rc("vault",kC,4990,0,0,0);int [string] hv1={kL:1,"vault":1};
runJM(eP,jV,sA,sN,sR,sRm,hv1,2,4700,true);float [int] s2R=rk(gPV,gPG,gVV,gRV,gRC,6,2);
runJM(eP,jV,sA,sN,sR,sRm,hv1,2,4700,false);SmmDCSplit s2B=smmDCSBestSplitPairFrom(rk(gPV,gPG,gVV,gRV,gRC,6,2),s2R,2,4700,0,0);
ck(s2B.k==2&&nr(s2B.objective,10080)&&nr(gRV[0],5090)&&nr(gRV[1],4990),"jm7");
SmmDCLRoomCand [int] msR={0:rc(kL,kH,4600,0.49,1000,2000),1:rc(kL,kC,4950,0,0,0),2:rc("vault",kH,4500,0.49,1000,2000)};
int [string] msRem={kL:2,"vault":1};runJM(eP,eS,sA,sN,sR,msR,msRem,3,4700,true);
SmmDCSplit msS=ts(rk(gPV,gPG,gVV,gRV,gRC,3,3),3,4700,0,0);
int [string] msR2={kL:2,"vault":0};int [string] msR1={kL:1,"vault":0};
ck(msS.k==3&&nr(msS.objective,15030)&&pkR(msR,msRem,sN,3,4700,4700,true)==2&&pkR(msR,msR2,sN,2,4700,4700,true)==0&&pkR(msR,msR1,eIS,1,4700,4700,true)==1&&pkR(msR,msR2,eIS,2,4700,4700,true)==1&&pkR(msR,msRem,sN,3,4700,4700,false)==0&&pkR(msR,msRem,sN,1,4700,4700,true)==0,"jmMS");
SmmDCLPile [int] unpP={0:pl("7,7",kH,5,false,0,10)};runJM(unpP,eS,zpA,eIS,eFS,eRC,eIS,-1,0,true);
ck(smmDCLPilesAtShadowPriceFrom(unpP,zpA,eIS,eFS)[0].value<0&&count(gPV)==0&&t4(smmDCSRankedAtLeastFrom(rk(gPV,gPG,gVV,gRV,gRC,5,5),0),1,40000,120000).k==0,"unpP");
float [int] pt3={0:9000,1:8000,2:7000};
ck(adC(pt3,eF,3,1,5000,-1,0)==1&&!pSF(1,0,2,0)&&pSF(1,1,2,0),"pt1");
SmmDCLPile [int] jpIn={0:pl("1,1",kH,5,false,0,4),1:pl("2,2",kC,5,false,0,9)};float [string] jpA={kH:700,kC:500};
SmmDCLPile [int] jpOut=smmDCLJointPilesFrom(jpIn,eS,jpA,nH4,rtR,rtRm,h1,true,1,true);
ck(count(jpOut)==2&&jpOut[0].pos=="2,2"&&nr(jpOut[0].value,4500)&&jpOut[1].pos=="1,1"&&nr(jpOut[1].value,4379.5),"jp");
SmmDCLPile [int] jpPot={0:pl("p,1",kH,5,false,0,20),1:pl("o,1",kH,5,false,0,15)};int [string] nH10={kH:10};
SmmDCLPile [int] jpPO=smmDCLJointPilesFrom(jpPot,eS,sA,nH10,sR,eRC,eIS,true,-1,true);
ck(count(jpPO)==2&&jpPO[0].pos=="p,1"&&nr(jpPO[0].value,30000)&&jpPO[1].pos=="o,1"&&nr(jpPO[1].value,15000),"jpPot");
float [int] pf0={0:20000,1:6000};float [int] pf1={0:6000};
ck(nr(t4(pf0,1,0,0).outside,20000)&&t4(pf1,rmT(1,0,0),0,0).k==1&&nr(t4(pf1,rmT(1,0,0),0,0).outside,6000),"pfo");
float [int] mpP={0:20000};float [int] mpV={0:5000,1:5000,2:5000,3:5000,4:5000};float [int] mpRk=rk(mpP,mG,mpV,eF,eI,5,5);
SmmDCSplit mpS=t4(mpRk,rmT(0,0,0,5),0,0);
ck(mpS.k==5&&nr(mpS.objective,40000)&&nr(mpS.outside,5000)&&nr(mpRk[0],20000),"mixVap");
ck(!pElg(0,5175)&&!pElg(4000,5175)&&pElg(5175,5175),"plf");
string [int] pEl={0:kH,1:kC};float [string] pGn={kH:15000,kC:80000};int [string] pCs={kH:60000,kC:60000};
string [int] pO1=pOr(pEl,pGn,pCs,100000);string [int] pO2=pOr(pEl,pGn,pCs,120000);
ck(count(pO1)==1&&pO1[0]==kC&&count(pO2)==2&&pO2[0]==kC&&pO2[1]==kH,"potCap");
float [int] pg2={0:20,1:20};float hGn=smmDCSPotionElemGainFrom(pg2,3,true,500,10,2000,0);float [string] pGn2={kH:hGn,kC:40000};
ck(nr(hGn,35000)&&pOr(pEl,pGn2,pCs,100000)[0]==kC,"pnd");
float [int] vpP={0:6000,1:6000,2:6000,3:6000,4:6000};SmmDCSplit vpE=t4(vpP,rmT(1,0,1,5),0,0);
float [int] rmD={0:5150,1:5150};SmmDCSplit rmR=t4(rmD,rmT(3,0,1),0,0);
float [int] rvW={0:5500,1:5000};SmmDCSplit rvS=t4(rvW,rmT(2,0,1),0,0);
ck(vpE.k==5&&nr(vpE.outside,6000)&&rmR.k==2&&nr(rmR.outside,5150)&&rvS.k==1&&nr(rvS.outside,5500),"vrv");
SmmDCLPile [int] potRmP={0:pl("5,6",kH,5,false,0,4)};SmmDCLRoomCand [int] potRmC={0:rc(kL,kH,7000,2,1000,3000)};
int [string] nH2={kH:2};float [string] r3k={kH:3000};runJM(potRmP,eS,sA,nH2,r3k,potRmC,h1,2,4500,true);
ck(nr(gRV[0],11000)&&nr(gBI[0],4000)&&!pElg(gBI[0],5000),"pjr");
float [int] ffP={0:4000,1:4000,2:4000,3:4000,4:4000};float ffPost=e4(ffP,0,0,0,5);ffP[5]=11000;
ck(smmDCSRefreshNeededFrom(0,0,0,true)&&!smmDCSRefreshNeededFrom(0,0,0,false)&&ffPost<e4(ffP,0,0,0,5),"ffX5");
SmmDCLPile [int] pr2={0:pl("5,7",kH,5,false,0,6)};float [string] prA={kH:500};float [string] prR={kH:2000};
runJM(pr2,eS,prA,nH4,prR,eRC,eIS,2,4500,true);float p2V=gBI[0];
pr2[1]=pl("5,6",kH,5,false,0,10);runJM(pr2,eS,prA,nH4,prR,eRC,eIS,2,4500,true);
ck(nr(p2V,9000)&&pElg(p2V,6000)&&nr(gBI[0],3000)&&!pElg(gBI[0],6000),"pRev2");
int np=0;for (int fi=0;fi<45;fi++) np=npN(np,true);
int npB=np;for (int fi=0;fi<10;fi++) npB=npN(npB,false);ck(np==0&&npB==10,"np45");
float [int] eqP={0:9000};float [int] hiP={0:9500};
ck(adC(eqP,eF,eqP,3,1,9000,1,0)==1&&adC(eqP,eF,eqP,3,2,9000,1,1)==0&&adC(eqP,eF,hiP,3,1,5000,-1,0)==0&&adC(eqP,eqP,eF,3,1,5000,-1,0)==0,"pTie");
string [int] fvP={0:"1,1",1:"2,2"};boolean [string] fvEx={"1,1":true};string [int] fvR=smmDCSFilterExcludedFrom(fvP,fvEx);float [int] fvV={0:9000};
ck(count(fvR)==1&&fvR[0]=="2,2"&&count(smmDCSRankVeinsFrom(fvR,fvV,9000,false))==1&&smmDCSRankVeinsFrom(fvR,fvV,9000,false)[0]=="2,2","vFail");
string [int] vdE={0:kH,1:kH};int [string] vd5={kH:5};float [int] vd0=smmDCSVeinValuesFrom(vdE,sA,vd5,sR);
float [int] vdHi=smmDCSVeinValuesFrom(jV,sA,eIS,sR);float [int] vdLo=smmDCSVeinValuesFrom(jV,sA,nH2,sR);
ck(nr(vd0[0],8000)&&nr(vd0[1],5000)&&t4(vdHi,1,0,0).k==0&&ts(vdLo,1,5500,0,0).k==1,"vDefR");
ck(smmDCSRefreshNeededFrom(14,0,14,false)&&lSt(19,5,6)==13&&lSt(19,5,20)==5,"bndExp");
float [int] mH3={0:4000,1:4000,2:4000};float [int] mC1={0:10000};float bTk=t4(eF,100,40000,120000).objective;
float [string] mG1={kH:oDl(bTk,t4(mH3,100,40000,120000).objective),kC:oDl(bTk,t4(mC1,100,40000,120000).objective)};
string [int] mO1=pOr(pEl,mG1,pCs,60000);
SmmDCLPile [int] oHP={0:pl("1,1",kH,5,false,0,10)};float [string] oHA={kH:400,kC:1000};float [string] oHR={kH:2000};
runJM(oHP,eS,oHA,nH10,oHR,eRC,eIS,2,0,true);float bJ=ts(rk(gPV,gPG,gVV,gRV,gRC,2,2),2,0,0,0).objective;
oHP[1]=pl("2,2",kH,5,false,0,20);runJM(oHP,eS,oHA,nH10,oHR,eRC,eIS,2,0,true);float hJ=ts(rk(gPV,gPG,gVV,gRV,gRC,2,2),2,0,0,0).objective;
oHP[1]=pl("3,3",kC,5,false,0,19);runJM(oHP,eS,oHA,nH10,oHR,eRC,eIS,2,0,true);float cJ=ts(rk(gPV,gPG,gVV,gRV,gRC,2,2),2,0,0,0).objective;
float [string] mG2={kH:oDl(bJ,hJ),kC:oDl(bJ,cJ)};string [int] mO2=pOr(pEl,mG2,pCs,60000);
ck(count(mO1)==1&&mO1[0]==kC&&nr(mG1[kH],0)&&nr(mG1[kC],5500)&&count(mO2)==1&&mO2[0]==kC&&nr(mG2[kH],8000)&&nr(mG2[kC],19000),"potObj");
int p7=0;for(int fi=0;fi<7;fi++) p7=npN(p7,true);
float [int] el2={0:10000,1:10000};float [int] ph2={0:6000,1:6000};
ck(p7==0&&nr(t4(el2,2,0,0).outside,10000)&&t4(ph2,2,0,0).k==2&&nr(t4(ph2,2,0,0).outside,6000),"p7NoH");
float [int] hP3={0:10000,1:10000,2:10000};SmmDCSplit hS1=t4(mC1,1,0,0);SmmDCSplit hS6=t4(hP3,6,0,0);
ck(nr(hS1.outside,10000)&&nr(oDl(t4(eF,1,0,0).objective,hS1.objective),5500)&&adC(mC1,eF,eF,3,1,10000,1,0)==1&&nr(smmDCSHorizonExtraFrom(hS1.objective,hS6.objective,5),6700),"potHor");
float [int] uT={0:5000,1:20000,2:5000};
ck(smmDCSTiesFrom(uT,2,5000)==1&&count(smmDCSPotionTriedFrom(trR,"e:2:1",kC))==0&&count(smmDCSPotionTriedFrom(smmDCSPotionTriedAddFrom(trR,"e:2:1",kC,"1,1",51,"x"),"e:2:1",kC))==1,"ut");
SmmDCSUnknownSeen [string] reS;nU(reS,"9,9",kC,"20261220",40);reS["9,9"].status="neg";nU(reS,"9,9",kH,"20261221",40);
ck(reS["9,9"].element==kH&&reS["9,9"].days==1&&reS["9,9"].status=="","reS");
ck(smmDCSwitchOnFrom("true")&&!smmDCSwitchOnFrom("")&&!smmDCSwitchOnFrom("True")&&!smmDCSwitchOnFrom("false"),"sw");
smmDTestMode=true;clear(smmDTestProps);
ck(!smmDCLSplitOn()&&!smmDCLSwitch(kSmmDCSwitchDietGems)&&!smmDCLSwitch(kSmmDCSwitchResistBoost)&&!smmDCLSwitch(kSmmDCSwitchStorePricing)&&!smmDCLSwitch(kSmmDCSwitchArbitrage)&&!smmDCHoldVaporRubies(),"sw0");
spP("crimboStopValue","");ck(smmDCLFloorNow()==max(5175,smmDCEffectiveTurnValue()),"flSw0");
spP(kSmmDCSwitchTurnSplit,"true");spT(kSmmDCLSplitKey,fs(smmDEpoch(),kLb,t4(v4,4,40000,0),4500,4500,0));
ck(smmDCLSplitOn()&&smmDCLSplitStateNow().ok&&nr(smmDCLFloorNow(),6000)&&nr(smmDCLDietFloorNow(),smmDCEffectiveTurnValue().to_float()),"flLive");
spP(kSmmDCSwitchStorePricing,"true");spP("crimboVapor","true");ck(smmDCHoldVaporRubies(),"vr1");
spP(kSmmDCSwitchTurnSplit,"false");spP(kSmmDCSwitchResistBoost,"true");smmDCLMapLoaded=true;clear(smmDCLMapCache);
mp("5,6",1,5,6,kH,10);smmDCLGemValues[kH]=5000.0;smmDCLTPItem=to_item(2595);mkU("5,6",kH,10);smmDCLPileTurnsCache=-1;
SmmDCLPile [int] potB=smmDCLExecutablePiles();SmmDCLPile [int] potW=smmDCLWithPotionDuePilesNow(potB,true);
ck(count(potB)==0&&count(potW)==1&&potW[0].pos=="5,6"&&smmDCLMapTargetCount()>=1,"potRet");
spP(kSmmDCSwitchTurnSplit,"true");smmDCLMapCache["5,6"].spent=true;mp("5,7",2,5,7,kH,10);mp("6,6",3,6,6,kC,10);
smmDCLGemValues[kC]=5000.0;mkU("5,7",kH,10);mkU("6,6",kC,10);
float [string] jvB;float [int] joV;float [int] jpV;string [int] jdP={0:"5,6",1:"5,7"};smmDCLJointPotionAdmitNow(kH,jdP,true,0,100.0,jvB,joV,jpV);
ck(!(jvB contains "5,6")&&(jvB contains "5,7")&&jvB["5,7"]>0&&count(jpV)==1&&count(joV)==0&&!smmDCLCanRetryOtherVaporNow(smmDEpoch()),"pAdL");
SmmDCLPile [int] rU;float [int] s1V={0:jvB["5,7"]};spT(kSmmDCLSplitKey,smmDCSFormatSplit(smmDEpoch(),kLb,t4(s1V,1,0,0),0,0,0,1));
string [int] rOrd=smmDCLRankedPotionElemsLiveNow(rU,1,eP);
ck(count(rOrd)>=1&&rOrd[0]==kH&&adC(s1V,joV,jpV,3,1,smmDCLFloorIntNow(),smmDCLTieLimitNow(),0)==1,"pAdS");
clrT();spP(kSmmDCSwitchTurnSplit,"true");spP(kSmmDCSwitchResistBoost,"true");
spP("crimboFirst","false");spP("crimboResistBoostCap","60000");spP("garboArgs","nobarf");spP("crimboTurns","10");spT(kSmmDCLTurnsKey,"10");spT(kSmmDCLPileSpentKey,"0");
mp("-1,1",4,-1,1,kH,87);mp("-2,1",5,-2,1,kH,174);mp("-3,1",6,-3,1,kC,165);gv(kH,400,10,2000,50000);gv(kC,1000,0,0,50000);mkU("-2,1",kH,20);mkU("-3,1",kC,19);
float [int] poR;boolean [int] poW;SmmDCLOutside poO=smmDCLOutsideNow();SmmDCSplit poS=hs(2,poO,poR,poW);
spT(kSmmDCLSplitKey,smmDCSFormatSplit(smmDEpoch(),kLb,poS,0,0,10,smmDCSTiesFrom(poR,poS.k,poS.outside)));smmDCLPileTurnsCache=-1;
SmmDCLPile [int] poA;SmmDCLPile [int] poP=smmDCLJointPilesNow(0,2,poA);string [int] poE=smmDCLRankedPotionElemsLiveNow(rU,2,poP);
clear(jvB);clear(joV);clear(jpV);string [int] poC={0:"-3,1"};smmDCLJointPotionAdmitNow(kC,poC,false,0,smmDCLFloorNow(),jvB,joV,jpV);float [int] poCV={0:jvB["-3,1"]};
ck(poS.k==2&&nr(poS.outside,19000)&&smmDCLPileTurnsNow()==2&&smmDCLCapNow()==12&&count(poP)==1&&nr(poP[0].value,20000)&&smmDCLWorthPiles(poA,smmDCLFloorIntNow())==2&&count(poE)==1&&poE[0]==kC&&adC(poCV,joV,jpV,3,smmDCLCapNow() - smmDCLSpent(),smmDCLFloorIntNow(),smmDCLTieLimitNow(),0)==1,"pObjI1");
smmDCLMapCache["-1,1"].spent=true;smmDCLTMNeed[kH]=0;spT(kSmmDCLTurnsKey,"11");spT(kSmmDCLPileSpentKey,"1");
SmmDCSplit poS2=hs(1,poO,poR,poW);
spT(kSmmDCLSplitKey,smmDCSFormatSplit(smmDEpoch(),kLb,poS2,0,0,11,smmDCSTiesFrom(poR,poS2.k,poS2.outside)));smmDCLPileTurnsCache=-1;
SmmDCLPile [int] poP2=smmDCLJointPilesNow(0,1,poA);clear(jvB);clear(joV);clear(jpV);smmDCLJointPotionAdmitNow(kC,poC,false,0,smmDCLFloorNow(),jvB,joV,jpV);poCV[0]=jvB["-3,1"];
ck(poS2.k==1&&nr(poS2.outside,19000)&&smmDCLPileTurnsNow()==1&&count(poP2)==0&&smmDCLWorthPiles(poA,smmDCLFloorIntNow())==1&&count(joV)==0&&adC(poCV,joV,jpV,3,smmDCLCapNow() - smmDCLSpent(),smmDCLFloorIntNow(),smmDCLTieLimitNow(),0)==1,"pObjI2");
clrT();spP(kSmmDCSwitchTurnSplit,"true");spP(kSmmDCSwitchResistBoost,"true");spP("crimboResistBoostCap","60000");
mp("-4,1",7,-4,1,kH,87);mp("-5,1",8,-5,1,kH,87);mp("-6,1",9,-6,1,kC,87);mp("-7,1",10,-7,1,kC,87);gv(kH,300,0,0,0);gv(kC,300,0,0,0);
mkU("-4,1",kH,10);mkU("-5,1",kH,10);mkU("-6,1",kC,10);mkU("-7,1",kC,10);
SmmDCLOutside cbO=new SmmDCLOutside(true,4500,120000,40000);smmDCLSolvingSplit=true;
SmmDCLPile [int] cbD;string [int] cbE=smmDCLRankedPotionElemsNow(false,cbD,20,eP,cbO,0,0,true,true);smmDCLSolvingSplit=false;SmmDCSplit cbS=hs(20,cbO,poR,poW);
ck(count(cbE)==2&&count(cbD)==4&&cbS.k==4&&nr(cbS.outside,3000)&&nr(cbS.objective,12000)&&!smmDCLSplitDayNow(),"potComb");
clrT();spP(kSmmDCSwitchTurnSplit,"true");spP(kSmmDCSwitchResistBoost,"true");spP("crimboResistBoostCap","60000");spP("garboArgs","nobarf");
mp("-8,1",11,-8,1,kC,87);mp("-9,1",12,-9,1,kH,96);gv(kC,1000,0,0,0);gv(kH,1000,0,0,50000);mkU("-8,1",kC,10);mkU("-9,1",kH,11);
smmDCLSolvingSplit=true;SmmDCLPile [int] pnD;string [int] pnE=smmDCLRankedPotionElemsNow(false,pnD,1,eP,poO,0,0,true,true);smmDCLSolvingSplit=false;SmmDCSplit pnS=hs(1,poO,poR,poW);
ck(count(pnE)==1&&pnE[0]==kC&&count(pnD)==1&&pnD[0].pos=="-8,1"&&pnS.k==1&&nr(pnS.outside,10000),"potNet1");
clrT();spP(kSmmDCSwitchTurnSplit,"true");smmDCLMapCache["1,1"]=new SmmDCLMapRow(13,1,1,10,kP,"","The Terrific Cold Hall","","",false,false,false);
string hPk=smmDCLPlaceKey("Hall");gv(kP,3000.0*3.0/0.49,0,0,-1);spT("_smm.daily.crimboRoomCap."+hPk,"1");spT("_smm.daily.crimboFights."+hPk,"0");
SmmDCSplit f0=hs(15,cbO,poR,poW);SmmDCSplit f0p=hs(20,cbO,poR,poW);float x50=smmDCSHorizonExtraFrom(f0.objective,f0p.objective,5);spT(kSmmDCLSplitKey,fs(smmDEpoch(),kLb,f0,0,x50,0));
boolean rfOk=smmDCLRoomRefreshAfterFightFrom(false,false,false,3000,3000,true,true)&&!smmDCLRoomRefreshAfterFightFrom(false,false,false,3000,3000,false,false);
spT("_smm.daily.crimboFights."+hPk,"1");spT(kSmmDCLTurnsKey,"1");int r14=rmT(15,0,1,0);
SmmDCSplit f1=hs(r14,cbO,poR,poW);SmmDCSplit f1p=hs(r14+5,cbO,poR,poW);float x51=smmDCSHorizonExtraFrom(f1.objective,f1p.objective,5);spT(kSmmDCLSplitKey,fs(smmDEpoch(),kLb,f1,0,x51,1));
ck(f0.k==1&&nr(x50*5,7000)&&rfOk&&smmDCSRefreshNeededFrom(r14,0,0,true)&&f1.k==0&&nr(smmDCLVaporNext5Now(99999),5500),"ffX5L");
smmDCLTPItem=$item[none];clrT();smmDCLMapLoaded=false;smmDCLPileTurnsCache=-1;smmDTestMode=false;
if (failures==0) print("PASS smmDailyCrimboSplitTest: "+checks+" checks");
else print("FAILED smmDailyCrimboSplitTest: "+failures+" of "+checks);
}
