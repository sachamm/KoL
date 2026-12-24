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

// A step (its "- name:" line and the more deeply indented body) removed by name.
const dropStep = (text, name) => text.replace(new RegExp(` {6}- name: ${name}\\n(?: {8}.*\\n|\\n)*`), '');
// The KoLUtils checkout line, the only intended difference inside a shared step.
const dropKolUtils = list => list.filter(line => !/ext\/KoLUtils" checkout --quiet --detach/.test(line));

test('everything else is ci.yml\'s offline job, line for line and in order', () => {
  assert.ok(ciOffline.includes('bash tests/smmdaily-tests.sh'), 'found ci.yml\'s offline job');
  const tipOffline = (tip.match(/^  offline:\n((?:(?: {4}.*)?\n)*)/m) || [, ''])[1];
  assert.ok(tipOffline.includes('bash tests/smmdaily-tests.sh'), 'found kolutils-tip.yml\'s offline job');
  // CI only: the PR snapshot check (this workflow has no pull_request trigger).
  const ciLines = dropKolUtils(lines(dropStep(ciOffline, 'Verify PR CI snapshot')))
    .map(line => line === '- name: Check out pinned script dependencies' ? '- name: Check out KoLUtils main and the pinned script dependencies' : line);
  // Tip only: the job's display name and the step that records the commits under test.
  const tipLines = dropKolUtils(lines(dropStep(tipOffline, 'Record the commits under test')))
    .filter(line => line !== 'name: Offline suite against KoLUtils main');
  assert.deepEqual(tipLines, ciLines, 'kolutils-tip.yml\'s offline job differs from ci.yml\'s beyond the KoLUtils checkout');
});
