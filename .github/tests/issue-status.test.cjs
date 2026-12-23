// Offline tests for .github/workflows/issue-status.yml (#463). The workflow's inline script
// runs against an in-memory GitHub; nothing here calls the network.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { test } = require('node:test');

const workflow = fs.readFileSync(path.join(__dirname, '../workflows/issue-status.yml'), 'utf8').replace(/\r\n/g, '\n');
const scriptLines = workflow.split(/^ {10}script: \|\n/m)[1].split('\n');
const scriptEnd = scriptLines.findIndex(line => line !== '' && !line.startsWith(' '.repeat(12)));
const source = scriptLines.slice(0, scriptEnd === -1 ? scriptLines.length : scriptEnd)
  .map(line => line.replace(/^ {12}/, '')).join('\n');
const AsyncFunction = Object.getPrototypeOf(async () => {}).constructor;
const script = new AsyncFunction('github', 'context', 'core', source);

// issues: { number: { state, labels: [names], pull_request?, events?: [{ label, at }] } }
function makeGithub(issues, { missingOnRemove = [] } = {}) {
  const calls = [];
  const github = {
    rest: { issues: {
      get: async ({ issue_number }) => {
        const issue = issues[issue_number];
        return { data: { number: issue_number, state: issue.state, labels: issue.labels.map(name => ({ name })) } };
      },
      removeLabel: async ({ issue_number, name }) => {
        calls.push(`remove #${issue_number} ${name}`);
        if (missingOnRemove.includes(name)) throw Object.assign(new Error('Label does not exist'), { status: 404 });
        if (!issues[issue_number].labels.includes(name)) throw Object.assign(new Error('Label does not exist'), { status: 404 });
        issues[issue_number].labels = issues[issue_number].labels.filter(label => label !== name);
      },
      addLabels: async ({ issue_number, labels }) => {
        calls.push(`add #${issue_number} ${labels.join(',')}`);
        issues[issue_number].labels.push(...labels);
      },
      listForRepo() {},
      listEvents() {},
    } },
    paginate: async (method, args) => {
      if (method === github.rest.issues.listForRepo) {
        assert.equal(args.state, 'closed', 'the sweep lists closed issues only');
        return Object.entries(issues)
          .filter(([, issue]) => issue.state === args.state && issue.labels.includes(args.labels))
          .map(([number, issue]) => ({ number: Number(number), state: issue.state,
            labels: issue.labels.map(name => ({ name })), ...(issue.pull_request ? { pull_request: {} } : {}) }));
      }
      if (method === github.rest.issues.listEvents) {
        return (issues[args.issue_number].events || []).map((event, index) => ({
          id: index + 1, event: event.event || 'labeled', created_at: event.at, label: { name: event.label } }));
      }
      throw new Error('Unexpected pagination method');
    },
  };
  return { github, calls };
}

async function runIssueEvent(issues, number, action, { label, updatedAt = '2026-12-23T10:00:00Z', options } = {}) {
  const { github, calls } = makeGithub(issues, options);
  await script(github, { eventName: 'issues', repo: { owner: 'sachamm', repo: 'KoL' }, issue: { number },
    payload: { action, ...(label ? { label: { name: label } } : {}), issue: { number, updated_at: updatedAt } } },
  { info() {}, warning() {} });
  return calls;
}

async function runSweep(issues, eventName, options) {
  const { github, calls } = makeGithub(issues, options);
  const logs = [];
  await script(github, { eventName, repo: { owner: 'sachamm', repo: 'KoL' }, issue: {}, payload: {} },
    { info: message => logs.push(message), warning: message => logs.push(message) });
  return { calls, logs };
}

test('a closed issue loses every status label, status:done included', async () => {
  const issues = { 7: { state: 'closed', labels: ['bug', 'status:review', 'status:done'] } };
  await runIssueEvent(issues, 7, 'closed');
  assert.deepEqual(issues[7].labels, ['bug']);
  // A status label added after the close is removed again.
  issues[7].labels.push('status:done');
  await runIssueEvent(issues, 7, 'labeled', { label: 'status:done' });
  assert.deepEqual(issues[7].labels, ['bug']);
});

