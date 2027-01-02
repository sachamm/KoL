'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const map = require('../scripts/smmCrimboMap.js');

const SAMPLE_WORDS = {
    physical_1: ['ancient', 'bestial', 'cursed', 'dread', 'eerie', 'fiendish', 'grim', 'hellish', 'infernal', 'jagged', 'kooky', 'lurid', 'malign', 'noxious', 'obsidian', 'profane', 'quiet', 'rotting', 'sinister', 'tormented', 'unholy', 'vile', 'wicked', 'xenial', 'yawning', 'zealous'],
    physical_2: ['ash', 'blood', 'cinder', 'doom', 'ember', 'flame', 'gloom', 'hex', 'iron', 'jinx', 'knell', 'lament', 'malice', 'night', 'omen', 'plague', 'quicklime', 'ruin', 'sacrifice', 'torment', 'urn', 'void', 'wrath', 'x-ray', 'yoke', 'zenith'],
    hot_1: ['blazing', 'burning', 'charred', 'fiery', 'glowing', 'heated', 'ignited', 'incandescent', 'lava', 'molten', 'overheated', 'pyroclastic', 'roasting', 'scalding', 'searing', 'smoldering', 'torrid', 'volcanic', 'warm', 'baked', 'cooked', 'flaming', 'parched', 'scorched', 'sizzling', 'toasty'],
    hot_2: ['ash', 'brimstone', 'coal', 'cinder', 'ember', 'fire', 'furnace', 'hearth', 'inferno', 'kiln', 'magma', 'napalm', 'oven', 'pyre', 'quicklime', 'roast', 'slag', 'tinder', 'urn', 'vent', 'wildfire', 'x-ray', 'yule', 'zinc', 'blaze', 'spark'],
    cold_1: Array(26).fill('frigid'),
    cold_2: Array(26).fill('frost'),
    stench_1: Array(26).fill('foul'),
    stench_2: Array(26).fill('rot'),
    spooky_1: Array(26).fill('bleak'),
    spooky_2: Array(26).fill('dread'),
    sleaze_1: Array(26).fill('depraved'),
    sleaze_2: Array(26).fill('slime'),
    all_3: ['abattoir', 'bordello', 'casino', 'dungeon', 'edifice', 'fortress', 'gazebo', 'henge', 'igloo', 'jail', 'kiosk', 'library', 'museum', 'nursery', 'orphanage', 'prison', 'quarry', 'restaurant', 'spire', 'theater', 'undercroft', 'vault', 'windmill', 'xylophone-store', 'yurt', 'ziggurat']
};

function gridIndex(x, y) {
    return (y + map.GRID_CENTRE) * map.GRID_SIZE + (x + map.GRID_CENTRE);
}

function roomCode(a, b, c) {
    return a * 676 + b * 26 + c;
}

test('decodeCoord decodes origin and signed coordinates with Euclidean distance', () => {
    const origin = map.decodeCoord(gridIndex(0, 0));
    assert.equal(origin.x, 0);
    assert.equal(origin.y, 0);
    assert.equal(origin.pos, '0,0');
    assert.equal(origin.distance, 0);

    const far = map.decodeCoord(gridIndex(30, -40));
    assert.equal(far.x, 30);
    assert.equal(far.y, -40);
    assert.equal(far.pos, '30,-40');
    assert.equal(far.distance, 50);

    assert.equal(map.decodeCoord(-1), null);
    assert.equal(map.decodeCoord(map.GRID_SIZE * map.GRID_SIZE), null);
    assert.equal(map.decodeCoord(1.5), null);
    assert.equal(map.decodeCoord(''), null);
    assert.equal(map.decodeCoord(null), null);
    assert.equal(map.decodeCoord(false), null);
    assert.equal(map.decodeCoord([]), null);
});

test('updates ask for this character\'s own used positions, and a state saved without them is refetched (#411)', () => {
    const idx = gridIndex(3, 4);
    const page = 'var LIVE = {"towers":{},"protos":{"7":{"k":"trial"}}};\nvar WORDS = ' + JSON.stringify(SAMPLE_WORDS) + ';';
    const urls = [];
    const visit = (url) => {
        urls.push(url);
        if (url === 'crimbo26.php') return page;
        return JSON.stringify({
            seq: 9, more: false,
            rooms: [[idx, 2, roomCode(0, 0, 0), 7, 'A Pile of Hot Gems', 0, '']],
            spent: url.endsWith('&mine=1') ? [idx] : []
        });
    };
    const old = { epoch: 'e', words: SAMPLE_WORDS, protos: {}, towers: {}, rows: {}, spent: {}, towersUsed: {}, seq: 1000 };
    const res = map.fetchMap(visit, { epoch: 'e', savedState: old });
    assert.deepEqual(urls, ['crimbo26.php', 'crimbo26.php?action=updates&since=0&mine=1']);
    assert.equal(res.rooms[0].spent, true);
    assert.equal(res.state.mine, true);
});

