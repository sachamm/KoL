// Crimbo 2026 council plan v4 (#390), lane B (#392): the turn split, the
// outside value O, the extra-adventure value X and the gem shadow price P(e).
//
// Everything here is pure: no game reads, no preferences, no files. The live
// readers that feed it are in smmDailyCrimboLabyrinth.ash (smmDCL...Now), and
// the replay harness (#393) can import this file on its own.
//
// Definitions (#390):
// - Turn split. T = sober turns above the diet's stopAt minus the protected
//   turns; v1 >= v2 >= ... are the ranked labyrinth action values at P(e).
//   Choose k (labyrinth turns) to maximise sum(v1..vk) + G(T - k), where
//   G(n) = n x VOA + extras - ticket for n > 0 and G(0) = 0. garbo.final gets
//   T - k turns.
// - O = v_k of the chosen split (VOA when k = 0), never below 0: the stop and
//   spend-down floor.
// - X = the increase in the split's objective when T rises by one (by five,
//   divided by five, for chicken vapor).
// - P(e) part (a): the realisable ask, min(Pricegun daily average, mall price,
//   today's ask) less a haircut of 10% a day of own unsold stock beyond one day
//   of own sales, capped at 30%. Part (c): the Museum's missing copies are
//   worth their replacement cost, those copies only. Part (b), sink capacity,
//   comes with PR-B2.

// ---------------------------------------------------------------------------
// Kill switches (plan 1.7): smm.daily.<name>, on only when exactly "true".

string kSmmDCSwitchTurnSplit = "crimboTurnSplit";       // turn split, O, X, P(e), vein ranking (2.4-2.6)
string kSmmDCSwitchDietGems = "crimboDietGems";         // the diet buys A Demonic Store consumables with gems (3.1)
string kSmmDCSwitchResistBoost = "crimboResistBoost";   // resistance potions: 2.1's potion test (and 2.2 in PR-C)
string kSmmDCSwitchStorePricing = "crimboStorePricing"; // store/shop reserves (3.4's vapor rubies; 3.2 in PR-B2)
string kSmmDCSwitchArbitrage = "crimboArbitrage";       // 3.3 (PR-B2)

boolean smmDCSwitchOnFrom(string raw) { return raw == "true"; }

// ---------------------------------------------------------------------------
// The turn split

// G(n): garbo's value for n turns.
float smmDCSGarboValueFrom(int n, float voa, float extras, float ticket) {
	if (n <= 0) return 0.0;
	return n * max(0.0, voa) + max(0.0, extras) - max(0.0, ticket);
}

record SmmDCSplit {
	int turns;        // T
	int k;            // labyrinth turns
	float outside;    // O
	float objective;  // sum(v1..vk) + G(T - k)
	float voa;
	float extras;
	float ticket;
};

float [int] smmDCSSortedDesc(float [int] values) {
	float [int] out;
	foreach i, v in values out[count(out)] = v;
	sort out by -value;
	return out;
}

// The labyrinth's best k actions plus garbo for the rest. Ties keep the
// smaller k: garbo's value is the better-known one.
SmmDCSplit smmDCSTurnSplitFrom(float [int] ranked, int turns, float voa, float extras, float ticket) {
	float [int] v = smmDCSSortedDesc(ranked);
	SmmDCSplit s;
	s.turns = max(0, turns);
	s.voa = max(0.0, voa);
	s.extras = max(0.0, extras);
	s.ticket = max(0.0, ticket);
	s.k = 0;
	s.objective = smmDCSGarboValueFrom(s.turns, s.voa, s.extras, s.ticket);
	int maxK = min(s.turns, count(v));
	float prefix = 0.0;
	for (int k = 1; k <= maxK; k++) {
		prefix += v[k - 1];
		float obj = prefix + smmDCSGarboValueFrom(s.turns - k, s.voa, s.extras, s.ticket);
		if (obj > s.objective + 0.0001) {
			s.objective = obj;
			s.k = k;
		}
	}
	s.outside = max(0.0, s.k > 0 ? v[s.k - 1] : s.voa);
	return s;
}

// X: the split objective's gain per extra adventure when T rises by step,
// re-solving the split (step 5 for chicken vapor). Never below 0.
float smmDCSExtraValueFrom(float [int] ranked, int turns, float voa, float extras, float ticket, int step) {
	int st = max(1, step);
	SmmDCSplit now = smmDCSTurnSplitFrom(ranked, turns, voa, extras, ticket);
	SmmDCSplit more = smmDCSTurnSplitFrom(ranked, max(0, turns) + st, voa, extras, ticket);
	return max(0.0, (more.objective - now.objective) / st);
}

