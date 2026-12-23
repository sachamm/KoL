"use strict";
// The production guarded-garbo entry point, scripts/smmDailyGarbo.js (#466),
// evaluated against stub kolmafia, bridge, adapter and evidence modules. Checks
// that every policy hook it hands the adapter calls the matching smmDailyBuyGuard
// function with the right arguments, and that nothing is wired unguarded.
// Never loads garbo and never calls a native game function.
const km = require("kolmafia");
const realAdapter = require("smmDailyGarboAdapter.js");
exports.main = function () {
  let checks = 0, failures = 0;
  function check(ok, message) { checks++; if (!ok) { failures++; km.print("FAIL: " + message); } }
  function throws(fn, message) { let caught = false; try { fn(); } catch (_) { caught = true; } check(caught, message); }
  function sameKeys(obj, want, message) {
    const got = Object.keys(obj).sort().join(","), expected = want.slice().sort().join(",");
    check(got === expected, message + ": got [" + got + "], expected [" + expected + "]");
  }

  const calls = [];
  const props = { autoBuyPriceLimit: "20000", "_smm.daily.garboDietSkipped": "" };
  const fakeKm = {
    getProperty: function (name) { return props[name] === undefined ? "" : props[name]; },
    setProperty: function (name, value) { props[name] = value; },
    fileToBuffer: function (path) { calls.push(["fileToBuffer", path]); return "FAKE GARBO SOURCE"; },
    print: function () {}
  };
  const bridgeNames = ["smmGuardBeginWorker", "smmGuardReady", "smmGuardBuy", "smmGuardCraft", "smmGuardCraftPurchase",
    "smmGuardConsume", "smmGuardConsumptionQuantity", "smmGuardAfterUse", "smmGuardItemStealEligible",
    "smmGuardBlackRoseEligible", "smmGuardSandwormEligible", "smmGuardBarfHold", "smmGuardEndWorker"];
  const bridge = {};
  bridgeNames.forEach(function (name) {
    bridge[name] = function () { const args = Array.prototype.slice.call(arguments); calls.push([name].concat(args)); return "ret:" + name; };
  });
  const evidence = {
    smmGarboEvidenceBegin: function (phase) { calls.push(["evidenceBegin", phase]); },
    smmGarboEvidenceEnd: function (phase, completed) { calls.push(["evidenceEnd", phase, completed]); }
  };
  let policy = null, native = null, loaded = null, ran = null, runThrows = false;
  const wrappedToken = { wrapped: true };
  const workerToken = function () {};
  const adapter = {
    automaticBuyLimit: realAdapter.automaticBuyLimit,
    createModule: function (n, p) { calls.push(["createModule"]); native = n; policy = p; return wrappedToken; },
    loadWorker: function () { loaded = Array.prototype.slice.call(arguments); return workerToken; },
    runWorker: function (worker, args, n, p) { ran = { worker: worker, args: args, native: n, policy: p }; if (runThrows) throw new Error("fixture worker abort"); }
  };
  const modules = { "kolmafia": fakeKm, "smmDailyBuyGuard.ash": bridge, "smmDailyGarboAdapter.js": adapter, "smmDailyGarboEvidence.ash": evidence };
  function load() {
    const source = String(km.fileToBuffer("scripts/smmDailyGarbo.js"));
    check(source.indexOf("exports.main") >= 0, "the production entry point was read");
    const module = { exports: {} };
    Function("require", "module", "exports", source)(function (name) {
      if (!(name in modules)) throw new Error("unexpected dependency " + name);
      return modules[name];
    }, module, module.exports);
    return module.exports.main;
  }
  function last(name) { for (let i = calls.length - 1; i >= 0; i--) if (calls[i][0] === name) return calls[i]; return null; }
  function same(a, b) { return JSON.stringify(a) === JSON.stringify(b); }

  const main = load();
  check(typeof main === "function", "smmDailyGarbo.js exports main");
  main("-10 nobarf");

  // Order: the worker begins before the adapter wraps anything; it ends last.
  check(calls[0][0] === "smmGuardBeginWorker", "smmGuardBeginWorker runs first");
  check(calls.findIndex(function (c) { return c[0] === "createModule"; }) > 0, "the module is wrapped after the worker begins");
  check(calls[calls.length - 1][0] === "smmGuardEndWorker", "smmGuardEndWorker runs last");
  check(native === fakeKm, "the adapter wraps the kolmafia module itself");

  // Every policy hook, and only these, each to its guard.
  sameKeys(policy, ["ready", "buy", "craft", "craftPurchase", "consume", "consumptionQuantity", "afterUse", "held"], "policy hooks");
  const it = { name: "seal tooth" };
  let mark = calls.length;
  policy.ready();
  check(calls.length === mark + 1 && same(calls[mark], ["smmGuardReady"]), "ready -> smmGuardReady");
  check(policy.buy(3, it, 120) === "ret:smmGuardBuy" && same(last("smmGuardBuy"), ["smmGuardBuy", 3, it, 120]), "buy -> smmGuardBuy(quantity, item, limit), result returned");
  check(policy.craft(2, it) === "ret:smmGuardCraft" && same(last("smmGuardCraft"), ["smmGuardCraft", 2, it]), "craft -> smmGuardCraft");
  check(policy.craftPurchase(1, it, 900) === "ret:smmGuardCraftPurchase" && same(last("smmGuardCraftPurchase"), ["smmGuardCraftPurchase", 1, it, 900]), "craftPurchase -> smmGuardCraftPurchase");
  check(policy.consume(4, it, true) === "ret:smmGuardConsume" && same(last("smmGuardConsume"), ["smmGuardConsume", 4, it, true, 20000]), "consume -> smmGuardConsume with the normalized autoBuyPriceLimit");
  props.autoBuyPriceLimit = "0";
  policy.consume(1, it, false);
  check(same(last("smmGuardConsume"), ["smmGuardConsume", 1, it, false, 20000]), "consume: a zero autoBuyPriceLimit is KoLmafia's 20000 default");
  props.autoBuyPriceLimit = "-1";
  policy.consume(1, it, false);
  check(same(last("smmGuardConsume"), ["smmGuardConsume", 1, it, false, -1]), "consume: a negative autoBuyPriceLimit forbids replacement buys");
  props.autoBuyPriceLimit = "abc";
  mark = calls.length;
  throws(function () { policy.consume(1, it, false); }, "consume: a malformed autoBuyPriceLimit throws instead of buying");
  check(calls.length === mark, "and never reaches smmGuardConsume");
  props.autoBuyPriceLimit = "20000";
  check(policy.consumptionQuantity(5, it, true) === "ret:smmGuardConsumptionQuantity" && same(last("smmGuardConsumptionQuantity"), ["smmGuardConsumptionQuantity", 5, it, true]), "consumptionQuantity -> smmGuardConsumptionQuantity");
  policy.afterUse(it, false);
  check(same(last("smmGuardAfterUse"), ["smmGuardAfterUse", it, false]), "afterUse -> smmGuardAfterUse");

  // loadWorker: garbo's own file, the wrapped module, and each eligibility hook.
  check(same(last("fileToBuffer"), ["fileToBuffer", "scripts/garbage-collector/garbo.js"]), "the worker source is the installed garbo bundle");
  check(loaded && loaded.length === 7 && loaded[0] === "FAKE GARBO SOURCE" && loaded[1] === wrappedToken, "loadWorker gets the bundle and the wrapped module");
  const route = loaded[2], garden = loaded[3], drum = loaded[4], measure = loaded[5], diet = loaded[6];
  check(route("Stately Pleasure Dome") === "ret:smmGuardItemStealEligible" && same(last("smmGuardItemStealEligible"), ["smmGuardItemStealEligible", "Stately Pleasure Dome"]), "route eligibility -> smmGuardItemStealEligible");
  check(garden() === "ret:smmGuardBlackRoseEligible" && same(last("smmGuardBlackRoseEligible"), ["smmGuardBlackRoseEligible", 20000]), "garden eligibility -> smmGuardBlackRoseEligible(autoBuyPriceLimit)");
  check(drum("shadow brick", 0) === "ret:smmGuardSandwormEligible" && same(last("smmGuardSandwormEligible"), ["smmGuardSandwormEligible", "shadow brick", 0]), "sandworm with no ceiling -> smmGuardSandwormEligible(name, 0)");
  drum("drum machine", 4999.9);
  check(same(last("smmGuardSandwormEligible"), ["smmGuardSandwormEligible", "drum machine", 4999]), "sandworm ceiling is floored, never rounded up");
  const before = calls.length;
  throws(function () { drum("drum machine", NaN); }, "a non-finite sandworm ceiling throws");
  throws(function () { drum("drum machine", "5000"); }, "a string sandworm ceiling throws");
  check(calls.length === before, "neither reaches the guard");
  sameKeys(measure, ["begin", "end"], "evidence hooks");
  measure.begin("barf"); measure.end("barf", true);
  check(same(last("evidenceBegin"), ["evidenceBegin", "barf"]) && same(last("evidenceEnd"), ["evidenceEnd", "barf", true]), "evidence hooks -> smmGarboEvidenceBegin/End");
  sameKeys(diet, ["heldCount", "skipped"], "diet guard hooks");
  const heldBefore = diet.heldCount();
  policy.held(); policy.held();
  check(diet.heldCount() === heldBefore + 2, "held consumptions are counted for the diet guard");
  diet.skipped(2, "Special Seasoning", "held for the Museum");
  diet.skipped(1, "pizza", "no price");
  check(props["_smm.daily.garboDietSkipped"] === "2 Special Seasoning: held for the Museum|1 pizza: no price", "diet skips are recorded in _smm.daily.garboDietSkipped");

  // runWorker: the worker, garbo's arguments, the kolmafia module and the run hooks.
  check(ran && ran.worker === workerToken && ran.args === "-10 nobarf" && ran.native === fakeKm, "runWorker gets the worker, the arguments and kolmafia");
  sameKeys(ran.policy, ["ready", "barfHold"], "run hooks");
  mark = calls.length;
  ran.policy.ready();
  check(calls.length === mark + 1 && same(calls[mark], ["smmGuardReady"]), "run ready -> smmGuardReady");
  check(ran.policy.barfHold() === "ret:smmGuardBarfHold", "barfHold -> smmGuardBarfHold");

  // A worker abort still ends the worker (the Pricegun answers are kept).
  calls.length = 0; runThrows = true;
  throws(function () { main(""); }, "a worker abort propagates");
  check(calls.length > 0 && calls[calls.length - 1][0] === "smmGuardEndWorker", "smmGuardEndWorker runs after a worker abort");

  km.print((failures ? "FAILED" : "PASS") + " smmDailyGarboWiringTest: " + (failures ? failures + " of " : "") + checks + " checks");
};
