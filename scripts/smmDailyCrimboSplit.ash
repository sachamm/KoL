// Pure turn split, O, X, P(e) (a)/(c) (#390/#392).
string kSmmDCSwitchTurnSplit="crimboTurnSplit";
string kSmmDCSwitchDietGems="crimboDietGems";
string kSmmDCSwitchResistBoost="crimboResistBoost";
string kSmmDCSwitchStorePricing="crimboStorePricing";
string kSmmDCSwitchArbitrage="crimboArbitrage";
boolean smmDCSwitchOnFrom(string raw){return raw=="true";}
float smmDCSGarboValueFrom(int n,float v,float ex,float tk){return n<=0?0.0:n*max(0.0,v)+max(0.0,ex) - max(0.0,tk);}
record SmmDCSplit{int turns;int k;float outside;float objective;float voa;float extras;float ticket;};
float [int] smmDCSSortedDesc(float [int] vs){float [int] o;foreach i,v in vs o[count(o)]=v;sort o by -value;return o;}
SmmDCSplit smmDCSTurnSplitFrom(float [int] r,int t,float voa,float ex,float tk){
float [int] v=smmDCSSortedDesc(r);SmmDCSplit s;
s.turns=max(0,t);s.voa=max(0.0,voa);s.extras=max(0.0,ex);s.ticket=max(0.0,tk);
s.k=0;s.objective=max(0.0,smmDCSGarboValueFrom(s.turns,s.voa,s.extras,s.ticket));
int mK=min(s.turns,count(v));float p=0.0;
for (int k=1;k<=mK;k++){p+=v[k - 1];float o=p+max(0.0,smmDCSGarboValueFrom(s.turns - k,s.voa,s.extras,s.ticket));if (o>s.objective+0.0001){s.objective=o;s.k=k;}}
s.outside=max(0.0,s.k>0?v[s.k - 1]:s.voa);return s;
}
float smmDCSExtraValueFrom(float [int] r,int t,float v,float ex,float tk,int st){int s=max(1,st);return max(0.0,(smmDCSTurnSplitFrom(r,max(0,t)+s,v,ex,tk).objective - smmDCSTurnSplitFrom(r,t,v,ex,tk).objective)/s);}
SmmDCSplit smmDCSBestSplitPairFrom(float [int] r0,float [int] r1,int t,float v,float ex,float tk){
SmmDCSplit a=smmDCSTurnSplitFrom(r0,t,v,ex,tk);SmmDCSplit b=smmDCSTurnSplitFrom(r1,t,v,ex,tk);
return b.objective>a.objective+0.0001?b:a;
}
float smmDCSHorizonExtraFrom(float ob,float op,int st){return max(0.0,(op - ob)/max(1,st));}
boolean smmDCSHasNoBarfFrom(string a){foreach i,w in a.to_lower_case().split_string("\\s+") if (w=="nobarf") return true;return false;}
float smmDCSOutsideVoaFrom(float voa,boolean p){return p?max(0.0,voa):0.0;}
int smmDCSGarboStopFrom(int s,int p){return max(0,s)+max(0,p);}
int smmDCSTurnsFrom(int a,int s,int p,boolean ok){return ok?max(0,a - smmDCSGarboStopFrom(s,p)):0;}
float smmDCSTicketFrom(boolean a1,boolean a2,int p){return (a1||a2)?0.0:(p>0?p.to_float():1000000000.0);}
float smmDCSExtrasFrom(int c,boolean pend,boolean kn,int b,int n){return (!pend||(kn&&n>b))?0.0:max(0,c).to_float();}
string smmDCSWorkerBaseBeforeBarfFrom(string r,string ep,int w){if (ep=="") return r;string [int] b=split_string(r,"\\|");return (count(b)==2&&b[0]==ep&&is_integer(b[1]))?r:(ep+"|"+max(0,w));}
int smmDCSLabyrinthStopFrom(int a,int s,int k){return max(max(0,s),a - max(0,k));}
int smmDCSTiesUsedFrom(string r,string id){if (id==""||!r.starts_with(id+"|")) return 0;string n=r.substring(length(id)+1);return is_integer(n)&&length(n)<7?max(0,n.to_int()):0;}
string smmDCSFormatHaircutsFrom(string id,float [string] hc){buffer o;foreach e,h in hc{if (length(o)>0) o.append(",");o.append(e+":"+round(max(0.0,min(1.0,h))*10000));}return id+"|"+o.to_string();}
float [string] smmDCSParseHaircutsFrom(string r,string id){
float [string] o;if (id==""||!r.starts_with(id+"|")) return o;
foreach i,en in split_string(r.substring(length(id)+1),","){string [int] f=split_string(en,":");if (count(f)==2&&f[0]!=""&&is_integer(f[1])&&length(f[1])<7) o[f[0]]=max(0,min(10000,f[1].to_int()))/10000.0;}
return o;
}
record SmmDCSPotionTry{int have;string outcome;};
SmmDCSPotionTry [string] smmDCSPotionTriedFrom(string r,string ep,string el){
SmmDCSPotionTry [string] o;if (ep==""||!r.starts_with(ep+"|")) return o;
foreach i,en in split_string(r.substring(length(ep)+1),"/"){string [int] f=split_string(en,"@");if (count(f)==4&&f[0]==el&&f[1]!=""&&is_integer(f[2])&&length(f[2])<6) o[f[1]]=new SmmDCSPotionTry(f[2].to_int(),f[3]);}
return o;
}
string smmDCSPotionTriedAddFrom(string r,string ep,string el,string p,int h,string o){string b=(ep!=""&&r.starts_with(ep+"|"))?r.substring(length(ep)+1):"";return ep+"|"+b+(b==""?"":"/")+el+"@"+p+"@"+h+"@"+replace_string(replace_string(o,"/","_"),"@","_");}
int [int] smmDCSPotionProgressFromTried(SmmDCSPotionTry [string] tr){int [int] o={0:0,1:0,2:0};foreach p,t in tr{o[0]+=1;if (t.outcome=="collected") o[1]+=1;if (t.have>o[2]) o[2]=t.have;}return o;}
boolean smmDCSBoostResumeFrom(string prior){return prior=="used"||prior=="active";}
string smmDCSBoostStateFrom(boolean resumeRetries,string prior,boolean active,int turnsLeft){
if (resumeRetries) return active?prior:(prior+"-done");
if (active) return "active";
return turnsLeft>0?"noboost":"";
}
int [int] smmDCSPotionProgressFrom(string st){int [int] o={0:0,1:0,2:0};string [int] f=split_string(st,":");if (count(f)!=4||f[0]!="started") return o;for (int i=1;i<=3;i++) if (is_integer(f[i])&&length(f[i])<6) o[i - 1]=max(0,f[i].to_int());return o;}
boolean smmDCSGarboProfitableFrom(int rem,SmmDCSplit s){return rem>0&&smmDCSGarboValueFrom(rem,s.voa,s.extras,s.ticket)>0.0;}
boolean smmDCSMapDownSkipGarboFrom(boolean sp,int rem,float voa,float ex,float tk){return sp&&rem>0&&smmDCSGarboValueFrom(rem,voa,ex,tk)<=0.0;}
boolean smmDCSGarboDoneFrom(int a,int ps){return a<=ps;}
int smmDCSRemTurnsFrom(int ts,int ss,int sn,int b){return max(0,max(0,ts) - max(0,sn - max(0,ss)))+max(0,b);}
int smmDCSRemTurnsFrom(int ts,int ss,int sn){return smmDCSRemTurnsFrom(ts,ss,sn,0);}
boolean smmDCSRefreshNeededFrom(int rT,int bn,int sB,boolean vP){return vP||(rT>0&&(bn>0||sB>0));}
int smmDCSNoProgressNextFrom(int pv,boolean pg){return pg?0:(max(0,pv)+1);}
string [int] smmDCSFilterExcludedFrom(string [int] ps,boolean [string] ex){string [int] o;foreach i,p in ps if (!(ex contains p)) o[count(o)]=p;return o;}
int smmDCSBudgetLeftFrom(int k,int ss,int sn){return max(0,max(0,k) - max(0,sn - max(0,ss)));}
boolean smmDCSFloorOverrideFrom(boolean sp,boolean ok,float o,string raw,int tv){return sp&&is_integer(raw)&&length(raw)<10&&raw.to_int()>(ok?max(0.0,o):max(0,tv).to_float());}
float smmDCSFloorFrom(boolean sp,boolean ok,float o,string raw,int sv,int tv){return !sp?max(sv,tv).to_float():(smmDCSFloorOverrideFrom(sp,ok,o,raw,tv)?raw.to_int().to_float():(ok?max(0.0,o):max(0,tv).to_float()));}
record SmmDCSplitState{boolean ok;string phase;int turns;int k;float outside;float x;float x5;float ticket;float extras;int spentAtSolve;float objective;int ties;};
boolean [int] smmDCSPotionActiveSchedFrom(float [int] vs,int [int] ds,int lim){
int [int] ord;foreach i in vs if ((ds contains i)&&ds[i]>0) ord[count(ord)]=i;
sort ord by -(vs[value] - ds[value]/1000000.0);
boolean [int] us;boolean [int] kp;int cp=max(0,lim);
foreach _,i in ord for (int s=min(cp,ds[i]);s>=1;s-=1) if (!(us contains s)){us[s]=true;kp[i]=true;break;}
return kp;
}
int smmDCSTiesFrom(float [int] r,int k,float o){float top=floor(o)+1.0;int n=0;foreach i,v in smmDCSSortedDesc(r) if (i<k&&v<top) n+=1;return n;}
string smmDCSFormatSplit(string ep,string ph,SmmDCSplit s,float x,float x5,int sp,int ties){return ep+"|"+ph+"|"+s.turns+"|"+s.k+"|"+floor(s.outside)+"|"+round(x)+"|"+round(x5)+"|"+round(s.ticket)+"|"+round(s.extras)+"|"+max(0,sp)+"|"+round(s.objective)+(ties>=0?"|"+ties:"");}
string smmDCSFormatSplit(string ep,string ph,SmmDCSplit s,float x,float x5,int sp){return smmDCSFormatSplit(ep,ph,s,x,x5,sp,-1);}
SmmDCSplitState smmDCSParseSplitFrom(string raw,string ep){
SmmDCSplitState st;string [int] p=split_string(raw,"\\|");if (ep==""||(count(p)!=11&&count(p)!=12)||p[0]!=ep) return st;
for (int i=2;i<count(p);i++) if (!is_integer(p[i])||length(p[i])>=18) return st;
st.ties=count(p)==12?max(0,p[11].to_int()):-1;
st.phase=p[1];st.turns=p[2].to_int();st.k=p[3].to_int();st.outside=p[4].to_float();
st.x=p[5].to_float();st.x5=p[6].to_float();st.ticket=p[7].to_float();st.extras=p[8].to_float();
st.spentAtSolve=p[9].to_int();st.objective=p[10].to_float();
st.ok=st.phase!=""&&st.turns>=0&&st.k>=0&&st.k<=st.turns;return st;
}
float kSmmDCSGemHaircutCap=0.30;float kSmmDCSVeinGems=4.0;
float smmDCSGemHaircutFrom(int u,int s,float p,float cap){float c=max(0.0,min(1.0,cap));return u<=0?0.0:(s<=0?round(c*10000)/10000.0:round(min(c,max(0.0,p)*max(0.0,u.to_float()/s - 1.0))*10000)/10000.0);}
string kSmmDCSGemShopKey="smm.crimbo.gemShop";
record SmmDCSGemShop{int day;int shopAfter;int sales;};
SmmDCSGemShop [int] smmDCSParseGemShopFrom(string r){
SmmDCSGemShop [int] m;
foreach i,en in split_string(r,";"){string [int] f=split_string(en,":");if (count(f)!=4) continue;boolean ok=true;foreach j,x in f if (!is_integer(x)||length(x)>=10) ok=false;if (ok&&f[0].to_int()>0) m[f[0].to_int()]=new SmmDCSGemShop(f[1].to_int(),max(0,f[2].to_int()),max(-1,f[3].to_int()));}
return m;
}
string smmDCSFormatGemShop(SmmDCSGemShop [int] m){buffer o;foreach id,e in m{if (length(o)>0) o.append(";");o.append(id+":"+e.day+":"+e.shopAfter+":"+e.sales);}return o.to_string();}
void smmDCSNoteGemShopFrom(SmmDCSGemShop [int] m,int id,int d,int b,int a){
if (id<=0) return;if (!(m contains id)){m[id]=new SmmDCSGemShop(d,max(0,a),-1);return;}
SmmDCSGemShop e=m[id];int el=d>e.day?d - e.day:(d<e.day&&e.day<96&&d>=0?d+96 - e.day:0);
if (el>0&&e.shopAfter>0) e.sales=max(0,e.shopAfter - max(0,b))/el;e.day=d;e.shopAfter=max(0,a);
}
int smmDCSOwnSalesFrom(SmmDCSGemShop [int] m,int id){return (m contains id)?max(0,m[id].sales):0;}
float smmDCSGemAskFrom(float pg,int mp,float ask,float hc){float lo=0.0;float [int] cs={0:pg,1:mp.to_float(),2:ask};foreach i,c in cs if (c>0.0&&(lo<=0.0||c<lo)) lo=c;return max(0.0,lo)*(1.0 - max(0.0,min(1.0,hc)));}
float smmDCSGemShadowPriceFrom(float a,int n,float r){return n>0?max(max(0.0,a),r):max(0.0,a);}
float smmDCSGemBatchValueFrom(float gs,int n,float r,float a){float g=max(0.0,gs);float m=min(g,max(0,n).to_float());return m*max(max(0.0,a),r)+(g - m)*max(0.0,a);}
float [int] smmDCSVeinValuesFrom(string [int] vE,float [string] a,int [string] mN,float [string] rp){
float [int] o;int [string] l;foreach e,n in mN l[e]=max(0,n);
foreach i,el in vE{
if (el==""||!(a contains el)){o[i]=-1.0;continue;}
int nd=l contains el?l[el]:0;float r=rp contains el?rp[el]:0.0;
if (a[el]<=0.0&&(nd<=0||r<=0.0)){o[i]=-1.0;continue;}
o[i]=smmDCSGemBatchValueFrom(kSmmDCSVeinGems,nd,r,a[el]);l[el]=max(0,nd - kSmmDCSVeinGems.to_int());
}
return o;
}
string [int] smmDCSRankVeinsFrom(string [int] vs,float [int] vl,float fl,boolean kU){
int [int] ord;foreach i in vs if ((!(vl contains i)||vl[i]<0.0)?kU:vl[i]>=fl) ord[count(ord)]=i;
sort ord by -((vl contains value)&&vl[value]>=0.0?vl[value]:-1.0);
string [int] o;foreach j,i in ord o[count(o)]=vs[i];return o;
}
float [int] smmDCSRankedFrom(float [int] pv,boolean [int] pg,float [int] vv,float [int] rv,int [int] rc,int mT,int oC){
float [int] all;float [int] oth;boolean g=false;int lim=max(0,mT);
foreach i,v in pv{if ((pg contains i)&&pg[i]){if (g) continue;g=true;}all[count(all)]=v;}
foreach i,v in vv if (v>=0.0) oth[count(oth)]=v;
foreach i,v in rv{int c=min(lim,(rc contains i)?max(0,rc[i]):0);for (int j=0;j<c;j++) oth[count(oth)]=v;}
foreach i,v in smmDCSSortedDesc(oth){if (i>=max(0,oC)) break;all[count(all)]=v;}
float [int] out;foreach i,v in smmDCSSortedDesc(all){if (count(out)>=lim) break;out[count(out)]=v;}
return out;
}
float smmDCSExplicitMinFrom(string r){return (is_integer(r)&&length(r)<10)?max(0,r.to_int()).to_float():0.0;}
float smmDCSTargetFloorFrom(boolean sp,boolean acc,float cf,float df,string r){return !sp?cf:(!acc?max(0.01,smmDCSExplicitMinFrom(r)):min(cf,df));}
float [int] smmDCSRankedAtLeastFrom(float [int] r,float m){float [int] o;foreach i,v in r if (v>=m) o[count(o)]=v;return o;}
int smmDCSVeinSlotsFrom(float [int] vv,float [int] rv,int [int] rc,int oC,float thr){
int cap=max(0,oC);int oth=0;int ra=0;foreach i,v in vv if (v>=0.0) oth+=1;
foreach i,v in rv{int c=min(cap+1,(rc contains i)?max(0,rc[i]):0);oth+=c;if (v>thr) ra+=c;}
return oth<=cap?1000000:max(0,cap - ra);
}
float smmDCSOtherThresholdFrom(float [int] vv,float [int] rv,int [int] rc,int oC){
int cap=max(0,oC);float [int] oth;foreach i,v in vv if (v>=0.0) oth[count(oth)]=v;
foreach i,v in rv{int c=min(cap+1,(rc contains i)?max(0,rc[i]):0);for (int j=0;j<c;j++) oth[count(oth)]=v;}
return count(oth)<=cap?0.0:(cap==0?1000000000.0:smmDCSSortedDesc(oth)[cap - 1]);
}
string smmDCSResistPotion(string el){
switch (el.to_lower_case()){case "sleaze":return "sinful perfume";case "stench":return "ultraconcentrated patchouli oil";case "spooky":return "twice-burned ashes";case "hot":return "ice cube from Hell";case "cold":return "charred bunting";}
return "";
}
boolean smmDCSPotionTestDueFrom(int ud,int ur){return ud>=2||ur>=2;}
int kSmmDCSResistTarget=51;
string smmDCSPotionVerdictFrom(int rev,int col,int bH){return col>0?"confirmed":((rev>0&&bH>=kSmmDCSResistTarget)?"negative":"inconclusive");}
int smmDCSShortNeedFrom(float y){return min(kSmmDCSResistTarget,max(1,ceil(max(0.0,y)/2.0)));}
boolean smmDCSPotionAffordableFrom(int p,int sp,int cap){return p>0&&max(0,sp)+p<=max(0,cap);}
int smmDCSPotionBuyCapFrom(boolean spOn,int appP,int curP,int spt,int cap){int rem=max(0,max(0,cap) - max(0,spt));return (curP<=0||curP>rem)?0:(!spOn?min(rem,curP):((appP>0&&curP<=appP)?min(rem,appP):0));}
int smmDCSPotionRevisitCapFrom(int capT,int done,int effT){int r=min(max(0,capT),max(0,3 - max(0,done)));return effT>0?min(r,effT):r;}
boolean smmDCSPotionPileEligibleFrom(float v,float fl){return v>0.0&&v>=fl;}
float smmDCSPotionElemGainFrom(float [int] gs,int rem,boolean sp,float ask,int need,float repl,float fl){
float tot=0.0;int n=0;int rN=max(0,need);
foreach i,g in gs{if (n>=rem) break;float v=sp?smmDCSGemBatchValueFrom(g,rN,repl,ask):g*ask;if (!smmDCSPotionPileEligibleFrom(v,fl)) continue;tot+=v;n+=1;if (sp) rN=max(0,rN - ceil(g));}
return tot;
}
float smmDCSObjDeltaFrom(float bObj,float cObj){return max(0.0,cObj - bObj);}
string [int] smmDCSPotionOrderFrom(string [int] els,float [string] gn,int [string] cs,int capL){
string [int] rk;foreach i,e in els if ((gn contains e)&&gn[e]>0.0) rk[count(rk)]=e;
sort rk by -(gn[value] - ((cs contains value)?max(0,cs[value]):0));
string [int] out;int rem=max(0,capL);foreach i,e in rk{int c=(cs contains e)?max(0,cs[e]):0;if (c<=rem){out[count(out)]=e;rem -=c;}}
return out;
}
int smmDCSPotionAdmitCountFrom(float [int] cv,float [int] ov,float [int] pov,int mR,int bud,int tf,int tl,int tu){
int lim=min(max(0,mR),max(0,bud));if (lim<=0||count(cv)==0) return 0;
int ad=0;int tp=0;
foreach i,v in cv{
if (ad>=lim) break;
int bo=0;foreach j,x in ov if (x>=v) bo+=1;foreach j,x in pov if (x>v+0.001) bo+=1;
if (ad+1+bo>bud) break;
boolean atT=tl>=0&&v<tf+1.0;if (atT&&tu+tp>=tl) break;
if (atT) tp+=1;ad+=1;
}
return ad;
}
int smmDCSPotionAdmitCountFrom(float [int] cv,float [int] ov,int mR,int bud,int tf,int tl,int tu){float [int] noP;return smmDCSPotionAdmitCountFrom(cv,ov,noP,mR,bud,tf,tl,tu);}
boolean smmDCSPotionShouldFinishFrom(int r,int c,int rem,int bl){return r>0&&(r>=3||c>0||rem<=0||bl>0);}
string smmDCSDietStoreEntryFrom(int id,int gc,float gp,int mp,int sp,int kp){
if (id<=0||gc!=10||gp<=0.0) return "";int cp=max(0,sp)/gc;if (cp<=0) return "";
int pr=max(1,ceil(gc*gp));return (mp>0&&pr>=mp)?"":(id+":"+pr+":"+cp+":"+max(0,kp));
}
int smmDCSGemsForMarketFrom(int sp,boolean rub,boolean hold,int per){int s=max(0,sp);return (rub&&hold)?max(0,s - max(0,per)):s;}
record SmmDCSUnknownSeen{string element;int days;string lastDay;int yield;string status;int daysAt51;string lastDay51;string rowSig;};
SmmDCSUnknownSeen [string] smmDCSParseUnknownSeenFrom(string r){
SmmDCSUnknownSeen [string] o;
foreach i,en in split_string(r,"\\|"){string [int] f=split_string(en,";");if (count(f)>=5&&f[0]!=""&&is_integer(f[2])&&is_integer(f[4])) o[f[0]]=new SmmDCSUnknownSeen(f[1],max(0,f[2].to_int()),f[3],max(0,f[4].to_int()),count(f)>5?f[5]:"",count(f)>6&&is_integer(f[6])&&length(f[6])<6?max(0,f[6].to_int()):0,count(f)>7?f[7]:"",count(f)>8?f[8]:"");}
return o;
}
string smmDCSFormatUnknownSeen(SmmDCSUnknownSeen [string] s){buffer o;foreach p,e in s{if (length(o)>0) o.append("|");o.append(p+";"+e.element+";"+e.days+";"+e.lastDay+";"+e.yield+";"+e.status+";"+e.daysAt51+";"+e.lastDay51+";"+e.rowSig);}return o.to_string();}
void smmDCSNoteUnknownFrom(SmmDCSUnknownSeen [string] s,string p,string e,string d,int y){
if (p==""||e=="") return;if ((s contains p)&&s[p].element!=""&&s[p].element!=e) remove s[p];
if (!(s contains p)){s[p]=new SmmDCSUnknownSeen(e,1,d,max(0,y),"",0,"","");return;}
if (s[p].lastDay!=d){s[p].days+=1;s[p].lastDay=d;}s[p].element=e;if (y>0) s[p].yield=y;
}
string smmDCSFormatShortStatusFrom(int n,int h,int c){return "short:"+max(1,n)+":"+max(0,h)+":"+max(0,c);}
void smmDCSNoteShortFrom(SmmDCSUnknownSeen [string] s,string p,string e,string d,int y,int n){if (p==""||e=="") return;if (n<=0){remove s[p];return;}smmDCSNoteUnknownFrom(s,p,e,d,y);s[p].status="short:"+n;}
void smmDCSNoteShortFrom(SmmDCSUnknownSeen [string] s,string p,string e,string d,int y,int n,int h,int c){if (p==""||e=="") return;if (n<=0){remove s[p];return;}smmDCSNoteUnknownFrom(s,p,e,d,y);s[p].status=smmDCSFormatShortStatusFrom(n,h,c);}
string smmDCSRowSigFrom(string poiKey,string poiTitle,string elem){
string sig=poiKey+"/"+poiTitle+"/"+elem;
sig=replace_all(create_matcher("[;|\t\r\n]",sig),"_");
return length(sig)>60?substring(sig,0,60):sig;
}
void smmDCSNoteUnknownFrom(SmmDCSUnknownSeen [string] seen,string pos,string elem,string day,int yield,int have,string rowSig){
if (pos==""||elem=="") return;
if ((seen contains pos)&&rowSig!=""&&((seen[pos].rowSig!=""&&seen[pos].rowSig!=rowSig)||(seen[pos].rowSig==""&&(seen[pos].status=="neg"||seen[pos].status=="dead")))) remove seen[pos];
smmDCSNoteUnknownFrom(seen,pos,elem,day,yield);
if (rowSig!="") seen[pos].rowSig=rowSig;
if (have>=kSmmDCSResistTarget&&seen[pos].lastDay51!=day){seen[pos].daysAt51+=1;seen[pos].lastDay51=day;}
}
boolean smmDCSConfirmedDeadFrom(SmmDCSUnknownSeen e){return e.status=="neg"||e.status=="dead"||e.daysAt51>=3;}
boolean smmDCSDeadExcludedFrom(SmmDCSUnknownSeen e,string rowSigNow,string today){
if (!smmDCSConfirmedDeadFrom(e)||e.lastDay==today) return false;
return e.rowSig!=""&&rowSigNow!=""&&e.rowSig==rowSigNow;
}
boolean smmDCSCeilingSkipFrom(float gems,int ceiling){return ceiling>0&&ceiling<kSmmDCSResistTarget&&smmDCSShortNeedFrom(gems)>ceiling;}
float smmDCSBoostUnlockValueFrom(float [int] unlockedValues,int duration){
float [int] sorted=smmDCSSortedDesc(unlockedValues);float sum=0.0;
foreach i,v in sorted{if (i>=max(0,duration)) break;if (v>0.0) sum+=v;}
return sum;
}
boolean smmDCSBoostUnlocksFrom(int haveAtDefer,int boost,int need){return need>0&&boost>0&&haveAtDefer<need&&haveAtDefer+boost>=need;}
int smmDCSBoostMaxPriceFrom(float unlockValue,float ratio){return (unlockValue<=0.0||ratio<=0.0)?0:max(0,ceil(unlockValue/ratio) - 1);}
float smmDCSBoostIncrementalFrom(float [int] unlockedValues,int duration,float turnValue){
float [int] sorted=smmDCSSortedDesc(unlockedValues);float sum=0.0;
foreach i,v in sorted{if (i>=max(0,duration)) break;if (v>turnValue) sum+=v - max(0.0,turnValue);}
return sum;
}
float smmDCSBoostIncrementalAgainstFrom(float [int] unlockedValues,float [int] otherVals,int usableTurns,int turnsLeft,float outsideFloor){
int lim=min(max(0,usableTurns),max(0,turnsLeft));if (lim<=0||count(unlockedValues)==0) return 0.0;
float [int] uSorted=smmDCSSortedDesc(unlockedValues),oSorted=smmDCSSortedDesc(otherVals),base;float fl=max(0.0,outsideFloor);
for (int t=0;t<turnsLeft;t++) base[t]=(t<count(oSorted)&&oSorted[t]>fl)?oSorted[t]:fl;
float sum=0.0;int k=min(lim,count(uSorted));
for (int j=0;j<k;j++){float displaced=base[turnsLeft - 1 - j];if (uSorted[j]>displaced) sum+=uSorted[j] - displaced;}
return sum;
}
int smmDCSBoostPriceCapFrom(float unlockValue,float incremental,float ratio,int capLeft){
int byIncr=incremental>0.0?max(0,ceil(incremental) - 1):0;
return max(0,min(min(smmDCSBoostMaxPriceFrom(unlockValue,ratio),byIncr),capLeft));
}
boolean smmDCSBoostRetryAdmitFrom(float val,float [int] otherVals,int budget,int tieFloor,int tieLimit,int tiesUsed){
float [int] one={0:val};return smmDCSPotionAdmitCountFrom(one,otherVals,1,budget,tieFloor,tieLimit,tiesUsed)>0;
}
string smmDCSBoostBuyingStateFrom(int haveBefore){return "buying:"+max(0,haveBefore);}
boolean smmDCSBoostBuyingFrom(string prior){if (!prior.starts_with("buying:")) return false;string n=prior.substring(7);return is_integer(n)&&length(n)<7&&n.to_int()>=0;}
int smmDCSBoostBuyingHaveFrom(string prior){return smmDCSBoostBuyingFrom(prior)?prior.substring(7).to_int():-1;}
string smmDCSBoostBoughtStateFrom(int haveBefore){return "bought:"+max(0,haveBefore);}
boolean smmDCSBoostBoughtFrom(string prior){if (prior=="bought") return true;if (!prior.starts_with("bought:")) return false;string n=prior.substring(7);return is_integer(n)&&length(n)<7&&n.to_int()>=0;}
int smmDCSBoostBoughtBaseFrom(string prior){if (prior=="bought") return 0;return smmDCSBoostBoughtFrom(prior)?prior.substring(7).to_int():-1;}
string smmDCSBoostResolveBuyingFrom(string prior,int haveNow){if (!smmDCSBoostBuyingFrom(prior)) return prior;int base=smmDCSBoostBuyingHaveFrom(prior);return haveNow>base?smmDCSBoostBoughtStateFrom(base):"nobuy";}
boolean smmDCSBoostBoughtConsumableFrom(string prior,int haveNow,int spareCopies){if (!smmDCSBoostBoughtFrom(prior)||haveNow<=0) return false;return spareCopies>0||haveNow>smmDCSBoostBoughtBaseFrom(prior);}
boolean smmDCSBoostUncertainFrom(string prior){return prior=="using";}
boolean smmDCSBoostWorthFrom(float [int] unlockedValues,int duration,float cost,float ratio){return cost>0.0&&smmDCSBoostUnlockValueFrom(unlockedValues,duration)>ratio*cost;}
boolean smmDCSRefreshDueFrom(int pileVisits,int visitsAtLastRefresh,int every){return every>0&&pileVisits - visitsAtLastRefresh>=every;}
float smmDCSStaleRateFrom(int stale,int visits,int minVisits,float fallback){return visits<max(1,minVisits)?fallback:min(0.9,max(0.0,stale.to_float()/visits));}
boolean smmDCSCaptureDueFrom(string outcome,int capturedToday,int limit){return outcome!="collected"&&capturedToday<limit;}
void smmDCSPruneUnknownSeenFrom(SmmDCSUnknownSeen [string] seen,string today,int keep){
keep=max(0,keep);boolean [string] dead;
foreach pos,e in seen if (smmDCSConfirmedDeadFrom(e)&&e.rowSig!="") dead[pos]=true;
int ordinary=count(seen) - count(dead);
if (ordinary>keep){string [int] drop;foreach pos,e in seen if (!(dead contains pos)&&e.days<=1&&e.lastDay!=today) drop[count(drop)]=pos;foreach i,pos in drop{if (ordinary<=keep) break;remove seen[pos];ordinary-=1;}}
if (ordinary>keep){string [int] older;foreach pos,e in seen if (!(dead contains pos)&&e.lastDay!=today) older[count(older)]=pos;sort older by seen[value].lastDay+"|"+value;foreach i,pos in older{if (ordinary<=keep) break;remove seen[pos];ordinary-=1;}}
if (count(dead)>keep){string [int] oldDead;foreach pos in dead oldDead[count(oldDead)]=pos;sort oldDead by seen[value].lastDay+"|"+value;int n=count(dead);foreach i,pos in oldDead{if (n<=keep) break;remove seen[pos];n-=1;}}
}
int smmDCSSeenShortNeedFrom(string st){if (!st.starts_with("short:")) return 0;string [int] f=split_string(st,":");return count(f)>=2&&is_integer(f[1])&&length(f[1])<9?max(0,f[1].to_int()):0;}
boolean smmDCSSeenShortHasBaseFrom(string st){
if (!st.starts_with("short:")) return false;string [int] f=split_string(st,":");
return count(f)==4&&is_integer(f[1])&&is_integer(f[2])&&is_integer(f[3])&&length(f[1])<9&&length(f[2])<9&&length(f[3])<9;
}
int smmDCSSeenShortHaveFrom(string st){return smmDCSSeenShortHasBaseFrom(st)?max(0,split_string(st,":")[2].to_int()):0;}
int smmDCSSeenShortCapFrom(string st){return smmDCSSeenShortHasBaseFrom(st)?max(0,split_string(st,":")[3].to_int()):0;}