// T: sober turns above the diet's stop point, less the protected turns.
int smmDCSTurnsFrom(int adventures, int stopAt, int protectedTurns, boolean sober) {
	if (!sober) return 0;
	return max(0, adventures - max(0, stopAt) - max(0, protectedTurns));
}

// The Dinsey ticket counts only when garbo has no Dinseylandfill access today.
float smmDCSTicketFrom(boolean accessAlways, boolean accessToday, int ticketPrice) {
	return (accessAlways || accessToday) ? 0.0 : max(0, ticketPrice).to_float();
}

// garbo's turn-loop extras count until garbo has run past its nobarf run
// today (garbo.final or diet.finish already ran it: more worker turns than
// were recorded after the nobarf run), or garbo.final is no longer to come.
float smmDCSExtrasFrom(int configured, boolean garboFinalPending, boolean baseKnown, int workerTurnsBase, int workerTurnsNow) {
	if (!garboFinalPending) return 0.0;
	if (baseKnown && workerTurnsNow > workerTurnsBase) return 0.0;
	return max(0, configured).to_float();
}

// The adventure count the labyrinth spends down to so garbo.final keeps T - k.
int smmDCSLabyrinthStopFrom(int adventures, int stopAt, int k) {
	return max(max(0, stopAt), adventures - max(0, k));
}

// The cutoff turns already spent under the same solve ("id|n"; id is
// epoch|phase|spentAtSolve), 0 for another solve or none.
int smmDCSTiesUsedFrom(string raw, string id) {
	if (id == "" || !raw.starts_with(id + "|")) return 0;
	string n = raw.substring(length(id) + 1);
	return is_integer(n) && length(n) < 7 ? max(0, n.to_int()) : 0;
}

// The split's frozen haircuts, kept for a resumed run of the same solve:
// "id|elem:h,elem:h" (id is epoch|phase|spentAtSolve).
string smmDCSFormatHaircutsFrom(string id, float [string] haircuts) {
	buffer out;
	foreach e, h in haircuts {
		if (length(out) > 0) out.append(",");
		out.append(e + ":" + round(max(0.0, min(1.0, h)) * 10000));
	}
	return id + "|" + out.to_string();
}
float [string] smmDCSParseHaircutsFrom(string raw, string id) {
	float [string] out;
	if (id == "" || !raw.starts_with(id + "|")) return out;
	foreach i, entry in split_string(raw.substring(length(id) + 1), ",") {
		string [int] f = split_string(entry, ":");
		if (count(f) == 2 && f[0] != "" && is_integer(f[1]) && length(f[1]) < 7) out[f[0]] = max(0, min(10000, f[1].to_int())) / 10000.0;
	}
	return out;
}

// The potion test's revisits so far today, per position, for a resumed run:
// "epoch|elem@pos@have@outcome/..." (positions hold commas, so "/" separates).
record SmmDCSPotionTry {
	int have;
	string outcome;
};
SmmDCSPotionTry [string] smmDCSPotionTriedFrom(string raw, string epoch, string elem) {
	SmmDCSPotionTry [string] out;
	if (epoch == "" || !raw.starts_with(epoch + "|")) return out;
	foreach i, entry in split_string(raw.substring(length(epoch) + 1), "/") {
		string [int] f = split_string(entry, "@");
		if (count(f) != 4 || f[0] != elem || f[1] == "" || !is_integer(f[2]) || length(f[2]) >= 6) continue;
		out[f[1]] = new SmmDCSPotionTry(f[2].to_int(), f[3]);
	}
	return out;
}
string smmDCSPotionTriedAddFrom(string raw, string epoch, string elem, string pos, int have, string outcome) {
	string body = (epoch != "" && raw.starts_with(epoch + "|")) ? raw.substring(length(epoch) + 1) : "";
	string clean = replace_string(replace_string(outcome, "/", "_"), "@", "_");
	return epoch + "|" + body + (body == "" ? "" : "/") + elem + "@" + pos + "@" + have + "@" + clean;
}

