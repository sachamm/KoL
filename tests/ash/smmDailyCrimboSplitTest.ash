// #390/#392 PR-B1 tests.
import <smmDailyTasks.ash>
int checks;int failures;
void ck(boolean ok,string w){checks++;if (!ok){failures++;print("FAIL: "+w);}}
boolean nr(float a,float b){return a - b<0.5&&b - a<0.5;}
SmmDCSplit ts(float [int] v,int t,float voa,float ex,float tk){return smmDCSTurnSplitFrom(v,t,voa,ex,tk);}
SmmDCSplit t4(float [int] v,int t,float ex,float tk){return ts(v,t,4500,ex,tk);}
float e4(float [int] v,int t,float ex,float tk,int s){return smmDCSExtraValueFrom(v,t,4500,ex,tk,s);}
float [int] rk(float [int] p,boolean [int] g,float [int] v,float [int] r,int [int] c,int m,int o){return smmDCSRankedFrom(p,g,v,r,c,m,o);}
SmmDCLRoomCand rc(string p,string e,float b,float gm,float a,float r){return new SmmDCLRoomCand(p,e,b,gm,a,r);}
SmmDCLPile pl(string p,string e,float d,boolean g,float v,float gm){return new SmmDCLPile(p,e,d,g,v,gm);}
SmmDCLMapRow mr(int id,int x,int y,string e,boolean sp,float d){return new SmmDCLMapRow(id,x,y,d,e,"","","trial","Pile of "+e+" Gems",sp,false,false);}
void mkU(string p,string e,int y){smmDCLMarkUnknown(p,0,1);smmDCLNoteUnknownSeen(p,e,y);}
void mp(string p,string e,float d){smmDCLMapCache[p]=mr(1,1,1,e,false,d);}
void mU(string p,string e,float d,int y){mp(p,e,d);mkU(p,e,y);}
void clrT(){clear(smmDCLMapCache);clear(smmDCLGemValues);clear(smmDTestProps);clear(smmDCLTMNeed);clear(smmDCLTRepl);clear(smmDCLTPPrice);clear(smmDCLTEff);smmDCLHasTOut=false;}
void gv(string e,float a,int n,float r,int p){smmDCLGemValues[e]=a;smmDCLTMNeed[e]=n;if (r>0) smmDCLTRepl[e]=r;if (p>=0) smmDCLTPPrice[e]=p;}
void gv(string e,float a,int p){gv(e,a,0,0,p);}
float hcF(int u,int s){return smmDCSGemHaircutFrom(u,s,0.10,0.30);}
float flF(boolean sp,boolean ok,float o,string r){return smmDCSFloorFrom(sp,ok,o,r,5175,4500);}
SmmDCSplitState ps(string r,string e){return smmDCSParseSplitFrom(r,e);}
string fs(string e,string p,SmmDCSplit s,float x,float x5,int sp){return smmDCSFormatSplit(e,p,s,x,x5,sp);}
string fs(string e,string p,SmmDCSplit s,float x,float x5,int sp,int ti){return smmDCSFormatSplit(e,p,s,x,x5,sp,ti);}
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
float [int] gPV,gVV,gRV,gBI,gJO,gJP,gHR;boolean [int] gPG,gHW;int [int] gRC;float [string] gJB;
void rJ(SmmDCLPile [int] p,string [int] v,float [string] a,int [string] n,float [string] r,SmmDCLRoomCand [int] c,int [string] pr,int oc,float orf,boolean sw){clear(gPV);clear(gPG);clear(gVV);clear(gRV);clear(gRC);clear(gBI);smmDCLJointMuseumAllocateFrom(p,v,a,n,r,c,pr,true,0.0,oc,gPV,gPG,gVV,gRV,gRC,gBI,orf,sw);}
SmmDCSplit hs(int t,SmmDCLOutside o){smmDCLSolvingSplit=true;SmmDCSplit s=smmDCLHorizonSplitNow(t,o,0,0,gHR,gHW);smmDCLSolvingSplit=false;return s;}
void rPA(string el,string [int] dp,boolean bnd,float fl){clear(gJB);clear(gJO);clear(gJP);smmDCLJointPotionAdmitNow(el,dp,bnd,0,fl,gJB,gJO,gJP);}
float [int] gRk(int m,int o){return rk(gPV,gPG,gVV,gRV,gRC,m,o);}
string [int] rPE(SmmDCLPile [int] d,int t,SmmDCLPile [int] bp,SmmDCLOutside o,float orf){smmDCLSolvingSplit=true;string [int] e=smmDCLRankedPotionElemsNow(false,d,t,bp,o,orf,0,true,true);smmDCLSolvingSplit=false;return e;}
int pR(SmmDCLRoomCand [int] c,int [string] r,int [string] n,int o,boolean s){return smmDCLPickRoomFrom(c,r,n,o,4700,4700,s);}
void main(){
string kE="20261221:1:1",kH="hot",kC="cold",kL="hall",kP="physical",kLb="labyrinth",k1="e:1:1",eN=smmDEpoch(),kD="2026-12-21",k6="60000",kN="nobarf";
int c4=4500,c1=10000,c2=20000,cX=40000,c5=50000,c6=60000,cT=120000,c9=9000,c3=3000,c8=6000,c7=5000,cF=4000,cL=5175,cM=100000;
float [int] eF;int [int] eI;boolean [int] eB;string [int] eS;float [string] eFS;int [string] eIS;SmmDCLPile [int] eP;SmmDCLRoomCand [int] eRC;
float [int] v4={0:c5,1:c8,2:cF,3:c3};
SmmDCSplit na=t4(v4,4,cX,cT),ac=t4(v4,4,cX,smmDCSTicketFrom(false,true,cT));
ck(na.k==4&&na.turns - na.k==0&&nr(na.objective,63000)&&nr(na.outside,c3)&&ac.k==2&&nr(ac.outside,c8)&&nr(ac.objective,105000),"na");
ck(smmDCSTicketFrom(true,false,cT)==0&&smmDCSTicketFrom(false,false,cT)==cT&&smmDCSTicketFrom(false,false,0)>100000000.0,"tk");
float [int] v4r={0:c3,1:c5,2:cF,3:c8},low={0:1000};SmmDCSplit go=t4(low,3,cX,0);
ck(t4(v4r,4,cX,0).k==2&&go.k==0&&nr(go.outside,c4)&&t4(eF,0,cX,cT).k==0&&ts(eF,0,-5,0,0).outside>=0&&smmDCSGarboValueFrom(0,c4,cX,cT)==0&&nr(smmDCSGarboValueFrom(2,c4,cX,cT),-71000)&&ts(v4,2,0,0,0).k==2&&ts(v4,9,0,0,0).k==4,"eg");
float [int] sp={0:c5,1:c3,2:c3};SmmDCSplit spS=t4(sp,10,cX,cT);
ck(spS.k==3&&nr(spS.objective,56000)&&nr(e4(sp,10,cX,cT,5),0)&&!smmDCSGarboProfitableFrom(7,spS)&&smmDCSGarboProfitableFrom(20,spS),"sp");
ck(!smmDCSNeedsLabyrinthSolveFrom(ps(fs("e",kLb,spS,0,0,0),"e"))&&smmDCSNeedsLabyrinthSolveFrom(ps(fs("e","final",spS,0,0,0),"e"))&&smmDCSNeedsLabyrinthSolveFrom(ps(fs("e","finish",spS,0,0,0),"e")),"ph");
float [int] v3={0:c5,1:c2,2:c8};string [int] three={0:"1,1",1:"2,2",2:"3,3"};
ck(t4(v3,5,0,0).k==3&&count(smmDCSRankVeinsFrom(three,v3,c4,false))==3,"v3");
ck(nr(e4(v3,2,cX,cT,1),c8)&&nr(e4(v4,4,cX,0,1),c4)&&nr(e4(v4,4,cX,0,5),c4)&&nr(e4(v3,0,0,0,5),17000)&&smmDCSExtraValueFrom(v3,2,0,0,0,0)>=0,"X");
ck(smmDCSTurnsFrom(120,30,10,true)==80&&smmDCSTurnsFrom(20,30,10,true)==0&&smmDCSTurnsFrom(120,30,10,false)==0,"T");
ck(smmDCSExtrasFrom(cX,true,true,0,0)==cX&&smmDCSExtrasFrom(cX,true,true,0,25)==0&&smmDCSExtrasFrom(cX,false,false,0,0)==0&&smmDCSExtrasFrom(cX,true,false,0,99)==cX,"ex");
ck(smmDTGarboHasNoBarf("nobarf")&&smmDTGarboHasNoBarf("ascend NOBARF")&&!smmDTGarboHasNoBarf("ascend")&&smmDCSOutsideVoaFrom(c4,false)==0&&smmDCSOutsideVoaFrom(c4,true)==c4,"nb");
ck(smmDCSGarboStopFrom(10,5)==15&&smmDCSTurnsFrom(30,10,5,true)==15&&smmDTGarboFinalCommand("garbo",smmDCSGarboStopFrom(10,5),"",true)=="garbo -15 nodiet","gs");
string wb=smmDCSWorkerBaseBeforeBarfFrom("",k1,0);
ck(wb==k1+"|0"&&smmDCSWorkerBaseBeforeBarfFrom(wb,k1,50)==k1+"|0"&&smmDCSWorkerBaseBeforeBarfFrom(wb,"e:2:1",5)=="e:2:1|5","wb");
ck(smmDCSLabyrinthStopFrom(100,20,30)==70&&smmDCSLabyrinthStopFrom(100,20,80)==20&&smmDCSLabyrinthStopFrom(100,20,500)==20,"ls");
ck(smmDCSBudgetLeftFrom(30,5,5)==30&&smmDCSBudgetLeftFrom(30,5,25)==10&&smmDCSBudgetLeftFrom(30,5,50)==0,"bd");
ck(flF(false,true,c3,"")==cL&&flF(true,true,c3,"")==c3&&flF(true,false,0,"")==c4&&flF(true,true,c3,"6000")==c8&&smmDCSFloorOverrideFrom(true,true,c3,"6000",c4)&&flF(true,true,8000,"6000")==8000&&!smmDCSFloorOverrideFrom(true,true,8000,"6000",c4)&&flF(true,true,c3,"abc")==c3,"fl");
ck(nr(smmDCSTargetFloorFrom(true,false,c4,c4,""),0.01)&&nr(smmDCSTargetFloorFrom(true,false,c4,c4,"3000"),c3)&&nr(smmDCSTargetFloorFrom(true,true,c8,c4,""),c4)&&nr(smmDCSTargetFloorFrom(false,false,cL,cL,""),cL),"tf");
smmDTestMode=true;clear(smmDTestProps);spP(kSmmDCSwitchTurnSplit,"true");spP("garboArgs","nobarf");
ck(nr(smmDCLTargetFloorNow(),0.01),"nT");
SmmDCLRoom [int] subR={0:new SmmDCLRoom("1,1","The Very Hot Hall",kH)};float [int] subV={0:3500.0};int [string] subC;subC[smmDCLPlaceKey("Hall")]=3;
ck(smmDCLUsefulRoomTurns(subR,subV,subC,eIS,ceil(smmDCSTargetFloorFrom(true,false,c4,c4,"")))==3,"sR");
clear(smmDTestProps);smmDTestMode=false;
ck(rmT(2,0,1)==1&&rmT(2,1,3)==0&&rmT(2,0,2,5)==5,"rT");
float [int] zfR={0:c8};SmmDCSplit zfS=t4(zfR,rmT(1,0,0),0,0),vpS=t4(v3,rmT(2,0,2,5),cX,cT);
ck(zfS.k==1&&nr(zfS.outside,c8)&&vpS.k==3&&nr(vpS.outside,c8),"zV");
ck(smmDCSMapDownSkipGarboFrom(true,10,c4,cX,cT)&&!smmDCSMapDownSkipGarboFrom(true,20,c4,cX,cT)&&!smmDCSMapDownSkipGarboFrom(false,10,c4,cX,cT),"mS");
SmmDCSplit zb0=t4(v3,0,cX,cT),zb5=t4(v3,rmT(0,0,0,5),cX,cT);
ck(zb0.k==0&&nr(smmDCLVaporNext5From(true,true,e4(v3,0,cX,cT,5),0),76000)&&zb5.k==3&&count(smmDCSRankVeinsFrom(three,v3,zb5.outside,false))==3,"zB");
string raw=fs(kE,kLb,t4(v4,4,cX,0),c4,c4,7);SmmDCSplitState st=ps(raw,kE);
ck(st.ok&&st.phase==kLb&&st.turns==4&&st.k==2&&nr(st.outside,c8)&&nr(st.x5,c4)&&st.spentAtSolve==7&&!ps(raw,"20261222:1:1").ok,"rt");
float [int] frac={0:9000.4,1:6000.8};SmmDCSplit frS=t4(frac,2,0,0);SmmDCSplitState frSt=ps(fs(kE,kLb,frS,0,0,0),kE);float frFl=flF(true,frSt.ok,frSt.outside,"");
ck(frS.k==2&&frSt.ok&&6000.8>=frFl&&ceil(frFl)<=6000.8,"fr");
ck(!ps(kE+"|labyrinth|4|9|1|1|1|1|1|1|1",kE).ok&&!ps("garbage",kE).ok&&!ps("",kE).ok,"bd2");
ck(hcF(0,10)==0&&hcF(10,10)==0&&nr(hcF(20,10)*100,10)&&nr(hcF(100,10)*100,30)&&nr(hcF(5,0)*100,30),"hc");
SmmDCSGemShop [int] shM=smmDCSParseGemShopFrom("");
nGS(shM,7,100,0,10);boolean g1=oS(shM,7)==0&&shM[7].sales==-1;nGS(shM,7,100,10,12);boolean g2=shM[7].shopAfter==12&&shM[7].sales==-1;
nGS(shM,7,101,5,15);boolean g3=oS(shM,7)==7;nGS(shM,7,103,9,9);nGS(shM,8,103,0,0);nGS(shM,8,104,0,0);nGS(shM,9,95,0,12);nGS(shM,9,0,4,10);
SmmDCSGemShop [int] shB=smmDCSParseGemShopFrom(smmDCSFormatGemShop(shM)+";junk;1:2:x:4");
ck(g1&&g2&&g3&&oS(shM,7)==3&&shM[8].sales==-1&&oS(shM,9)==8&&count(shB)==3&&shB[7].sales==3&&shB[7].day==103&&shB[8].sales==-1&&shB[9].sales==8&&nr(hcF(40,oS(shB,99))*100,30),"sR2");
ck(nr(smmDCSGemAskFrom(2500,2221,2400,0),2221)&&nr(smmDCSGemAskFrom(0,2221,0,0.10),1998.9)&&smmDCSGemAskFrom(0,0,0,0)==0,"ak");
ck(smmDCSGemShadowPriceFrom(1500,41,2221)==2221&&smmDCSGemShadowPriceFrom(1500,0,2221)==1500,"sP");
ck(nr(smmDCSGemBatchValueFrom(700,41,2221,1500),41*2221+659*1500.0)&&nr(smmDCSGemBatchValueFrom(4,0,2221,1500),c8)&&nr(smmDCSGemBatchValueFrom(4,10,1000,1500),c8),"bG");
string [int] vEl={0:"sleaze",1:kP,2:kP,3:"",4:"stench"};float [string] ask={"sleaze":375,kP:2221,"stench":1300};
int [string] nd={kP:6};float [string] rpl={kP:2500};float [int] vv=smmDCSVeinValuesFrom(vEl,ask,nd,rpl);
ck(nr(vv[0],1500)&&nr(vv[1],c1)&&nr(vv[2],9442)&&vv[3]<0,"vv");
string [int] vp={0:"a",1:"b",2:"c",3:"manual",4:"e"},rvK=smmDCSRankVeinsFrom(vp,vv,c4,true),rvD=smmDCSRankVeinsFrom(vp,vv,c4,false);
ck(count(rvK)==4&&rvK[0]=="b"&&rvK[1]=="c"&&rvK[2]=="e"&&rvK[3]=="manual"&&count(rvD)==3&&rvD[2]=="e","rv");
float [int] pv={0:900000,1:800000,2:12000},rv={0:c7};boolean [int] pg={0:true,1:true,2:false};int [int] rcp={0:3};
float [int] rAll=rk(pv,pg,vv,rv,rcp,6,100);
ck(count(rAll)==6&&rAll[0]==900000&&rAll[1]==12000&&count(rk(pv,pg,vv,rv,rcp,100,100))==9,"rk");
float [int] mP={0:8000},mV={0:c1,1:c9};boolean [int] mG={0:false};
float [int] mx=rk(mP,mG,mV,eF,eI,2,1);SmmDCSplit mxS=t4(mx,2,0,0);
ck(count(mx)==2&&mx[0]==c1&&mx[1]==8000&&mxS.k==2&&nr(mxS.outside,8000)&&count(rk(mP,mG,mV,rv,rcp,10,0))==1,"np");
float [int] thV={0:c9},thR={0:c5};int [int] thC={0:3};
ck(nr(oTh(thV,thR,thC,1),c5)&&nr(oTh(thV,thR,thC,4),0)&&oTh(thV,thR,thC,0)>100000000.0,"ot");
thV[1]=c6;ck(nr(oTh(thV,thR,thC,2),c5),"o2");
float [int] ov={0:c2,1:c9,2:c9,3:c9,4:c9,5:c9,6:-500},ovAt=smmDCSRankedAtLeastFrom(ov,smmDCSExplicitMinFrom("10000"));
ck(count(ovAt)==1&&nr(e4(ovAt,1,0,0,5),c4)&&count(smmDCSRankedAtLeastFrom(ov,smmDCSExplicitMinFrom("")))==6&&smmDCSExplicitMinFrom("x")==0,"em");
SmmDCLPile [int] pls={0:pl("10,10",kP,100,false,0,11),1:pl("50,50",kP,70,true,0,700),2:pl("20,20",kH,150,false,0,17)};
float [string] pA={kP:1500,kH:400},pR={kP:2221};int [string] pN={kP:41};
SmmDCLPile [int] sh=smmDCLPilesAtShadowPriceFrom(pls,pA,pN,pR);
ck(sh[0].giant&&nr(sh[0].value,41*2221+659*1500.0)&&nr(sh[1].value,16500)&&nr(sh[2].value,6800),"sh");
ck(nr(smmDCLVaporNext5From(true,true,c4,99999),22500)&&nr(smmDCLVaporNext5From(false,true,c4,99999),99999)&&nr(smmDCLVaporNext5From(true,false,c4,99999),99999),"v5");
ck(rPt("sleaze")=="sinful perfume"&&rPt("stench")=="ultraconcentrated patchouli oil"&&rPt("spooky")=="twice-burned ashes"&&rPt(kH)=="ice cube from Hell"&&rPt(kC)=="charred bunting"&&rPt(kP)==""&&!smmDCSPotionTestDueFrom(1,1)&&smmDCSPotionTestDueFrom(2,0)&&smmDCSPotionTestDueFrom(1,2)&&smmDCSPotionVerdictFrom(3,1,40)=="confirmed"&&smmDCSPotionVerdictFrom(3,0,51)=="negative"&&smmDCSPotionVerdictFrom(3,0,50)=="inconclusive"&&smmDCSPotionVerdictFrom(0,0,99)=="inconclusive"&&smmDCSShortNeedFrom(102)==51&&smmDCSShortNeedFrom(40)==20&&smmDCSShortNeedFrom(0)==1&&smmDCSPotionAffordableFrom(30000,c6,cM)&&!smmDCSPotionAffordableFrom(c5,c6,cM)&&!smmDCSPotionAffordableFrom(0,0,cM),"pA");
SmmDCSUnknownSeen [string] uSn;nU(uSn,"5,6",kH,"2026-12-20",80);nU(uSn,"5,6",kH,"2026-12-20",80);boolean u1=uSn["5,6"].days==1;
nU(uSn,"5,6",kH,kD,82);boolean u2=uSn["5,6"].days==2&&uSn["5,6"].yield==82;uSn["5,6"].status="short:41";nU(uSn,"7,8",kC,kD,60);
SmmDCSUnknownSeen [string] bk=smmDCSParseUnknownSeenFrom(smmDCSFormatUnknownSeen(uSn));
nU(uSn,"9,9",kC,"2026-12-19",60);smmDCSPruneUnknownSeenFrom(uSn,kD,2);
SmmDCSUnknownSeen [string] mny={"a":new SmmDCSUnknownSeen(kC,3,"2026-12-10",0,""),"b":new SmmDCSUnknownSeen(kC,2,"2026-12-15",0,"neg"),"c":new SmmDCSUnknownSeen(kC,2,kD,0,"")};
smmDCSPruneUnknownSeenFrom(mny,kD,2);
ck(u1&&u2&&count(bk)==2&&bk["5,6"].status=="short:41"&&smmDCSSeenShortNeedFrom(bk["5,6"].status)==41&&bk["7,8"].element==kC&&count(uSn)==2&&!(uSn contains "9,9")&&count(mny)==2&&!(mny contains "a")&&(mny contains "c"),"uR");
ck(dSE(10001,10,1000,29997,35,12)=="10001:10000:3:12"&&dSE(10001,10,3500,29997,35,0)==""&&dSE(10001,10,1000,29997,9,0)==""&&dSE(10001,10,1000,0,10,-3)=="10001:10000:1:0"&&dSE(10001,10,0,29997,50,0)==""&&dSE(10001,5,1000,29997,35,0)=="","se");
ck(smmDCSGemsForMarketFrom(25,true,true,10)==15&&smmDCSGemsForMarketFrom(8,true,true,10)==0&&smmDCSGemsForMarketFrom(25,true,false,10)==25&&smmDCSGemsForMarketFrom(25,false,true,10)==25,"vr");
float [int] tRk={0:c5,1:9000.4,2:c9};ck(smmDCSTiesFrom(tRk,2,9000.4)==1&&smmDCSTiesFrom(tRk,3,c9)==2,"tF");
SmmDCSplit tieS=t4(tRk,2,0,0);ck(ps(fs("e",kLb,tieS,0,0,0,1),"e").ties==1&&ps(fs("e",kLb,tieS,0,0,0),"e").ties==-1,"t1");
float [int] tV={0:c9,1:c9},tR={0:c5};int [int] tC={0:1};float tThr=oTh(tV,tR,tC,2);
ck(nr(tThr,c9)&&smmDCSVeinSlotsFrom(tV,tR,tC,2,tThr)==1&&smmDCSVeinSlotsFrom(tV,tR,tC,5,oTh(tV,tR,tC,5))==1000000,"vs");
ck(smmDCSGarboDoneFrom(13,13)&&smmDCSGarboDoneFrom(12,13)&&!smmDCSGarboDoneFrom(14,13),"gd");
SmmDCSUnknownSeen [string] ss;smmDCSNoteShortFrom(ss,"3,4",kH,"20261221",40,30);
ck((ss contains "3,4")&&ss["3,4"].status=="short:30"&&smmDCSSeenShortNeedFrom(ss["3,4"].status)==30,"n1");
smmDCSNoteShortFrom(ss,"3,4",kH,"20261221",40,0);ck(!(ss contains "3,4"),"n0");
ck(smmDCSTiesUsedFrom("e|labyrinth|7|2","e|labyrinth|7")==2&&smmDCSTiesUsedFrom("e|final|9|2","e|labyrinth|7")==0&&smmDCSTiesUsedFrom("","e|labyrinth|7")==0,"tu");
int [int] pr1=smmDCSPotionProgressFrom("started:2:1:47"),pr0=smmDCSPotionProgressFrom("started");
ck(pr1[0]==2&&pr1[1]==1&&pr1[2]==47&&pr0[0]==0&&pr0[1]==0&&pr0[2]==0,"pp");
float qh=smmDCSGemHaircutFrom(10,6,0.10,0.30);float [string] hc={kH:0.3,kC:0.0,"sleaze":0.125,"spooky":qh};
string hcRaw=smmDCSFormatHaircutsFrom(k1+"|labyrinth|4",hc);float [string] hcB=smmDCSParseHaircutsFrom(hcRaw,k1+"|labyrinth|4");
ck(count(hcB)==4&&hcB[kH]==0.3&&hcB[kC]==0.0&&hcB["sleaze"]==0.125&&hcB["spooky"]==qh&&smmDCSGemAskFrom(1500,1500,1500,qh)==smmDCSGemAskFrom(1500,1500,1500,hcB["spooky"])&&count(smmDCSParseHaircutsFrom(hcRaw,k1+"|final|9"))==0,"hR");
float [int] pC={0:c1,1:9500},pO={0:c5},pT={0:c9,1:c9};
ck(adC(pC,pO,3,1,c9,1,0)==0&&adC(pC,pO,3,2,c9,1,0)==1&&adC(pT,eF,3,5,c9,1,1)==0&&adC(pT,eF,3,5,c9,1,0)==1,"ad");
ck(pSF(1,1,2,0)&&pSF(1,0,0,0)&&!pSF(1,0,2,0)&&!pSF(0,0,2,0),"sf");
SmmDCSUnknownSeen [string] bS;smmDCSNoteShortFrom(bS,"4,5",kH,"20261221",80,50,40,45);string bSt=bS["4,5"].status;
ck(smmDCSSeenShortNeedFrom(bSt)==50&&smmDCSSeenShortHasBaseFrom(bSt)&&smmDCSSeenShortHaveFrom(bSt)==40&&smmDCSSeenShortCapFrom(bSt)==45,"sb");
ck(sRR(kH,bSt,51,45)==""&&sRR(kH,bSt,40,55)==""&&sRR(kH,bSt,40,45)=="res;hot;50;40;45"&&sRR(kH,"short:50",51,51)=="","sr");
SmmDCLMapRow [string] lcR={"1,1":mr(1,1,1,kH,false,10),"1,2":mr(2,1,2,kC,false,10),"1,3":mr(3,1,3,kH,true,10)};
ck(smmDCLRowMatchesPile(lcR,"1,1",kH)&&!smmDCLRowMatchesPile(lcR,"1,2",kH)&&!smmDCLRowMatchesPile(lcR,"1,3",kH)&&!smmDCLRowMatchesPile(lcR,"9,9",kH),"rm");
string trR=smmDCSPotionTriedAddFrom(smmDCSPotionTriedAddFrom(smmDCSPotionTriedAddFrom("",k1,kC,"3,4",51,"unknown"),k1,kC,"5,6",51,"collected"),k1,kH,"7,8",40,"resistance_short");
SmmDCSPotionTry [string] ptM=smmDCSPotionTriedFrom(trR,k1,kC);int [int] trP=smmDCSPotionProgressFromTried(ptM);
ck(count(ptM)==2&&ptM["3,4"].have==51&&ptM["3,4"].outcome=="unknown"&&ptM["5,6"].outcome=="collected"&&trP[0]==2&&trP[1]==1&&trP[2]==51,"pt");
string [int] zpV={0:kH};float [string] zpA={kH:0.0};float [int] zpVals=smmDCSVeinValuesFrom(zpV,zpA,eIS,eFS);
ck(zpVals[0]<0&&count(rk(eF,eB,zpVals,eF,eI,5,5))==0&&t4(rk(eF,eB,zpVals,eF,eI,5,5),4,cX,cT).k==0,"uV");
int [string] nH4={kH:4},h5={kL:5};SmmDCLRoomCand [int] rC1={0:rc(kL,kC,c8,1,500,500),1:rc(kL,kH,c7,1,1000,c3)};
rJ(eP,eS,eFS,nH4,eFS,rC1,h5,-1,0,true);
ck(count(gRV)==2&&nr(gRV[0],7000)&&gRC[0]==4&&nr(gRV[1],c8)&&gRC[1]==1,"j1");
SmmDCLRoomCand [int] rC2={0:rc(kL,kH,cF,0.49,1000,c7)};int [string] h10={kL:10},nH3={kH:3};
rJ(eP,eS,eFS,nH3,eFS,rC2,h10,-1,0,true);
ck(count(gRV)==3&&gRC[0]==6&&nr(gRV[0],5960)&&gRC[1]==1&&nr(gRV[1],cF+(3 - 6*0.49)*cF)&&gRC[2]==3&&nr(gRV[2],cF),"j2");
string [int] jV={0:kH};float [string] jA={kH:700},jR={kH:1000};int [string] h1={kL:1};
SmmDCLRoomCand [int] jRm={0:rc(kL,kH,c4,0.49,700,1000)};
rJ(eP,jV,jA,nH4,jR,jRm,h1,-1,0,true);
ck(count(gRV)==1&&nr(gRV[0],4647)&&count(gVV)==1&&nr(gVV[0],2800+3.51*300)&&ts(gRk(2,2),1,4600,0,0).k==1,"j3");
SmmDCLPile [int] ocP={0:pl("3,3",kH,5,false,0,4)};rJ(ocP,jV,jA,nH4,jR,jRm,h1,0,0,true);
ck(count(gPV)==1&&nr(gPV[0],cF)&&count(gRV)==0&&gVV[0]<0&&ts(gRk(2,0),1,3900,0,0).k==1,"j4");
float [string] rtR={kH:1150};SmmDCLRoomCand [int] rtRm={0:rc(kL,kH,c4,0.49,700,1150)};
rJ(eP,jV,jA,nH4,rtR,rtRm,h1,1,0,true);ck(count(gRV)==1&&nr(gRV[0],4720.5)&&gVV[0]<0,"j5");
float [string] sA={kH:1000},sR={kH:2000};int [string] sN={kH:1};
SmmDCLRoomCand [int] sRm={0:rc(kL,kH,4600,0.49,1000,2000),1:rc(kL,kC,4950,0,0,0)};
rJ(eP,jV,sA,sN,sR,sRm,h1,2,4700,true);float sV0=gVV[0],sR0=gRV[0];int sRCn=count(gRV);float [int] sSw=gRk(6,2);
rJ(eP,jV,sA,sN,sR,sRm,h1,2,4700,false);float [int] sNo=gRk(6,2);
SmmDCSplit sp2=smmDCSBestSplitPairFrom(sNo,sSw,2,4700,0,0),sp1=smmDCSBestSplitPairFrom(sNo,sSw,1,4700,350,0);
ck(nr(sV0,c7)&&sRCn==1&&nr(sR0,4950)&&sp2.k==2&&nr(sp2.objective,9950)&&sp1.k==1&&nr(sp1.objective,5090),"j6");
sRm[2]=rc("vault",kC,4990,0,0,0);int [string] hv1={kL:1,"vault":1};
rJ(eP,jV,sA,sN,sR,sRm,hv1,2,4700,true);float [int] s2R=gRk(6,2);
rJ(eP,jV,sA,sN,sR,sRm,hv1,2,4700,false);SmmDCSplit s2B=smmDCSBestSplitPairFrom(gRk(6,2),s2R,2,4700,0,0);
ck(s2B.k==2&&nr(s2B.objective,10080)&&nr(gRV[0],5090)&&nr(gRV[1],4990),"j7");
SmmDCLRoomCand [int] msR={0:rc(kL,kH,4600,0.49,1000,2000),1:rc(kL,kC,4950,0,0,0),2:rc("vault",kH,c4,0.49,1000,2000)};
int [string] msRem={kL:2,"vault":1},msR2={kL:2,"vault":0},msR1={kL:1,"vault":0};rJ(eP,eS,sA,sN,sR,msR,msRem,3,4700,true);
SmmDCSplit msS=ts(gRk(3,3),3,4700,0,0);
ck(msS.k==3&&nr(msS.objective,15030)&&pR(msR,msRem,sN,3,true)==2&&pR(msR,msR2,sN,2,true)==0&&pR(msR,msR1,eIS,1,true)==1&&pR(msR,msR2,eIS,2,true)==1&&pR(msR,msRem,sN,3,false)==0&&pR(msR,msRem,sN,1,true)==0,"jM");
SmmDCLPile [int] unpP={0:pl("7,7",kH,5,false,0,10)};rJ(unpP,eS,zpA,eIS,eFS,eRC,eIS,-1,0,true);
ck(smmDCLPilesAtShadowPriceFrom(unpP,zpA,eIS,eFS)[0].value<0&&count(gPV)==0&&t4(smmDCSRankedAtLeastFrom(gRk(5,5),0),1,cX,cT).k==0,"uP");
float [int] pt3={0:c9,1:8000,2:7000};ck(adC(pt3,eF,3,1,c7,-1,0)==1&&!pSF(1,0,2,0)&&pSF(1,1,2,0),"p1b");
SmmDCLPile [int] jpIn={0:pl("1,1",kH,5,false,0,4),1:pl("2,2",kC,5,false,0,9)};float [string] jpA={kH:700,kC:500};
SmmDCLPile [int] jpOut=smmDCLJointPilesFrom(jpIn,eS,jpA,nH4,rtR,rtRm,h1,true,1,true);
ck(count(jpOut)==2&&jpOut[0].pos=="2,2"&&nr(jpOut[0].value,c4)&&jpOut[1].pos=="1,1"&&nr(jpOut[1].value,4379.5),"jp");
SmmDCLPile [int] jpPot={0:pl("p,1",kH,5,false,0,20),1:pl("o,1",kH,5,false,0,15)};int [string] nH10={kH:10};
SmmDCLPile [int] jpPO=smmDCLJointPilesFrom(jpPot,eS,sA,nH10,sR,eRC,eIS,true,-1,true);
ck(count(jpPO)==2&&jpPO[0].pos=="p,1"&&nr(jpPO[0].value,30000)&&jpPO[1].pos=="o,1"&&nr(jpPO[1].value,15000),"jP");
float [int] pf0={0:c2,1:c8},pf1={0:c8};
ck(nr(t4(pf0,1,0,0).outside,c2)&&t4(pf1,rmT(1,0,0),0,0).k==1&&nr(t4(pf1,rmT(1,0,0),0,0).outside,c8),"pf");
float [int] mpP={0:c2},mpV={0:c7,1:c7,2:c7,3:c7,4:c7},mpRk=rk(mpP,mG,mpV,eF,eI,5,5);
SmmDCSplit mpS=t4(mpRk,rmT(0,0,0,5),0,0);
ck(mpS.k==5&&nr(mpS.objective,cX)&&nr(mpS.outside,c7)&&nr(mpRk[0],c2),"mV");
ck(!pElg(0,cL)&&!pElg(cF,cL)&&pElg(cL,cL),"pl");
string [int] pEl={0:kH,1:kC};float [string] pGn={kH:15000,kC:80000};int [string] pCs={kH:c6,kC:c6};
string [int] pO1=smmDCSPotionOrderFrom(pEl,pGn,pCs,cM),pO2=smmDCSPotionOrderFrom(pEl,pGn,pCs,cT);
ck(count(pO1)==1&&pO1[0]==kC&&count(pO2)==2&&pO2[0]==kC&&pO2[1]==kH,"pC");
float [int] pg2={0:20,1:20};float hGn=smmDCSPotionElemGainFrom(pg2,3,true,500,10,2000,0);float [string] pGn2={kH:hGn,kC:cX};
ck(nr(hGn,35000)&&smmDCSPotionOrderFrom(pEl,pGn2,pCs,cM)[0]==kC,"pn");
float [int] vpP={0:c8,1:c8,2:c8,3:c8,4:c8},rmD={0:5150,1:5150},rvW={0:5500,1:c7};
SmmDCSplit vpE=t4(vpP,rmT(1,0,1,5),0,0),rmR=t4(rmD,rmT(3,0,1),0,0),rvS=t4(rvW,rmT(2,0,1),0,0);
ck(vpE.k==5&&nr(vpE.outside,c8)&&rmR.k==2&&nr(rmR.outside,5150)&&rvS.k==1&&nr(rvS.outside,5500),"vr2");
SmmDCLPile [int] potRmP={0:pl("5,6",kH,5,false,0,4)};SmmDCLRoomCand [int] potRmC={0:rc(kL,kH,7000,2,1000,c3)};
int [string] nH2={kH:2};float [string] r3k={kH:c3};rJ(potRmP,eS,sA,nH2,r3k,potRmC,h1,2,c4,true);
ck(nr(gRV[0],11000)&&nr(gBI[0],cF)&&!pElg(gBI[0],c7),"pj");
float [int] ffP={0:cF,1:cF,2:cF,3:cF,4:cF};float ffPost=e4(ffP,0,0,0,5);ffP[5]=11000;
ck(smmDCSRefreshNeededFrom(0,0,0,true)&&!smmDCSRefreshNeededFrom(0,0,0,false)&&ffPost<e4(ffP,0,0,0,5),"fX");
SmmDCLPile [int] pr2={0:pl("5,7",kH,5,false,0,6)};float [string] prA={kH:500},prR={kH:2000};
rJ(pr2,eS,prA,nH4,prR,eRC,eIS,2,c4,true);float p2V=gBI[0];
pr2[1]=pl("5,6",kH,5,false,0,10);rJ(pr2,eS,prA,nH4,prR,eRC,eIS,2,c4,true);
ck(nr(p2V,c9)&&pElg(p2V,c8)&&nr(gBI[0],c3)&&!pElg(gBI[0],c8),"pR");
int np=0;for (int fi=0;fi<45;fi++) np=smmDCSNoProgressNextFrom(np,true);
int npB=np;for (int fi=0;fi<10;fi++) npB=smmDCSNoProgressNextFrom(npB,false);ck(np==0&&npB==10,"n4");
float [int] eqP={0:c9},hiP={0:9500};
ck(adC(eqP,eF,eqP,3,1,c9,1,0)==1&&adC(eqP,eF,eqP,3,2,c9,1,1)==0&&adC(eqP,eF,hiP,3,1,c7,-1,0)==0&&adC(eqP,eqP,eF,3,1,c7,-1,0)==0,"pT");
string [int] fvP={0:"1,1",1:"2,2"};boolean [string] fvEx={"1,1":true};string [int] fvR=smmDCSFilterExcludedFrom(fvP,fvEx);float [int] fvV={0:c9};
ck(count(fvR)==1&&fvR[0]=="2,2"&&count(smmDCSRankVeinsFrom(fvR,fvV,c9,false))==1&&smmDCSRankVeinsFrom(fvR,fvV,c9,false)[0]=="2,2","vF");
string [int] vdE={0:kH,1:kH};int [string] vd5={kH:5};float [int] vd0=smmDCSVeinValuesFrom(vdE,sA,vd5,sR),vdHi=smmDCSVeinValuesFrom(jV,sA,eIS,sR),vdLo=smmDCSVeinValuesFrom(jV,sA,nH2,sR);
ck(nr(vd0[0],8000)&&nr(vd0[1],c7)&&t4(vdHi,1,0,0).k==0&&ts(vdLo,1,5500,0,0).k==1,"vD");
ck(smmDCSRefreshNeededFrom(14,0,14,false)&&smmDCSLabyrinthStopFrom(19,5,6)==13&&smmDCSLabyrinthStopFrom(19,5,20)==5,"bE");
float [int] mH3={0:cF,1:cF,2:cF},mC1={0:c1};float bTk=t4(eF,100,cX,cT).objective;
float [string] mG1={kH:oDl(bTk,t4(mH3,100,cX,cT).objective),kC:oDl(bTk,t4(mC1,100,cX,cT).objective)};
string [int] mO1=smmDCSPotionOrderFrom(pEl,mG1,pCs,c6);
SmmDCLPile [int] oHP={0:pl("1,1",kH,5,false,0,10)};float [string] oHA={kH:400,kC:1000},oHR={kH:2000};
rJ(oHP,eS,oHA,nH10,oHR,eRC,eIS,2,0,true);float bJ=ts(gRk(2,2),2,0,0,0).objective;
oHP[1]=pl("2,2",kH,5,false,0,20);rJ(oHP,eS,oHA,nH10,oHR,eRC,eIS,2,0,true);float hJ=ts(gRk(2,2),2,0,0,0).objective;
oHP[1]=pl("3,3",kC,5,false,0,19);rJ(oHP,eS,oHA,nH10,oHR,eRC,eIS,2,0,true);float cJ=ts(gRk(2,2),2,0,0,0).objective;
float [string] mG2={kH:oDl(bJ,hJ),kC:oDl(bJ,cJ)};string [int] mO2=smmDCSPotionOrderFrom(pEl,mG2,pCs,c6);
ck(count(mO1)==1&&mO1[0]==kC&&nr(mG1[kH],0)&&nr(mG1[kC],5500)&&count(mO2)==1&&mO2[0]==kC&&nr(mG2[kH],8000)&&nr(mG2[kC],19000),"pO");
int p7=0;for(int fi=0;fi<7;fi++) p7=smmDCSNoProgressNextFrom(p7,true);
float [int] el2={0:c1,1:c1},ph2={0:c8,1:c8};
ck(p7==0&&nr(t4(el2,2,0,0).outside,c1)&&t4(ph2,2,0,0).k==2&&nr(t4(ph2,2,0,0).outside,c8),"p7");
float [int] hP3={0:c1,1:c1,2:c1};SmmDCSplit hS1=t4(mC1,1,0,0),hS6=t4(hP3,6,0,0);
ck(nr(hS1.outside,c1)&&nr(oDl(t4(eF,1,0,0).objective,hS1.objective),5500)&&adC(mC1,eF,eF,3,1,c1,1,0)==1&&nr(smmDCSHorizonExtraFrom(hS1.objective,hS6.objective,5),6700),"pH");
float [int] uT={0:c7,1:c2,2:c7};
ck(smmDCSTiesFrom(uT,2,c7)==1&&count(smmDCSPotionTriedFrom(trR,"e:2:1",kC))==0&&count(smmDCSPotionTriedFrom(smmDCSPotionTriedAddFrom(trR,"e:2:1",kC,"1,1",51,"x"),"e:2:1",kC))==1,"ut");
SmmDCSUnknownSeen [string] reS;nU(reS,"9,9",kC,"20261220",40);reS["9,9"].status="neg";nU(reS,"9,9",kH,"20261221",40);
ck(reS["9,9"].element==kH&&reS["9,9"].days==1&&reS["9,9"].status=="","rS");
ck(smmDCSwitchOnFrom("true")&&!smmDCSwitchOnFrom("")&&!smmDCSwitchOnFrom("True")&&!smmDCSwitchOnFrom("false"),"sw");
smmDTestMode=true;clear(smmDTestProps);
ck(!smmDCLSplitOn()&&!smmDCLSwitch(kSmmDCSwitchDietGems)&&!smmDCLSwitch(kSmmDCSwitchResistBoost)&&!smmDCLSwitch(kSmmDCSwitchStorePricing)&&!smmDCLSwitch(kSmmDCSwitchArbitrage)&&!smmDCHoldVaporRubies(),"s0");
spP("crimboStopValue","");ck(smmDCLFloorNow()==max(cL,smmDCEffectiveTurnValue()),"f0");
spP(kSmmDCSwitchTurnSplit,"true");spT(kSmmDCLSplitKey,fs(eN,kLb,t4(v4,4,cX,0),c4,c4,0));
ck(smmDCLSplitOn()&&smmDCLSplitStateNow().ok&&nr(smmDCLFloorNow(),c8)&&nr(smmDCLDietFloorNow(),smmDCEffectiveTurnValue().to_float()),"fL");
spP(kSmmDCSwitchStorePricing,"true");spP("crimboVapor","true");ck(smmDCHoldVaporRubies(),"v1");
spP(kSmmDCSwitchTurnSplit,"false");spP(kSmmDCSwitchResistBoost,"true");smmDCLMapLoaded=true;clear(smmDCLMapCache);
mU("5,6",kH,10,10);smmDCLGemValues[kH]=c7;smmDCLTPItem=to_item(2595);smmDCLPileTurnsCache=-1;
SmmDCLPile [int] potB=smmDCLExecutablePiles(),potW=smmDCLWithPotionDuePilesNow(potB,true);
ck(count(potB)==0&&count(potW)==1&&potW[0].pos=="5,6"&&smmDCLMapTargetCount()>=1,"pR0");
spP(kSmmDCSwitchTurnSplit,"true");smmDCLMapCache["5,6"].spent=true;mU("5,7",kH,10,10);mU("6,6",kC,10,10);smmDCLGemValues[kC]=c7;
string [int] jdP={0:"5,6",1:"5,7"};rPA(kH,jdP,true,100.0);
ck(!(gJB contains "5,6")&&(gJB contains "5,7")&&gJB["5,7"]>0&&count(gJP)==1&&count(gJO)==0&&!smmDCLCanRetryOtherVaporNow(eN),"pAL");
SmmDCLPile [int] rU;float [int] s1V={0:gJB["5,7"]};setS(t4(s1V,1,0,0),0,0,1);
string [int] rOrd=smmDCLRankedPotionElemsLiveNow(rU,1,eP);
ck(count(rOrd)>=1&&rOrd[0]==kH&&adC(s1V,gJO,gJP,3,1,smmDCLFloorIntNow(),smmDCLTieLimitNow(),0)==1,"pAS");
initS(true,"20000");spP("crimboFirst","false");spP("garboArgs","nobarf");spP("crimboTurns","10");spT(kSmmDCLTurnsKey,"10");spT(kSmmDCLPileSpentKey,"0");
mp("-1,1",kH,87);mU("-2,1",kH,174,20);mU("-3,1",kC,165,19);gv(kH,400,10,2000,15000);gv(kC,1000,0,0,15000);
SmmDCLOutside poO=smmDCLOutsideNow();SmmDCSplit poS=hs(2,poO);setS(poS,0,10,smmDCSTiesFrom(gHR,poS.k,poS.outside));smmDCLPileTurnsCache=-1;
SmmDCLPile [int] poA,poP=smmDCLJointPilesNow(0,2,poA);string [int] poE=smmDCLRankedPotionElemsLiveNow(rU,2,poP),poC={0:"-3,1"};
rPA(kC,poC,false,smmDCLFloorNow());float [int] poCV={0:gJB["-3,1"]};int fN=smmDCLFloorIntNow();
ck(poS.k==2&&nr(poS.outside,19000)&&smmDCLPileTurnsNow()==2&&smmDCLCapNow()==12&&count(poP)==1&&nr(poP[0].value,c2)&&smmDCLWorthPiles(poA,fN)==2&&count(poE)==1&&poE[0]==kC&&adC(poCV,gJO,gJP,3,smmDCLCapNow() - smmDCLSpent(),fN,smmDCLTieLimitNow(),0)==1,"pI1");
smmDCLMapCache["-1,1"].spent=true;smmDCLTMNeed[kH]=0;spT(kSmmDCLTurnsKey,"11");spT(kSmmDCLPileSpentKey,"1");
SmmDCSplit poS2=hs(1,poO);setS(poS2,0,11,smmDCSTiesFrom(gHR,poS2.k,poS2.outside));smmDCLPileTurnsCache=-1;
SmmDCLPile [int] poP2=smmDCLJointPilesNow(0,1,poA);rPA(kC,poC,false,smmDCLFloorNow());poCV[0]=gJB["-3,1"];fN=smmDCLFloorIntNow();
ck(poS2.k==1&&nr(poS2.outside,19000)&&smmDCLPileTurnsNow()==1&&count(poP2)==0&&smmDCLWorthPiles(poA,fN)==1&&count(gJO)==0&&adC(poCV,gJO,gJP,3,smmDCLCapNow() - smmDCLSpent(),fN,smmDCLTieLimitNow(),0)==1,"pI2");
initS(true,k6);mU("-4,1",kH,87,10);mU("-5,1",kH,87,10);mU("-6,1",kC,87,10);mU("-7,1",kC,87,10);gv(kH,300,0);gv(kC,300,0);
SmmDCLOutside cbO=new SmmDCLOutside(true,c4,cT,cX),ngO=new SmmDCLOutside(true,c4,0,0);SmmDCLPile [int] cbD,pnD,ngD;
string [int] cbE=rPE(cbD,20,eP,cbO,0);SmmDCSplit cbS=hs(20,cbO);
initS(true,k6);spP("garboArgs",kN);mU("-8,1",kC,87,10);mU("-9,1",kH,96,11);gv(kC,1000,0);gv(kH,1000,c5);
string [int] pnE=rPE(pnD,1,eP,poO,0);SmmDCSplit pnS=hs(1,poO);
initS(true,k6);mU("-10,1",kC,87,10);gv(kC,1000,c5);
string [int] ngE=rPE(ngD,1,eP,ngO,c4);SmmDCSplit ngS=hs(1,ngO);int ngC=smmDCLPotCost;
ck(count(cbE)==2&&count(cbD)==4&&cbS.k==4&&nr(cbS.outside,c3)&&nr(cbS.objective,12000)&&!smmDCLSplitDayNow()&&count(pnE)==1&&pnE[0]==kC&&count(pnD)==1&&pnD[0].pos=="-8,1"&&pnS.k==1&&nr(pnS.outside,c1)&&count(ngE)==0&&ngC==0&&ngS.k==0&&nr(ngS.objective,c4),"pCN");
initS(true,k6);spP("garboArgs",kN);mp("-11,1",kH,87);mU("-12,1",kC,87,10);gv(kH,c8,-1);gv(kC,5100,c5);
SmmDCSplit px1=hs(1,poO);int pc1=smmDCLPotCost;SmmDCSplit px6=hs(6,poO);int pc6=smmDCLPotCost;
initS(false,"");mp("-13,1",kH,87);mp("-14,1",kC,87);mp("-15,1",kC,87);gv(kH,500,-1);gv(kC,400,-1);
SmmDCSplit pfI=hs(20,cbO);smmDCLInvalidatePos("-13,1");SmmDCSplit pfA=hs(20,cbO);
ck(px1.k==1&&nr(px1.objective,c6)&&pc1==0&&px6.k==2&&nr(px6.objective,61000)&&pc6==c5&&nr(smmDCSHorizonExtraFrom(px1.objective,px6.objective,5)*5,1000)&&pfI.k==3&&nr(pfI.objective,13000)&&smmDCLPileRefreshAfterFrom(true,"confirmed_spent",0,0)&&!smmDCLPileRefreshAfterFrom(true,"collected",0,0)&&smmDCLPileRefreshAfterFrom(true,"collected",10,0)&&!smmDCLPileRefreshAfterFrom(true,"collected",10,10)&&pfA.k==0&&nr(pfA.outside,c4)&&nr(pfA.objective,c1)&&smmDCSBudgetLeftFrom(pfA.k,0,0)==0,"pXF");
initS(true,k6);smmDCLHasTOut=true;smmDCLTOut=cbO;mp("-16,1",kP,87);mU("-17,1",kH,87,10);mU("-18,1",kH,87,10);mU("-19,1",kC,87,10);mU("-20,1",kC,87,10);gv(kP,1000,-1);gv(kH,400,0);gv(kC,400,c3);
SmmDCSplit p2I=hs(20,cbO);setS(p2I,0,0,-1);boolean p2B=smmDCLPotElemSelectedNow(kC,false,0);
smmDCLInvalidatePos("-17,1");smmDCLInvalidatePos("-18,1");SmmDCSplit p2A=hs(20,cbO);setS(p2A,0,0,-1);string [int] p2C={0:"-19,1",1:"-20,1"};rPA(kC,p2C,false,smmDCLFloorNow());
boolean p2Ok=p2I.k==5&&nr(p2I.objective,23000)&&p2B&&p2A.k==1&&nr(p2A.objective,15500)&&!smmDCLPotElemSelectedNow(kC,false,0)&&count(gJB)==0;
initS(true,k6);mU("-21,1",kC,87,10);mU("-22,1",kC,87,10);mU("-23,1",kC,87,10);gv(kC,400,c5);
smmDCLTEff[kC]=1;SmmDCSplit ef1=hs(20,cbO);smmDCLTEff[kC]=3;SmmDCSplit ef3=hs(20,cbO);
initS(true,k6);spP("garboArgs",kN);mp("-26,1",kH,87);mU("-27,1",kC,87,10);gv(kH,600,-1);gv(kC,1000,c5);smmDCLTEff[kC]=1;
SmmDCSplit acS=hs(2,poO);setS(acS,0,0,-1);string [int] acP={0:"-27,1"};rPA(kC,acP,false,smmDCLFloorNow());float [int] acV={0:gJB["-27,1"]};
boolean ac1=smmDCLHasActivePotNow()&&acS.k==2&&adC(acV,gJO,gJP,3,2,smmDCLFloorIntNow(),smmDCLTieLimitNow(),0)==1;smmDCLTEff[kC]=0;boolean ac0=!smmDCLHasActivePotNow();
initS(true,k6);spP("garboArgs",kN);mU("-28,1",kC,87,10);gv(kC,1900,15000);SmmDCSplit prS=hs(1,poO);setS(prS,0,0,-1);
int ap0=smmDCLPotElemSelectedNow(kC,false,0)?smmDCLPotApp[kC]:0,bc0=smmDCSPotionBuyCapFrom(true,ap0,15000,0,cM),bcH=smmDCSPotionBuyCapFrom(true,ap0,c5,0,cM);
smmDCLTPPrice[kC]=c5;SmmDCSplit prS2=hs(1,poO);setS(prS2,0,0,-1);boolean prN=!smmDCLPotElemSelectedNow(kC,false,0);
initS(false,"");mp("-24,1",kH,87);mp("-25,1",kH,87);gv(kH,300,15,2000,-1);SmmDCSplit md0=hs(2,ngO);smmDCLMapCache["-24,1"].spent=true;smmDCLTMNeed[kH]=0;SmmDCSplit md1=hs(1,ngO);
ck(p2Ok&&smmDCSPotionRevisitCapFrom(20,0,1)==1&&smmDCSPotionRevisitCapFrom(20,0,10)==3&&ef1.k==0&&nr(ef1.objective,c1)&&ef3.k==3&&nr(ef3.objective,12000)&&ac1&&ac0&&ap0==15000&&bc0==15000&&bcH==0&&prN&&prS2.k==0&&md0.k==2&&md1.k==0&&nr(md1.outside,c4),"p2E");
initS(false,"");smmDCLMapCache["1,1"]=new SmmDCLMapRow(13,1,1,10,kP,"","The Terrific Cold Hall","","",false,false,false);
string hPk=smmDCLPlaceKey("Hall");gv(kP,c3*3.0/0.49,-1);spT("_smm.daily.crimboRoomCap."+hPk,"1");spT("_smm.daily.crimboFights."+hPk,"0");
SmmDCSplit f0=hs(15,cbO),f0p=hs(20,cbO);float x50=smmDCSHorizonExtraFrom(f0.objective,f0p.objective,5);setS(f0,x50,0,-1);
boolean rfOk=smmDCLRoomRefreshAfterFightFrom(false,false,false,c3,c3,true,true)&&!smmDCLRoomRefreshAfterFightFrom(false,false,false,c3,c3,false,false);
spT("_smm.daily.crimboFights."+hPk,"1");spT(kSmmDCLTurnsKey,"1");int r14=rmT(15,0,1,0);
SmmDCSplit f1=hs(r14,cbO),f1p=hs(r14+5,cbO);setS(f1,smmDCSHorizonExtraFrom(f1.objective,f1p.objective,5),1,-1);
ck(f0.k==1&&nr(x50*5,7000)&&rfOk&&smmDCSRefreshNeededFrom(r14,0,0,true)&&f1.k==0&&nr(smmDCLVaporNext5Now(99999),5500),"fXL");
smmDCLTPItem=$item[none];clrT();smmDCLMapLoaded=false;smmDCLPileTurnsCache=-1;smmDTestMode=false;
if (failures==0) print("PASS smmDailyCrimboSplitTest: "+checks+" checks");
else print("FAILED smmDailyCrimboSplitTest: "+failures+" of "+checks);
}
