// Pure turn split, O, X, P(e) (a)/(c) (#390/#392).
string kSmmDCSwitchTurnSplit="crimboTurnSplit";
string kSmmDCSwitchDietGems="crimboDietGems";
string kSmmDCSwitchResistBoost="crimboResistBoost";
string kSmmDCSwitchStorePricing="crimboStorePricing";
string kSmmDCSwitchArbitrage="crimboArbitrage";
boolean smmDCSwitchOnFrom(string raw){return raw=="true";}
// Plan v5 Definitions and 2.4 (#526): garbo's value for n turns after a nobarf morning,
//   G(n) = n x VOA + e(n) + b x min(r n, 100 - bones dropped today - bones planned for room fights) - ticket, G(0) = 0,
// with e(n) rising linearly from 0 to the extras at n >= 10. The eight-argument form is the definition. The
// four-argument form is what the split calls: it applies smmDCSGarboNow, which the labyrinth sets each time it
// reads garbo's terms (smmDCLOutsideNow: crimboBoneValue, the stored bone rate and _knuckleboneDrops). Unset, as it
// is by default and in the pure tests, it gives the pre-P6 value: flat extras and no bone term.
int kSmmDCSExtrasRampTurns=10;
int kSmmDCSBoneDailyCap=100;
record SmmDCSGarboModel{boolean on;float bone;float rate;int room;int ramp;};
SmmDCSGarboModel smmDCSGarboNow;
float smmDCSExtrasAtFrom(int n,float ex,int ramp){float e=max(0.0,ex);return n<=0?0.0:((ramp<=0||n>=ramp)?e:e*n/ramp);}
int smmDCSBoneRoomFrom(int dropped,int planned){return max(0,kSmmDCSBoneDailyCap - max(0,dropped) - max(0,planned));}
float smmDCSBoneTermFrom(int n,float b,float r,int room){return n<=0?0.0:max(0.0,b)*min(max(0.0,r)*n,max(0,room).to_float());}
float smmDCSGarboValueFrom(int n,float v,float ex,float tk,float b,float r,int room,int ramp){return n<=0?0.0:n*max(0.0,v)+smmDCSExtrasAtFrom(n,ex,ramp)+smmDCSBoneTermFrom(n,b,r,room) - max(0.0,tk);}
SmmDCSGarboModel smmDCSGarboModelFrom(float b,float r,int dropped,int planned){return new SmmDCSGarboModel(true,max(0.0,b),max(0.0,r),smmDCSBoneRoomFrom(dropped,planned),kSmmDCSExtrasRampTurns);}
float smmDCSGarboValueFrom(int n,float v,float ex,float tk){SmmDCSGarboModel m=smmDCSGarboNow;return m.on?smmDCSGarboValueFrom(n,v,ex,tk,m.bone,m.rate,m.room,m.ramp):smmDCSGarboValueFrom(n,v,ex,tk,0.0,0.0,0,0);}
float smmDCSBoneTermNow(int n){SmmDCSGarboModel m=smmDCSGarboNow;return m.on?smmDCSBoneTermFrom(n,m.bone,m.rate,m.room):0.0;}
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
// G(n)'s r (#526): bones a Barf turn on the last garbo.final of 30 turns or more, with the familiar out when garbo
// returned. Stored as day|turns|bones|familiar; r is 0 (no bone term) until one is stored.
int kSmmDCSBoneRateMinTurns=30;
record SmmDCSGarboBones{boolean ok;string day;int turns;int bones;string familiar;};
SmmDCSGarboBones smmDCSParseGarboBonesFrom(string raw){
SmmDCSGarboBones g;string [int] f=split_string(raw,"\\|");
if (count(f)!=4||f[0]==""||!is_integer(f[1])||!is_integer(f[2])||length(f[1])>=7||length(f[2])>=7) return g;
g.day=f[0];g.turns=f[1].to_int();g.bones=f[2].to_int();g.familiar=f[3];g.ok=g.turns>=kSmmDCSBoneRateMinTurns&&g.bones>=0;return g;
}
string smmDCSFormatGarboBones(string day,int turns,int bones,string fam){return day+"|"+max(0,turns)+"|"+max(0,bones)+"|"+replace_string(fam,"|","/");}
float smmDCSBoneRateFrom(SmmDCSGarboBones g){return (g.ok&&g.turns>0)?g.bones.to_float()/g.turns:0.0;}
boolean smmDCSBoneRateDueFrom(string task,string command,int turns){return task=="garbo.final"&&!smmDCSHasNoBarfFrom(command)&&turns>=kSmmDCSBoneRateMinTurns;}
// The split line's 2.4 fields (#526): supply (piles left on the shared list), tail (T beyond them), b, r with the
// garbo.final it came from, the bone term for garbo's T - k turns against the day's room, and the familiar (last,
// as its name has spaces). T, k, O, X and the ticket are already on the line.
string smmDCSSplitBoneLogFrom(int supply,SmmDCSplit s,SmmDCSGarboModel m,SmmDCSGarboBones g){
int n=max(0,s.turns - s.k);
return " supply="+max(0,supply)+" tail="+max(0,s.turns - max(0,supply))+" b="+(m.on?round(m.bone):0)+" r="+to_string(m.on?m.rate:0.0,"%.2f")
+(!m.on?" (no bone model: garbo runs nobarf or the split is not solved)":g.ok?" (garbo.final "+g.day+": "+g.bones+" bones in "+g.turns+" turns)":" (no garbo.final of "+kSmmDCSBoneRateMinTurns+"+ turns stored)")
+" garbo="+n+" bones="+round(m.on?smmDCSBoneTermFrom(n,m.bone,m.rate,m.room):0.0)+" room="+(m.on?m.room:0)
+" familiar="+(g.ok&&g.familiar!=""?g.familiar:"unknown");
}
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
// #404: accrued = own sales between earlier store runs on the same game day, added to the next day's measurement.
// An old 4-field entry reads as accrued 0; an entry is still written with 4 fields while accrued is 0.
record SmmDCSGemShop{int day;int shopAfter;int sales;int accrued;};
SmmDCSGemShop [int] smmDCSParseGemShopFrom(string r){
SmmDCSGemShop [int] m;
foreach i,en in split_string(r,";"){string [int] f=split_string(en,":");if (count(f)!=4&&count(f)!=5) continue;boolean ok=true;foreach j,x in f if (!is_integer(x)||length(x)>=10) ok=false;if (ok&&f[0].to_int()>0) m[f[0].to_int()]=new SmmDCSGemShop(f[1].to_int(),max(0,f[2].to_int()),max(-1,f[3].to_int()),count(f)==5?max(0,f[4].to_int()):0);}
return m;
}
string smmDCSFormatGemShop(SmmDCSGemShop [int] m){buffer o;foreach id,e in m{if (length(o)>0) o.append(";");o.append(id+":"+e.day+":"+e.shopAfter+":"+e.sales);if (e.accrued>0) o.append(":"+e.accrued);}return o.to_string();}
void smmDCSNoteGemShopFrom(SmmDCSGemShop [int] m,int id,int d,int b,int a){
if (id<=0) return;if (!(m contains id)){m[id]=new SmmDCSGemShop(d,max(0,a),-1,0);return;}
SmmDCSGemShop e=m[id];int sold=max(0,e.shopAfter - max(0,b));
if (d==e.day) e.accrued+=sold;
else {int el=d>e.day?d - e.day:(d<e.day&&e.day<96&&d>=0?d+96 - e.day:0);if (el>0&&(e.shopAfter>0||e.accrued>0)) e.sales=(sold+e.accrued)/el;e.accrued=0;}
e.day=d;e.shopAfter=max(0,a);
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

// ---------------------------------------------------------------------------
// PR-B2 (#392): P(e) part (b), store pricing, arbitrage, reserves, end of
// event and the free-kill baseline

record SmmDCSSink { string gem; string item; int gemCost; int reserveTarget; boolean completion; };
SmmDCSSink [int] smmDCSParseSinksFrom(string raw) {
	SmmDCSSink [int] out;
	foreach i, entry in split_string(raw, "\\|") {
		string [int] f = split_string(entry, ":");
		if (count(f) != 5 || f[0] == "" || f[1] == "" || !is_integer(f[2]) || !is_integer(f[3])) continue;
		if (length(f[2]) >= 7 || length(f[3]) >= 8 || (f[4] != "completion" && f[4] != "resale")) continue;
		int cost = f[2].to_int(); int target = f[3].to_int();
		if (cost <= 0 || target <= 0) continue;
		out[count(out)] = new SmmDCSSink(f[0], f[1], cost, target, f[4] == "completion");
	}
	return out;
}
float smmDCSSinkGemValueFrom(float itemValue, int gemCost) { return gemCost <= 0 || itemValue <= 0.0 ? 0.0 : itemValue * 0.95 / gemCost; }
boolean smmDCSSinkEligibleFrom(boolean completion, float volumePerDay) { return completion || volumePerDay >= 1.0; }
int smmDCSSinkSegAddFrom(int [int] segCap, float [int] segVal, int outstanding, int eligibleCap, float value) {
	int o = max(0, outstanding); int e = min(max(0, eligibleCap), o);
	if (e > 0) { int n = count(segCap); segCap[n] = e; segVal[n] = value; }
	if (o > e) { int n = count(segCap); segCap[n] = o - e; segVal[n] = 0.0; }
	return o;
}
int smmDCSSinkCapacityFrom(int reserveTarget, int heldForIt, int gemCost, int copies) {
	int held = max(0, heldForIt);
	return max(0, min(reserveTarget - held, max(0, gemCost) * max(0, copies) - held));
}
float kSmmDCSSinkDayDiscount = 0.01;
float smmDCSSinkFactorFrom(int capacity, float yieldPerDay, int daysToDeadline, float dayDiscount) {
	if (capacity <= 0 || yieldPerDay <= 0.0) return 0.0;
	int days = ceil(capacity / yieldPerDay);
	if (days > daysToDeadline) return 0.0;
	float f = 1.0;
	for (int d = 0; d < days; d++) f *= (1.0 - max(0.0, dayDiscount));
	return f;
}
float smmDCSGemBatchSegFrom(float gems, int museumNeed, float replacement, int [int] segCap, float [int] segVal, float ask) {
	float g = max(0.0, gems); float museum = min(g, max(0, museumNeed).to_float());
	float left = g - museum; float total = museum * max(replacement, ask);
	for (int i = 0; i < count(segCap); i++) {
		if (!(segCap contains i) || left <= 0.0) break;
		float take = min(left, max(0, segCap[i]).to_float());
		total += take * max((segVal contains i) ? segVal[i] : 0.0, ask);
		left -= take;
	}
	return total + left * ask;
}
float smmDCSGemBatchValueFrom(float gems, int museumNeed, float replacement, int sinkCapacity, float sinkValue, float ask) {
	int [int] c = {0: sinkCapacity}; float [int] v = {0: sinkValue};
	return smmDCSGemBatchSegFrom(gems, museumNeed, replacement, c, v, ask);
}
void smmDCSSegTakeFrom(int [string, int] segCap, string elem, int n) {
	int left = max(0, n); int segs = (segCap contains elem) ? count(segCap[elem]) : 0;
	for (int i = 0; i < segs && left > 0; i++) {
		if (!(segCap[elem] contains i)) break;
		int take = min(left, max(0, segCap[elem][i]));
		segCap[elem][i] = max(0, segCap[elem][i]) - take;
		left -= take;
	}
}
int [int] smmDCSSegCapOf(int [string, int] segCap, string elem) { int [int] out; if (segCap contains elem) foreach i, c in segCap[elem] out[i] = c; return out; }
float [int] smmDCSSegValOf(float [string, int] segVal, string elem) { float [int] out; if (segVal contains elem) foreach i, v in segVal[elem] out[i] = v; return out; }
int smmDCSResaleCopiesFrom(float weekDailyVolume, int days, int gemCost) {
	int d = max(1, days); int copies = floor(max(0.0, weekDailyVolume) * d / 4.0);
	return gemCost >= 1000 ? min(copies, d) : copies;
}
int smmDCSStoreAskFrom(float trailing, int mallPrice, int ownShop, int ownSales, int defaultAsk) {
	if (mallPrice <= 0) return defaultAsk;
	if (ownShop > max(0, ownSales) || trailing > mallPrice) {
		int t = trailing > 0.0 ? floor(trailing) : mallPrice;
		return max(min(t, mallPrice - 1), (mallPrice * 9 + 9) / 10);
	}
	return defaultAsk;
}
boolean smmDCSStoreListOkFrom(int ask, float shadowPrice) { return ask > 0 && ask >= shadowPrice; }
float kSmmDCSMallFee = 0.0;
boolean smmDCSArbitrageOkFrom(float itemAsk, int gemCount, float gemShadowPrice, float fee, float margin) {
	return itemAsk > 0.0 && gemCount > 0 && gemShadowPrice > 0.0 && itemAsk * (1.0 - max(0.0, fee)) >= gemCount * gemShadowPrice * (1.0 + max(0.0, margin));
}
int smmDCSArbitrageCapFrom(int dailyVolume, int gemCount) { int cap = max(0, dailyVolume) / 4; return gemCount >= 1000 ? min(cap, 1) : cap; }
int smmDCSArbitrageSalesFrom(int baseSales, int dailyVolume, int gemCount, boolean arbitrageOn) {
	int base = max(0, baseSales); return arbitrageOn ? min(base, smmDCSArbitrageCapFrom(dailyVolume, gemCount)) : base;
}
boolean smmDCSStorePageEmptyFrom(string page, string storeName, string shopId) {
	if (page == "" || shopId == "" || !page.contains_text("</html>") || !page.contains_text(storeName)) return false;
	string ws = "(?:\"whichshop\"|'whichshop'|whichshop(?=[\\s/>]))";
	string sid = "(?:\"" + shopId + "\"|'" + shopId + "'|" + shopId + "(?=[\\s/>]))";
	boolean form = create_matcher("(?i)<input\\b[^>]*\\sname=" + ws + "[^>]*\\svalue=" + sid, page).find()
		|| create_matcher("(?i)<input\\b[^>]*\\svalue=" + sid + "[^>]*\\sname=" + ws, page).find();
	if (!form) return false;
	string low = page.to_lower_case();
	foreach bad in $strings[you can't, you don't, not available, isn't open, is closed, error, try again]
		if (low.contains_text(bad)) return false;
	return !low.contains_text("whichrow");
}
int smmDCSMakeWantFrom(int target, int salesAllowance, int made, int madeSales, int gapNow) {
	int s = max(0, salesAllowance); int t = max(0, target); int m = max(0, made); int ms = min(m, max(0, madeSales));
	return max(0, min(t - m, max(0, gapNow) + max(0, s - ms)));
}
int smmDCSMakeWantFrom(int target, int salesAllowance, int made, int gapNow) {
	return smmDCSMakeWantFrom(target, salesAllowance, made, made, gapNow);
}
int smmDCSDayNumberFrom(string d) {
	if (length(d) != 8 || !is_integer(d)) return 0;
	int y = d.substring(0, 4).to_int(); int m = d.substring(4, 6).to_int(); int dd = d.substring(6, 8).to_int();
	if (y < 1 || m < 1 || m > 12 || dd < 1) return 0;
	boolean leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
	int [int] mdays = { 1: 31, 2: 28, 3: 31, 4: 30, 5: 31, 6: 30, 7: 31, 8: 31, 9: 30, 10: 31, 11: 30, 12: 31 };
	if (dd > mdays[m] + ((m == 2 && leap) ? 1 : 0)) return 0;
	if (m <= 2) y -= 1;
	int era = y / 400; int yoe = y - era * 400; int mp = (m + 9) % 12;
	int doy = (153 * mp + 2) / 5 + dd - 1; int doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
	return era * 146097 + doe;
}
int smmDCSDaysBetweenFrom(string a, string b) {
	return (smmDCSDayNumberFrom(a) == 0 || smmDCSDayNumberFrom(b) == 0) ? 0 : (smmDCSDayNumberFrom(b) - smmDCSDayNumberFrom(a));
}
boolean smmDCSValidDateFrom(string d) { return smmDCSDayNumberFrom(d) > 0; }
boolean smmDCSEventEndedFrom(string today, string closingDate, boolean storeGone) {
	if (storeGone) return true;
	if (!smmDCSValidDateFrom(closingDate) || !smmDCSValidDateFrom(today)) return false;
	return smmDCSDayNumberFrom(today) >= smmDCSDayNumberFrom(closingDate);
}
int smmDCSSinkReserveFrom(int heldGems, int approvedTarget, boolean eventEnded) {
	return eventEnded ? 0 : min(max(0, heldGems), max(0, approvedTarget));
}
int [int] smmDCSSinkHeldFrom(int spare, int alreadyHeld, int [int] targets) {
	int [int] out; int left = max(0, spare - max(0, alreadyHeld));
	foreach i, t in targets { out[i] = min(left, max(0, t)); left -= out[i]; }
	return out;
}
float smmDCSWeekDailyVolumeFrom(int [string] volumeByDay, string today) {
	int anchor = smmDCSDayNumberFrom(today) - 1;
	if (anchor < 0) { anchor = 0; foreach d in volumeByDay anchor = max(anchor, smmDCSDayNumberFrom(d)); }
	if (anchor <= 0) return 0.0;
	int sum = 0;
	foreach d, v in volumeByDay { int n = smmDCSDayNumberFrom(d); if (n > 0 && anchor - n >= 0 && anchor - n <= 6) sum += max(0, v); }
	return sum / 7.0;
}
float smmDCSSpendValueFrom(int spare, int alreadyHeld, int [int] targets, int [int] usableCaps, float [int] sinkVals, int n, float ask) {
	if (n <= 0) return 0.0;
	int [int] before = smmDCSSinkHeldFrom(spare, alreadyHeld, targets);
	int [int] after = smmDCSSinkHeldFrom(max(0, spare - n), alreadyHeld, targets);
	float total = 0.0; int lost = 0;
	foreach i, b in before {
		int cap = (usableCaps contains i) ? max(0, usableCaps[i]) : max(0, targets[i]);
		int l = min(n - lost, max(0, min(b, cap) - min(after[i], cap)));
		float v = sinkVals contains i ? sinkVals[i] : 0.0;
		total += l * max(v, ask); lost += l;
	}
	return (total + (n - lost) * ask) / n;
}
float smmDCSSpendValueFrom(int spare, int alreadyHeld, int [int] targets, float [int] sinkVals, int n, float ask) {
	return smmDCSSpendValueFrom(spare, alreadyHeld, targets, targets, sinkVals, n, ask);
}
int smmDCSFkBaselineFrom(int current, float sandwormEv, int drumPrice, float tolerance) {
	if (sandwormEv <= 0.0 || current <= 0) return current;
	float cand = max(0.0, sandwormEv - max(0, drumPrice));
	float diff = cand - current; if (diff < 0.0) diff = -diff;
	return diff > tolerance * current ? round(cand) : current;
}
boolean smmDCSNobarfFenceFrom(string garboCommand, boolean switchOn) {
	return switchOn && create_matcher("(?i)\\bnobarf\\b", garboCommand).find();
}
float kSmmDCSPlanCautious = 1000000000000000.0;
boolean smmDCSPlanCautiousFrom(float lambda) { return lambda >= kSmmDCSPlanCautious * 0.5; }
int smmDCSPoolFrom(float [int] vals, int [int] idx, int c, float [int] bSum, int [int] bLen) {
	int nb = 0;
	for (int k = 0; k < c; k++) {
		bSum[nb] = vals[idx[k]]; bLen[nb] = 1; nb += 1;
		while (nb >= 2 && bSum[nb - 1] / bLen[nb - 1] > bSum[nb - 2] / bLen[nb - 2] + 0.000001) {
			bSum[nb - 2] += bSum[nb - 1]; bLen[nb - 2] += bLen[nb - 1]; nb -= 1;
		}
	}
	return nb;
}
int smmDCSPlanSubsetFrom(float [int] vals, int [int] idx, float lambda, int maxPerElem) {
	int n = count(idx); boolean hasRise = false;
	for (int k = 1; k < n; k++) if (vals[idx[k]] > vals[idx[k - 1]] + 0.000001) { hasRise = true; break; }
	int lim = (maxPerElem > 0 && hasRise) ? min(n, maxPerElem) : n;
	int c = 0;
	if (!smmDCSPlanCautiousFrom(lambda)) {
		float run = 0.0; float best = 0.0;
		for (int k = 0; k < lim; k++) {
			run += vals[idx[k]] - lambda;
			if (run >= best - 0.001) { best = max(best, run); c = k + 1; }
		}
	}
	float [int] bSum; int [int] bLen;
	int nb = smmDCSPoolFrom(vals, idx, c, bSum, bLen);
	int pos = 0; float prev = 0.0;
	for (int b = 0; b < nb; b++) {
		float avg = bSum[b] / bLen[b];
		for (int j = 0; j < bLen[b]; j++) { vals[idx[pos]] = avg; pos += 1; }
		prev = avg;
	}
	if (lim < n && c == lim && nb > 0) prev = max(0.0, prev - 0.01);
	float slack = 0.0; boolean first = c == 0;
	for (int k = c; k < n; k++) {
		float raw = vals[idx[k]];
		float v = first ? raw : min(prev, raw + slack);
		slack += raw - v; vals[idx[k]] = v; prev = v; first = false;
	}
	return c;
}
int smmDCSPlanSubsetFrom(float [int] vals, int [int] idx, float lambda) { return smmDCSPlanSubsetFrom(vals, idx, lambda, 0); }
void smmDCSSafeSubsetFrom(float [int] vals, int [int] idx) { smmDCSPlanSubsetFrom(vals, idx, kSmmDCSPlanCautious); }
float [int] smmDCSPlanSeqFrom(float [int] vals, float lambda) {
	float [int] out; int [int] idx;
	foreach i, v in vals { out[i] = v; idx[count(idx)] = i; }
	smmDCSPlanSubsetFrom(out, idx, lambda); return out;
}
float [int] smmDCSSafeSeqFrom(float [int] vals) { return smmDCSPlanSeqFrom(vals, kSmmDCSPlanCautious); }
void smmDCSPlanSlopesCapFrom(float [int] vals, int [int] idx, int maxPrefix, float [int] slopesOut, int [int] capsOut) {
	float [int] bSum; int [int] bLen; int n = count(idx);
	int nb = smmDCSPoolFrom(vals, idx, n, bSum, bLen); int start = 0;
	for (int b = 0; b < nb; b++) {
		if (bLen[b] >= 2) {
			int k = count(slopesOut); slopesOut[k] = bSum[b] / bLen[b]; capsOut[k] = 0;
			int limP = min(start + bLen[b] - 1, min(max(0, maxPrefix), start + 20));
			for (int p = max(2, start + 2); p <= limP; p++) {
				float [int] pSum; int [int] pLen;
				int pnb = smmDCSPoolFrom(vals, idx, p, pSum, pLen);
				if (pnb > 0 && pLen[pnb - 1] >= 2) { int pk = count(slopesOut); slopesOut[pk] = pSum[pnb - 1] / pLen[pnb - 1]; capsOut[pk] = p; }
			}
		}
		start += bLen[b];
	}
}
void smmDCSPlanSlopesFrom(float [int] vals, int [int] idx, float [int] out) { int [int] unusedCaps; smmDCSPlanSlopesCapFrom(vals, idx, 0, out, unusedCaps); }
float smmDCSPlanRoundFrom(float lambda) { return smmDCSPlanCautiousFrom(lambda) ? kSmmDCSPlanCautious : floor(max(0.0, lambda) * 1000.0 + 0.000001) / 1000.0; }
string smmDCSFormatPlanFrom(string id, float lambda, int maxPerElem) {
	if (smmDCSPlanCautiousFrom(lambda)) return id + "|cautious";
	string base = id + "|" + round(max(0.0, lambda) * 1000.0);
	return maxPerElem > 0 ? (base + "|" + maxPerElem) : base;
}
string smmDCSFormatPlanFrom(string id, float lambda) { return smmDCSFormatPlanFrom(id, lambda, 0); }
float smmDCSParsePlanFrom(string raw, string id) {
	if (id == "" || !raw.starts_with(id + "|")) return kSmmDCSPlanCautious;
	string [int] parts = split_string(raw.substring(length(id) + 1), "\\|");
	string v = count(parts) > 0 ? parts[0] : "";
	return (!is_integer(v) || length(v) >= 16 || v.to_int() < 0) ? kSmmDCSPlanCautious : (v.to_int() / 1000.0);
}
int smmDCSParsePlanCapFrom(string raw, string id) {
	if (id == "" || !raw.starts_with(id + "|")) return 0;
	string [int] parts = split_string(raw.substring(length(id) + 1), "\\|");
	return (count(parts) < 2 || !is_integer(parts[1]) || length(parts[1]) >= 7) ? 0 : max(0, parts[1].to_int());
}
float [int] smmDCSVeinValuesSegFrom(string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement, int [string, int] segCap, float [string, int] segVal) {
	float [int] out; int [string] left; int [string, int] capLeft;
	foreach e, n in museumNeed left[e] = max(0, n);
	foreach e, i, c in segCap capLeft[e, i] = max(0, c);
	foreach i, elem in veinElems {
		if (elem == "" || !(ask contains elem)) { out[i] = -1.0; continue; }
		int need = left contains elem ? left[elem] : 0; float repl = replacement contains elem ? replacement[elem] : 0.0;
		out[i] = smmDCSGemBatchSegFrom(kSmmDCSVeinGems, need, repl, smmDCSSegCapOf(capLeft, elem), smmDCSSegValOf(segVal, elem), ask[elem]);
		int g = kSmmDCSVeinGems.to_int(); int fromMuseum = min(need, g);
		left[elem] = max(0, need - g); smmDCSSegTakeFrom(capLeft, elem, g - fromMuseum);
	}
	boolean [string] elems;
	foreach i, elem in veinElems if (out[i] >= 0.0) elems[elem] = true;
	foreach e in elems {
		int [int] idx; foreach i, elem in veinElems if (elem == e && out[i] >= 0.0) idx[count(idx)] = i;
		smmDCSSafeSubsetFrom(out, idx);
	}
	return out;
}
float [int] smmDCSVeinValuesFrom(string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement, int [string] sinkCap, float [string] sinkVal) {
	int [string, int] c; float [string, int] v;
	foreach e, n in sinkCap c[e, 0] = n; foreach e, x in sinkVal v[e, 0] = x;
	return smmDCSVeinValuesSegFrom(veinElems, ask, museumNeed, replacement, c, v);
}
