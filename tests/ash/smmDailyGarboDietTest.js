"use strict";
// A refused diet purchase skips that one step instead of ending garbo
// (2026-11-30: no Sacramento wine within the cap stopped the whole run).
const km=require("kolmafia"), adapter=require("smmDailyGarboAdapter.js");
exports.main=function(){
  let checks=0,failures=0,events=[],held=0,skipped=[],organsFull=false;
  function check(ok,why){checks++;if(!ok){failures++;km.print("FAIL diet: "+why);}}
  function throws(fn,why){let caught=false;try{fn();}catch(_){caught=true;}check(caught,why);}
  const source=[
    "const km=require('kolmafia');",
    "var globalOptions={dietCompleted:false};",
    "function shrugBadEffects(){km.step('shrug');}",
    "function consumeSafe(qty,item){km.step('consume:'+item); var r=km.outcome(item); if(r==='buy') throw new Error('Failed to purchase sufficient quantities of '+item+' from the mall.'); if(r==='held'){km.hold(); throw 'Failed to drink safely';} if(r==='drink') throw 'Failed to drink safely'; if(r==='other') throw new Error('Unable to make a song slot for Ode to Booze!');}",
    "function runDiet(){ ['eggs','wine','pill'].forEach(function(i){consumeSafe(1,i);}); if(!km.full()) throw new Error(\"Tried to fill our organs but couldn't!\"); globalOptions.dietCompleted=true; }",
    "exports.main=function(){runDiet(); km.step('barf:'+globalOptions.dietCompleted); return 'done';};"
  ].join("\n");
  let outcomes={};
  const wrapped={step:function(id){events.push(id);},outcome:function(i){return outcomes[i]||"";},hold:function(){held++;},full:function(){return organsFull;}};
  const guard={heldCount:function(){return held;},skipped:function(q,i,why){skipped.push(i+":"+why);}};
  const worker=adapter.loadWorker(source,wrapped,undefined,undefined,undefined,undefined,guard);
  organsFull=true; worker();
  check(events.join("|")==="consume:eggs|consume:wine|consume:pill|barf:true" && skipped.length===0,"an ordinary diet is untouched");
  events=[];outcomes={wine:"buy"};organsFull=false;
  check(worker()==="done","a refused purchase does not end garbo");
  check(events.indexOf("consume:pill")>=0,"the rest of the diet still runs");
  check(skipped.length===1 && skipped[0].indexOf("wine:")===0,"the skipped step is reported");
  check(events.indexOf("shrug")>=0 && events.indexOf("barf:true")>=0,"the diet is finished as garbo would and the turns go on");
  events=[];skipped=[];outcomes={wine:"held"};
  check(worker()==="done" && skipped.length===1,"a Museum hold on a drink is skipped too");
  events=[];skipped=[];outcomes={wine:"drink"};
  throws(function(){worker();},"a failed drink the guard did not hold still stops garbo");
  events=[];skipped=[];outcomes={wine:"other"};
  throws(function(){worker();},"any other diet error still stops garbo");
  events=[];skipped=[];outcomes={};organsFull=false;
  throws(function(){worker();},"unfilled organs with nothing skipped still stop garbo");
  check(adapter.dietSkipReason(new Error("Failed to purchase sufficient quantities of Sacramento wine from the mall."),false)!=="","the live libram message is recognised");
  check(adapter.dietSkipReason("Failed to drink safely",false)==="","a plain failed drink is not excused");
  throws(function(){adapter.loadWorker(source.replace("function consumeSafe","function renamedSafe").replace("consumeSafe(1,i)","renamedSafe(1,i)"),wrapped,undefined,undefined,undefined,undefined,guard);},"a changed diet shape refuses loading");
  throws(function(){adapter.loadWorker(source,wrapped,undefined,undefined,undefined,undefined,{});},"an incomplete diet guard refuses loading");
  km.print((failures?"FAILED":"PASS")+" smmDailyGarboDietTest: "+checks+" checks");
};
