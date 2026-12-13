#!/usr/bin/env node
'use strict';

/**
 * Read-only offline analyzer for completionism turn allocation and garbo
 * opportunity cost. Reads KoLmafia session logs and/or smmDaily journal files;
 * never logs in or modifies files.
 *
 * Usage:
 *   node tools/measure-completion-cost.cjs [--json] [--cap 100] [--turn-value 4500] [--spend-fraction 0.5] <file...>
 */

const fs = require('node:fs');
const path = require('node:path');

const DEFAULT_TURN_VALUE = 4500;
const MEASURED_BARF_TURN_VALUE = 4592; // six-day measured Barf Mountain cash value (docs/resource-ledger.md)
const DEFAULT_COMPLETION_CAP = 100;
const DEFAULT_SPEND_FRACTION = 0.5;
const COMPLETION_TURN_TASKS = new Set([
	'completion.leprecondo',
	'completion.heartstone',
	'completion.locket',
]);

function clampSpendFraction(value) {
	const num = Number(value);
	if (!Number.isFinite(num)) return DEFAULT_SPEND_FRACTION;
	return Math.min(0.5, Math.max(0, num));
}

function parseKeyValues(text) {
	const out = {};
	const re = /([A-Za-z][A-Za-z0-9_]*)=([^\s;]+)/g;
	let m;
	while ((m = re.exec(text)) !== null) {
		out[m[1]] = m[2];
	}
	return out;
}

/**
 * Parse Barf Mountain paid turns and Meat gained from a KoLmafia session log.
 * Distinct turn numbers are counted so 0-turn free fights do not inflate paid
 * turn counts (matching tools/measure_turn_value.py).
 */
function parseBarfSessionLog(text) {
	const lines = String(text || '').split(/\r?\n/);
	const turns = [];
	const marginalRaw = [];
	let current = null;

	for (const line of lines) {
		const header = /^\[(\d+)\]\s+(.+?)\s*$/.exec(line);
		if (header) {
			if (current) turns.push(current);
			current = header[2] === 'Barf Mountain'
				? { turn: Number(header[1]), meat: 0 }
				: null;
			continue;
		}
		const marginal = /Marginal MPA:\s*([\d,.\-]+)\s*\[raw\]/.exec(line);
		if (marginal) {
			const val = Number(marginal[1].replace(/,/g, ''));
			if (Number.isFinite(val)) marginalRaw.push(val);
		}
		if (!current) continue;
		const meatGain = /^You gain ([\d,]+) Meat\b/.exec(line);
		if (meatGain) {
			current.meat += Number(meatGain[1].replace(/,/g, ''));
		}
	}
	if (current) turns.push(current);

	const distinctTurnNumbers = [...new Set(turns.map((t) => t.turn))].sort((a, b) => a - b);
	const totalMeat = turns.reduce((sum, t) => sum + t.meat, 0);
	const paidTurns = distinctTurnNumbers.length;
	const tailSet = new Set(distinctTurnNumbers.slice(-100));
	const tailMeat = turns
		.filter((t) => tailSet.has(t.turn))
		.reduce((sum, t) => sum + t.meat, 0);

	return {
		paidTurns,
		totalMeat,
		meatPerTurn: paidTurns > 0 ? Math.round(totalMeat / paidTurns) : null,
		last100MeatPerTurn: tailSet.size > 0 ? Math.round(tailMeat / tailSet.size) : null,
		garboMarginalRaw: marginalRaw,
	};
}

/**
 * Parse completionism turn summaries and interrupted-turn reconciliations from
 * a session log or console output.
 */
