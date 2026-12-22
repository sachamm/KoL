// Pure turn split, O, X, P(e) (a)/(c) (#390/#392).
string kSmmDCSwitchTurnSplit = "crimboTurnSplit";
string kSmmDCSwitchDietGems = "crimboDietGems";
string kSmmDCSwitchResistBoost = "crimboResistBoost";
string kSmmDCSwitchStorePricing = "crimboStorePricing";
string kSmmDCSwitchArbitrage = "crimboArbitrage";
boolean smmDCSwitchOnFrom(string raw) { return raw == "true"; }
float smmDCSGarboValueFrom(int n, float voa, float extras, float ticket) {
	if (n <= 0) return 0.0;
	return n * max(0.0, voa) + max(0.0, extras) - max(0.0, ticket);
}
record SmmDCSplit { int turns; int k; float outside; float objective; float voa; float extras; float ticket; };
float [int] smmDCSSortedDesc(float [int] values) {
	float [int] out;
	foreach i, v in values out[count(out)] = v;
	sort out by -value;
	return out;
}
SmmDCSplit smmDCSTurnSplitFrom(float [int] ranked, int turns, float voa, float extras, float ticket) {
	float [int] v = smmDCSSortedDesc(ranked);
	SmmDCSplit s;
	s.turns = max(0, turns); s.voa = max(0.0, voa); s.extras = max(0.0, extras); s.ticket = max(0.0, ticket);
	s.k = 0; s.objective = max(0.0, smmDCSGarboValueFrom(s.turns, s.voa, s.extras, s.ticket));
	int maxK = min(s.turns, count(v)); float prefix = 0.0;
	for (int k = 1; k <= maxK; k++) {
		prefix += v[k - 1];
		float obj = prefix + max(0.0, smmDCSGarboValueFrom(s.turns - k, s.voa, s.extras, s.ticket));
		if (obj > s.objective + 0.0001) { s.objective = obj; s.k = k; }
	}
	s.outside = max(0.0, s.k > 0 ? v[s.k - 1] : s.voa);
	return s;
}
float smmDCSExtraValueFrom(float [int] ranked, int turns, float voa, float extras, float ticket, int step) {
	int st = max(1, step);
	SmmDCSplit now = smmDCSTurnSplitFrom(ranked, turns, voa, extras, ticket);
	SmmDCSplit more = smmDCSTurnSplitFrom(ranked, max(0, turns) + st, voa, extras, ticket);
	return max(0.0, (more.objective - now.objective) / st);
}
SmmDCSplit smmDCSBestSplitPairFrom(float [int] rNoSwap, float [int] rSwap, int turns, float voa, float extras, float ticket) {
	SmmDCSplit a = smmDCSTurnSplitFrom(rNoSwap, turns, voa, extras, ticket);
	SmmDCSplit b = smmDCSTurnSplitFrom(rSwap, turns, voa, extras, ticket);
	return b.objective > a.objective + 0.0001 ? b : a;
}
float smmDCSExtraValuePairFrom(float [int] rNoSwap, float [int] rSwap, int turns, float voa, float extras, float ticket, int step) {
	int st = max(1, step);
	SmmDCSplit now = smmDCSBestSplitPairFrom(rNoSwap, rSwap, turns, voa, extras, ticket);
	SmmDCSplit more = smmDCSBestSplitPairFrom(rNoSwap, rSwap, max(0, turns) + st, voa, extras, ticket);
	return max(0.0, (more.objective - now.objective) / st);
}
boolean smmDCSHasNoBarfFrom(string args) {
	foreach i, word in args.to_lower_case().split_string("\\s+") if (word == "nobarf") return true;
	return false;
}
float smmDCSOutsideVoaFrom(float voa, boolean paidGarbo) { return paidGarbo ? max(0.0, voa) : 0.0; }
int smmDCSGarboStopFrom(int stopAt, int protectedTurns) { return max(0, stopAt) + max(0, protectedTurns); }
int smmDCSTurnsFrom(int adventures, int stopAt, int protectedTurns, boolean sober) { return sober ? max(0, adventures - smmDCSGarboStopFrom(stopAt, protectedTurns)) : 0; }
float smmDCSTicketFrom(boolean accessAlways, boolean accessToday, int ticketPrice) {
	if (accessAlways || accessToday) return 0.0;
	return ticketPrice > 0 ? ticketPrice.to_float() : 1000000000.0;
}
float smmDCSExtrasFrom(int configured, boolean garboFinalPending, boolean baseKnown, int workerTurnsBase, int workerTurnsNow) {
	if (!garboFinalPending || (baseKnown && workerTurnsNow > workerTurnsBase)) return 0.0;
	return max(0, configured).to_float();
}
string smmDCSWorkerBaseBeforeBarfFrom(string raw, string epoch, int workerNow) {
	if (epoch == "") return raw;
	string [int] base = split_string(raw, "\\|");
	return (count(base) == 2 && base[0] == epoch && is_integer(base[1])) ? raw : (epoch + "|" + max(0, workerNow));
}
int smmDCSLabyrinthStopFrom(int adventures, int stopAt, int k) { return max(max(0, stopAt), adventures - max(0, k)); }
int smmDCSTiesUsedFrom(string raw, string id) {
	if (id == "" || !raw.starts_with(id + "|")) return 0;
	string n = raw.substring(length(id) + 1);
	return is_integer(n) && length(n) < 7 ? max(0, n.to_int()) : 0;
}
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
record SmmDCSPotionTry { int have; string outcome; };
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
int [int] smmDCSPotionProgressFrom(string status) {
	int [int] out;
	out[0] = 0; out[1] = 0; out[2] = 0;
	string [int] f = split_string(status, ":");
	if (count(f) != 4 || f[0] != "started") return out;
	for (int i = 1; i <= 3; i++) if (is_integer(f[i]) && length(f[i]) < 6) out[i - 1] = max(0, f[i].to_int());
	return out;
}
boolean smmDCSGarboProfitableFrom(int remTurns, SmmDCSplit s) { return remTurns > 0 && smmDCSGarboValueFrom(remTurns, s.voa, s.extras, s.ticket) > 0.0; }
boolean smmDCSGarboDoneFrom(int adventures, int protectedStop) { return adventures <= protectedStop; }
int smmDCSRemTurnsFrom(int turnsAtSolve, int spentAtSolve, int spentNow, int bonusTurns) { return max(0, max(0, turnsAtSolve) - max(0, spentNow - max(0, spentAtSolve))) + max(0, bonusTurns); }
int smmDCSRemTurnsFrom(int turnsAtSolve, int spentAtSolve, int spentNow) { return smmDCSRemTurnsFrom(turnsAtSolve, spentAtSolve, spentNow, 0); }
int smmDCSBudgetLeftFrom(int k, int spentAtSolve, int spentNow) { return max(0, max(0, k) - max(0, spentNow - max(0, spentAtSolve))); }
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
record SmmDCSplitState { boolean ok; string phase; int turns; int k; float outside; float x; float x5; float ticket; float extras; int spentAtSolve; float objective; int ties; };
boolean smmDCSNeedsLabyrinthSolveFrom(SmmDCSplitState st) { return !st.ok || st.phase != "labyrinth"; }
int smmDCSTiesFrom(float [int] ranked, int k, float outside) {
	float [int] sorted = smmDCSSortedDesc(ranked);
	float top = floor(outside) + 1.0;
	int n = 0;
	foreach i, v in sorted if (i < k && v < top) n += 1;
	return n;
}
string smmDCSFormatSplit(string epoch, string phase, SmmDCSplit s, float x, float x5, int spentAtSolve, int ties) {
	return epoch + "|" + phase + "|" + s.turns + "|" + s.k + "|" + floor(s.outside) + "|" + round(x) + "|" + round(x5)
		+ "|" + round(s.ticket) + "|" + round(s.extras) + "|" + max(0, spentAtSolve) + "|" + round(s.objective)
		+ (ties >= 0 ? "|" + ties : "");
}
string smmDCSFormatSplit(string epoch, string phase, SmmDCSplit s, float x, float x5, int spentAtSolve) {
	return smmDCSFormatSplit(epoch, phase, s, x, x5, spentAtSolve, -1);
}
SmmDCSplitState smmDCSParseSplitFrom(string raw, string epoch) {
	SmmDCSplitState st; string [int] p = split_string(raw, "\\|");
	if (epoch == "" || (count(p) != 11 && count(p) != 12) || p[0] != epoch) return st;
	for (int i = 2; i < count(p); i++) if (!is_integer(p[i]) || length(p[i]) >= 18) return st;
	st.ties = count(p) == 12 ? max(0, p[11].to_int()) : -1;
	st.phase = p[1]; st.turns = p[2].to_int(); st.k = p[3].to_int(); st.outside = p[4].to_float();
	st.x = p[5].to_float(); st.x5 = p[6].to_float(); st.ticket = p[7].to_float(); st.extras = p[8].to_float();
	st.spentAtSolve = p[9].to_int(); st.objective = p[10].to_float();
	st.ok = st.phase != "" && st.turns >= 0 && st.k >= 0 && st.k <= st.turns;
	return st;
}
float kSmmDCSGemHaircutCap = 0.30;
float kSmmDCSVeinGems = 4.0;
float smmDCSGemHaircutFrom(int ownUnsold, int ownDailySales, float perDay, float cap) {
	float c = max(0.0, min(1.0, cap));
	if (ownUnsold <= 0) return 0.0;
	if (ownDailySales <= 0) return round(c * 10000) / 10000.0;
	float daysBeyond = max(0.0, ownUnsold.to_float() / ownDailySales - 1.0);
	return round(min(c, max(0.0, perDay) * daysBeyond) * 10000) / 10000.0;
}
string kSmmDCSGemShopKey = "smm.crimbo.gemShop";
record SmmDCSGemShop { int day; int shopAfter; int sales; };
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
void smmDCSNoteGemShopFrom(SmmDCSGemShop [int] m, int id, int today, int shopBefore, int shopAfter) {
	if (id <= 0) return;
	if (!(m contains id)) {
		m[id] = new SmmDCSGemShop(today, max(0, shopAfter), -1);
		return;
	}
	SmmDCSGemShop e = m[id];
	int elapsed = today > e.day ? today - e.day : (today < e.day && e.day < 96 && today >= 0 ? today + 96 - e.day : 0);
	if (elapsed > 0 && e.shopAfter > 0)
		e.sales = max(0, e.shopAfter - max(0, shopBefore)) / elapsed;
	e.day = today;
	e.shopAfter = max(0, shopAfter);
}
int smmDCSOwnSalesFrom(SmmDCSGemShop [int] m, int id) { return (m contains id) ? max(0, m[id].sales) : 0; }
float smmDCSGemAskFrom(float pricegunDay, int mallPrice, float todayAsk, float haircut) {
	float low = 0.0;
	float [int] candidates; candidates[0] = pricegunDay; candidates[1] = mallPrice.to_float(); candidates[2] = todayAsk;
	foreach i, c in candidates if (c > 0.0 && (low <= 0.0 || c < low)) low = c;
	return max(0.0, low) * (1.0 - max(0.0, min(1.0, haircut)));
}
float smmDCSGemShadowPriceFrom(float ask, int museumNeed, float replacement) { return museumNeed > 0 ? max(max(0.0, ask), replacement) : max(0.0, ask); }
float smmDCSGemBatchValueFrom(float gems, int museumNeed, float replacement, float ask) {
	float g = max(0.0, gems); float m = min(g, max(0, museumNeed).to_float());
	return m * max(max(0.0, ask), replacement) + (g - m) * max(0.0, ask);
}
float [int] smmDCSVeinValuesFrom(string [int] veinElems, float [string] ask, int [string] museumNeed, float [string] replacement) {
	float [int] out;
	int [string] left;
	foreach e, n in museumNeed left[e] = max(0, n);
	foreach i, elem in veinElems {
		if (elem == "" || !(ask contains elem)) { out[i] = -1.0; continue; }
		int need = left contains elem ? left[elem] : 0;
		float repl = replacement contains elem ? replacement[elem] : 0.0;
		if (ask[elem] <= 0.0 && (need <= 0 || repl <= 0.0)) { out[i] = -1.0; continue; }
		out[i] = smmDCSGemBatchValueFrom(kSmmDCSVeinGems, need, repl, ask[elem]);
		left[elem] = max(0, need - kSmmDCSVeinGems.to_int());
	}
	return out;
}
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
float [int] smmDCSRankedFrom(float [int] pileValues, boolean [int] pileGiant, float [int] veinValues, float [int] roomValues, int [int] roomCaps, int maxTurns, int otherCap) {
	float [int] all; float [int] other; boolean giant = false;
	foreach i, v in pileValues {
		if ((pileGiant contains i) && pileGiant[i]) { if (giant) continue; giant = true; }
		all[count(all)] = v;
	}
	foreach i, v in veinValues if (v >= 0.0) other[count(other)] = v;
	int lim = max(0, maxTurns);
	foreach i, v in roomValues {
		int c = min(lim, (roomCaps contains i) ? max(0, roomCaps[i]) : 0);
		for (int j = 0; j < c; j++) other[count(other)] = v;
	}
	foreach i, v in smmDCSSortedDesc(other) { if (i >= max(0, otherCap)) break; all[count(all)] = v; }
	float [int] out;
	foreach i, v in smmDCSSortedDesc(all) { if (count(out) >= lim) break; out[count(out)] = v; }
	return out;
}
float smmDCSExplicitMinFrom(string stopValueRaw) {
	if (!is_integer(stopValueRaw) || length(stopValueRaw) >= 10) return 0.0;
	return max(0, stopValueRaw.to_int()).to_float();
}
float smmDCSTargetFloorFrom(boolean splitOn, boolean hasDinseyAccess, float currentFloor, float dietFloor, string stopValueRaw) {
	if (!splitOn) return currentFloor;
	if (!hasDinseyAccess) return max(0.01, smmDCSExplicitMinFrom(stopValueRaw));
	return min(currentFloor, dietFloor);
}
float [int] smmDCSRankedAtLeastFrom(float [int] ranked, float minValue) {
	float [int] out;
	foreach i, v in ranked if (v >= minValue) out[count(out)] = v;
	return out;
}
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
	if (cap == 0) return 1000000000.0;
	float [int] sorted = smmDCSSortedDesc(other);
	return sorted[cap - 1];
}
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
boolean smmDCSPotionTestDueFrom(int unknownDays, int unknownRevisions) { return unknownDays >= 2 || unknownRevisions >= 2; }
int kSmmDCSResistTarget = 51;
string smmDCSPotionVerdictFrom(int revisits, int collected, int bestHave) {
	if (collected > 0) return "confirmed";
	return (revisits > 0 && bestHave >= kSmmDCSResistTarget) ? "negative" : "inconclusive";
}
int smmDCSShortNeedFrom(float yield) { return min(kSmmDCSResistTarget, max(1, ceil(max(0.0, yield) / 2.0))); }
boolean smmDCSPotionAffordableFrom(int price, int spentToday, int dailyCap) { return price > 0 && max(0, spentToday) + price <= max(0, dailyCap); }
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
boolean smmDCSPotionShouldFinishFrom(int revisits, int collected, int remainingDue, int budgetLeft) {
	return revisits > 0 && (revisits >= 3 || collected > 0 || remainingDue <= 0 || budgetLeft > 0);
}
string smmDCSDietStoreEntryFrom(int itemId, int gemCount, float gemPrice, int mallPrice, int spareGems, int keepGems) {
	if (itemId <= 0 || gemCount != 10 || gemPrice <= 0.0) return "";
	int copies = max(0, spareGems) / gemCount;
	if (copies <= 0) return "";
	int price = max(1, ceil(gemCount * gemPrice));
	if (mallPrice > 0 && price >= mallPrice) return "";
	return itemId + ":" + price + ":" + copies + ":" + max(0, keepGems);
}
int smmDCSGemsForMarketFrom(int spareAboveReserve, boolean isRuby, boolean holdVaporRubies, int rubiesPerVapor) {
	int spare = max(0, spareAboveReserve);
	return (isRuby && holdVaporRubies) ? max(0, spare - max(0, rubiesPerVapor)) : spare;
}
record SmmDCSUnknownSeen { string element; int days; string lastDay; int yield; string status; };
SmmDCSUnknownSeen [string] smmDCSParseUnknownSeenFrom(string raw) {
	SmmDCSUnknownSeen [string] out;
	foreach i, entry in split_string(raw, "\\|") {
		string [int] f = split_string(entry, ";");
		if (count(f) < 5 || f[0] == "" || !is_integer(f[2]) || !is_integer(f[4])) continue;
		out[f[0]] = new SmmDCSUnknownSeen(f[1], max(0, f[2].to_int()), f[3], max(0, f[4].to_int()), count(f) > 5 ? f[5] : "");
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
void smmDCSNoteUnknownFrom(SmmDCSUnknownSeen [string] seen, string pos, string elem, string day, int yield) {
	if (pos == "" || elem == "") return;
	if ((seen contains pos) && seen[pos].element != "" && seen[pos].element != elem) remove seen[pos];
	if (!(seen contains pos)) { seen[pos] = new SmmDCSUnknownSeen(elem, 1, day, max(0, yield), ""); return; }
	if (seen[pos].lastDay != day) { seen[pos].days += 1; seen[pos].lastDay = day; }
	seen[pos].element = elem;
	if (yield > 0) seen[pos].yield = yield;
}
string smmDCSFormatShortStatusFrom(int need, int haveAt, int capAt) { return "short:" + max(1, need) + ":" + max(0, haveAt) + ":" + max(0, capAt); }
void smmDCSNoteShortFrom(SmmDCSUnknownSeen [string] seen, string pos, string elem, string day, int yield, int need) {
	if (pos == "" || elem == "") return;
	if (need <= 0) { remove seen[pos]; return; }
	smmDCSNoteUnknownFrom(seen, pos, elem, day, yield);
	seen[pos].status = "short:" + need;
}
void smmDCSNoteShortFrom(SmmDCSUnknownSeen [string] seen, string pos, string elem, string day, int yield, int need, int haveAt, int capAt) {
	if (pos == "" || elem == "") return;
	if (need <= 0) { remove seen[pos]; return; }
	smmDCSNoteUnknownFrom(seen, pos, elem, day, yield);
	seen[pos].status = smmDCSFormatShortStatusFrom(need, haveAt, capAt);
}
void smmDCSPruneUnknownSeenFrom(SmmDCSUnknownSeen [string] seen, string today, int keep) {
	keep = max(0, keep); if (count(seen) <= keep) return;
	string [int] drop; foreach pos, e in seen if (e.days <= 1 && e.lastDay != today) drop[count(drop)] = pos;
	foreach i, pos in drop { if (count(seen) <= keep) break; remove seen[pos]; }
	if (count(seen) <= keep) return;
	string [int] older; foreach pos, e in seen if (e.lastDay != today) older[count(older)] = pos;
	sort older by seen[value].lastDay + "|" + value;
	foreach i, pos in older { if (count(seen) <= keep) break; remove seen[pos]; }
}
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
