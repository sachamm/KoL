'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const s = require('../tools/crimbo-shadow.cjs');

const day = '20261228';
const prior = '20261227';

test('#750: spatial validation and next-day predictions exclude the held-out data', () => {
    const snapshot = (stamp, rows) => s.parsePileCache(['@capture\t' + stamp + ' 06:00:00\t' + rows.length,
        ...rows.map(([x, need]) => x + ',0\thot\t' + need)].join('\n'));
    const earlier = snapshot(prior, [[-1, 49], [-2, 9], [0, 7], [50, 1], [100, 2], [150, 3], [200, 4]]);
    const later = snapshot(day, [[0, 7], [1, 50]]);
    const holdout = s.pileReport(earlier, later, day);
    // x=-1 and -2 share a block and must both use [7,1,2,3,4] with median 3.
    assert.equal(holdout.spatial.worstMiss, 46);
    // x=0 already seen, x=1 neighbours 0,-1,-2,50,100 have median 7.
    assert.deepEqual(holdout.unseen, { n: 1, skipped: 0, distanceMAE: 49, neighborMAE: 43, worstMiss: 43 });
    assert.throws(() => s.pileReport(later, earlier, day), /earlier/);
    assert.throws(() => snapshot(day, [[0, 4], [0, 4]]), /invalid pile/);
    assert.throws(() => snapshot('20260229', [[1, 2]]), /missing date/);
    assert.throws(() => s.parsePileCache('@capture\t20261228 05:00:00\t1'), /incomplete/);
    assert.equal(s.pileReport(snapshot(prior, [[0, 8]]), later, day).unseen.neighborMAE, null);
});

test('#750: hold out by tool and day, exclude wall excavation and future rows', () => {
    const dig = (day, gems, tool = 'Mer-kin digpick', poiType = 'vein') =>
        ({ day, tool, kind: 'vein', poiType, itemMap: { 'Hell diamond': gems } });
    const training = Array.from({ length: 30 }, () => dig(prior, 5));
    const result = s.veinReport([...training, dig(day, 6), dig(day, 6, 'infernal chisel'),
        dig(day, 9, 'Mer-kin digpick', 'wall'), dig('20261229', 9), dig(prior, 8, '')], day);
    assert.deepEqual(result[0], { tool: 'Mer-kin digpick', training: 30, trainingMean: 5, heldOut: 1,
        heldOutMean: 6, fixedFourMAE: 2, toolMeanMAE: 1 });
    assert.equal(result[1].toolMeanMAE, null);
    assert.equal(result[2].toolMeanMAE, null);
    assert.equal(s.veinReport([...training.slice(1), dig(day, 6)], day)[0].toolMeanMAE, null);
});

test('#750: uncertain visits never train the tool mean or count as holdouts', () => {
    const dig = (day, outcome, gems = 0) => ({ day, outcome, action: {}, kind: 'vein',
        tool: 'digpick', itemMap: { 'Hell diamond': gems } });
    const past = Array.from({ length: 29 }, () => dig(prior, 'collected', 5));
    const [v] = s.veinReport([...past, dig(prior, 'unknown'), dig(day, 'unsafe'),
        dig(day, ''), dig(day, 'collected', 4), { ...dig(prior, 'unknown'), action: undefined }], day);
    assert.deepEqual([v.training, v.trainingMean, v.heldOut, v.heldOutMean, v.toolMeanMAE],
        [29, 5, 1, 4, null]);
});

