'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const runnerPath = path.join(__dirname, '..', 'tools', 'Invoke-KolDaily.ps1');
const runnerSource = fs.readFileSync(runnerPath, 'utf8');

function extractStashBlock(source) {
  const start = source.indexOf('$stashReturnCommands =');
  assert.ok(start >= 0, '$stashReturnCommands definition must exist in tools/Invoke-KolDaily.ps1');
  const end = source.indexOf('$rolloverDressupCommands =', start);
  assert.ok(end > start, '$stashReturnCommands must be defined before $rolloverDressupCommands');
  return source.slice(start, end);
}

// Mirrors the inline ASH loan-ledger check used inside $stashReturnCommands.
function inlineStashHasLoans(rawLedger) {
  const compact = String(rawLedger).replace(/\s+/g, '');
  if (!compact) return false;
  if (/^\{"version":[0-9]+,"loans":\[\]\}$|^\{"loans":\[\](,"version":[0-9]+)?\}$/.test(compact)) return false;
  return compact.replace(/,/g, '') !== '';
}

test('runner defines post-run clan stash safety tail with full execution guards (#806)', () => {
  const block = extractStashBlock(runnerSource);
  assert.ok(block.includes("if ($Mode -eq 'Run')"), 'only runs in Run mode, not Plan mode');
  for (const guard of [
    'try; ash if (',
    'my_id().to_int() > 0',
    'get_property("_smm.daily.runnerAuditEpoch") == today_to_string() + ":" + my_ascensions() + ":" + my_id()',
    'get_property("smm.daily.runner") == "true"',
    'get_property("smm.daily.dryRun") != "true"',
    'current_round() == 0 && !handling_choice()',
    'get_property("garboStashItems") != ""',
    'cli_execute("garbo returnstash")',
    'abort("clan stash loans remain after garbo returnstash")',
    'else; ash print("SMM_DAILY_COMMAND_FAILED: clan stash return failed (garbo returnstash); inspect garboStashItems");',
  ]) {
    assert.ok(block.includes(guard), `stash return safety tail must include: ${guard}`);
  }
});

test('runner wires $stashReturnCommands after second pass and before rollover dressup, status, journal, and END', () => {
  const cmdsStart = runnerSource.indexOf('$cmds = @(');
  assert.ok(cmdsStart >= 0, '$cmds list must exist');
  const cmdsEnd = runnerSource.indexOf('function Invoke-DailyAttempt', cmdsStart);
  assert.ok(cmdsEnd > cmdsStart, '$cmds list must precede Invoke-DailyAttempt');
  const cmdsSection = runnerSource.slice(cmdsStart, cmdsEnd);

  const at = (needle) => {
    const idx = cmdsSection.indexOf(needle);
    assert.ok(idx >= 0, `$cmds must contain ${needle}`);
    return idx;
  };

  const secondPassIdx = at('New-KolDailySecondPassCommand $runId');
  const stashIdx = at('+ $stashReturnCommands + $rolloverDressupCommands + @(');
  const auditIdx = at('New-KolDailyAuditCommand');
  const statusIdx = at("'smmdaily status'");
  const journalIdx = at("'smmdaily journal 40'");
  const endIdx = at("New-KolDailyBoundaryCommand $runId 'END'");

  assert.ok(secondPassIdx < stashIdx, 'stash return runs after second pass');
  assert.ok(stashIdx < auditIdx, 'stash return runs before audit');
  assert.ok(auditIdx < statusIdx, 'audit runs before smmdaily status');
  assert.ok(statusIdx < journalIdx, 'smmdaily status runs before smmdaily journal 40');
  assert.ok(journalIdx < endIdx, 'journal runs before END boundary');
});

test('runner inline stash-loan predicate matches empty, zero-loan JSON, active JSON, legacy CSV, and malformed values', () => {
  const block = extractStashBlock(runnerSource);
  assert.ok(
    block.includes('^\\\\{\\"version\\":[0-9]+,\\"loans\\":\\\\[\\\\]\\\\}$|^\\\\{\\"loans\\":\\\\[\\\\](,\\"version\\":[0-9]+)?\\\\}$'),
    'runner command must carry the exact zero-loan JSON exclusion regex'
  );

  for (const clean of [
    '',
    '   ',
    ',,,',
    '{"version":1,"loans":[]}',
    '{ "version": 1, "loans" : [ ] }',
    '{"loans":[],"version":1}',
    '{"loans":[]}',
  ]) {
    assert.equal(inlineStashHasLoans(clean), false, `expected no loans for ${JSON.stringify(clean)}`);
  }

  for (const active of [
    '{"version":1,"loans":[{"clanId":14909,"itemId":123,"quantity":1}]}',
    '{"version":1,"meta":{"loans":[]},"loans":[{"itemId":1}]}',
    '123,456',
    '{malformed',
  ]) {
    assert.equal(inlineStashHasLoans(active), true, `expected loans for ${JSON.stringify(active)}`);
  }
});
