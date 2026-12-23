'use strict';

const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const test = require('node:test');

const {
	DEFAULT_TURN_VALUE,
	MEASURED_BARF_TURN_VALUE,
	parseBarfSessionLog,
	parseCompletionLog,
	parseCompletionJournal,
	computeOpportunityCost,
	analyzeText,
	analyzeFiles,
	formatReport,
	parseCliArgs,
} = require('../tools/measure-completion-cost.cjs');

test('computeOpportunityCost computes configured, measured and spend-cap impact for 19 and 100 turns', () => {
	const dec2 = computeOpportunityCost({
		turns: 19,
		cap: 100,
		turnValue: DEFAULT_TURN_VALUE,
		measuredBarfMpa: MEASURED_BARF_TURN_VALUE,
		spendFraction: 0.5,
	});
	assert.equal(dec2.forgoneMeatConfigured, 85500);
	assert.equal(dec2.forgoneMeatMeasured, 87248);
	assert.equal(dec2.spendCapImpactConfigured, 42750);
	assert.equal(dec2.spendCapImpactMeasured, 43624);
	assert.equal(dec2.capForgoneMeatConfigured, 450000);
	assert.equal(dec2.capForgoneMeatMeasured, 459200);
	assert.equal(dec2.capSpendCapImpactConfigured, 225000);
	assert.equal(dec2.fullCapObserved, false);
	assert.equal(dec2.capExceeded, false);

	const full = computeOpportunityCost({ turns: 100, cap: 100, spendFraction: 0.9 });
	assert.equal(full.spendFraction, 0.5, 'spend fraction is capped at 0.5 per aftercore spending rule 2');
	assert.equal(full.forgoneMeatConfigured, 450000);
	assert.equal(full.spendCapImpactConfigured, 225000);
	assert.equal(full.fullCapObserved, true);
	assert.equal(full.capExceeded, false);

	const over = computeOpportunityCost({ turns: 102, cap: 100 });
	assert.equal(over.capExceeded, true);
});

test('parseBarfSessionLog excludes zero-turn free fights from paid turn count', () => {
	const session = [
		'[100] Barf Mountain',
		'Encounter: garbage tourist',
		'You gain 4,600 Meat',
		'[100] Barf Mountain',
		'Encounter: sausage goblin',
		'You gain 200 Meat',
		'[101] Barf Mountain',
		'Encounter: angry tourist',
		'You gain 4,400 Meat',
		'[102] The Dire Warren',
		'You gain 9,999 Meat',
		'Marginal MPA: 3,839.2 [raw]',
	].join('\n');

	const barf = parseBarfSessionLog(session);
	assert.equal(barf.paidTurns, 2, 'two fights on turn [100] count as 1 paid turn');
	assert.equal(barf.totalMeat, 9200);
	assert.equal(barf.meatPerTurn, 4600);
	assert.equal(barf.last100MeatPerTurn, 4600);
	assert.deepEqual(barf.garboMarginalRaw, [3839.2]);
});

test('parseCompletionLog reads structured per-task and phase summaries and excludes free fights', () => {
	const log = [
		'SMM_COMPLETION_TASK task=completion.leprecondo runTurns=6 modeTurns=6 phaseTurns=6 cap=100 freeFights=1 locket=0 heartstone=1 leprecondo=1 cupid=1 turnValue=4500 forgoneMeat=27000 spendCapImpact=13500',
		'SMM_COMPLETION_TASK task=completion.heartstone runTurns=8 modeTurns=8 phaseTurns=14 cap=100 freeFights=2 locket=0 heartstone=2 leprecondo=0 cupid=0 turnValue=4500 forgoneMeat=36000 spendCapImpact=18000',
		'SMM_COMPLETION_TASK task=completion.locket runTurns=5 modeTurns=5 phaseTurns=19 cap=100 freeFights=0 locket=1 heartstone=0 leprecondo=0 cupid=0 turnValue=4500 forgoneMeat=22500 spendCapImpact=11250',
		'SMM_COMPLETION_SUMMARY leprecondo=6 heartstone=8 locket=5 total=19 cap=100 freeFights=3 turnValue=4500 forgoneMeat=85500 measuredTurnValue=4592 measuredForgoneMeat=87248 spendCapImpact=42750 capForgoneMeat=450000',
	].join('\n');

	const parsed = parseCompletionLog(log);
	assert.equal(parsed.usedStructuredOutput, true);
	assert.equal(parsed.totalTurns, 19);
	assert.equal(parsed.totalFreeFights, 3);
	assert.equal(parsed.tasks['completion.leprecondo'].turns, 6);
	assert.equal(parsed.tasks['completion.heartstone'].turns, 8);
	assert.equal(parsed.tasks['completion.locket'].turns, 5);
	assert.equal(parsed.reportedCap, 100);
});