test('#750: room forecasts use eligible prior-day observations, hold out locations and separate free fights', () => {
    const fight = (day, pos, monster = 'Torturebot') => ({
        day, pos, monster, kind: 'fight', room: 'The Terrible Ugliness Nursery', itemMap: { 'Hell diamond': 1 },
    });
    const rows = [
        ...Array.from({ length: 30 }, () => fight(prior, '500,-550')),
        fight(day, '500,-550'), fight(day, '504,-578'), fight(day, '505,-576', 'Nega-Cherub'),
        { ...fight(day, '505,-577'), outcome: 'collected', action: { turns: 0 } },
        { ...fight(day, '504,-579'), outcome: 'failed' },
        fight('20261229', '505,-579'),
    ];
    const result = s.roomReport(rows, day, false, false);
    assert.deepEqual([result.observed, result.eligible, result.unseen, result.scored, result.empiricalBandBrier],
        [3, 2, 1, 1, 0]);
    assert.ok(result.distanceBrier > 0);
    assert.equal(s.roomReport(rows, day, true, false).scored, 0);
    assert.equal(s.roomReport(rows, day, true, true).observed, 1);
    for (const outcome of ['unsafe', '', undefined, 'unknown']) {
        const uncertain = { ...fight(prior, '506,-579'), outcome, action: { turns: 1 } };
        const fewer = [...rows.slice(1), uncertain, { ...uncertain, day, pos: '509,-580' }];
        const r = s.roomReport(fewer, day, false, false);
        assert.deepEqual([r.observed, r.eligible, r.unseen, r.scored], [3, 2, 1, 0]);
    }
    for (const kind of ['banish', 'failed']) {
        const priorVisit = { ...fight(prior, '504,-578'), kind };
        assert.equal(s.roomReport([...rows, priorVisit], day, false, false).unseen, 0);
    }
    rows.push({ ...fight(prior, '504,-578'), kind: 'freekill' });
    assert.equal(s.roomReport(rows, day, false, false).scored, 0);
});

test('#750: strict Dec 28 trigger, eligibility, conservative room value and sensitivity', () => {
    const room = { pos: '10,1', skeletonProbability: 1, safe: true, executable: true, ordinary: 7000, gemLetters: 0, gemPrice: 1000, heal: 100, banishCost: 200 };
    const input = { day, fresh: true, bestVein: 6000, bestPile: 6200, marginalGarbo: 6500,
        q7: { fights: 10, bones: 1 }, rooms: [room, { ...room, safe: false }, { ...room, executable: false }] };
    const first = s.decision(input, day, 3000000, 0);
    assert.equal(first.december28Review, false); // exactly 1000 above the best vein
    assert.deepEqual(first.rooms, [{ pos: room.pos, noPickaxe: 6700, versusBest: 200, withFallback: 11200,
        withPity: 16700, withQ7: 7000 }]);
    const other = { ...room, skeletonProbability: undefined, ordinary: 7100 };
    const none = s.decision({ ...input, rooms: [other] }, day);
    assert.equal(none.rooms[0].withQ7, 6800);
    assert.equal(none.boneLead, false);
    assert.equal(s.decision({ ...input, rooms: [{ ...other, skeletonProbability: 0.5 }] }, day).rooms[0].withQ7, 6950);
    assert.throws(() => s.decision({ ...input, rooms: [{ ...other, skeletonProbability: 2 }] }, day), /exposure/);
    const higher = s.decision({ ...input, q7: { fights: 10, bones: 2 } }, day);
    assert.equal(higher.december28Review, true);
    assert.equal(higher.rooms[0].withPity, null);
    assert.equal(s.decision({ ...input, bestVein: 5999, q7: null }, day).december28Review, true);
    assert.equal(s.decision({ ...input, day: prior, bestVein: 5999 }, prior).december28Review, false);
    assert.throws(() => s.decision({ ...input, fresh: false }, day), /stale/);
    assert.throws(() => s.decision({ ...input, bestVein: 0 }, day), /missing/);
    assert.throws(() => s.decision({ ...input, q7: { fights: 8, bones: 2 } }, day), /invalid Q7/);
});

test('#750: legacy shadow report never infers missing evidence', () => {
    const turns = path.join(__dirname, 'fixtures/crimbo-replay/smm-replay-postpile-turns.txt');
    const report = s.report({ day: '20261223', turns });
    assert.equal(report.holdoutEvidence, null);
    assert.equal(report.reportOnly, true);
    assert.equal(report.veins[0].heldOut, 439);
    assert.throws(() => s.report({ day, turns }), /absent holdout/);
});