test('isLocked resolves multi-hop open/closed tower chains and fails closed on cycles', () => {
    const towers = {
        '10': [0, 1],
        '20': [10, 1],
        '30': [20, 0],
        '40': [30, 1],
        '50': [60, 1],
        '60': [50, 1]
    };
    assert.equal(map.isLocked(0, towers), false);
    assert.equal(map.isLocked(20, towers), false);
    assert.equal(map.isLocked(30, towers), true);
    assert.equal(map.isLocked(40, towers), true);
    assert.equal(map.isLocked(50, towers), true); // cycle fails closed
    assert.equal(map.isLocked(999, towers), true); // unresolved gate fails closed
});

test('fetchMap parses LIVE/WORDS, paginates updates, decodes all elements/POIs, and filters locked rooms', () => {
    const idxOpen = gridIndex(10, 0);
    const idxVein = gridIndex(30, -40);
    const idxTower = gridIndex(100, 0);
    const idxBehindClosed = gridIndex(120, 0);

    const html = [
        '<html><script>',
        'var LIVE = ' + JSON.stringify({
            towers: { [String(idxTower)]: [0, 0] },
            protos: { '1': { k: 'vein' }, '2': { k: 'guardtower' }, '3': { k: 'trial' } }
        }) + ';',
        'var WORDS = ' + JSON.stringify(SAMPLE_WORDS) + ';',
        '</script></html>'
    ].join('\n');

    const pages = {
        'crimbo26.php': html,
        'crimbo26.php?action=updates&since=0&mine=1': JSON.stringify({
            seq: 5,
            more: true,
            rooms: [
                [idxOpen, 1, roomCode(16, 18, 12), 0, '', 0, ''], // Q, S, M -> Quiet Sacrifice Museum (physical)
                [idxVein, 2, roomCode(11, 16, 16), 1, 'Giant Ruby Vein', 0, ''] // Pyroclastic Quicklime Quarry (hot)
            ],
            spent: [idxVein]
        }),
        'crimbo26.php?action=updates&since=5&mine=1': JSON.stringify({
            seq: 12,
            more: false,
            rooms: [
                [idxTower, 3, roomCode(0, 0, 1), 2, 'One More Tower', 0, ''], // cold guard tower
                [idxBehindClosed, 4, roomCode(0, 0, 2), 3, 'Locked Pile', idxTower, ''] // locked behind idxTower
            ],
            towers: { [String(idxTower)]: [0, 0] },
            spent: [idxVein],
            towersused: []
        })
    };

    const res = map.fetchMap((url) => pages[url]);
    assert.equal(res.ok, true);
    assert.equal(res.truncated, false);
    assert.equal(res.seq, 12);
    assert.equal(res.pages, 2);
    assert.equal(res.rooms.length, 3); // locked room excluded

    const byPos = Object.fromEntries(res.rooms.map((r) => [r.pos, r]));
    assert.equal(byPos['10,0'].name, 'The Quiet Sacrifice Museum');
    assert.equal(byPos['10,0'].element, 'physical');
    assert.equal(byPos['10,0'].letters, 'qsm');
    assert.equal(byPos['30,-40'].element, 'hot');
    assert.equal(byPos['30,-40'].letters, 'psq'); // derived from word initials (Pyroclastic Slag Quarry)
    assert.equal(byPos['30,-40'].poiKey, 'vein');
    assert.equal(byPos['30,-40'].spent, true);
    assert.equal(byPos['30,-40'].distance, 50);
    assert.equal(byPos['100,0'].element, 'cold');
    assert.equal(byPos['100,0'].poiKey, 'guardtower');
    assert.equal(byPos['100,0'].towerOpen, false);
    assert.equal(byPos['100,0'].towerUsed, false);
    assert.equal(byPos['120,0'], undefined);

    const tsv = map.formatTsv(res.rooms);
    const lines = tsv.trim().split('\n');
    assert.equal(lines.length, 3);
    assert.equal(lines[0].split('\t').length, 13);
});