test('parseCompletionLog falls back to legacy output and counts reconciled interrupted turns', () => {
	const log = [
		'smmDaily: completion.leprecondo spent 6 turns (6 of 100 completion turns today): 0 new locket monsters, 1 Heartstone letters, 1 Leprecondo pieces, 1 familiar equipment.',
		'smmDaily: reconciled 2 uncharged completion turns from interrupted completion.locket (16 of 100 today).',
		'smmDaily: completion.locket spent 3 turns (19 of 100 completion turns today): 1 new locket monsters, 0 Heartstone letters, 0 Leprecondo pieces, 0 familiar equipment.',
	].join('\n');

	const parsed = parseCompletionLog(log);
	assert.equal(parsed.usedStructuredOutput, false);
	assert.equal(parsed.reconciledTurns, 2);
	assert.equal(parsed.tasks['completion.locket'].turns, 5);
	assert.equal(parsed.totalTurns, 19);
});

test('parseCompletionJournal accounts for interrupted and retried attempts and flags under-reporting', () => {
	const journal = [
		'1\t20261202:10:1\t08:00:00\tcompletion.leprecondo\tBEGIN\t1000\t300\t100000\t2000\ton; engine-v1 1|false|false|0|',
		'2\t20261202:10:1\t08:01:00\tcompletion.leprecondo\tEND\t1006\t294\t100000\t2000\tturns 6, Meat +0; engine-v1 1|true|false|0|',
		'3\t20261202:10:1\t08:01:05\tcompletion.heartstone\tBEGIN\t1006\t294\t100000\t2000\ton; engine-v1 1|false|false|0|',
		'4\t20261202:10:1\t08:02:00\tcompletion.heartstone\tEND\t1014\t286\t100000\t2000\tturns 8, Meat +0; engine-v1 1|true|false|0|',
		'5\t20261202:10:1\t08:02:05\tcompletion.locket\tBEGIN\t1014\t286\t100000\t2000\ton; engine-v1 1|false|false|0|',
		'6\t20261202:10:1\t08:05:00\tcompletion.locket\tEND\t1016\t284\t100000\t2000\tinterrupted; closed by the next run, 2 turns played since it began; engine-v1 1|false|false|0|interrupted',
		'7\t20261202:10:1\t08:05:10\tcompletion.locket\tBEGIN\t1016\t284\t100000\t2000\ton, attempt 2; engine-v1 2|false|false|0|',
		'8\t20261202:10:1\t08:06:00\tcompletion.locket\tNOTE\t1019\t281\t100000\t2000\tSMM_COMPLETION_TASK task=completion.locket runTurns=3 modeTurns=5 phaseTurns=19 cap=100 freeFights=1 locket=1 heartstone=0 leprecondo=0 cupid=0 turnValue=4500 forgoneMeat=13500 spendCapImpact=6750',
		'9\t20261202:10:1\t08:06:01\tcompletion.locket\tEND\t1019\t281\t100000\t2000\tturns 3, Meat +0; engine-v1 2|true|false|0|',
	].join('\n');

	const parsed = parseCompletionJournal(journal);
	assert.equal(parsed.isJournal, true);
	assert.equal(parsed.interruptedAttempts, 1);
	assert.equal(parsed.tasks['completion.locket'].attempts, 2);
	assert.equal(parsed.tasks['completion.locket'].turns, 3, 'completed journal turns exclude raw interrupted interval');
	assert.equal(parsed.tasks['completion.locket'].interruptedElapsed, 2);
	assert.equal(parsed.totalTurns, 17);

	const analysis = analyzeText('smm-daily-dec2.txt', journal);
	assert.equal(analysis.completionTurns, 19, 'reconciled structured NOTE supplies exact 19 turns including interrupted attempt');
	assert.equal(analysis.byTask.leprecondo, 6);
	assert.equal(analysis.byTask.heartstone, 8);
	assert.equal(analysis.byTask.locket, 5);
	assert.equal(analysis.freeFightsExcluded, 1);
	assert.equal(analysis.cost.forgoneMeatConfigured, 85500);
	assert.equal(analysis.cost.fullCapObserved, false);
});