// The potion test's progress derived from persisted per-position tries
// (revisits, collected, best resistance), so an interruption between saving
// crimboPotionTried and updating crimboPotionTest never loses evidence.
int [int] smmDCSPotionProgressFromTried(SmmDCSPotionTry [string] tried) {
	int [int] out;
	out[0] = 0; out[1] = 0; out[2] = 0;
	foreach pos, t in tried {
		out[0] += 1;
		if (t.outcome == "collected") out[1] += 1;
		if (t.have > out[2]) out[2] = t.have;
	}
	return out;
}

// The potion test's progress, kept for a resumed run: "started:r:c:b"
// (revisits, collected, best resistance); {0,0,0} for none.
int [int] smmDCSPotionProgressFrom(string status) {
	int [int] out;
	out[0] = 0; out[1] = 0; out[2] = 0;
	string [int] f = split_string(status, ":");
	if (count(f) != 4 || f[0] != "started") return out;
	for (int i = 1; i <= 3; i++) if (is_integer(f[i]) && length(f[i]) < 6) out[i - 1] = max(0, f[i].to_int());
	return out;
}

// garbo.final after the labyrinth's spend-down: no garbo once the
// adventures left are the protected Museum turns or fewer (the split gave
// garbo none, T = 0 included).
boolean smmDCSGarboDoneFrom(int adventures, int protectedStop) {
	return adventures <= protectedStop;
}

// Labyrinth turns the split still allows after spentNow (spentAtSolve when it was solved).
int smmDCSBudgetLeftFrom(int k, int spentAtSolve, int spentNow) {
	return max(0, max(0, k) - max(0, spentNow - max(0, spentAtSolve)));
}

// The stop and spend-down floor. Switch off: the old max(crimboStopValue,
// effective turn value). Switch on: O once the split is solved today, the
// effective turn value (O at k = 0) before; crimboStopValue counts only when
// set explicitly above that, as a logged override.
boolean smmDCSFloorOverrideFrom(boolean splitOn, boolean solved, float outside, string stopValueRaw, int effTurnValue) {
	if (!splitOn || !is_integer(stopValueRaw) || length(stopValueRaw) >= 10) return false;
	float base = solved ? max(0.0, outside) : max(0, effTurnValue).to_float();
	return stopValueRaw.to_int() > base;
}
float smmDCSFloorFrom(boolean splitOn, boolean solved, float outside, string stopValueRaw, int stopValueSetting, int effTurnValue) {
	if (!splitOn) return max(stopValueSetting, effTurnValue).to_float();
	if (smmDCSFloorOverrideFrom(splitOn, solved, outside, stopValueRaw, effTurnValue)) return stopValueRaw.to_int().to_float();
	return solved ? max(0.0, outside) : max(0, effTurnValue).to_float();
}

// The split as stored for the day: epoch|phase|T|k|O|X|X5|ticket|extras|spentAtSolve|objective.
record SmmDCSplitState {
	boolean ok;
	string phase;
	int turns;
	int k;
	float outside;
	float x;
	float x5;
	float ticket;
	float extras;
	int spentAtSolve;
	float objective;
	int ties; // selected actions at the cutoff (worth < floor(O) + 1); -1 unknown
};

// How many of the k selected actions sit at the cutoff, worth less than
// floor(O) + 1: the executor lets cutoff-level piles take only that many turns,
// so a run of piles tied with O never takes the turn of a better action.
int smmDCSTiesFrom(float [int] ranked, int k, float outside) {
	float [int] sorted = smmDCSSortedDesc(ranked);
	float top = floor(outside) + 1.0;
	int n = 0;
	foreach i, v in sorted if (i < k && v < top) n += 1;
	return n;
}

string smmDCSFormatSplit(string epoch, string phase, SmmDCSplit s, float x, float x5, int spentAtSolve, int ties) {
	// O is stored rounded down: every selected action is worth >= O >= floor(O),
	// so the executor's ">= floor" filter never drops one the solve selected.
	return epoch + "|" + phase + "|" + s.turns + "|" + s.k + "|" + floor(s.outside) + "|" + round(x) + "|" + round(x5)
		+ "|" + round(s.ticket) + "|" + round(s.extras) + "|" + max(0, spentAtSolve) + "|" + round(s.objective)
		+ (ties >= 0 ? "|" + ties : "");
}
string smmDCSFormatSplit(string epoch, string phase, SmmDCSplit s, float x, float x5, int spentAtSolve) {
	return smmDCSFormatSplit(epoch, phase, s, x, x5, spentAtSolve, -1);
}