test('fetchMap fails closed on pagination cap, non-advancing seq, empty payload, and supports incremental state', () => {
    const html = 'var LIVE = {"towers":{},"protos":{}};\nvar WORDS = ' + JSON.stringify(SAMPLE_WORDS) + ';';
    let calls = 0;
    const capped = map.fetchMap((url) => {
        if (url === 'crimbo26.php') return html;
        calls += 1;
        return JSON.stringify({ seq: calls * 10, more: true, rooms: [] });
    }, { maxPages: 3 });
    assert.equal(capped.ok, false);
    assert.equal(capped.truncated, true);
    assert.equal(capped.pages, 3);

    // non-advancing seq with more=true fails closed
    let stuckCalls = 0;
    const stuck = map.fetchMap((url) => {
        if (url === 'crimbo26.php') return html;
        stuckCalls += 1;
        return JSON.stringify({ seq: 0, more: true, rooms: [] });
    }, { maxPages: 10 });
    assert.equal(stuck.ok, false);
    assert.equal(stuckCalls, 1);

    // empty JSON object fails closed
    const emptyObj = map.fetchMap((url) => (url === 'crimbo26.php' ? html : '{}'));
    assert.equal(emptyObj.ok, false);

    // two successive invocations: incremental resumes from savedState without re-fetching crimbo26.php
    const idx1 = gridIndex(1, 0);
    const idx2 = gridIndex(2, 0);
    const first = map.fetchMap((url) => {
        if (url === 'crimbo26.php') return html;
        return JSON.stringify({ seq: 100, more: false, rooms: [[idx1, 1, roomCode(0, 0, 0), 0, '', 0, '']] });
    }, { epoch: '20261218:10:1234' });
    assert.equal(first.ok, true);
    assert.equal(first.rooms.length, 1);
    const seenUrls = [];
    const second = map.fetchMap((url) => {
        seenUrls.push(url);
        return JSON.stringify({ seq: 120, more: false, rooms: [[idx2, 1, roomCode(1, 1, 1), 0, '', 0, '']] });
    }, { epoch: '20261218:10:1234', savedState: first.state });
    assert.equal(second.ok, true);
    assert.deepEqual(seenUrls, ['crimbo26.php?action=updates&since=50&mine=1']);
    assert.equal(second.rooms.length, 2);

    // epoch change forces a full crimbo26.php refresh instead of reusing stale savedState
    const nextDayUrls = [];
    const nextDay = map.fetchMap((url) => {
        nextDayUrls.push(url);
        if (url === 'crimbo26.php') return html;
        return JSON.stringify({ seq: 130, more: false, rooms: [[idx2, 1, roomCode(1, 1, 1), 0, '', 0, '']] });
    }, { epoch: '20261219:10:1234', savedState: first.state });
    assert.equal(nextDay.ok, true);
    assert.deepEqual(nextDayUrls, ['crimbo26.php', 'crimbo26.php?action=updates&since=0&mine=1']);
});

test('fetchMap fails softly on maintenance HTML or malformed JSON', () => {
    const maint = map.fetchMap(() => '<html>Rollover in progress</html>');
    assert.equal(maint.ok, false);
    assert.match(maint.error, /LIVE\/WORDS/);

    const html = 'var LIVE = {"towers":{},"protos":{}};\nvar WORDS = ' + JSON.stringify(SAMPLE_WORDS) + ';';
    const badJson = map.fetchMap((url) => (url === 'crimbo26.php' ? html : '<html>502 Bad Gateway</html>'));
    assert.equal(badJson.ok, false);
    assert.match(badJson.error, /not valid JSON/);
});