test('parseCompletionJournal excludes post-abort garbo/manual turns from interrupted END rows', () => {
	const journal = [
		'1\t20261211:10:1\t08:00:00\tcompletion.locket\tBEGIN\t1000\t300\t100000\t2000\ton; engine-v1 1|false|false|0|',
		'2\t20261211:10:1\t09:30:00\tcompletion.locket\tEND\t1105\t195\t500000\t2000\tinterrupted; closed by the next run, 105 turns played since it began; engine-v1 1|false|false|0|interrupted',
		'3\t20261211:10:1\t09:35:00\tclose.report\tNOTE\t1105\t195\t500000\t2000\tSMM_COMPLETION_SUMMARY leprecondo=0 heartstone=0 locket=5 total=5 cap=100 freeFights=0 turnValue=4500 forgoneMeat=22500 measuredTurnValue=4592 measuredForgoneMeat=22960 spendCapImpact=5625 capForgoneMeat=450000',
	].join('\n');

	const analysis = analyzeText('smm-daily-20261211.txt', journal);
	assert.equal(analysis.completionTurns, 5, '100 post-abort garbo turns in interrupted END are NOT charged to completionism');
	assert.equal(analysis.byTask.locket, 5);
	assert.equal(analysis.interruptedElapsed, 105);
	assert.equal(analysis.underReportedTurns, 0);
	assert.equal(analysis.cost.fullCapObserved, false, 'post-abort turns must not falsely satisfy the 100-turn gate');
	assert.equal(analysis.cost.capExceeded, false);
	assert.equal(analysis.cost.spendFraction, 0.25, 'preserves recorded 0.25 spending fraction (5625 / 22500)');
	assert.equal(analysis.cost.spendCapImpactConfigured, 5625);
});