SmmDCSplitState smmDCSParseSplitFrom(string raw, string epoch) {
	SmmDCSplitState st;
	string [int] p = split_string(raw, "\\|");
	if (epoch == "" || (count(p) != 11 && count(p) != 12) || p[0] != epoch) return st;
	for (int i = 2; i < count(p); i++) if (!is_integer(p[i]) || length(p[i]) >= 18) return st;
	st.ties = count(p) == 12 ? max(0, p[11].to_int()) : -1;
	st.phase = p[1];
	st.turns = p[2].to_int();
	st.k = p[3].to_int();
	st.outside = p[4].to_float();
	st.x = p[5].to_float();
	st.x5 = p[6].to_float();
	st.ticket = p[7].to_float();
	st.extras = p[8].to_float();
	st.spentAtSolve = p[9].to_int();
	st.objective = p[10].to_float();
	st.ok = st.phase != "" && st.turns >= 0 && st.k >= 0 && st.k <= st.turns;
	return st;
}

// ---------------------------------------------------------------------------
// The gem shadow price P(e), parts (a) and (c)

float kSmmDCSGemHaircutCap = 0.30;
float kSmmDCSVeinGems = 4.0; // 162 veins on 2026-12-20 gave 3.8-4.1 gems each

// The haircut on own unsold stock: perDay for each day of it beyond one day
// of own sales, at most cap. With no sales to measure, unsold stock takes the cap.
// Quantized to 4 decimal places (0.0001) to match smmDCSFormatHaircutsFrom so
// values solved before persisting match resumed runs identically.
float smmDCSGemHaircutFrom(int ownUnsold, int ownDailySales, float perDay, float cap) {
	float c = max(0.0, min(1.0, cap));
	if (ownUnsold <= 0) return 0.0;
	if (ownDailySales <= 0) return round(c * 10000) / 10000.0;
	float daysBeyond = max(0.0, ownUnsold.to_float() / ownDailySales - 1.0);
	return round(min(c, max(0.0, perDay) * daysBeyond) * 10000) / 10000.0;
}

// Own daily sales of each gem, measured by crimbo.store from its own shop:
// what was in the shop after one run less what is there before the next, per
// game day between them. Persistent ("id:day:shopAfter:sales;..."; day is
// gameday_to_int(), sales -1 until measured). A run that started with an
// empty shop measures nothing and keeps the last estimate.
string kSmmDCSGemShopKey = "smm.crimbo.gemShop";
record SmmDCSGemShop {
	int day;
	int shopAfter;
	int sales;
};

SmmDCSGemShop [int] smmDCSParseGemShopFrom(string raw) {
	SmmDCSGemShop [int] m;
	foreach i, entry in split_string(raw, ";") {
		string [int] f = split_string(entry, ":");
		if (count(f) != 4) continue;
		boolean ok = true;
		foreach j, x in f if (!is_integer(x) || length(x) >= 10) ok = false;
		if (!ok || f[0].to_int() <= 0) continue;
		m[f[0].to_int()] = new SmmDCSGemShop(f[1].to_int(), max(0, f[2].to_int()), max(-1, f[3].to_int()));
	}
	return m;
}

string smmDCSFormatGemShop(SmmDCSGemShop [int] m) {
	buffer out;
	foreach id, e in m {
		if (length(out) > 0) out.append(";");
		out.append(id + ":" + e.day + ":" + e.shopAfter + ":" + e.sales);
	}
	return out.to_string();
}

// A store run's view of one gem: the shop before it lists and after.
void smmDCSNoteGemShopFrom(SmmDCSGemShop [int] m, int id, int today, int shopBefore, int shopAfter) {
	if (id <= 0) return;
	if (!(m contains id)) {
		m[id] = new SmmDCSGemShop(today, max(0, shopAfter), -1);
		return;
	}
	SmmDCSGemShop e = m[id];
	if (today > e.day && e.shopAfter > 0)
		e.sales = max(0, e.shopAfter - max(0, shopBefore)) / (today - e.day);
	e.day = today;
	e.shopAfter = max(0, shopAfter);
}

// Measured own sales a day; 0 when not yet measured (the haircut then takes
// its cap for any unsold stock, smmDCSGemHaircutFrom).
int smmDCSOwnSalesFrom(SmmDCSGemShop [int] m, int id) {
	return (m contains id) ? max(0, m[id].sales) : 0;
}