function parseCompletionLog(text) {
	const lines = String(text || '').split(/\r?\n/);
	const tasks = {
		'completion.leprecondo': { turns: 0, maxModeTurns: 0, freeFights: 0, runs: 0, locket: 0, heartstone: 0, leprecondo: 0, cupid: 0 },
		'completion.heartstone': { turns: 0, maxModeTurns: 0, freeFights: 0, runs: 0, locket: 0, heartstone: 0, leprecondo: 0, cupid: 0 },
		'completion.locket': { turns: 0, maxModeTurns: 0, freeFights: 0, runs: 0, locket: 0, heartstone: 0, leprecondo: 0, cupid: 0 },
	};
	let structuredTaskCount = 0;
	let summary = null;
	let reconciledTurns = 0;
	let reportedCap = null;
	let recordedTurnValue = null;
	let recordedSpendFraction = null;
	let maxPhaseTurns = 0;
	const legacyRuns = [];
	const seenTaskPayloads = new Set();

	for (const line of lines) {
		// Skip lines replayed by smmDPrintJournal() inside session logs
		// (format: "HH:mm:ss NOTE <task> | ... | SMM_COMPLETION_...").
		if (/^\d{2}:\d{2}:\d{2}\s+NOTE\s+/.test(line.trim())) continue;

		const taskIdx = line.indexOf('SMM_COMPLETION_TASK ');
		if (taskIdx >= 0) {
			const payload = line.slice(taskIdx + 'SMM_COMPLETION_TASK '.length).trim();
			if (seenTaskPayloads.has(payload)) continue;
			seenTaskPayloads.add(payload);
			const kv = parseKeyValues(payload);
			if (COMPLETION_TURN_TASKS.has(kv.task)) {
				structuredTaskCount += 1;
				const bucket = tasks[kv.task];
				bucket.runs += 1;
				bucket.turns += Number(kv.runTurns) || 0;
				if (Number(kv.modeTurns) > bucket.maxModeTurns) bucket.maxModeTurns = Number(kv.modeTurns);
				bucket.freeFights += Number(kv.freeFights) || 0;
				bucket.locket += Number(kv.locket) || 0;
				bucket.heartstone += Number(kv.heartstone) || 0;
				bucket.leprecondo += Number(kv.leprecondo) || 0;
				bucket.cupid += Number(kv.cupid) || 0;
				if (Number(kv.phaseTurns) > maxPhaseTurns) maxPhaseTurns = Number(kv.phaseTurns);
				if (Number(kv.cap) > 0) reportedCap = Number(kv.cap);
				if (Number(kv.turnValue) > 0) recordedTurnValue = Number(kv.turnValue);
				const fm = Number(kv.forgoneMeat);
				const sc = Number(kv.spendCapImpact);
				if (fm > 0 && Number.isFinite(sc) && sc >= 0) {
					recordedSpendFraction = clampSpendFraction(Number((sc / fm).toFixed(4)));
				}
			}
			continue;
		}

		const sumIdx = line.indexOf('SMM_COMPLETION_SUMMARY ');
		if (sumIdx >= 0) {
			const kv = parseKeyValues(line.slice(sumIdx + 'SMM_COMPLETION_SUMMARY '.length));
			summary = {
				leprecondo: Number(kv.leprecondo) || 0,
				heartstone: Number(kv.heartstone) || 0,
				locket: Number(kv.locket) || 0,
				total: Number(kv.total) || 0,
				cap: Number(kv.cap) || DEFAULT_COMPLETION_CAP,
				freeFights: Number(kv.freeFights) || 0,
				turnValue: Number(kv.turnValue) || 0,
				forgoneMeat: Number(kv.forgoneMeat) || 0,
				measuredTurnValue: Number(kv.measuredTurnValue) || MEASURED_BARF_TURN_VALUE,
				measuredForgoneMeat: Number(kv.measuredForgoneMeat) || 0,
				spendCapImpact: Number(kv.spendCapImpact) || 0,
				capForgoneMeat: Number(kv.capForgoneMeat) || 0,
			};
			if (summary.total > maxPhaseTurns) maxPhaseTurns = summary.total;
			if (summary.cap > 0) reportedCap = summary.cap;
			if (summary.turnValue > 0) recordedTurnValue = summary.turnValue;
			if (summary.forgoneMeat > 0 && summary.spendCapImpact >= 0) {
				recordedSpendFraction = clampSpendFraction(Number((summary.spendCapImpact / summary.forgoneMeat).toFixed(4)));
			}
			continue;
		}

		const rec = /reconciled (\d+) uncharged completion turns from interrupted (completion\.\w+)/.exec(line);
		if (rec) {
			const added = Number(rec[1]) || 0;
			reconciledTurns += added;
			if (COMPLETION_TURN_TASKS.has(rec[2])) {
				tasks[rec[2]].turns += added;
			}
			continue;
		}

		const legacy = /smmDaily:\s+(completion\.(?:leprecondo|heartstone|locket))\s+spent\s+(\d+)\s+turns\s+\((\d+)\s+of\s+(\d+)\s+completion turns today/.exec(line);
		if (legacy) {
			legacyRuns.push({
				task: legacy[1],
				runTurns: Number(legacy[2]) || 0,
				phaseTurns: Number(legacy[3]) || 0,
				cap: Number(legacy[4]) || DEFAULT_COMPLETION_CAP,
			});
		}
	}

	if (structuredTaskCount === 0 && legacyRuns.length > 0) {
		for (const run of legacyRuns) {
			tasks[run.task].runs += 1;
			tasks[run.task].turns += run.runTurns;
			if (run.phaseTurns > maxPhaseTurns) maxPhaseTurns = run.phaseTurns;
			if (run.cap > 0) reportedCap = run.cap;
		}
	}

	const lepTurns = Math.max(tasks['completion.leprecondo'].turns, tasks['completion.leprecondo'].maxModeTurns);
	const heartTurns = Math.max(tasks['completion.heartstone'].turns, tasks['completion.heartstone'].maxModeTurns);
	const locketTurns = Math.max(tasks['completion.locket'].turns, tasks['completion.locket'].maxModeTurns);
	const summedTaskTurns = lepTurns + heartTurns + locketTurns;
	const totalTurns = Math.max(summary ? summary.total : 0, maxPhaseTurns, summedTaskTurns);
	const totalFreeFights = Math.max(
		summary ? summary.freeFights : 0,
		tasks['completion.leprecondo'].freeFights +
			tasks['completion.heartstone'].freeFights +
			tasks['completion.locket'].freeFights,
	);

	return {
		tasks,
		summary,
		reconciledTurns,
		totalTurns,
		totalFreeFights,
		reportedCap,
		recordedTurnValue,
		recordedSpendFraction,
		usedStructuredOutput: structuredTaskCount > 0 || summary !== null,
	};
}

/**
 * Parse smmDaily journal files (tab-separated rows written by map_to_file on
 * SmmDLine [int]). Tracks normal attempts, interrupted attempts, retries, and
 * journaled paid turns across completionism tasks.
 */
function parseCompletionJournal(text) {
	const lines = String(text || '').split(/\r?\n/);
	const openBegin = {};
	const tasks = {
		'completion.leprecondo': { turns: 0, interruptedElapsed: 0, attempts: 0, interrupted: 0 },
		'completion.heartstone': { turns: 0, interruptedElapsed: 0, attempts: 0, interrupted: 0 },
		'completion.locket': { turns: 0, interruptedElapsed: 0, attempts: 0, interrupted: 0 },
	};
	let isJournal = false;
	let epochDate = null;
	const noteLines = [];

	for (const line of lines) {
		if (!line.trim()) continue;
		const cols = line.split('\t');
		if (cols.length < 9 || !/^\d+$/.test(cols[0])) continue;
		const event = cols[4];
		if (!['BEGIN', 'END', 'SKIP', 'DRY', 'DONE', 'FAIL', 'STOP', 'NOTE', 'GAP', 'RETRY'].includes(event)) continue;
		isJournal = true;
		const dateMatch = /^(\d{8}):/.exec(cols[1]);
		if (dateMatch) epochDate = dateMatch[1];
		const task = cols[3];
		const turns = Number(cols[5]) || 0;
		const note = cols.slice(9).join('\t');

		if (event === 'NOTE' && (note.includes('SMM_COMPLETION_TASK ') || note.includes('SMM_COMPLETION_SUMMARY '))) {
			noteLines.push(note);
		}
		if (!COMPLETION_TURN_TASKS.has(task)) continue;

		if (event === 'BEGIN') {
			openBegin[task] = turns;
			tasks[task].attempts += 1;
		} else if (event === 'END') {
			const interrupted = note.startsWith('interrupted;');
			let delta = 0;
			if (openBegin[task] !== undefined) {
				delta = Math.max(0, turns - openBegin[task]);
				delete openBegin[task];
			} else {
				const m = /(?:^|,\s*)turns (\d+)|(\d+) turns played since it began/.exec(note);
				if (m) delta = Number(m[1] || m[2]) || 0;
			}
			// An interrupted END is written at next-run smmDCloseInterrupted() and
			// therefore includes any manual/garbo turns played after the crash.
			// Keep it separate as an unverified upper bound instead of charging it
			// to completionism; reconciled turns come from structured NOTE lines.
			if (interrupted) {
				tasks[task].interrupted += 1;
				tasks[task].interruptedElapsed += delta;
			} else {
				tasks[task].turns += delta;
			}
		}
	}

	const totalTurns =
		tasks['completion.leprecondo'].turns +
		tasks['completion.heartstone'].turns +
		tasks['completion.locket'].turns;
	const interruptedAttempts =
		tasks['completion.leprecondo'].interrupted +
		tasks['completion.heartstone'].interrupted +
		tasks['completion.locket'].interrupted;
	const interruptedElapsed =
		tasks['completion.leprecondo'].interruptedElapsed +
		tasks['completion.heartstone'].interruptedElapsed +
		tasks['completion.locket'].interruptedElapsed;

	return {
		isJournal,
		epochDate,
		tasks,
		totalTurns,
		interruptedAttempts,
		interruptedElapsed,
		noteSummary: noteLines.length > 0 ? parseCompletionLog(noteLines.join('\n')) : null,
	};
}

function extractDateKey(filename, epochDate) {
	if (epochDate) return epochDate;
	const m = /(20\d{2})-?(\d{2})-?(\d{2})/.exec(String(filename || ''));
	return m ? `${m[1]}${m[2]}${m[3]}` : null;
}

/**
 * Pure opportunity-cost calculation for completionism turns against garbo's
 * Barf Mountain turn value and the daily half-net spending cap.
 */
function computeOpportunityCost({
	turns,
	cap = DEFAULT_COMPLETION_CAP,
	turnValue = DEFAULT_TURN_VALUE,
	measuredBarfMpa = MEASURED_BARF_TURN_VALUE,
	spendFraction = DEFAULT_SPEND_FRACTION,
}) {
	const safeTurns = Math.max(0, Math.round(Number(turns) || 0));
	const safeCap = Math.max(0, Math.round(Number(cap) || 0));
	const safeTurnValue = Math.max(0, Math.round(Number(turnValue) || 0));
	const safeMeasured = Math.max(0, Math.round(Number(measuredBarfMpa) || 0));
	const frac = clampSpendFraction(spendFraction);

	const forgoneMeatConfigured = safeTurns * safeTurnValue;
	const forgoneMeatMeasured = safeTurns * safeMeasured;
	const capForgoneMeatConfigured = safeCap * safeTurnValue;
	const capForgoneMeatMeasured = safeCap * safeMeasured;

	return {
		turns: safeTurns,
		cap: safeCap,
		capUtilization: safeCap > 0 ? Number((safeTurns / safeCap).toFixed(4)) : 0,
		capExceeded: safeCap > 0 && safeTurns > safeCap,
		fullCapObserved: safeCap > 0 && safeTurns >= safeCap,
		turnValue: safeTurnValue,
		measuredBarfMpa: safeMeasured,
		spendFraction: frac,
		forgoneMeatConfigured,
		forgoneMeatMeasured,
		capForgoneMeatConfigured,
		capForgoneMeatMeasured,
		spendCapImpactConfigured: Math.round(forgoneMeatConfigured * frac),
		spendCapImpactMeasured: Math.round(forgoneMeatMeasured * frac),
		capSpendCapImpactConfigured: Math.round(capForgoneMeatConfigured * frac),
		capSpendCapImpactMeasured: Math.round(capForgoneMeatMeasured * frac),
	};
}

function analyzeText(name, text, options = {}) {
	const journal = parseCompletionJournal(text);
	const log = journal.isJournal && journal.noteSummary ? journal.noteSummary : parseCompletionLog(text);
	const barf = journal.isJournal ? { paidTurns: 0, totalMeat: 0, meatPerTurn: null, last100MeatPerTurn: null, garboMarginalRaw: [] } : parseBarfSessionLog(text);

	const turnValue = options.turnValue ?? log.recordedTurnValue ?? DEFAULT_TURN_VALUE;
	const spendFraction = options.spendFraction !== undefined
		? clampSpendFraction(options.spendFraction)
		: (log.recordedSpendFraction ?? DEFAULT_SPEND_FRACTION);
	const cap = options.cap ?? log.reportedCap ?? DEFAULT_COMPLETION_CAP;
	const turns = journal.isJournal
		? Math.max(journal.totalTurns, log.totalTurns)
		: log.totalTurns;
	const underReportedTurns = journal.isJournal
		? Math.max(0, journal.totalTurns - log.totalTurns)
		: 0;
	const unverifiedInterruptedElapsed = journal.isJournal && !log.usedStructuredOutput
		? journal.interruptedElapsed
		: 0;
	const measuredMpa = barf.meatPerTurn ?? MEASURED_BARF_TURN_VALUE;
	const cost = computeOpportunityCost({
		turns,
		cap,
		turnValue,
		measuredBarfMpa: measuredMpa,
		spendFraction,
	});

	const sumLep = log.summary ? log.summary.leprecondo : 0;
	const sumHeart = log.summary ? log.summary.heartstone : 0;
	const sumLocket = log.summary ? log.summary.locket : 0;

	return {
		file: name,
		dateKey: extractDateKey(name, journal.epochDate),
		kind: journal.isJournal ? 'journal' : 'session-log',
		completionTurns: turns,
		freeFightsExcluded: log.totalFreeFights,
		interruptedAttempts: journal.interruptedAttempts,
		interruptedElapsed: journal.interruptedElapsed,
		unverifiedInterruptedElapsed,
		reconciledTurns: log.reconciledTurns,
		underReportedTurns,
		recordedTurnValue: log.recordedTurnValue,
		recordedSpendFraction: log.recordedSpendFraction,
		byTask: {
			leprecondo: Math.max(journal.isJournal ? journal.tasks['completion.leprecondo'].turns : 0, log.tasks['completion.leprecondo'].turns, log.tasks['completion.leprecondo'].maxModeTurns, sumLep),
			heartstone: Math.max(journal.isJournal ? journal.tasks['completion.heartstone'].turns : 0, log.tasks['completion.heartstone'].turns, log.tasks['completion.heartstone'].maxModeTurns, sumHeart),
			locket: Math.max(journal.isJournal ? journal.tasks['completion.locket'].turns : 0, log.tasks['completion.locket'].turns, log.tasks['completion.locket'].maxModeTurns, sumLocket),
		},
		barf,
		barfMpaSource: barf.meatPerTurn !== null ? 'session-log' : 'documented-baseline-4592',
		cost,
	};
}

function analyzeFiles(filePaths, options = {}) {
	const entries = filePaths.map((p) => {
		const content = fs.readFileSync(p, 'utf8');
		return analyzeText(path.basename(p), content, options);
	});

	// Group by dateKey so passing both a session log and a journal for the same
	// day does not double-count that day's completion turns. An explicit --date
	// pairs files whose game-day journal date and local session-log date differ.
	const forcedDateKey = options.date ? extractDateKey(options.date, null) || String(options.date) : null;
	const dayGroups = new Map();
	entries.forEach((entry, index) => {
		const key = forcedDateKey || entry.dateKey || `file:${index}`;
		if (!dayGroups.has(key)) dayGroups.set(key, []);
		dayGroups.get(key).push(entry);
	});

	const daySummaries = [];
	for (const group of dayGroups.values()) {
		const turns = group.reduce((m, e) => Math.max(m, e.completionTurns), 0);
		const freeFights = group.reduce((m, e) => Math.max(m, e.freeFightsExcluded), 0);
		const barfTurns = group.reduce((sum, e) => sum + e.barf.paidTurns, 0);
		const barfMeat = group.reduce((sum, e) => sum + e.barf.totalMeat, 0);
		const dayCap = options.cap ?? group.find((e) => e.cost.cap > 0)?.cost.cap ?? DEFAULT_COMPLETION_CAP;
		const dayTurnValue = options.turnValue ?? group.find((e) => e.recordedTurnValue > 0)?.recordedTurnValue ?? DEFAULT_TURN_VALUE;
		const daySpendFraction = options.spendFraction !== undefined
			? clampSpendFraction(options.spendFraction)
			: (group.find((e) => e.recordedSpendFraction !== null)?.recordedSpendFraction ?? DEFAULT_SPEND_FRACTION);
		const dayMpa = barfTurns > 0 ? Math.round(barfMeat / barfTurns) : MEASURED_BARF_TURN_VALUE;
		const dayCost = computeOpportunityCost({
			turns,
			cap: dayCap,
			turnValue: dayTurnValue,
			measuredBarfMpa: dayMpa,
			spendFraction: daySpendFraction,
		});
		daySummaries.push({ turns, freeFights, barfTurns, barfMeat, cap: dayCap, turnValue: dayTurnValue, spendFraction: daySpendFraction, cost: dayCost });
	}

	const totalCompletionTurns = daySummaries.reduce((sum, d) => sum + d.turns, 0);
	const totalFreeFightsExcluded = daySummaries.reduce((sum, d) => sum + d.freeFights, 0);
	const totalBarfTurns = daySummaries.reduce((sum, d) => sum + d.barfTurns, 0);
	const totalBarfMeat = daySummaries.reduce((sum, d) => sum + d.barfMeat, 0);
	const aggregateBarfMpa = totalBarfTurns > 0 ? Math.round(totalBarfMeat / totalBarfTurns) : MEASURED_BARF_TURN_VALUE;
	const cap = options.cap ?? daySummaries.find((d) => d.cap > 0)?.cap ?? DEFAULT_COMPLETION_CAP;
	const aggTurnValue = options.turnValue ?? daySummaries.find((d) => d.turnValue > 0)?.turnValue ?? DEFAULT_TURN_VALUE;
	const aggSpendFraction = options.spendFraction !== undefined
		? clampSpendFraction(options.spendFraction)
		: (daySummaries.find((d) => d.spendFraction !== null)?.spendFraction ?? DEFAULT_SPEND_FRACTION);
	const maxDailyCompletionTurns = daySummaries.reduce((m, d) => Math.max(m, d.turns), 0);
	const fullCapObserved = daySummaries.some((d) => d.cost.fullCapObserved);

	const baseAggCost = computeOpportunityCost({
		turns: totalCompletionTurns,
		cap,
		turnValue: aggTurnValue,
		measuredBarfMpa: aggregateBarfMpa,
		spendFraction: aggSpendFraction,
	});
	// Preserve per-day recorded turnValue, Barf MPA, and spendFraction valuations in aggregate totals.
	const sumForgoneConfigured = daySummaries.reduce((sum, d) => sum + d.cost.forgoneMeatConfigured, 0);
	const sumForgoneMeasured = daySummaries.reduce((sum, d) => sum + d.cost.forgoneMeatMeasured, 0);
	const sumSpendCapConfigured = daySummaries.reduce((sum, d) => sum + d.cost.spendCapImpactConfigured, 0);
	const sumSpendCapMeasured = daySummaries.reduce((sum, d) => sum + d.cost.spendCapImpactMeasured, 0);
	const aggregateCost = {
		...baseAggCost,
		forgoneMeatConfigured: sumForgoneConfigured,
		forgoneMeatMeasured: sumForgoneMeasured,
		spendCapImpactConfigured: sumSpendCapConfigured,
		spendCapImpactMeasured: sumSpendCapMeasured,
	};

	const unpairedCompletionDays = daySummaries.filter((d) => d.turns > 0 && d.barfTurns === 0).length;
	const barfWithoutCompletionDays = daySummaries.filter((d) => d.barfTurns > 0 && d.turns === 0).length;
	const dateMismatchWarning = unpairedCompletionDays > 0 && barfWithoutCompletionDays > 0
		? 'completion turns and Barf turns landed in different day groups (game-day journal vs local-date session log?); unpaired completion days were priced at the 4,592 baseline — pass --date YYYYMMDD to pair them explicitly'
		: null;
	const barfMpaSource = totalBarfTurns === 0
		? 'documented-baseline-4592'
		: (unpairedCompletionDays > 0 ? 'mixed-measured-and-baseline-4592' : 'measured-session-logs');

	return {
		files: entries,
		aggregate: {
			fileCount: entries.length,
			dayCount: daySummaries.length,
			totalCompletionTurns,
			maxDailyCompletionTurns,
			totalFreeFightsExcluded,
			totalBarfTurns,
			totalBarfMeat,
			barfMpa: aggregateBarfMpa,
			barfMpaSource,
			unpairedCompletionDays,
			dateMismatchWarning,
			cap,
			fullCapObserved,
			anyCapExceeded: daySummaries.some((d) => d.cost.capExceeded),
			cost: aggregateCost,
			wideningGate: fullCapObserved
				? 'full cap observed in analyzed logs; review garbo opportunity cost and spending-cap impact before changing smm.daily.completionTurns'
				: `full ${cap}-turn cap not yet observed (max ${maxDailyCompletionTurns} turns in analyzed logs); measure a full ${cap}-turn day against garbo before widening the sweep`,
		},
	};
}

function formatReport(result) {
	const lines = [];
	for (const f of result.files) {
		lines.push(
			`${f.file} [${f.kind}]: ${f.completionTurns}/${f.cost.cap} completion turns ` +
			`(lep=${f.byTask.leprecondo}, heart=${f.byTask.heartstone}, locket=${f.byTask.locket}, freeExcluded=${f.freeFightsExcluded}` +
			`${f.interruptedAttempts ? `, interrupted=${f.interruptedAttempts}` : ''}` +
			`${f.underReportedTurns ? `, underReported=${f.underReportedTurns}` : ''}) | ` +
			`garbo cost: ${f.cost.forgoneMeatConfigured.toLocaleString('en-US')} Meat @ ${f.cost.turnValue}/turn ` +
			`(${f.cost.forgoneMeatMeasured.toLocaleString('en-US')} Meat @ ${f.cost.measuredBarfMpa}/turn [${f.barfMpaSource}]), ` +
			`spend cap -${f.cost.spendCapImpactConfigured.toLocaleString('en-US')} Meat`
		);
	}
	const agg = result.aggregate;
	lines.push(
		`TOTAL (${agg.fileCount} file${agg.fileCount === 1 ? '' : 's'}): ${agg.totalCompletionTurns} completion turns ` +
		`(max day ${agg.maxDailyCompletionTurns}/${agg.cap}), ${agg.totalFreeFightsExcluded} zero-turn free fights excluded`
	);
	lines.push(
		`OPPORTUNITY COST: ${agg.cost.forgoneMeatConfigured.toLocaleString('en-US')} Meat @ ${agg.cost.turnValue}/turn ` +
		`(${agg.cost.forgoneMeatMeasured.toLocaleString('en-US')} Meat @ ${agg.barfMpa}/turn [${agg.barfMpaSource}]); ` +
		`spend cap impact -${agg.cost.spendCapImpactConfigured.toLocaleString('en-US')} Meat`
	);
	lines.push(
		`FULL ${agg.cap}-TURN CAP PROJECTION: ${agg.cost.capForgoneMeatConfigured.toLocaleString('en-US')} Meat @ ${agg.cost.turnValue}/turn ` +
		`(${agg.cost.capForgoneMeatMeasured.toLocaleString('en-US')} Meat @ ${agg.barfMpa}/turn); ` +
		`spend cap impact -${agg.cost.capSpendCapImpactConfigured.toLocaleString('en-US')} Meat`
	);
	if (agg.dateMismatchWarning) lines.push(`WARNING: ${agg.dateMismatchWarning}`);
	lines.push(`GATE: ${agg.wideningGate}`);
	return lines.join('\n');
}

function parseCliArgs(argv) {
	const options = { json: false };
	const files = [];
	for (let i = 0; i < argv.length; i += 1) {
		const arg = argv[i];
		if (arg === '--json') options.json = true;
		else if (arg === '--cap' && i + 1 < argv.length) options.cap = Number(argv[++i]);
		else if (arg === '--turn-value' && i + 1 < argv.length) options.turnValue = Number(argv[++i]);
		else if (arg === '--spend-fraction' && i + 1 < argv.length) options.spendFraction = Number(argv[++i]);
		else if (arg === '--date' && i + 1 < argv.length) options.date = argv[++i];
		else if (arg === '-h' || arg === '--help') options.help = true;
		else files.push(arg);
	}
	return { options, files };
}

if (require.main === module) {
	const { options, files } = parseCliArgs(process.argv.slice(2));
	if (options.help || files.length === 0) {
		console.error('Usage: node tools/measure-completion-cost.cjs [--json] [--cap 100] [--turn-value 4500] [--spend-fraction 0.5] [--date YYYYMMDD] <file...>');
		process.exit(options.help ? 0 : 1);
	}
	const result = analyzeFiles(files, options);
	console.log(options.json ? JSON.stringify(result, null, 2) : formatReport(result));
}

module.exports = {
	DEFAULT_TURN_VALUE,
	MEASURED_BARF_TURN_VALUE,
	DEFAULT_COMPLETION_CAP,
	DEFAULT_SPEND_FRACTION,
	parseBarfSessionLog,
	parseCompletionLog,
	parseCompletionJournal,
	computeOpportunityCost,
	analyzeText,
	analyzeFiles,
	formatReport,
	parseCliArgs,
};
