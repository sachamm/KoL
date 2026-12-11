import <smmUtils.ash>

// Pure read-only audit calibration and marginal-value guards.
// Never mutates preferences, reservations, or game state, and never fabricates
// live section 7 measurements.

float kSmmAuditMaxValue = 1000000000.0;

record SmmAuditCalibrationEntry {
	string source;
	float modeled;
	boolean modeled_known;
	float observed;
	boolean observed_known;
	int samples;
	int measured_at;
	string evidence;
};

record SmmAuditCalibrationDelta {
	boolean comparable;
	float delta;
	float ratio;
	string status;
	string reason;
};

boolean smmAuditFiniteBound(float value, boolean allowNegative) {
	if (value != value) return false; // NaN guard
	if (!allowNegative && value < 0.0) return false;
	return value >= -kSmmAuditMaxValue && value <= kSmmAuditMaxValue;
}

boolean smmAuditCalibrationFresh(int measuredAt, int now, int maxAgeDays, string evidence) {
	return measuredAt > 0 && now >= measuredAt && maxAgeDays > 0 && maxAgeDays <= 365
		&& evidence != "" && now.to_float() - measuredAt <= maxAgeDays * 86400.0;
}

// Guard a planner marginal quote against pruned candidate sets, non-optimal
// baselines, and out-of-bounds values so bounded comparisons never report as
// exact complete-model deltas.
SmmRPMarginal smmAuditGuardMarginal(SmmRPMarginal quote, boolean routePruned, boolean routeValid, boolean routeOptimal) {
	SmmRPMarginal guarded;
	if (routePruned) {
		guarded.known = false;
		guarded.reason = "route candidate set was pruned; bounded comparison stays unknown";
		return guarded;
	}
	if (!routeValid || !routeOptimal) {
		guarded.known = false;
		guarded.reason = "route baseline search did not establish an optimum";
		return guarded;
	}
	if (!quote.known) {
		guarded.known = false;
		guarded.reason = quote.reason == "" ? "no compatible modeled route use" : quote.reason;
		return guarded;
	}
	if (!smmAuditFiniteBound(quote.economic, true) || !smmAuditFiniteBound(quote.objective, false)) {
		guarded.known = false;
		guarded.reason = "marginal delta exceeds supported bound";
		return guarded;
	}
	guarded.known = true;
	guarded.economic = quote.economic;
	guarded.objective = quote.objective;
	guarded.reason = quote.reason == "" ? "loss from removing one unreserved unit within the complete supplied model" : quote.reason;
	return guarded;
}

// Compare a modeled audit value against an observed section 7 measurement.
// Keeps unmodeled, missing, stale, under-sampled, or out-of-bounds entries
// non-comparable instead of inventing defaults.
SmmAuditCalibrationDelta smmAuditCalibrate(SmmAuditCalibrationEntry entry, int now, int maxAgeDays, int minSamples) {
	SmmAuditCalibrationDelta result;
	if (!smmRPIdentifier(entry.source)) {
		result.status = "invalid-source";
		result.reason = "source identifier is empty or malformed";
		return result;
	}
	if (!entry.modeled_known) {
		result.status = "unknown-model";
		result.reason = "modeled audit value is unknown or bounded";
		return result;
	}
	if (!entry.observed_known) {
		result.status = "missing-measurement";
		result.reason = "observed measurement is absent; awaits section 7 evidence";
		return result;
	}
	if (minSamples < 1 || entry.samples < minSamples) {
		result.status = "insufficient-samples";
		result.reason = "observed sample count is below the required minimum";
		return result;
	}
	if (!smmAuditCalibrationFresh(entry.measured_at, now, maxAgeDays, entry.evidence)) {
		result.status = "stale-or-unverified";
		result.reason = "measurement timestamp is stale, in the future, or missing evidence";
		return result;
	}
	if (!smmAuditFiniteBound(entry.modeled, false) || !smmAuditFiniteBound(entry.observed, false)) {
		result.status = "out-of-bounds";
		result.reason = "modeled or observed value is negative or exceeds supported bound";
		return result;
	}
	result.comparable = true;
	result.delta = entry.observed - entry.modeled;
	result.ratio = entry.modeled > 0.0 ? entry.observed / entry.modeled : (entry.observed == 0.0 ? 1.0 : -1.0);
	result.status = "calibrated";
	result.reason = "observed measurement compared against complete modeled value";
	return result;
}