// Part (a): the lowest known of Pricegun's daily average, the mall price and
// today's ask, less the haircut. 0 when none is known.
float smmDCSGemAskFrom(float pricegunDay, int mallPrice, float todayAsk, float haircut) {
	float low = 0.0;
	float [int] candidates;
	candidates[0] = pricegunDay;
	candidates[1] = mallPrice.to_float();
	candidates[2] = todayAsk;
	foreach i, c in candidates if (c > 0.0 && (low <= 0.0 || c < low)) low = c;
	return max(0.0, low) * (1.0 - max(0.0, min(1.0, haircut)));
}

// Part (c) for one more gem: the replacement cost while the Museum still
// misses copies, else part (a).
float smmDCSGemShadowPriceFrom(float ask, int museumNeed, float replacement) {
	return museumNeed > 0 ? max(max(0.0, ask), replacement) : max(0.0, ask);
}

// A batch of gems: the first museumNeed at max(ask, replacement), the rest at ask.
float smmDCSGemBatchValueFrom(float gems, int museumNeed, float replacement, float ask) {
	float g = max(0.0, gems);
	float m = min(g, max(0, museumNeed).to_float());
	return m * max(max(0.0, ask), replacement) + (g - m) * max(0.0, ask);
}

// Vein values in vein order (all veins yield the same, so order does not move
// the Museum share): kSmmDCSVeinGems at P(e), the Museum's copies first.
// Returns -1.0 (unranked) when the element is unknown or has no usable price.
float [int] smmDCSVeinValuesFrom(string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement) {
	float [int] out;
	int [string] left;
	foreach e, n in museumNeed left[e] = max(0, n);
	foreach i, elem in veinElems {
		if (elem == "" || !(ask contains elem)) { out[i] = -1.0; continue; } // unknown element: unranked
		int need = left contains elem ? left[elem] : 0;
		float repl = replacement contains elem ? replacement[elem] : 0.0;
		if (ask[elem] <= 0.0 && (need <= 0 || repl <= 0.0)) { out[i] = -1.0; continue; } // unpriced element: unranked
		out[i] = smmDCSGemBatchValueFrom(kSmmDCSVeinGems, need, repl, ask[elem]);
		left[elem] = max(0, need - kSmmDCSVeinGems.to_int());
	}
	return out;
}

// Veins worth a turn, best first: value >= floor. A vein whose element is
// unknown keeps its place at the end when keepUnknown; the turn split leaves
// it out (keepUnknown false), as its solve does, so it never takes a turn the
// split gave a valued room.
string [int] smmDCSRankVeinsFrom(string [int] veins, float [int] values, float floor, boolean keepUnknown) {
	int [int] order;
	foreach i in veins {
		boolean unknown = !(values contains i) || values[i] < 0.0;
		if (unknown ? keepUnknown : values[i] >= floor) order[count(order)] = i;
	}
	sort order by -((values contains value) && values[value] >= 0.0 ? values[value] : -1.0);
	string [int] out;
	foreach j, i in order out[count(out)] = veins[i];
	return out;
}

// ---------------------------------------------------------------------------
// The ranked labyrinth action values for the split: piles (the Giant Vein
// once), veins, then each room place repeated for its remaining cap; best
// first, at most maxTurns. Veins and rooms share the labyrinth's non-pile
// budget (smmDCLOtherBudget): only the best otherCap of them count.
float [int] smmDCSRankedFrom(float [int] pileValues, boolean [int] pileGiant, float [int] veinValues, float [int] roomValues, int [int] roomCaps, int maxTurns, int otherCap) {
	float [int] all;
	float [int] other;
	boolean giant = false;
	foreach i, v in pileValues {
		if ((pileGiant contains i) && pileGiant[i]) {
			if (giant) continue;
			giant = true;
		}
		all[count(all)] = v;
	}
	foreach i, v in veinValues if (v >= 0.0) other[count(other)] = v;
	int lim = max(0, maxTurns);
	foreach i, v in roomValues {
		int c = min(lim, (roomCaps contains i) ? max(0, roomCaps[i]) : 0);
		for (int j = 0; j < c; j++) other[count(other)] = v;
	}
	float [int] otherSorted = smmDCSSortedDesc(other);
	foreach i, v in otherSorted {
		if (i >= max(0, otherCap)) break;
		all[count(all)] = v;
	}
	float [int] sorted = smmDCSSortedDesc(all);
	float [int] out;
	foreach i, v in sorted {
		if (count(out) >= lim) break;
		out[count(out)] = v;
	}
	return out;
}

