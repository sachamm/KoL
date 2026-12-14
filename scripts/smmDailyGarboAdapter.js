"use strict";

// Cooperative instrumentation of garbo's CommonJS kolmafia import, not a
// sandbox. Never mutate Mafia's sealed native exports or fall back to raw garbo.
function integer(value) {
  return typeof value === "number" && isFinite(value) && Math.floor(value) === value && Math.abs(value) <= 2147483647;
}

function automaticBuyLimit(configured) {
  const match = typeof configured === "string" && /^(-?)([0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE]([+-]?[0-9]+))?$/.exec(configured);
  if (!match) throw new Error("smmDaily: invalid automatic buy price limit");
  const amount = Number(configured);
  if (!isFinite(amount) || amount < -2147483648 || amount > 2147483647)
    throw new Error("smmDaily: invalid automatic buy price limit");
  // Underflow of a nonzero amount must never become the zero/default sentinel.
  if (amount === 0 && /[1-9]/.test(match[2])) return match[1] === "-" ? -1 : 0;
  if (amount < 0) return -1;
  if (amount === 0) return 20000;
  // Floor decimal digits directly: binary rounding must not turn a ceiling
  // just below one Meat into permission to spend one Meat.
  const digits = match[2].replace(".", ""), first = digits.search(/[1-9]/);
  const dot = match[2].indexOf(".");
  const places = (dot < 0 ? match[2].length : dot) + (match[3] ? Number(match[3]) : 0) - first;
  if (places <= 0) return 0;
  if (places > 10) throw new Error("smmDaily: invalid automatic buy price limit");
  let whole = digits.substring(first, first + places);
  while (whole.length < places) whole += "0";
  const limit = Number(whole);
  if (!integer(limit)) throw new Error("smmDaily: invalid automatic buy price limit");
  return limit;
}
exports.automaticBuyLimit = automaticBuyLimit;