test('applyUpdates merges towers/spent/towersused, rejects bad seq, decodeRoom fails closed on unknown proto, and main preserves same-day cache on transient incremental failure', () => {
    const state = { rows: {}, protos: {}, towers: { '1': { open: true } }, spent: { '10': true }, towersUsed: { '1': true }, seq: 10 };
    assert.equal(map.applyUpdates(state, { seq: 15, rooms: [], towers: {}, spent: [], towersused: [] }), true);
    assert.deepEqual(state.towers, { '1': { open: true } });
    assert.deepEqual(state.spent, { '10': true });
    assert.deepEqual(state.towersUsed, { '1': true });
    assert.equal(map.applyUpdates(state, { seq: 20, rooms: [], towers: { '2': { open: false } }, spent: [20], towersused: [2] }), true);
    assert.deepEqual(state.towers, { '1': { open: true }, '2': { open: false } });
    assert.deepEqual(state.spent, { '10': true, '20': true });
    assert.deepEqual(state.towersUsed, { '1': true, '2': true });
    assert.equal(state.newSpent, 1, "#392 2.3: one position newly reported spent");
    assert.equal(map.applyUpdates(state, { seq: 20, rooms: [], spent: [10, 20] }), true);
    assert.equal(state.newSpent, 1, "positions already spent (the update overlap) are not new");
    assert.equal(map.applyUpdates(state, { seq: 21, rooms: [], acchidden: [30] }), true);
    assert.equal(state.newSpent, 1, "our own used POIs (acchidden) are not others' newly spent positions");
    assert.equal(map.applyUpdates(state, { seq: 21, rooms: [], spent: [40, 41], acchidden: [40] }), true);
    assert.equal(state.newSpent, 2, "a position in both spent and acchidden in the same update is not counted as newly spent");
    assert.deepEqual(state.spent, { '10': true, '20': true, '30': true, '40': true, '41': true }, 'POIs this character used (acchidden) are spent (#374)');
    assert.equal(map.applyUpdates(state, { seq: 22, rooms: [], acchidden: 'x' }), false);
    assert.equal(map.applyUpdates(state, { seq: null, rooms: [] }), false);
    assert.equal(map.applyUpdates(state, { seq: '', rooms: [] }), false);
    assert.equal(map.applyUpdates(state, { seq: '   ', rooms: [] }), false);
    assert.equal(map.applyUpdates(state, { seq: false, rooms: [] }), false);
    assert.equal(map.applyUpdates(state, { seq: -1, rooms: [] }), false);
    assert.equal(map.decodeRoom([gridIndex(5, 0), 1, '', 0, '', 0, ''], SAMPLE_WORDS, {}, {}, {}, {}), null);
    assert.equal(map.decodeRoom([gridIndex(5, 0), 1, null, 0, '', 0, ''], SAMPLE_WORDS, {}, {}, {}, {}), null);
    assert.equal(map.decodeRoom([gridIndex(5, 0), true, roomCode(0, 0, 0), 0, '', 0, ''], SAMPLE_WORDS, {}, {}, {}, {}), null);
    assert.equal(map.decodeRoom([gridIndex(5, 0), 1.5, roomCode(0, 0, 0), 0, '', 0, ''], SAMPLE_WORDS, {}, {}, {}, {}), null);
    const unknownPoi = map.decodeRoom([gridIndex(5, 0), 1, roomCode(0, 0, 23), 99, '', 0, ''], SAMPLE_WORDS, {}, {}, {}, {});
    assert.equal(unknownPoi.poiKey, 'proto_99');
    assert.equal(unknownPoi.name, 'The Ancient Ash Xylophone-Store');

    // Malformed gates and string "0" tower flags fail closed
    assert.equal(map.isLocked('bad', {}), true);
    assert.equal(map.isLocked(-1, {}), true);
    assert.equal(map.isLocked(true, {}), true);
    assert.equal(map.isLocked([], {}), true);
    assert.equal(map.isLocked({}, {}), true);
    assert.equal(map.isLocked(100, { '100': [0, '0'] }), true);
    assert.equal(map.isLocked(100, { '100': [0, '1'] }), false);
    assert.equal(map.decodeRoom([gridIndex(6, 0), 1, roomCode(0, 0, 0), 0, '', 'bad', ''], SAMPLE_WORDS, {}, {}, {}, {}), null);
    const closedStrTower = map.decodeRoom([gridIndex(7, 0), 1, roomCode(0, 0, 0), 0, '', 0, ''], SAMPLE_WORDS, {}, { [String(gridIndex(7, 0))]: [0, '0'] }, {}, {});
    assert.equal(closedStrTower.towerOpen, false);
    // Malformed protoId fails closed and protos["0"] never marks normal combat rooms as POIs
    assert.equal(map.decodeRoom([gridIndex(8, 0), 1, roomCode(0, 0, 0), 'bad', '', 0, ''], SAMPLE_WORDS, {}, {}, {}, {}), null);
    const protoZeroRoom = map.decodeRoom([gridIndex(8, 0), 1, roomCode(0, 0, 0), 0, '', 0, ''], SAMPLE_WORDS, { '0': { k: 'vein' } }, {}, {}, {});
    assert.equal(protoZeroRoom.poiKey, '');
    // Sequence regression with more=false fails closed instead of accepting stale state
    const regressed = map.fetchMap(() => JSON.stringify({ seq: 0, more: false, rooms: [] }), {
        epoch: '20261218:10:1234',
        savedState: { mine: true, epoch: '20261218:10:1234', words: SAMPLE_WORDS, protos: {}, towers: {}, rows: {}, spent: {}, towersUsed: {}, seq: 1000 }
    });
    assert.equal(regressed.ok, false);
    assert.match(regressed.error, /sequence regressed/);
    // Overlapping multi-page incremental pagination (intermediate page inside 50-event overlap) succeeds
    const overlapUrls = [];
    const overlap = map.fetchMap((url) => {
        overlapUrls.push(url);
        if (url.endsWith('since=50&mine=1')) return JSON.stringify({ seq: 80, more: true, rooms: [] });
        return JSON.stringify({ seq: 110, more: false, rooms: [] });
    }, {
        epoch: '20261218:10:1234',
        savedState: { mine: true, epoch: '20261218:10:1234', words: SAMPLE_WORDS, protos: {}, towers: {}, rows: {}, spent: {}, towersUsed: {}, seq: 100 }
    });
    assert.equal(overlap.ok, true);
    assert.equal(overlap.seq, 110);
    assert.deepEqual(overlapUrls, ['crimbo26.php?action=updates&since=50&mine=1', 'crimbo26.php?action=updates&since=80&mine=1']);
    // Truncated/malformed replacement row in incremental update fails closed instead of retaining stale room
    const idxOld = gridIndex(1, 0);
    const badReplace = map.fetchMap(() => JSON.stringify({ seq: 120, more: false, rooms: [[idxOld, 1]] }), {
        epoch: '20261218:10:1234',
        savedState: {
            mine: true, epoch: '20261218:10:1234',
            words: SAMPLE_WORDS,
            protos: {},
            towers: {},
            rows: { [String(idxOld)]: [idxOld, 1, roomCode(0, 0, 0), 0, '', 0, ''] },
            spent: {},
            towersUsed: {},
            seq: 100
        }
    });
    assert.equal(badReplace.ok, false);
    // Malformed towers array in incremental update fails closed instead of keeping old open towers and advancing seq
    const badTowers = map.fetchMap(() => JSON.stringify({ seq: 120, more: false, rooms: [], towers: [[0, 1]] }), {
        epoch: '20261218:10:1234',
        savedState: {
            mine: true, epoch: '20261218:10:1234',
            words: SAMPLE_WORDS,
            protos: {},
            towers: { '1': [0, 1] },
            rows: { [String(idxOld)]: [idxOld, 1, roomCode(0, 0, 0), 0, '', 0, ''] },
            spent: {},
            towersUsed: {},
            seq: 100
        }
    });
    assert.equal(badTowers.ok, false);
    // PHP empty associative arrays ([] for towers/protos) are accepted as empty deltas without wiping prior state
    const phpEmpty = map.fetchMap(() => JSON.stringify({ seq: 120, more: false, rooms: [], towers: [], protos: [] }), {
        epoch: '20261218:10:1234',
        savedState: {
            mine: true, epoch: '20261218:10:1234',
            words: SAMPLE_WORDS,
            protos: { '1': { k: 'vein' } },
            towers: { '1': [0, 1] },
            rows: { [String(idxOld)]: [idxOld, 1, roomCode(0, 0, 0), 0, '', 0, ''] },
            spent: {},
            towersUsed: {},
            seq: 100
        }
    });
    assert.equal(phpEmpty.ok, true);
    assert.deepEqual(phpEmpty.state.towers, { '1': [0, 1] });
    assert.deepEqual(phpEmpty.state.protos, { '1': { k: 'vein' } });
    // Partially corrupted savedState (missing rows) falls back to full fetch instead of dropping rooms
    const partialUrls = [];
    const partialHtml = 'var LIVE = {"towers":{},"protos":{}};\nvar WORDS = ' + JSON.stringify(SAMPLE_WORDS) + ';';
    const partialRes = map.fetchMap((url) => {
        partialUrls.push(url);
        if (url === 'crimbo26.php') return partialHtml;
        return JSON.stringify({ seq: 150, more: false, rooms: [[idxOld, 1, roomCode(0, 0, 0), 0, '', 0, '']] });
    }, {
        epoch: '20261218:10:1234',
        savedState: { mine: true, epoch: '20261218:10:1234', words: SAMPLE_WORDS, rows: null, seq: 100 }
    });
    assert.equal(partialRes.ok, true);
    assert.deepEqual(partialUrls, ['crimbo26.php', 'crimbo26.php?action=updates&since=0&mine=1']);

    const Module = require('module');
    const origLoad = Module._load;
    const props = {
        '_smm.crimbo.mapEpoch': '20261218:10:1234',
        '_smm.crimbo.mapStatus': 'ok',
        '_smm.crimbo.mapLastError': ''
    };
    const fakeKolmafia = {
        myId: () => '1234',
        todayToString: () => '20261218',
        myAscensions: () => 10,
        getProperty: (k) => props[k] || '',
        setProperty: (k, v) => { props[k] = String(v); },
        fileToBuffer: () => JSON.stringify({
            mine: true, epoch: '20261218:10:1234',
            words: SAMPLE_WORDS,
            protos: {},
            towers: {},
            rows: {},
            spent: {},
            towersUsed: {},
            seq: 50
        }),
        bufferToFile: () => true,
        visitUrl: () => '<html>502 Bad Gateway</html>',
        print: () => {}
    };
    Module._load = function (request, parent, isMain) {
        if (request === 'kolmafia') return fakeKolmafia;
        return origLoad.apply(this, arguments);
    };
    try {
        // Successful full/incremental write advances _smm.crimbo.mapRev monotonically
        fakeKolmafia.visitUrl = () => JSON.stringify({ seq: 60, more: false, rooms: [] });
        map.main('incremental 20261218:10:1234');
        assert.equal(props['_smm.crimbo.mapStatus'], 'ok');
        assert.equal(props['_smm.crimbo.mapRevEpoch'], '20261218:10:1234');
        assert.equal(props['_smm.crimbo.mapRev'], '1');

        // Transient incremental failure retains same-day cache AND must NOT advance _smm.crimbo.mapRev
        fakeKolmafia.visitUrl = () => '<html>502 Bad Gateway</html>';
        map.main('incremental 20261218:10:1234');
        assert.equal(props['_smm.crimbo.mapStatus'], 'ok');
        assert.equal(props['_smm.crimbo.mapRev'], '1');
        assert.match(props['_smm.crimbo.mapLastError'], /not valid JSON/);

        // Failed file write must NOT advance _smm.crimbo.mapRev
        fakeKolmafia.visitUrl = () => JSON.stringify({ seq: 70, more: false, rooms: [] });
        fakeKolmafia.bufferToFile = () => false;
        map.main('incremental 20261218:10:1234');
        assert.equal(props['_smm.crimbo.mapRev'], '1');
        fakeKolmafia.bufferToFile = () => true;

        // Second verified successful write advances _smm.crimbo.mapRev to 2
        map.main('incremental 20261218:10:1234');
        assert.equal(props['_smm.crimbo.mapRev'], '2');
        assert.equal(props['_smm.crimbo.mapSeq'], '70');

        // Room-cache write succeeds, but state-file write fails -> must NOT advance mapRev or publish ok
        fakeKolmafia.visitUrl = () => JSON.stringify({ seq: 75, more: false, rooms: [] });
        fakeKolmafia.bufferToFile = (content, filePath) => !String(filePath).includes('-state-');
        map.main('incremental 20261218:10:1234');
        assert.equal(props['_smm.crimbo.mapRev'], '2');
        assert.equal(props['_smm.crimbo.mapSeq'], '70');
        assert.match(props['_smm.crimbo.mapStatus'], /^error: could not write smm-crimbo26-state-1234\.json$/);
        assert.equal(props['_smm.crimbo.mapLastError'], 'could not write smm-crimbo26-state-1234.json');
        fakeKolmafia.bufferToFile = () => true;

        // Restore ok state before testing non-transient sequence regression
        fakeKolmafia.visitUrl = () => JSON.stringify({ seq: 80, more: false, rooms: [] });
        map.main('incremental 20261218:10:1234');
        assert.equal(props['_smm.crimbo.mapStatus'], 'ok');
        assert.equal(props['_smm.crimbo.mapRev'], '3');

        // #430: a non-transient incremental failure (sequence regression) is followed by one
        // full fetch in the same call. The saved state has seq 50; the feed now answers seq 5.
        const fullPage = 'var LIVE = {"towers":{},"protos":{}};\nvar WORDS = ' + JSON.stringify(SAMPLE_WORDS) + ';';
        let urls = [];
        let writes = [];
        fakeKolmafia.bufferToFile = (content, filePath) => { writes.push(String(filePath)); return true; };
        // updates answer seq 5 until the page is asked for (the full fetch), then `full`
        const regressedFeed = (page, full) => {
            let pageSeen = false;
            return (url) => {
                urls.push(url);
                if (url === 'crimbo26.php') { pageSeen = true; return page; }
                return pageSeen ? full : JSON.stringify({ seq: 5, more: false, rooms: [] });
            };
        };

        // (a) the full fetch loads: the map is live again, on the feed's new sequence
        fakeKolmafia.visitUrl = regressedFeed(fullPage, JSON.stringify({ seq: 5, more: false, rooms: [[idxOld, 1, roomCode(0, 0, 0), 0, '', 0, '']] }));
        map.main('incremental 20261218:10:1234');
        assert.match(urls[0], /^crimbo26\.php\?action=updates&since=\d+&mine=1$/);
        assert.deepEqual(urls.slice(1), ['crimbo26.php', 'crimbo26.php?action=updates&since=0&mine=1']);
        assert.equal(props['_smm.crimbo.mapStatus'], 'ok');
        assert.equal(props['_smm.crimbo.mapRev'], '4');
        assert.equal(props['_smm.crimbo.mapSeq'], '5');
        assert.equal(props['_smm.crimbo.mapLastError'], '');
        assert.deepEqual(writes, ['smm-crimbo26-map-1234.txt', 'smm-crimbo26-spentshared-1234.txt', 'smm-crimbo26-digs-1234.txt', 'smm-crimbo26-state-1234.json']);

        // (b) the full fetch fails for a passing reason: the last good file stays live, nothing is
        // written, and the next call tries the same recovery again
        urls = []; writes = [];
        fakeKolmafia.visitUrl = regressedFeed('<html>maintenance</html>', '');
        map.main('incremental 20261218:10:1234');
        assert.equal(urls.length, 2);
        assert.equal(props['_smm.crimbo.mapStatus'], 'ok');
        assert.equal(props['_smm.crimbo.mapEpoch'], '20261218:10:1234');
        assert.equal(props['_smm.crimbo.mapRev'], '4');
        assert.deepEqual(writes, []);
        assert.match(props['_smm.crimbo.mapLastError'], /did not expose LIVE\/WORDS.*full fetch after the incremental refresh failed: sequence regressed/);

        // (c) the full fetch fails on the data too: no map, as before, and the rev does not advance
        urls = []; writes = [];
        fakeKolmafia.visitUrl = regressedFeed(fullPage, JSON.stringify({ seq: 5, more: false }));
        map.main('incremental 20261218:10:1234');
        assert.equal(urls.length, 3);
        assert.match(props['_smm.crimbo.mapStatus'], /^error: updates payload missing rooms\/seq at since=0 \(full fetch after the incremental refresh failed: sequence regressed/);
        assert.equal(props['_smm.crimbo.mapRev'], '4');
        assert.deepEqual(writes, []);

        // (d) the stuck day of #430: status is an error, the epoch is still today's, and every
        // call asks for `incremental`. The next call recovers.
        urls = []; writes = [];
        fakeKolmafia.visitUrl = regressedFeed(fullPage, JSON.stringify({ seq: 6, more: false, rooms: [] }));
        map.main('incremental 20261218:10:1234');
        assert.equal(props['_smm.crimbo.mapStatus'], 'ok');
        assert.equal(props['_smm.crimbo.mapRev'], '5');
        assert.equal(props['_smm.crimbo.mapSeq'], '6');

        // (e) a saved state that cannot be used is already a full fetch: no second one
        urls = []; writes = [];
        const usableState = fakeKolmafia.fileToBuffer;
        fakeKolmafia.fileToBuffer = () => JSON.stringify({ mine: true, epoch: '20261217:10:1234', words: SAMPLE_WORDS, rows: {}, seq: 50 });
        fakeKolmafia.visitUrl = regressedFeed(fullPage, JSON.stringify({ seq: 5, more: false }));
        map.main('incremental 20261218:10:1234');
        assert.deepEqual(urls, ['crimbo26.php', 'crimbo26.php?action=updates&since=0&mine=1']);
        assert.match(props['_smm.crimbo.mapStatus'], /^error: updates payload missing rooms\/seq at since=0$/);
        fakeKolmafia.fileToBuffer = usableState;
        assert.equal(map.savedStateUsable(JSON.parse(usableState()), '20261218:10:1234'), true);
        assert.equal(map.savedStateUsable(JSON.parse(usableState()), '20261219:10:1234'), false);
        assert.equal(map.savedStateUsable(null, ''), false);
    } finally {
        Module._load = origLoad;
    }
});

test('plan v5 1.14 and 2.1 (#471): feed watch on new keys and a missing spent list; spentshared recorded and formatted', () => {
    const html = 'var LIVE = {"towers":{},"protos":{"1":{"k":"gembonanza"}}};\nvar WORDS = ' + JSON.stringify(SAMPLE_WORDS) + ';';
    const gv = gridIndex(-3, -3);
    const gv2 = gridIndex(5, -3);
    // the feed as of 23 Dec: every key known, spent present, spentshared listing two Giant Veins
    const known = {
        'crimbo26.php': html,
        'crimbo26.php?action=updates&since=0&mine=1': JSON.stringify({
            seq: 3, more: false, rooms: [[gv, 1, roomCode(0, 0, 0), 1, 'A Giant Vein of Gems', 0, '']],
            spent: [], towersused: [], acchidden: [], spentshared: [gv, gv2], i: 1, k: 2, n: 3
        })
    };
    const ok = map.fetchMap((url) => known[url]);
    assert.equal(ok.ok, true);
    assert.equal(ok.fullFetch, true);
    assert.deepEqual(map.feedWatchMessages(ok.state, ok.fullFetch), []);
    assert.equal(map.formatSpentShared(ok.state), '-3,-3\ttrue\n5,-3\ttrue\n');

    // a new key, and a whole-map fetch without spent (the 22 Dec change would have looked like this)
    const changed = {
        'crimbo26.php': html,
        'crimbo26.php?action=updates&since=0&mine=1': JSON.stringify({ seq: 3, more: false, rooms: [], spentmine: [gv] })
    };
    const bad = map.fetchMap((url) => changed[url]);
    assert.equal(bad.ok, true);
    assert.deepEqual(map.feedWatchMessages(bad.state, bad.fullFetch), ['new feed key(s): spentmine', 'the whole-map fetch had no spent list']);

    // an incremental update may leave spent out: no alert for that alone
    const st = { words: SAMPLE_WORDS, rows: {}, protos: {}, towers: {}, spent: {}, towersUsed: {}, seq: 100 };
    assert.equal(map.applyUpdates(st, { seq: 101, rooms: [] }), true);
    assert.deepEqual(map.feedWatchMessages(st, false), []);
    assert.deepEqual(map.feedWatchMessages(st, true), ['the whole-map fetch had no spent list']);

    // a saved state keeps spentshared for the next incremental fetch
    const saved = Object.assign({}, ok.state, { mine: true, epoch: 'e', seq: 100 });
    const inc = {
        ['crimbo26.php?action=updates&since=50&mine=1']: JSON.stringify({ seq: 104, more: false, rooms: [] })
    };
    const res = map.fetchMap((url) => inc[url], { savedState: saved, epoch: 'e' });
    assert.equal(res.ok, true);
    assert.equal(res.fullFetch, false);
    assert.equal(map.formatSpentShared(res.state), '-3,-3\ttrue\n5,-3\ttrue\n');
    assert.ok(map.KNOWN_FEED_KEYS.includes('spentshared'));
});

test('extractDigSpots and formatDigTsv extract undug frontier spots farthest-first (#824)', () => {
    const idxCenter = gridIndex(10, 20);
    const idxEast = gridIndex(11, 20);
    const idxFar = gridIndex(500, -400);
    const idxEdge = gridIndex(666, 0);
    // row[1] = element (low 3 bits) | (exitMask << 3): N=1, E=2, S=4, W=8
    const state = {
        rows: {
            [String(idxCenter)]: [idxCenter, 2 | ((1 | 2) << 3), roomCode(0, 0, 0), 0, '', 0, ''], // N (10,19 undug) & E (11,20 already dug)
            [String(idxEast)]: [idxEast, 2 | ((1 | 8) << 3), roomCode(0, 0, 0), 0, '', 0, ''],     // N (11,19 undug) & W (10,20 already dug)
            [String(idxFar)]: [idxFar, 3 | ((2 | 4) << 3), roomCode(0, 0, 0), 0, '', 0, ''],       // E (501,-400) & S (500,-399) undug
            [String(idxEdge)]: [idxEdge, 1 | ((2 | 8) << 3), roomCode(0, 0, 0), 0, '', 0, '']      // E (667,0 out of bounds!) & W (665,0 undug)
        }
    };
    const openRooms = [
        { index: idxCenter, x: 10, y: 20, element: 'hot' },
        { index: idxEast, x: 11, y: 20, element: 'hot' },
        { index: idxFar, x: 500, y: -400, element: 'cold' },
        { index: idxEdge, x: 666, y: 0, element: 'physical' }
    ];
    const spots = map.extractDigSpots(state, openRooms);
    const positions = spots.map((s) => s.pos);
    // Must exclude already-dug (11,20 & 10,20) and out-of-bounds (667,0)
    assert.ok(!positions.includes('11,20'));
    assert.ok(!positions.includes('10,20'));
    assert.ok(!positions.includes('667,0'));
    assert.deepEqual(positions, ['665,0', '501,-400', '500,-399', '11,19', '10,19']);
    assert.equal(spots[0].element, 'physical');
    assert.equal(spots[1].element, 'cold');
    const tsv = map.formatDigTsv(spots);
    const lines = tsv.trim().split('\n');
    assert.equal(lines.length, 5);
    assert.equal(lines[0], `665,0\t${gridIndex(665, 0)}\t665\t0\t665\tphysical`);

    // Deduplication when two open rooms share an exit into the same undug tile
    const aIdx = gridIndex(0, 0);
    const bIdx = gridIndex(2, 0);
    const dupState = {
        rows: {
            [String(aIdx)]: [aIdx, 1 | (2 << 3), roomCode(0, 0, 0), 0, '', 0, ''], // East -> (1,0)
            [String(bIdx)]: [bIdx, 1 | (8 << 3), roomCode(0, 0, 0), 0, '', 0, '']  // West -> (1,0)
        }
    };
    const dupSpots = map.extractDigSpots(dupState, [
        { index: aIdx, x: 0, y: 0, element: 'physical' },
        { index: bIdx, x: 2, y: 0, element: 'physical' }
    ]);
    assert.equal(dupSpots.length, 1);
    assert.equal(dupSpots[0].pos, '1,0');
});