// The least an action must be worth for the executor to take it whatever O
// is: 0, or an explicit crimboStopValue (smmDCSFloorOverrideFrom's input).
float smmDCSExplicitMinFrom(string stopValueRaw) {
	if (!is_integer(stopValueRaw) || length(stopValueRaw) >= 10) return 0.0;
	return max(0, stopValueRaw.to_int()).to_float();
}

// The ranked values the executor will take (>= minValue), best first: the
// split, X and X5 are solved on these only.
float [int] smmDCSRankedAtLeastFrom(float [int] ranked, float minValue) {
	float [int] out;
	foreach i, v in ranked if (v >= minValue) out[count(out)] = v;
	return out;
}

// The executor mines veins before rooms. With more vein and room turns worth
// taking than the non-pile budget (otherCap) allows, a vein is mined only if
// it is among the best otherCap of them: this returns the otherCap-th best
// value (0 when the budget is not binding), so a cheaper vein never takes the
// turn of a better room.
// With the non-pile budget binding, the vein turns left once every room turn
// worth more than the threshold has its turn (ties at the threshold may take
// only these, so a tied vein never displaces a better room); 1000000 when
// the budget is not binding.
int smmDCSVeinSlotsFrom(float [int] veinValues, float [int] roomValues, int [int] roomCaps, int otherCap, float threshold) {
	int cap = max(0, otherCap);
	int other = 0;
	foreach i, v in veinValues if (v >= 0.0) other += 1;
	int roomsAbove = 0;
	foreach i, v in roomValues {
		int c = min(cap + 1, (roomCaps contains i) ? max(0, roomCaps[i]) : 0);
		other += c;
		if (v > threshold) roomsAbove += c;
	}
	if (other <= cap) return 1000000;
	return max(0, cap - roomsAbove);
}
float smmDCSOtherThresholdFrom(float [int] veinValues, float [int] roomValues, int [int] roomCaps, int otherCap) {
	int cap = max(0, otherCap);
	float [int] other;
	foreach i, v in veinValues if (v >= 0.0) other[count(other)] = v;
	foreach i, v in roomValues {
		int c = min(cap + 1, (roomCaps contains i) ? max(0, roomCaps[i]) : 0);
		for (int j = 0; j < c; j++) other[count(other)] = v;
	}
	if (count(other) <= cap) return 0.0;
	if (cap == 0) return 1000000000.0; // no non-pile turn left
	float [int] sorted = smmDCSSortedDesc(other);
	return sorted[cap - 1];
}

// ---------------------------------------------------------------------------
// 2.1's potion test

// The +9 (50 turns) resistance potion for an element.
string smmDCSResistPotion(string elem) {
	switch (elem.to_lower_case()) {
	case "sleaze": return "sinful perfume";
	case "stench": return "ultraconcentrated patchouli oil";
	case "spooky": return "twice-burned ashes";
	case "hot": return "ice cube from Hell";
	case "cold": return "charred bunting";
	}
	return "";
}

// A pile is due for the test when it was unknown on 2 days or 2 map revisions.
boolean smmDCSPotionTestDueFrom(int unknownDays, int unknownRevisions) {
	return unknownDays >= 2 || unknownRevisions >= 2;
}

// The verdict of a test: confirmed when any revisit collected; negative only
// when nothing was collected with resistance at 51 or more; else inconclusive
// (the positions stay unknown).
int kSmmDCSResistTarget = 51;
string smmDCSPotionVerdictFrom(int revisits, int collected, int bestHave) {
	if (collected > 0) return "confirmed";
	if (revisits > 0 && bestHave >= kSmmDCSResistTarget) return "negative";
	return "inconclusive";
}

// After a confirming test the element's persistent unknowns are
// resistance_short with need = yield / 2, at most 51.
int smmDCSShortNeedFrom(float yield) {
	return min(kSmmDCSResistTarget, max(1, ceil(max(0.0, yield) / 2.0)));
}

// The test's potion is bought only within the day's resistance-boost cap.
boolean smmDCSPotionAffordableFrom(int price, int spentToday, int dailyCap) {
	return price > 0 && max(0, spentToday) + price <= max(0, dailyCap);
}