exports.createModule = function (native, policy) {
  const wrapped = {};
  Object.getOwnPropertyNames(native).forEach(function (name) { wrapped[name] = native[name]; });
  wrapped.buy = function () {
    const args = Array.prototype.slice.call(arguments);
    policy.ready();
    // Coinmasters spend their own currencies; keep the native overload. This
    // adapter does not choose which scarce currencies garbo should spend.
    if (args.length === 3 && args[0] instanceof native.Coinmaster) return native.buy.apply(native, args);
    let item, quantity;
    if (args[0] instanceof native.Item) {
      item = args[0]; quantity = args.length === 1 ? 1 : args[1];
    } else {
      quantity = args[0]; item = args[1];
    }
    if (args.length < 1 || args.length > 3 || !(item instanceof native.Item) || !integer(quantity)
        || (args.length === 3 && !integer(args[2]))) throw new Error("smmDaily: unsupported direct buy arguments");
    if (quantity <= 0) return args.length === 3 ? 0 : true;
    const bought = policy.buy(quantity, item, args.length === 3 ? args[2] : 0);
    if (!integer(bought) || bought < 0 || bought > quantity) throw new Error("smmDaily: invalid guarded buy result");
    return args.length === 3 ? bought : bought === quantity;
  };
  wrapped.retrieveItem = function () {
    const args = Array.prototype.slice.call(arguments);
    policy.ready();
    let item, quantity;
    if (args[0] instanceof native.Item) {
      item = args[0]; quantity = args.length === 1 ? 1 : args[1];
    } else {
      quantity = args[0]; item = args[1];
    }
    if (args.length < 1 || args.length > 2 || !(item instanceof native.Item) || !integer(quantity))
      throw new Error("smmDaily: unsupported retrieveItem arguments");
    if (quantity <= 0 || item === native.Item.get("none")) return true; // native no-op conventions
    const accessible = native.availableAmount(item);
    if (!integer(accessible) || accessible < 0) throw new Error("smmDaily: invalid accessible item count");
    const missing = Math.max(0, quantity - accessible);
    if (missing > 0) {
      // Respect ownership-only retrieval and restrictive automatic-source
      // settings. The direct-buy bridge cannot promise an NPC-only seller.
      if (native.getProperty("autoSatisfyWithMall") !== "true" || native.getProperty("autoSatisfyWithNPCs") !== "true") return false;
      const limit = automaticBuyLimit(native.getProperty("autoBuyPriceLimit"));
      if (limit <= 0) return false;
      policy.buy(missing, item, limit);
      policy.ready();
    }
    if (native.itemAmount(item) >= quantity) return true;
    // No native retrieval with a deficit: it could buy or recursively source
    // crafting inputs outside the direct-buy guard. Recheck after the buy.
    if (native.availableAmount(item) < quantity) return false;
    const settings = ["autoSatisfyWithMall", "autoSatisfyWithNPCs", "autoSatisfyWithCoinmasters", "buyScript", "autoBuyPriceLimit"];
    const saved = settings.map(function (name) { return native.getProperty(name); });
    try {
      native.setProperty("autoSatisfyWithMall", "false");
      native.setProperty("autoSatisfyWithNPCs", "false");
      native.setProperty("autoSatisfyWithCoinmasters", "false");
      native.setProperty("buyScript", "");
      // Zero is a native default-reset sentinel, not a no-purchase ceiling.
      native.setProperty("autoBuyPriceLimit", "-1");
      policy.ready();
      if (native.availableAmount(item) < quantity) return false;
      const retrieved = native.retrieveItem(quantity, item);
      policy.ready();
      return retrieved;
    } finally {
      for (let i = settings.length - 1; i >= 0; i--) native.setProperty(settings[i], saved[i]);
    }
  };
  let heldItem = null, heldRun = 0;
  ["use", "eat", "drink", "overdrink", "chew"].forEach(function (name) {
    if (typeof native[name] !== "function") return;
    wrapped[name] = function () {
      const args = Array.prototype.slice.call(arguments);
      policy.ready();
      let item, quantity;
      if (args[0] instanceof native.Item) {
        item = args[0]; quantity = args.length === 1 ? 1 : args[1];
      } else {
        quantity = args[0]; item = args[1];
      }
      if (args.length < 1 || args.length > 2 || !(item instanceof native.Item) || !integer(quantity))
        throw new Error("smmDaily: unsupported " + name + " arguments");
      if (quantity <= 0 || item === native.Item.get("none")) return true;
      function finish(result) {
        if (name === "use" && policy.afterUse) policy.afterUse(item, result);
        return result;
      }
      if (!policy.consume(quantity, item, name === "use")) {
        if (policy.held) policy.held(item);
        // A garbo task that only ends once the item is consumed asks again
        // forever (2026-11-30: Turn Gen/Sausage looped on a held magical
        // sausage). The fifth refusal in a row for one item ends the run.
        heldRun = heldItem === item ? heldRun + 1 : 1;
        heldItem = item;
        if (heldRun >= 5)
          throw new Error("smmDaily: garbo asked " + heldRun + " times in a row to " + name + " " + item + ", which is kept for the Museum; stopping instead of looping. To let garbo spend it: ash set_property(\"smm.IR.museumSpend.\" + to_int($item[" + item + "]), \"true\")");
        return finish(false);
      }
      heldItem = null; heldRun = 0;
      // Supplying the finished item first prevents implicit native sourcing
      // inside these consumption calls from escaping the purchase guard.
      // Bare Mafia JS items do not expose ASH proxy-record metadata reliably.
      const needed = policy.consumptionQuantity(quantity, item, name === "use");
      if (!integer(needed) || needed < 1 || needed > quantity) throw new Error("smmDaily: invalid consumption quantity");
      if (!wrapped.retrieveItem(needed, item)) return finish(false);
      policy.ready();
      const result = native[name](quantity, item);
      policy.ready();
      return finish(result);
    };
  });
  if (typeof native.create === "function") wrapped.create = function () {
    const args = Array.prototype.slice.call(arguments);
    policy.ready();
    const item = args[0] instanceof native.Item ? args[0] : args[1];
    const quantity = args[0] instanceof native.Item ? (args.length === 1 ? 1 : args[1]) : args[0];
    if (args.length < 1 || args.length > 2 || !(item instanceof native.Item) || !integer(quantity))
      throw new Error("smmDaily: unsupported create arguments");
    if (quantity <= 0 || item === native.Item.get("none")) return true;
    const settings = ["autoSatisfyWithMall", "autoSatisfyWithNPCs", "autoSatisfyWithCoinmasters", "autoSatisfyWithStash", "autoSatisfyWithShop", "autoSatisfyWithCloset", "autoSatisfyWithStorage", "buyScript", "autoBuyPriceLimit"];
    const saved = settings.map(function (name) { return native.getProperty(name); });
    try {
      settings.forEach(function (name) { native.setProperty(name, name === "buyScript" ? "" : name === "autoBuyPriceLimit" ? "-1" : "false"); });
      policy.ready();
      if (!policy.craft || !policy.craft(quantity, item)) {
        if (policy.craftPurchase && policy.craftPurchase(quantity, item, automaticBuyLimit(saved[settings.indexOf("autoBuyPriceLimit")]))) {
          policy.ready();
          return true;
        }
        throw new Error("smmDaily: crafting held for " + item + "; no verified free recipe or affordable finished substitute");
      }
      policy.ready();
      const result = native.create(quantity, item);
      policy.ready();
      return result;
    } finally {
      for (let i = settings.length - 1; i >= 0; i--) native.setProperty(settings[i], saved[i]);
    }
  };
  if (typeof native.craft === "function") wrapped.craft = function () {
    policy.ready();
    throw new Error("smmDaily: unsupported native craft overload; use guarded finished-item creation");
  };
  return wrapped;
};