test('a coordination issue is left alone, open or closed', async () => {
  for (const state of ['open', 'closed']) {
    const issues = { 152: { state, labels: ['coordination', 'status:review', 'status:blocked'] } };
    assert.deepEqual(await runIssueEvent(issues, 152, state === 'open' ? 'labeled' : 'closed', { label: 'status:blocked' }), []);
  }
});

test('an opened issue without a status gets status:backlog, and a reopened one returns to it', async () => {
  const issues = { 1: { state: 'open', labels: ['task'] }, 2: { state: 'open', labels: ['status:review', 'status:blocked'] } };
  await runIssueEvent(issues, 1, 'opened');
  assert.deepEqual(issues[1].labels, ['task', 'status:backlog']);
  await runIssueEvent(issues, 2, 'reopened');
  assert.deepEqual(issues[2].labels, ['status:backlog']);
  // A reopened issue that the sweep has not reached yet also drops status:done.
  const done = { 3: { state: 'open', labels: ['bug', 'status:done'] } };
  await runIssueEvent(done, 3, 'reopened');
  assert.deepEqual(done[3].labels, ['bug', 'status:backlog']);
});

test('a same-second tie goes to the label of the event that started the run', async () => {
  const issues = { 11: { state: 'open', labels: ['status:in-progress', 'status:review'], events: [
    { label: 'status:in-progress', at: '2026-12-23T10:00:05Z' }] } };
  await runIssueEvent(issues, 11, 'labeled', { label: 'status:review', updatedAt: '2026-12-23T10:00:05Z' });
  assert.deepEqual(issues[11].labels, ['status:review']);
});

test('a new status label replaces the old one', async () => {
  const issues = { 3: { state: 'open', labels: ['bug', 'status:backlog', 'status:in-progress'], events: [
    { label: 'status:backlog', at: '2026-12-23T09:00:00Z' }, { label: 'status:in-progress', at: '2026-12-23T10:00:00Z' }] } };
  await runIssueEvent(issues, 3, 'labeled', { label: 'status:in-progress' });
  assert.deepEqual(issues[3].labels, ['bug', 'status:in-progress']);
  // One status label and an unrelated label event: nothing to do, and no event listing needed.
  assert.deepEqual(await runIssueEvent(issues, 3, 'labeled', { label: 'bug' }), []);
});

test('an event that is not the newest status keeps the status label added last, not the first in the list', async () => {
  const events = [
    { label: 'status:backlog', at: '2026-12-23T09:00:00Z' },
    { label: 'status:in-progress', at: '2026-12-23T10:00:00Z' },
    { label: 'bug', at: '2026-12-23T10:00:01Z' },
  ];
  // The run for "labeled status:in-progress" was superseded; the surviving run is for another label.
  const superseded = { 4: { state: 'open', labels: ['status:backlog', 'status:in-progress', 'bug'], events } };
  await runIssueEvent(superseded, 4, 'labeled', { label: 'bug', updatedAt: '2026-12-23T10:00:01Z' });
  assert.deepEqual(superseded[4].labels, ['status:in-progress', 'bug']);

  // A run that starts late: its own label (in-progress) is older than status:review, added since.
  const late = { 5: { state: 'open', labels: ['status:in-progress', 'status:review'], events: [
    { label: 'status:in-progress', at: '2026-12-23T10:00:00Z' }, { label: 'status:review', at: '2026-12-23T10:00:05Z' }] } };
  await runIssueEvent(late, 5, 'labeled', { label: 'status:in-progress', updatedAt: '2026-12-23T10:00:00Z' });
  assert.deepEqual(late[5].labels, ['status:review']);
  // ...and the run for status:review itself then has nothing left to change.
  assert.deepEqual(await runIssueEvent(late, 5, 'labeled', { label: 'status:review', updatedAt: '2026-12-23T10:00:05Z' }), []);

  // A status label removed and added again counts from its latest addition.
  const readded = { 6: { state: 'open', labels: ['status:blocked', 'status:in-progress'], events: [
    { label: 'status:in-progress', at: '2026-12-23T08:00:00Z' }, { label: 'status:blocked', at: '2026-12-23T09:00:00Z' },
    { label: 'status:in-progress', event: 'unlabeled', at: '2026-12-23T09:00:01Z' },
    { label: 'status:in-progress', at: '2026-12-23T11:00:00Z' }] } };
  await runIssueEvent(readded, 6, 'labeled', { label: 'bug', updatedAt: '2026-12-23T11:00:02Z' });
  assert.deepEqual(readded[6].labels, ['status:in-progress']);
});