// How many descending candidate potion-revisit values fit in budget turns
// without displacing any higher-or-equal remaining non-pile action (otherVals)
// and within the split's remaining cutoff tie allowance (tieLimit - tiesUsed
// for values < tieFloor + 1). Capped at maxRevisits (remaining of 3).
int smmDCSPotionAdmitCountFrom(float [int] candVals, float [int] otherVals, int maxRevisits, int budget, int tieFloor, int tieLimit, int tiesUsed) {
	int lim = min(max(0, maxRevisits), max(0, budget));
	if (lim <= 0 || count(candVals) == 0) return 0;
	int admit = 0;
	int tiesPlanned = 0;
	foreach i, v in candVals {
		if (admit >= lim) break;
		int betterOrEqualOther = 0;
		foreach j, ov in otherVals if (ov >= v) betterOrEqualOther += 1;
		if (admit + 1 + betterOrEqualOther > budget) break;
		boolean atTie = tieLimit >= 0 && v < tieFloor + 1.0;
		if (atTie && tiesUsed + tiesPlanned >= tieLimit) break;
		if (atTie) tiesPlanned += 1;
		admit += 1;
	}
	return admit;
}

// True when a potion test should record its verdict now rather than wait for a
// later run today: at least one revisit occurred, and either 3 revisits are
// done, confirmation is already established, no admitted due position remains,
// or turn budget is still available.
boolean smmDCSPotionShouldFinishFrom(int revisits, int collected, int remainingDue, int budgetLeft) {
	if (revisits <= 0) return false;
	return revisits >= 3 || collected > 0 || remainingDue <= 0 || budgetLeft > 0;
}

// ---------------------------------------------------------------------------
// 3.1: A Demonic Store's 10-gem consumables at gem cost

// "id:price:max:keep" for the diet, "" when the store does not make it cheaper
// than the mall or no gems are spare: price = gemCount x P(e), max = spare /
// gemCount, keep = the gems held back now (the reserves and the Museum's),
// which the diet checks again at the store.
string smmDCSDietStoreEntryFrom(int itemId, int gemCount, float gemPrice, int mallPrice, int spareGems, int keepGems) {
	if (itemId <= 0 || gemCount != 10 || gemPrice <= 0.0) return ""; // the purchaser buys 10-gem rows only
	int copies = max(0, spareGems) / gemCount;
	if (copies <= 0) return "";
	int price = max(1, ceil(gemCount * gemPrice));
	if (mallPrice > 0 && price >= mallPrice) return "";
	return itemId + ":" + price + ":" + copies + ":" + max(0, keepGems);
}

// 3.4: gems the store may list or the shop spend: tomorrow's 10 vapor rubies stay.
int smmDCSGemsForMarketFrom(int spareAboveReserve, boolean isRuby, boolean holdVaporRubies, int rubiesPerVapor) {
	int spare = max(0, spareAboveReserve);
	return (isRuby && holdVaporRubies) ? max(0, spare - max(0, rubiesPerVapor)) : spare;
}

// Pile positions that came back unknown, kept across days for 2.1's test:
// "pos;element;days;lastDay;yield;status|..."; status "" (unknown),
// "short:<need>" (a confirming test) or "neg" (a negative test).
record SmmDCSUnknownSeen {
	string element;
	int days;
	string lastDay;
	int yield;
	string status;
};

SmmDCSUnknownSeen [string] smmDCSParseUnknownSeenFrom(string raw) {
	SmmDCSUnknownSeen [string] out;
	foreach i, entry in split_string(raw, "\\|") {
		string [int] f = split_string(entry, ";");
		if (count(f) < 5 || f[0] == "" || !is_integer(f[2]) || !is_integer(f[4])) continue;
		SmmDCSUnknownSeen e;
		e.element = f[1];
		e.days = max(0, f[2].to_int());
		e.lastDay = f[3];
		e.yield = max(0, f[4].to_int());
		e.status = count(f) > 5 ? f[5] : "";
		out[f[0]] = e;
	}
	return out;
}

string smmDCSFormatUnknownSeen(SmmDCSUnknownSeen [string] seen) {
	buffer out;
	foreach pos, e in seen {
		if (length(out) > 0) out.append("|");
		out.append(pos + ";" + e.element + ";" + e.days + ";" + e.lastDay + ";" + e.yield + ";" + e.status);
	}
	return out.to_string();
}