// Why one of garbo's diet steps may be skipped instead of ending the whole run,
// or "" to let the error stand. Only the two refusals this guard causes:
// libram's acquire finding no copy within the price cap, and a consumption the
// Museum guard held (garbo throws a plain string after a false eat/drink/chew).
function dietSkipReason(error, heldItem) {
  const text = String(error && typeof error === "object" && "message" in error ? error.message : error);
  if (/^Failed to purchase sufficient quantities of .+ from the mall\.$/.test(text))
    return "no copy within the price cap";
  if (heldItem && /^Failed to (?:eat|drink|chew) safely$/.test(text)) return "its owned copies are kept for the Museum";
  return "";
}
exports.dietSkipReason = dietSkipReason;

exports.loadWorker = function (source, wrapped, routeEligible, gardenEligible, drumEligible, evidence, dietGuard) {
  if (typeof source !== "string" || source.trim() === "") throw new Error("smmDaily: garbo source is missing");
  const module = { exports: {} };
  // Return the bundle's actual zone objects, without rewriting its selector
  // or changing its prices. The optional hook is checked before main can run.
  const hookSource = [
    ";return {",
    "zones: typeof itemStealZones === 'undefined' ? null : itemStealZones,",
    "garden: typeof refreshBlackRoseGardenMonsters === 'function' && typeof cachedBlackRoseGardenMonsters !== 'undefined' ? {tasks:typeof FreeFightTasks === 'undefined' ? null : FreeFightTasks, refresh:refreshBlackRoseGardenMonsters, replace:function(fn){refreshBlackRoseGardenMonsters=fn;}, clear:function(){cachedBlackRoseGardenMonsters=[];}} : null,",
    "worms: typeof SandwormTasks !== 'undefined' && typeof SANDWORM_TASK_DEFINITIONS !== 'undefined' && typeof DEFAULT_SANDWORM_TASK !== 'undefined' && typeof sandwormValue === 'function' ? {tasks:SandwormTasks, definitions:SANDWORM_TASK_DEFINITIONS, action:DEFAULT_SANDWORM_TASK.do, cap:function(){return sandwormValue()-1;}, invalidate:function(){_hasWorms=undefined;}} : null,",
    "diet: typeof consumeSafe === 'function' && typeof runDiet === 'function' && typeof globalOptions !== 'undefined' && typeof shrugBadEffects === 'function' ? {consume:consumeSafe, replace:function(fn){consumeSafe=fn;}, run:runDiet, replaceRun:function(fn){runDiet=fn;}, finish:function(){globalOptions.dietCompleted=true;shrugBadEffects();}} : null,",
    "phases: typeof freeFights === 'function' && typeof dailyFights === 'function' && typeof runGarboFarmQuests === 'function' ? {free:freeFights,copy:dailyFights,paid:runGarboFarmQuests,replace:function(key,fn){if(key==='free')freeFights=fn;else if(key==='copy')dailyFights=fn;else if(key==='paid')runGarboFarmQuests=fn;}} : null",
    "};"
  ].join("\n");
  const hooks = Function("require", "module", "exports", source + "\n" + hookSource)(function (name) {
    if (name !== "kolmafia") throw new Error("smmDaily: unsupported garbo dependency: " + name);
    return wrapped;
  }, module, module.exports);
  if (typeof module.exports.main !== "function") throw new Error("smmDaily: garbo has no CommonJS main export");
  if (routeEligible !== undefined) {
    const zones = hooks.zones;
    if (typeof routeEligible !== "function" || !Array.isArray(zones) || !wrapped.Location)
      throw new Error("smmDaily: unsupported garbo item-steal eligibility hook");
    const target = wrapped.Location.get("The Stately Pleasure Dome");
    const matches = zones.filter(function (zone) { return zone && zone.location === target; });
    if (matches.length !== 1 || typeof matches[0].isOpen !== "function"
        || typeof matches[0].openCost !== "function" || typeof matches[0].preReq !== "function")
      throw new Error("smmDaily: unsupported garbo absinthe route shape");
    const zone = matches[0], original = zone.isOpen;
    zone.isOpen = function () { return original.apply(this, arguments) && routeEligible(zone.location); };
  }
  if (gardenEligible !== undefined) {
    if (typeof gardenEligible !== "function" || !hooks.garden)
      throw new Error("smmDaily: unsupported garbo Black Rose Garden hook");
    const garden = hooks.garden;
    if (!Array.isArray(garden.tasks)) throw new Error("smmDaily: missing garbo garden task list");
    const plants = garden.tasks.filter(function (task) { return task && task.name === "Plant Black Rose Garden"; });
    if (plants.length !== 1 || typeof plants[0].ready !== "function" || typeof plants[0].do !== "function"
        || typeof plants[0].completed !== "function" || plants[0].spendsTurn !== false)
      throw new Error("smmDaily: unsupported garbo garden planting task");
    const plant = plants[0], ready = plant.ready;
    plant.ready = function () { return ready.apply(this, arguments) && gardenEligible(); };
    garden.replace(function () {
      if (!gardenEligible()) { garden.clear(); return; }
      return garden.refresh.apply(this, arguments);
    });
  }
  if (drumEligible !== undefined) {
    const worms = hooks.worms;
    if (typeof drumEligible !== "function" || !worms || !Array.isArray(worms.tasks)
        || !Array.isArray(worms.definitions) || typeof worms.action !== "function")
      throw new Error("smmDaily: unsupported garbo sandworm hook");
    const carriers = worms.tasks.filter(function (task) { return task && task.do === worms.action; });
    const seen = new Set();
    if (!carriers.length) throw new Error("smmDaily: missing garbo drum-machine tasks");
    carriers.forEach(function (task) {
      const definitions = worms.definitions.filter(function (entry) { return entry && entry.name === task.name; });
      if (seen.has(task.name) || definitions.length !== 1 || typeof task.ready !== "function"
          || typeof task.completed !== "function" || task.spendsTurn !== false
          || typeof definitions[0].ready !== "function" || typeof definitions[0].combatCount !== "function")
        throw new Error("smmDaily: unsupported garbo drum-machine task shape");
      seen.add(task.name);
      // The estimate uses definitions; execution uses constructed task copies.
      // Instrument both, leaving custom carriers such as the quad tom alone.
      [task, definitions[0]].forEach(function (entry) {
        const ready = entry.ready;
        entry.ready = function () { return ready.apply(this, arguments) && drumEligible(entry.name, worms.cap()); };
      });
    });
    worms.invalidate();
  }
  if (evidence !== undefined) {
    if (!hooks.phases || typeof evidence.begin !== "function" || typeof evidence.end !== "function")
      throw new Error("smmDaily: unsupported garbo measurement phases");
    ["free", "copy", "paid"].forEach(function (key) {
      const original = hooks.phases[key];
      hooks.phases.replace(key, function () {
        evidence.begin("garbo." + key);
        let completed = false;
        try { const result = original.apply(this, arguments); completed = true; return result; }
        finally { evidence.end("garbo." + key, completed); }
      });
    });
  }
  if (dietGuard !== undefined) {
    // A refused diet purchase must not end garbo: libram's acquire throws, and
    // garbo then runs no turns at all (2026-11-30, Sacramento wine). Skip that
    // one step; the rest of the diet and garbo's turns go on.
    const diet = hooks.diet;
    if (!diet || typeof dietGuard.heldCount !== "function" || typeof dietGuard.skipped !== "function")
      throw new Error("smmDaily: unsupported garbo diet hook");
    const consume = diet.consume, run = diet.run;
    let skips = 0;
    diet.replace(function (qty, item) {
      const before = dietGuard.heldCount();
      try { return consume.apply(this, arguments); }
      catch (error) {
        const reason = dietSkipReason(error, dietGuard.heldCount() > before);
        if (!reason) throw error;
        skips++;
        dietGuard.skipped(qty, item, reason);
      }
    });
    // With a step skipped, garbo's closing check finds an organ not full and
    // throws. That alone is expected: finish the diet the way garbo would.
    diet.replaceRun(function () {
      const before = skips;
      try { return run.apply(this, arguments); }
      catch (error) {
        const text = String(error && typeof error === "object" && "message" in error ? error.message : error);
        if (skips === before || text !== "Tried to fill our organs but couldn't!") throw error;
        diet.finish();
      }
    });
  }
  return module.exports.main;
};

exports.runWorker = function (worker, args, native, policy) {
  policy.ready();
  args = args || "";
  // Only the standard daily invocation (an optional -<turns> leave count and/or
  // the diet-ownership nodiet flag) has an implicit Barf strategy. Custom
  // arguments retain their meaning and never have a farming method replaced.
  const standard = /^(?:-\d+(?:\s+nodiet)?|nodiet(?:\s+-\d+)?)?$/i.test(args.trim());
  const hold = standard ? policy.barfHold() : "";
  const key = "_smm.daily.garboPaidHold";
  if (hold) {
    native.setProperty(key, hold); // durable before the partial worker can act
    native.print("smmDaily: paid farming held: " + hold + "; running garbo nobarf; the daily task remains unfinished", "orange");
  }
  worker(hold ? args + " nobarf" : args);
  policy.ready();
  // A partial worker may set garbo's own completion property. Keep our hold
  // until a subsequent standard paid invocation actually returns complete.
  if (standard && !hold && native.getProperty("_garboCompleted") !== "") native.setProperty(key, "");
};