test('the event that started the run counts even when the event list has not caught up', async () => {
  const issues = { 8: { state: 'open', labels: ['status:in-progress', 'status:review'], events: [
    { label: 'status:in-progress', at: '2026-12-23T10:00:00Z' }] } };
  await runIssueEvent(issues, 8, 'labeled', { label: 'status:review', updatedAt: '2026-12-23T10:00:05Z' });
  assert.deepEqual(issues[8].labels, ['status:review']);
  // With no usable event history at all, the first status in the list is kept, as before.
  const blank = { 9: { state: 'open', labels: ['status:review', 'status:backlog'] } };
  await runIssueEvent(blank, 9, 'labeled', { label: 'bug' });
  assert.deepEqual(blank[9].labels, ['status:backlog']);
});

test('the sweep strips status labels from closed issues only', async () => {
  for (const eventName of ['workflow_run', 'schedule', 'workflow_dispatch']) {
    const issues = {
      219: { state: 'closed', labels: ['bug', 'status:review'] },
      379: { state: 'closed', labels: ['status:done'] },
      300: { state: 'closed', labels: ['status:review', 'status:done', 'task'] },
      152: { state: 'closed', labels: ['coordination', 'status:blocked'] },
      400: { state: 'closed', labels: ['status:blocked'], pull_request: true },
      461: { state: 'open', labels: ['task', 'status:in-progress'] },
      462: { state: 'open', labels: ['status:done', 'status:blocked'] },
      10: { state: 'closed', labels: ['bug'] },
    };
    const { calls, logs } = await runSweep(issues, eventName);
    assert.deepEqual(issues[219].labels, ['bug'], eventName);
    assert.deepEqual(issues[379].labels, []);
    assert.deepEqual(issues[300].labels, ['task']);
    assert.deepEqual(issues[152].labels, ['coordination', 'status:blocked']);
    assert.deepEqual(issues[400].labels, ['status:blocked']);
    assert.deepEqual(issues[461].labels, ['task', 'status:in-progress']);
    assert.deepEqual(issues[462].labels, ['status:done', 'status:blocked']);
    assert.equal(calls.filter(call => call.startsWith('add')).length, 0);
    assert.match(logs.join('\n'), /#219 is closed: removed status:review\./);
    assert.match(logs.join('\n'), /Swept 3 closed issue\(s\)/, 'the coordination issue is not counted');
  }
  // A label that is already gone (removed between the listing and the call) is not an error.
  const raced = { 219: { state: 'closed', labels: ['status:review'] } };
  await runSweep(raced, 'schedule', { missingOnRemove: ['status:review'] });
  // Any other failure is.
  const { github } = makeGithub({ 219: { state: 'closed', labels: ['status:review'] } });
  github.rest.issues.removeLabel = async () => { throw Object.assign(new Error('Server error'), { status: 500 }); };
  await assert.rejects(script(github, { eventName: 'schedule', repo: { owner: 'sachamm', repo: 'KoL' }, issue: {}, payload: {} },
    { info() {}, warning() {} }), /Server error/);
});

test('the workflow sweeps after integration CI on main and can only write issues', () => {
  assert.match(workflow, /^ {2}workflow_run:\n {4}workflows: \["CI"\]\n {4}types: \[completed\]\n {4}branches: \[main\]$/m);
  assert.match(workflow, /^ {2}schedule:\n {4}- cron: /m);
  assert.match(workflow, /^ {2}workflow_dispatch: \{\}$/m);
  assert.match(workflow, /^ {4}if: github\.event_name != 'workflow_run' \|\| github\.event\.workflow_run\.event != 'pull_request'$/m);
  assert.match(workflow, /^permissions:\n {2}issues: write\nconcurrency:/m);
  assert.match(workflow, /group: issue-status-\$\{\{ github\.event\.issue\.number \|\| 'sweep' \}\}/);
  assert.doesNotMatch(workflow, /actions\/checkout|pull_request_target/);
});