// One more unknown visit: a new day counts once; a position seen before as
// short or negative stays so.
void smmDCSNoteUnknownFrom(SmmDCSUnknownSeen [string] seen, string pos, string elem, string day, int yield) {
	if (pos == "" || elem == "") return;
	if ((seen contains pos) && seen[pos].element != "" && seen[pos].element != elem) remove seen[pos]; // another pile there now
	if (!(seen contains pos)) {
		SmmDCSUnknownSeen e;
		e.element = elem;
		e.days = 1;
		e.lastDay = day;
		e.yield = max(0, yield);
		seen[pos] = e;
		return;
	}
	if (seen[pos].lastDay != day) {
		seen[pos].days += 1;
		seen[pos].lastDay = day;
	}
	seen[pos].element = elem;
	if (yield > 0) seen[pos].yield = yield;
}

// Format a persistent confirmed-short status, preserving the resistance
// baseline (haveAt, capAt) when known so inter-day upgrades release the pile.
string smmDCSFormatShortStatusFrom(int need, int haveAt, int capAt) {
	return "short:" + min(max(1, need), kSmmDCSResistTarget) + ":" + max(0, haveAt) + ":" + max(0, capAt);
}

// A pile seen resistance_short with a known need: its record is kept, marked
// short:<need> (or short:<need>:<haveAt>:<capAt> when the baseline is supplied)
// so later days defer it as a confirmed-short position; no need read: forgotten.
void smmDCSNoteShortFrom(SmmDCSUnknownSeen [string] seen, string pos, string elem, string day, int yield, int need) {
	if (pos == "" || elem == "") return;
	if (need <= 0) {
		remove seen[pos];
		return;
	}
	smmDCSNoteUnknownFrom(seen, pos, elem, day, yield);
	seen[pos].status = "short:" + min(need, 51);
}
void smmDCSNoteShortFrom(SmmDCSUnknownSeen [string] seen, string pos, string elem, string day, int yield, int need, int haveAt, int capAt) {
	if (pos == "" || elem == "") return;
	if (need <= 0) {
		remove seen[pos];
		return;
	}
	smmDCSNoteUnknownFrom(seen, pos, elem, day, yield);
	seen[pos].status = smmDCSFormatShortStatusFrom(need, haveAt, capAt);
}

// At most keep entries (today's excepted), dropping single-day entries from
// earlier days first, then the rest from earlier days, oldest lastDay first.
void smmDCSPruneUnknownSeenFrom(SmmDCSUnknownSeen [string] seen, string today, int keep) {
	keep = max(0, keep);
	if (count(seen) <= keep) return;
	string [int] drop;
	foreach pos, e in seen if (e.days <= 1 && e.lastDay != today) drop[count(drop)] = pos;
	foreach i, pos in drop {
		if (count(seen) <= keep) break;
		remove seen[pos];
	}
	if (count(seen) <= keep) return;
	string [int] older;
	foreach pos, e in seen if (e.lastDay != today) older[count(older)] = pos;
	sort older by seen[value].lastDay + "|" + value;
	foreach i, pos in older {
		if (count(seen) <= keep) break;
		remove seen[pos];
	}
}

// The need a confirming test records ("short:<need>" or
// "short:<need>:<haveAt>:<capAt>"), 0 when none.
int smmDCSSeenShortNeedFrom(string status) {
	if (!status.starts_with("short:")) return 0;
	string [int] f = split_string(status, ":");
	return count(f) >= 2 && is_integer(f[1]) && length(f[1]) < 9 ? max(0, f[1].to_int()) : 0;
}
boolean smmDCSSeenShortHasBaseFrom(string status) {
	if (!status.starts_with("short:")) return false;
	string [int] f = split_string(status, ":");
	return count(f) == 4 && is_integer(f[1]) && is_integer(f[2]) && is_integer(f[3])
		&& length(f[1]) < 9 && length(f[2]) < 9 && length(f[3]) < 9;
}
int smmDCSSeenShortHaveFrom(string status) {
	if (!smmDCSSeenShortHasBaseFrom(status)) return 0;
	return max(0, split_string(status, ":")[2].to_int());
}
int smmDCSSeenShortCapFrom(string status) {
	if (!smmDCSSeenShortHasBaseFrom(status)) return 0;
	return max(0, split_string(status, ":")[3].to_int());
}