test('analyzeFiles and CLI combine session Barf MPA with completion turns and preserve widening gate', () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kol-completion-cost-'));
	try {
		const sessionPath = path.join(dir, 'Tquilla_20261211.txt');
		fs.writeFileSync(sessionPath, [
			'SMM_COMPLETION_SUMMARY leprecondo=6 heartstone=8 locket=5 total=19 cap=100 freeFights=2 turnValue=4500 forgoneMeat=85500 measuredTurnValue=4592 measuredForgoneMeat=87248 spendCapImpact=42750 capForgoneMeat=450000',
			'[500] Barf Mountain',
			'You gain 4,700 Meat',
			'[501] Barf Mountain',
			'You gain 4,500 Meat',
		].join('\n'), 'utf8');

		const result = analyzeFiles([sessionPath]);
		assert.equal(result.aggregate.totalCompletionTurns, 19);
		assert.equal(result.files[0].byTask.leprecondo, 6, 'summary-only fixture populates byTask.leprecondo');
		assert.equal(result.files[0].byTask.heartstone, 8, 'summary-only fixture populates byTask.heartstone');
		assert.equal(result.files[0].byTask.locket, 5, 'summary-only fixture populates byTask.locket');
		assert.equal(result.aggregate.barfMpa, 4600);
		assert.equal(result.aggregate.barfMpaSource, 'measured-session-logs');
		assert.equal(result.aggregate.cost.forgoneMeatMeasured, 19 * 4600);
		assert.equal(result.aggregate.fullCapObserved, false);
		assert.match(result.aggregate.wideningGate, /full 100-turn cap not yet observed/);

		const textOut = formatReport(result);
		assert.match(textOut, /FULL 100-TURN CAP PROJECTION/);

		const cliJson = execFileSync(process.execPath, [
			path.join(__dirname, '..', 'tools', 'measure-completion-cost.cjs'),
			'--json',
			sessionPath,
		], { encoding: 'utf8' });
		const cliParsed = JSON.parse(cliJson);
		assert.equal(cliParsed.aggregate.totalCompletionTurns, 19);
		assert.equal(cliParsed.aggregate.barfMpa, 4600);
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test('analyzer includes later phaseTurns after an earlier summary and honors recorded turnValue', () => {
	const log = [
		'SMM_COMPLETION_SUMMARY leprecondo=6 heartstone=8 locket=46 total=60 cap=100 freeFights=1 turnValue=6000 forgoneMeat=360000 measuredTurnValue=4592 measuredForgoneMeat=275520 spendCapImpact=180000 capForgoneMeat=600000',
		'SMM_COMPLETION_TASK task=completion.locket runTurns=40 modeTurns=86 phaseTurns=100 cap=100 freeFights=0 locket=1 heartstone=0 leprecondo=0 cupid=0 turnValue=6000 forgoneMeat=240000 spendCapImpact=120000',
	].join('\n');

	const analysis = analyzeText('Tquilla_20261211.txt', log);
	assert.equal(analysis.completionTurns, 100, 'later phaseTurns=100 is not truncated by earlier total=60 summary');
	assert.equal(analysis.cost.fullCapObserved, true);
	assert.equal(analysis.cost.turnValue, 6000, 'honors recorded turnValue=6000 when no CLI override is given');
	assert.equal(analysis.cost.forgoneMeatConfigured, 600000);
	assert.equal(analysis.cost.spendCapImpactConfigured, 300000);

	const overridden = analyzeText('Tquilla_20261211.txt', log, { turnValue: 4500 });
	assert.equal(overridden.cost.turnValue, 4500, 'explicit CLI override still wins over recorded turnValue');
	assert.equal(overridden.cost.forgoneMeatConfigured, 450000);
});

test('analyzeFiles de-duplicates same-day session log and journal inputs', () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kol-completion-dedup-'));
	try {
		const sessionPath = path.join(dir, 'Tquilla_20261202.txt');
		const journalPath = path.join(dir, 'smm-daily-2771003-20261202-10-2771003.txt');
		fs.writeFileSync(sessionPath, [
			'SMM_COMPLETION_SUMMARY leprecondo=6 heartstone=8 locket=5 total=19 cap=100 freeFights=1 turnValue=6000 forgoneMeat=114000 measuredTurnValue=4592 measuredForgoneMeat=87248 spendCapImpact=57000 capForgoneMeat=600000',
			'[500] Barf Mountain',
			'You gain 4,600 Meat',
		].join('\n'), 'utf8');
		fs.writeFileSync(journalPath, [
			'1\t20261202:10:2771003\t08:00:00\tcompletion.leprecondo\tBEGIN\t1000\t300\t100000\t2000\ton; engine-v1 1|false|false|0|',
			'2\t20261202:10:2771003\t08:01:00\tcompletion.leprecondo\tEND\t1006\t294\t100000\t2000\tturns 6, Meat +0; engine-v1 1|true|false|0|',
			'3\t20261202:10:2771003\t08:01:05\tcompletion.heartstone\tBEGIN\t1006\t294\t100000\t2000\ton; engine-v1 1|false|false|0|',
			'4\t20261202:10:2771003\t08:02:00\tcompletion.heartstone\tEND\t1014\t286\t100000\t2000\tturns 8, Meat +0; engine-v1 1|true|false|0|',
			'5\t20261202:10:2771003\t08:02:05\tcompletion.locket\tBEGIN\t1014\t286\t100000\t2000\ton; engine-v1 1|false|false|0|',
			'6\t20261202:10:2771003\t08:03:00\tcompletion.locket\tEND\t1019\t281\t100000\t2000\tturns 5, Meat +0; engine-v1 1|true|false|0|',
		].join('\n'), 'utf8');

		const result = analyzeFiles([sessionPath, journalPath]);
		assert.equal(result.aggregate.fileCount, 2);
		assert.equal(result.aggregate.dayCount, 1);
		assert.equal(result.aggregate.totalCompletionTurns, 19, 'same-day session log + journal are de-duplicated instead of summed to 38');
		assert.equal(result.aggregate.cost.turnValue, 6000, 'aggregate preserves recorded turnValue=6000');
		assert.equal(result.aggregate.cost.forgoneMeatConfigured, 114000);

		const lowFracPath = path.join(dir, 'Tquilla_20261203.txt');
		fs.writeFileSync(lowFracPath, [
			'SMM_COMPLETION_SUMMARY leprecondo=0 heartstone=0 locket=100 total=100 cap=100 freeFights=0 turnValue=4500 forgoneMeat=450000 measuredTurnValue=4592 measuredForgoneMeat=459200 spendCapImpact=112500 capForgoneMeat=450000',
		].join('\n'), 'utf8');
		const lowFracResult = analyzeFiles([lowFracPath]);
		assert.equal(lowFracResult.aggregate.cost.spendFraction, 0.25, 'aggregate preserves recorded 0.25 spend fraction');
		assert.equal(lowFracResult.aggregate.cost.spendCapImpactConfigured, 112500);
		assert.equal(lowFracResult.aggregate.cost.capSpendCapImpactConfigured, 112500);
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test('parseCompletionLog ignores replayed smmDPrintJournal task lines without double-counting', () => {
	const log = [
		'SMM_COMPLETION_TASK task=completion.locket runTurns=50 modeTurns=50 phaseTurns=50 cap=100 freeFights=0 locket=1 heartstone=0 leprecondo=0 cupid=0 turnValue=4500 forgoneMeat=225000 spendCapImpact=112500',
		'08:06:00 NOTE completion.locket | turns 1050, adv 250, Meat 100000, MP 2000 | SMM_COMPLETION_TASK task=completion.locket runTurns=50 modeTurns=50 phaseTurns=50 cap=100 freeFights=0 locket=1 heartstone=0 leprecondo=0 cupid=0 turnValue=4500 forgoneMeat=225000 spendCapImpact=112500',
	].join('\n');

	const analysis = analyzeText('Tquilla_20261211.txt', log);
	assert.equal(analysis.completionTurns, 50, 'journal-report replay does not double-count 50 turns as 100');
	assert.equal(analysis.byTask.locket, 50);
	assert.equal(analysis.cost.fullCapObserved, false);
});

test('analyzeFiles sums per-day measured opportunity costs consistently with measured spend cap impact', () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kol-completion-multiday-'));
	try {
		const day1 = path.join(dir, 'Tquilla_20261201.txt');
		const day2 = path.join(dir, 'Tquilla_20261202.txt');
		fs.writeFileSync(day1, [
			'SMM_COMPLETION_SUMMARY leprecondo=0 heartstone=0 locket=100 total=100 cap=100 freeFights=0 turnValue=4500 forgoneMeat=450000 measuredTurnValue=4592 measuredForgoneMeat=459200 spendCapImpact=225000 capForgoneMeat=450000',
			'[100] Barf Mountain',
			'You gain 4,000 Meat',
		].join('\n'), 'utf8');
		const barfLines = [];
		for (let i = 0; i < 10; i += 1) {
			barfLines.push(`[${200 + i}] Barf Mountain`, 'You gain 6,000 Meat');
		}
		fs.writeFileSync(day2, [
			'SMM_COMPLETION_SUMMARY leprecondo=0 heartstone=0 locket=10 total=10 cap=100 freeFights=0 turnValue=4500 forgoneMeat=45000 measuredTurnValue=4592 measuredForgoneMeat=45920 spendCapImpact=22500 capForgoneMeat=450000',
			...barfLines,
		].join('\n'), 'utf8');

		const result = analyzeFiles([day1, day2]);
		assert.equal(result.aggregate.totalCompletionTurns, 110);
		assert.equal(result.aggregate.cost.forgoneMeatMeasured, 460000, '100*4000 + 10*6000 = 460,000 (not pooled-MPA 639,980)');
		assert.equal(result.aggregate.cost.spendCapImpactMeasured, 230000, 'matches half of summed per-day measured forgone Meat');
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test('analyzeFiles parses realistic logprint session log and warns/pairs across mismatched journal vs local dates', () => {
	const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kol-completion-real-log-'));
	try {
		// 1. Realistic standalone session log containing logprint() structured lines + Barf Mountain combats
		const realSession = path.join(dir, 'Tquilla_20261211.txt');
		fs.writeFileSync(realSession, [
			'[1001] The Haunted Pantry',
			'Encounter: possessed can of tomatoes',
			'Round 0: Tquilla wins initiative!',
			'You win the fight!',
			'SMM_COMPLETION_TASK task=completion.locket runTurns=100 modeTurns=100 phaseTurns=100 cap=100 freeFights=2 locket=10 heartstone=0 leprecondo=0 cupid=0 turnValue=4500 forgoneMeat=450000 spendCapImpact=225000',
			'[1101] Barf Mountain',
			'Encounter: garbage tourist',
			'You gain 5,000 Meat',
			'[1102] Barf Mountain',
			'Encounter: garbage tourist',
			'You gain 5,200 Meat',
			'SMM_COMPLETION_SUMMARY leprecondo=0 heartstone=0 locket=100 total=100 cap=100 freeFights=2 turnValue=4500 forgoneMeat=450000 measuredTurnValue=4592 measuredForgoneMeat=459200 spendCapImpact=225000 capForgoneMeat=450000',
		].join('\n'), 'utf8');

		const standalone = analyzeFiles([realSession]);
		assert.equal(standalone.aggregate.totalCompletionTurns, 100);
		assert.equal(standalone.aggregate.barfMpa, 5100);
		assert.equal(standalone.aggregate.barfMpaSource, 'measured-session-logs');
		assert.equal(standalone.aggregate.dateMismatchWarning, null);
		assert.equal(standalone.aggregate.cost.forgoneMeatMeasured, 510000);
		assert.equal(standalone.aggregate.fullCapObserved, true);

		// 2. Journal game-day date (20261210) paired with local-date session log (20261211)
		const journalPath = path.join(dir, 'smm-daily-journal-20261210.txt');
		const barfOnlySession = path.join(dir, 'Tquilla_20261211_barf.txt');
		fs.writeFileSync(journalPath, [
			'1\t20261210:10:2771003\t22:00:00\tcompletion.locket\tBEGIN\t1000\t300\t100000\t2000\ton; engine-v1 1|false|false|0|',
			'2\t20261210:10:2771003\t22:05:00\tcompletion.locket\tEND\t1020\t280\t100000\t2000\tturns 20, Meat +0; engine-v1 1|true|false|0|',
		].join('\n'), 'utf8');
		fs.writeFileSync(barfOnlySession, [
			'[1021] Barf Mountain',
			'You gain 5,000 Meat',
		].join('\n'), 'utf8');

		const mismatched = analyzeFiles([journalPath, barfOnlySession]);
		assert.equal(mismatched.aggregate.dayCount, 2);
		assert.equal(mismatched.aggregate.unpairedCompletionDays, 1);
		assert.equal(mismatched.aggregate.barfMpaSource, 'mixed-measured-and-baseline-4592');
		assert.ok(mismatched.aggregate.dateMismatchWarning, 'surfaces clear warning when completion and Barf turns land in different day groups');
		assert.match(formatReport(mismatched), /WARNING:.*--date YYYYMMDD/);

		// 3. Explicit --date pairing merges them into one day and uses measured Barf MPA
		const parsedCli = parseCliArgs(['--date', '20261210', journalPath, barfOnlySession]);
		assert.equal(parsedCli.options.date, '20261210');
		const paired = analyzeFiles(parsedCli.files, parsedCli.options);
		assert.equal(paired.aggregate.dayCount, 1);
		assert.equal(paired.aggregate.unpairedCompletionDays, 0);
		assert.equal(paired.aggregate.dateMismatchWarning, null);
		assert.equal(paired.aggregate.barfMpaSource, 'measured-session-logs');
		assert.equal(paired.aggregate.cost.forgoneMeatMeasured, 100000, '20 turns * 5,000 measured MPA = 100,000');
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

// #465: `--cap abc` used to print "FULL NaN-TURN CAP PROJECTION" and exit 0,
// and an empty or wrong file read as a measured "0 completion turns".
test('numeric options that are not usable numbers are refused, by the CLI with exit 2', () => {
	const { spawnSync } = require('node:child_process');
	const { validateOptions, runCli } = require('../tools/measure-completion-cost.cjs');
	const cli = path.join(__dirname, '..', 'tools', 'measure-completion-cost.cjs');

	assert.throws(() => parseCliArgs(['--cap', 'abc', 'x.txt']), /--cap must be a positive whole number/);
	assert.throws(() => parseCliArgs(['--cap', '0', 'x.txt']), /--cap/);
	assert.throws(() => parseCliArgs(['--cap', '12.5', 'x.txt']), /--cap/);
	assert.throws(() => parseCliArgs(['--cap', '', 'x.txt']), /--cap/);
	assert.throws(() => parseCliArgs(['--turn-value', 'xyz', 'x.txt']), /--turn-value/);
	assert.throws(() => parseCliArgs(['--turn-value', '-1', 'x.txt']), /--turn-value/);
	assert.throws(() => parseCliArgs(['--spend-fraction', 'half', 'x.txt']), /--spend-fraction/);
	assert.throws(() => parseCliArgs(['--spend-fraction', 'Infinity', 'x.txt']), /--spend-fraction/);
	assert.throws(() => parseCliArgs(['x.txt', '--cap']), /--cap requires a value/);
	assert.throws(() => parseCliArgs(['--turn-valeu', '4500', 'x.txt']), /Unknown option: --turn-valeu/);
	assert.throws(() => analyzeFiles([], { cap: NaN }), /--cap/);
	assert.throws(() => analyzeText('x.txt', '', { turnValue: NaN }), /--turn-value/);
	assert.throws(() => validateOptions({ cap: '100' }), /--cap/);

	const ok = parseCliArgs(['--cap', '50', '--turn-value', '0', '--spend-fraction', '0.25', 'x.txt']);
	assert.deepEqual(ok.options, { json: false, cap: 50, turnValue: 0, spendFraction: 0.25 });
	assert.deepEqual(ok.files, ['x.txt']);

	const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kol-completion-cost-'));
	try {
		const emptyPath = path.join(dir, 'empty.txt');
		fs.writeFileSync(emptyPath, '', 'utf8');
		const bad = spawnSync(process.execPath, [cli, '--cap', 'abc', '--turn-value', 'xyz', emptyPath], { encoding: 'utf8' });
		assert.equal(bad.status, 2);
		assert.equal(bad.stdout, '');
		assert.match(bad.stderr, /--cap must be a positive whole number/);
		assert.doesNotMatch(bad.stdout + bad.stderr, /NaN-TURN/);

		assert.equal(runCli(['--cap', 'abc', emptyPath]).exitCode, 2);
		assert.equal(runCli([]).exitCode, 1);
		assert.equal(runCli(['--help']).exitCode, 0);
		const missing = runCli([path.join(dir, 'no-such-log.txt')]);
		assert.equal(missing.exitCode, 2);
		assert.equal(missing.stdout, '');
		assert.match(missing.stderr, /ENOENT/);
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test('a file with nothing the tool reads is missing evidence, not a measured zero', () => {
	const { spawnSync } = require('node:child_process');
	const { runCli } = require('../tools/measure-completion-cost.cjs');
	const cli = path.join(__dirname, '..', 'tools', 'measure-completion-cost.cjs');

	// Each kind of input the tool reads is recognised, with or without completion turns.
	assert.equal(analyzeText('empty.txt', '').recognized, false);
	assert.equal(analyzeText('empty.txt', '').kind, 'unrecognized');
	assert.equal(analyzeText('notes.txt', 'Tquilla logged in\nsome other text\n').recognized, false);
	assert.equal(analyzeText('Tquilla_20261211.txt', '[500] Barf Mountain\nYou gain 4,700 Meat\n').recognized, true);
	assert.equal(analyzeText('Tquilla_20261211.txt', '[12] The Haunted Pantry\n').recognized, true, 'a session log with no Barf turn is still a session log');
	assert.equal(analyzeText('console.txt', 'SMM_COMPLETION_SUMMARY leprecondo=0 heartstone=0 locket=0 total=0 cap=100').recognized, true);
	assert.equal(analyzeText('console.txt', 'smmDaily: completion.locket spent 3 turns (3 of 100 completion turns today)').recognized, true);
	const journalRow = ['1', '20261211:0:0', '0', 'completion.locket', 'BEGIN', '100', '0', '0', '0', ''].join('\t');
	const journal = analyzeText('smm-daily-1.txt', journalRow);
	assert.equal(journal.kind, 'journal');
	assert.equal(journal.recognized, true);

	const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'kol-completion-cost-'));
	try {
		const emptyPath = path.join(dir, 'Tquilla_20261212.txt');
		const sessionPath = path.join(dir, 'Tquilla_20261211.txt');
		fs.writeFileSync(emptyPath, '\n', 'utf8');
		fs.writeFileSync(sessionPath, [
			'SMM_COMPLETION_SUMMARY leprecondo=6 heartstone=8 locket=5 total=19 cap=100 freeFights=2 turnValue=4500 forgoneMeat=85500 spendCapImpact=42750',
			'[500] Barf Mountain',
			'You gain 4,700 Meat',
		].join('\n'), 'utf8');

		const good = analyzeFiles([sessionPath]);
		assert.deepEqual(good.aggregate.unrecognizedFiles, []);
		assert.doesNotMatch(formatReport(good), /missing evidence/);
		assert.equal(runCli([sessionPath]).exitCode, 0);

		// One unreadable-as-evidence file among good ones still fails the run.
		const mixed = analyzeFiles([sessionPath, emptyPath]);
		assert.deepEqual(mixed.aggregate.unrecognizedFiles, ['Tquilla_20261212.txt']);
		assert.match(mixed.aggregate.wideningGate, /^evidence missing: 1 of 2 file/);
		assert.match(formatReport(mixed), /WARNING: Tquilla_20261212\.txt has no journal row, completion line or session-log turn/);

		const res = spawnSync(process.execPath, [cli, emptyPath], { encoding: 'utf8' });
		assert.equal(res.status, 2);
		assert.match(res.stderr, /no journal row, completion line or session-log turn in: Tquilla_20261212\.txt/);
		assert.match(res.stdout, /GATE: evidence missing/);
		assert.doesNotMatch(res.stdout, /not yet observed/);

		const json = spawnSync(process.execPath, [cli, '--json', sessionPath, emptyPath], { encoding: 'utf8' });
		assert.equal(json.status, 2);
		assert.deepEqual(JSON.parse(json.stdout).aggregate.unrecognizedFiles, ['Tquilla_20261212.txt']);
	} finally {
		fs.rmSync(dir, { recursive: true, force: true });
	}
});

test('a file named like an Object.prototype key is a file, and a null option is refused', () => {
	const parsed = parseCliArgs(['toString', 'constructor']);
	assert.deepEqual(parsed.files, ['toString', 'constructor']);
	const { validateOptions } = require('../tools/measure-completion-cost.cjs');
	assert.throws(() => validateOptions({ spendFraction: null }), /--spend-fraction/);
});
