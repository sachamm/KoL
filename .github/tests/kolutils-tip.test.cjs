// Issue #462 (B1): the KoLUtils tip workflow runs ci.yml's offline suite against
// KoLUtils main. It must stay the same suite as CI's (same jar, pins and commands)
// and must never gate a pull request or wake the workflows that follow CI.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { test } = require('node:test');

const read = name => fs.readFileSync(path.join(__dirname, '../workflows', name), 'utf8').replace(/\r\n/g, '\n');
const ci = read('ci.yml');
const tip = read('kolutils-tip.yml');
const lines = text => text.split('\n').map(line => line.trim()).filter(Boolean);
// The top-level "on" block, up to the next top-level key.
const triggers = text => (text.match(/^"?on"?:\n((?:[ \t].*\n|\n)*)/m) || [, ''])[1];
// ci.yml's offline job, up to the next job.
const ciOffline = (ci.match(/^  offline:\n((?:(?: {4}.*)?\n)*)/m) || [, ''])[1];

test('the workflow runs only by hand or on the KoLUtils dispatch', () => {
  const on = lines(triggers(tip));
  assert.deepEqual(on, ['workflow_dispatch: {}', 'repository_dispatch:', 'types:', '- kolutils-merged']);
  assert.doesNotMatch(tip, /^\s*(pull_request|pull_request_target|push|schedule|workflow_run):/m);
});

test('it is not CI and cannot be mistaken for its gate', () => {
  assert.match(tip, /^name: KoLUtils tip$/m);
  // Auto-merge PRs and Issue status run after the workflow named CI; the runner's
  // CI gate (#462 A1) and branch protection read the Repository CI check.
  for (const name of ['auto-merge.yml', 'issue-status.yml']) assert.match(read(name), /workflows: \["CI"\]/);
  assert.doesNotMatch(tip, /Repository CI/);
  assert.doesNotMatch(tip, /^\s*name: CI\s*$/m);
  // Its own concurrency group: never cancels or waits on a CI run on main.
  assert.match(tip, /^concurrency:\n {2}group: kolutils-tip\n/m);
});

test('it is read-only and never reads the dispatch payload', () => {
  assert.match(tip, /^permissions:\n {2}contents: read\n(?![ \t])/m);
  assert.doesNotMatch(tip, /client_payload|secrets\.|github\.event\./);
  assert.match(tip, /persist-credentials: false/);
});

test('KoLUtils is checked out at main, not at the CI pin', () => {
  const pin = ci.match(/ext\/KoLUtils" checkout --quiet --detach ([0-9a-f]{40})/);
  assert.ok(pin, 'ci.yml pins KoLUtils');
  assert.match(tip, /git -C "\$RUNNER_TEMP\/kol-offline\/ext\/KoLUtils" checkout --quiet --detach origin\/main\n/);
  assert.equal(tip.includes(pin[1]), false);
  // The suite uses that checkout as it is (SMM_KOLUTILS), not a fresh clone at the pin.
  assert.match(tip, /echo "SMM_KOLUTILS=\$RUNNER_TEMP\/kol-offline\/ext\/KoLUtils" >> "\$GITHUB_ENV"/);
});

test('everything else is ci.yml\'s offline job, line for line', () => {
  assert.ok(ciOffline.includes('bash tests/smmdaily-tests.sh'), 'found ci.yml\'s offline job');
  const tipLines = new Set(lines(tip));
  const skip = [
    /ext\/KoLUtils" checkout --quiet --detach/, // the one intended difference
    /^- name: Check out pinned script dependencies$/,
    /^- name: Verify PR CI snapshot$/, // pull_request only; this workflow has none
  ];
  // The PR snapshot step's body, which ends at the next step.
  const ciLines = lines(ciOffline.replace(/ {6}- name: Verify PR CI snapshot\n(?: {8}.*\n|\n)*/, ''));
  const missing = ciLines.filter(line => !skip.some(re => re.test(line)) && !tipLines.has(line));
  assert.deepEqual(missing, [], 'lines of ci.yml\'s offline job missing from kolutils-tip.yml');
  for (const key of ['runs-on: ubuntu-latest', 'timeout-minutes: 30']) assert.ok(tipLines.has(key), key);
});
