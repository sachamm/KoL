'use strict';

// Live map reader for Crimbo 2026 (Endless Hell Labyrinth, crimbo26.php).
// Dual-mode: runs inside KoLmafia Rhino JS (`call smmCrimboMap.js [full|incremental]`)
// and exports pure helpers for Node offline tests (`tests/smmCrimboMap-tests.cjs`).
// Read-only against KoL: only fetches crimbo26.php and crimbo26.php?action=updates,
// never spends turns, opens choices, or moves items.

var GRID_SIZE = 1333;
var GRID_CENTRE = 666;
var ROOM_CODE_COUNT = 26 * 26 * 26;
var UPDATE_OVERLAP = 50;
var DEFAULT_MAX_PAGES = 200;
var MAX_LOCK_HOPS = 100;
var ELEMENTS = ['', 'physical', 'hot', 'cold', 'stench', 'spooky', 'sleaze'];
// Plan v5 1.14 (#471): the keys the updates feed sent as of 23 Dec 2026.
var KNOWN_FEED_KEYS = ['rooms', 'protos', 'towers', 'spent', 'towersused', 'seq', 'more', 'acchidden', 'spentshared', 'i', 'k', 'n'];

function extractPageVar(page, name) {
    if (typeof page !== 'string' || !page) return null;
    var re = new RegExp('^\\s*var\\s+' + name + '\\s*=\\s*(.+?);\\s*(?://.*)?$', 'm');
    var match = re.exec(page);
    if (!match) return null;
    try {
        return JSON.parse(match[1]);
    } catch (e) {
        return null;
    }
}

function parseStrictNonNegInt(val) {
    if (typeof val !== 'number' && typeof val !== 'string') return -1;
    if (typeof val === 'string' && !/^\s*\d+\s*$/.test(val)) return -1;
    var n = Number(val);
    if (!isFinite(n) || n < 0 || Math.floor(n) !== n) return -1;
    return n;
}

function decodeCoord(index) {
    var idx = parseStrictNonNegInt(index);
    if (idx < 0 || idx >= GRID_SIZE * GRID_SIZE) return null;
    var x = (idx % GRID_SIZE) - GRID_CENTRE;
    var y = Math.floor(idx / GRID_SIZE) - GRID_CENTRE;
    return { x: x, y: y, pos: x + ',' + y, distance: Math.sqrt(x * x + y * y) };
}

function parseNonNegInt(val) {
    if (val === undefined || val === null || val === '') return 0;
    return parseStrictNonNegInt(val);
}

function isTowerOpen(entry) {
    if (!Array.isArray(entry) || entry.length < 2) return false;
    var flag = entry[1];
    if (typeof flag === 'boolean') return flag;
    if (typeof flag === 'number') return flag === 1;
    if (typeof flag === 'string') return flag === '1' || flag.toLowerCase() === 'true';
    return false;
}

function isLocked(gate, towers) {
    var current = parseNonNegInt(gate);
    if (current < 0) return true; // malformed gate: fail closed
    var visited = {};
    var hops = 0;
    while (current && hops < MAX_LOCK_HOPS) {
        if (visited[current]) return true; // cyclic lock chain: fail closed
        visited[current] = true;
        var tower = towers ? towers[String(current)] : null;
        if (!tower || !isTowerOpen(tower)) return true; // unresolved or closed gate tower: fail closed (#370)
        current = parseNonNegInt(tower[0]);
        if (current < 0) return true; // malformed parent gate: fail closed
        hops += 1;
    }
    return current !== 0;
}

function capitalize(word) {
    if (!word) return '';
    return String(word).replace(/(^|-)([a-z])/g, function (_, sep, ch) {
        return sep + ch.toUpperCase();
    });
}

function decodeRoom(row, words, protos, towers, spentMap, towersUsedMap) {
    if (!Array.isArray(row) || row.length < 6) return null;
    var coord = decodeCoord(row[0]);
    if (!coord) return null;
    var elemRaw = parseStrictNonNegInt(row[1]);
    if (elemRaw < 0) return null;
    var element = ELEMENTS[elemRaw & 7] || '';
    var code = parseStrictNonNegInt(row[2]);
    if (!element || code < 0 || code >= ROOM_CODE_COUNT) return null;
    var l0 = Math.floor(code / 676);
    var l1 = Math.floor(code / 26) % 26;
    var l2 = code % 26;
    var list0 = words ? words[element + '_1'] : null;
    var list1 = words ? words[element + '_2'] : null;
    var list2 = words ? words.all_3 : null;
    var w0 = list0 && list0[l0] ? String(list0[l0]) : '';
    var w1 = list1 && list1[l1] ? String(list1[l1]) : '';
    var w2 = list2 && list2[l2] ? String(list2[l2]) : '';
    if (!w0 || !w1 || !w2) return null;
    var gate = parseNonNegInt(row[5]);
    if (gate < 0 || isLocked(gate, towers)) return null;
    var protoId = parseNonNegInt(row[3]);
    if (protoId < 0) return null;
    var proto = protoId > 0 && protos && protos[String(protoId)] ? protos[String(protoId)] : null;
    var poiKey = proto && proto.k ? String(proto.k) : (protoId > 0 ? ('proto_' + protoId) : '');
    var poiTitle = row[4] ? String(row[4]).replace(/[\t\r\n]+/g, ' ').trim() : '';
    var idxKey = String(Number(row[0]));
    var towerEntry = towers && towers[idxKey] ? towers[idxKey] : null;
    return {
        index: Number(row[0]),
        pos: coord.pos,
        x: coord.x,
        y: coord.y,
        distance: Math.round(coord.distance * 100) / 100,
        element: element,
        letters: (w0.charAt(0) + w1.charAt(0) + w2.charAt(0)).toLowerCase(),
        name: 'The ' + capitalize(w0) + ' ' + capitalize(w1) + ' ' + capitalize(w2),
        gate: gate,
        proto: protoId,
        poiKey: poiKey,
        poiTitle: poiTitle,
        spent: Boolean(spentMap && spentMap[idxKey]),
        towerOpen: isTowerOpen(towerEntry),
        towerUsed: Boolean(towersUsedMap && towersUsedMap[idxKey])
    };
}

function isPlainObject(val) {
    return Boolean(val) && typeof val === 'object' && !Array.isArray(val);
}

function isObjectOrEmptyArray(val) {
    return isPlainObject(val) || (Array.isArray(val) && val.length === 0);
}

function applyUpdates(state, updates) {
    if (!isPlainObject(updates) || !Array.isArray(updates.rooms)) return false;
    var nextSeq = parseStrictNonNegInt(updates.seq);
    if (nextSeq < 0) return false;
    if (updates.protos !== undefined && updates.protos !== null && !isObjectOrEmptyArray(updates.protos)) return false;
    if (updates.towers !== undefined && updates.towers !== null && !isObjectOrEmptyArray(updates.towers)) return false;
    if (updates.spent !== undefined && updates.spent !== null && !Array.isArray(updates.spent)) return false;
    if (updates.acchidden !== undefined && updates.acchidden !== null && !Array.isArray(updates.acchidden)) return false;
    if (updates.towersused !== undefined && updates.towersused !== null && !Array.isArray(updates.towersused)) return false;
    for (var i = 0; i < updates.rooms.length; i++) {
        var row = updates.rooms[i];
        if (!Array.isArray(row) || row.length < 6 || parseStrictNonNegInt(row[0]) < 0 || parseStrictNonNegInt(row[2]) < 0) {
            return false;
        }
    }
    for (var j = 0; j < updates.rooms.length; j++) {
        var validRow = updates.rooms[j];
        state.rows[String(parseStrictNonNegInt(validRow[0]))] = validRow;
    }
    if (isPlainObject(updates.protos)) {
        var pkeys = Object.keys(updates.protos);
        for (var p = 0; p < pkeys.length; p++) state.protos[pkeys[p]] = updates.protos[pkeys[p]];
    }
    if (isPlainObject(updates.towers)) {
        var tkeys = Object.keys(updates.towers);
        for (var t = 0; t < tkeys.length; t++) state.towers[tkeys[t]] = updates.towers[tkeys[t]];
    }
    // POIs this character already used (acchidden) are spent for it (#374);
    // process before updates.spent so positions appearing in both arrays in
    // the same update are not counted as others' newly spent positions.
    if (Array.isArray(updates.acchidden)) {
        for (var h = 0; h < updates.acchidden.length; h++) state.spent[String(updates.acchidden[h])] = true;
    }
    if (Array.isArray(updates.spent)) {
        // #392 2.3: positions the feed newly reports spent, for the capped mid-run refresh
        for (var s = 0; s < updates.spent.length; s++) {
            var spentKey = String(updates.spent[s]);
            if (!state.spent[spentKey]) state.newSpent = (state.newSpent || 0) + 1;
            state.spent[spentKey] = true;
        }
    }
    if (Array.isArray(updates.towersused)) {
        for (var u = 0; u < updates.towersused.length; u++) state.towersUsed[String(updates.towersused[u])] = true;
    }
    // Plan v5 2.1 (#471): the feed's spentshared, recorded so each Giant Vein
    // miss and take can be logged as in it or not.
    if (Array.isArray(updates.spentshared)) {
        if (!isPlainObject(state.spentShared)) state.spentShared = {};
        for (var q = 0; q < updates.spentshared.length; q++) state.spentShared[String(updates.spentshared[q])] = true;
    }
    // Plan v5 1.14 (#471): a key the feed has not sent before, and whether it sent `spent`.
    var ukeys = Object.keys(updates);
    for (var w = 0; w < ukeys.length; w++) {
        if (KNOWN_FEED_KEYS.indexOf(ukeys[w]) >= 0) continue;
        if (!Array.isArray(state.newKeys)) state.newKeys = [];
        if (state.newKeys.indexOf(ukeys[w]) < 0) state.newKeys.push(ukeys[w]);
    }
    if (Array.isArray(updates.spent)) state.sawSpent = true;
    if (nextSeq > state.seq) state.seq = nextSeq;
    return true;
}

// Plan v5 1.14 (#471): feed-watch messages for one fetch. A new key, or a
// whole-map fetch whose pages never carried `spent` (an incremental update may
// leave it out), would have caught the 22 Dec feed change on the first page.
function feedWatchMessages(state, fullFetch) {
    var out = [];
    if (state && Array.isArray(state.newKeys) && state.newKeys.length) out.push('new feed key(s): ' + state.newKeys.join(', '));
    if (state && fullFetch && !state.sawSpent) out.push('the whole-map fetch had no spent list');
    return out;
}

// "x,y" positions the feed lists in spentshared, as a KoLmafia map file.
function formatSpentShared(state) {
    var lines = [];
    var keys = state && isPlainObject(state.spentShared) ? Object.keys(state.spentShared) : [];
    for (var i = 0; i < keys.length; i++) {
        var coord = decodeCoord(keys[i]);
        if (coord) lines.push(coord.pos + '\ttrue');
    }
    lines.sort();
    return lines.join('\n') + (lines.length ? '\n' : '');
}

// Undug frontier dig spots (#824): neighbor coordinates reachable through an
// open unlocked room's 4-bit exit mask (row[1] >> 3: N=1, E=2, S=4, W=8) that
// are within [-666, 666] and not yet present in state.rows. Sorted farthest-first
// (tie-break by index ascending) and deduplicated.
function extractDigSpots(state, openRooms) {
    if (!state || !isPlainObject(state.rows) || !Array.isArray(openRooms)) return [];
    var dirs = [
        { bit: 1, dx: 0, dy: -1 }, // North
        { bit: 2, dx: 1, dy: 0 },  // East
        { bit: 4, dx: 0, dy: 1 },  // South
        { bit: 8, dx: -1, dy: 0 }  // West
    ];
    var seen = {};
    var spots = [];
    for (var i = 0; i < openRooms.length; i++) {
        var r = openRooms[i];
        if (!r) continue;
        var row = state.rows[String(r.index)];
        if (!Array.isArray(row) || row.length < 2) continue;
        var rawFlag = parseStrictNonNegInt(row[1]);
        if (rawFlag < 0) continue;
        var mask = (rawFlag >> 3) & 15;
        for (var d = 0; d < dirs.length; d++) {
            if ((mask & dirs[d].bit) === 0) continue;
            var nx = r.x + dirs[d].dx;
            var ny = r.y + dirs[d].dy;
            if (nx < -GRID_CENTRE || nx > GRID_CENTRE || ny < -GRID_CENTRE || ny > GRID_CENTRE) continue;
            var nIdx = (ny + GRID_CENTRE) * GRID_SIZE + (nx + GRID_CENTRE);
            var nKey = String(nIdx);
            if (state.rows[nKey] !== undefined || seen[nKey]) continue;
            seen[nKey] = true;
            spots.push({
                pos: nx + ',' + ny,
                index: nIdx,
                x: nx,
                y: ny,
                distance: Math.round(Math.sqrt(nx * nx + ny * ny) * 100) / 100,
                element: r.element || ''
            });
        }
    }
    spots.sort(function (a, b) {
        if (b.distance !== a.distance) return b.distance - a.distance;
        return a.index - b.index;
    });
    return spots;
}

function formatDigTsv(spots) {
    var lines = [];
    if (!Array.isArray(spots)) return '';
    for (var i = 0; i < spots.length; i++) {
        var s = spots[i];
        lines.push([s.pos, s.index, s.x, s.y, s.distance, s.element].join('\t'));
    }
    return lines.join('\n') + (lines.length ? '\n' : '');
}

// mine=1 asks for this character's own used positions in `spent`. Since
// 22 Dec 2026 the feed leaves them out without it, and every used pile looked
// open (#411; loathers/crimbo a3d4fff made the same change).
function updatesUrl(since) {
    return 'crimbo26.php?action=updates&since=' + since + '&mine=1';
}

// Whether fetchMap continues from this saved state; otherwise it fetches the whole map.
function savedStateUsable(saved, expectedEpoch) {
    return Boolean(
        isPlainObject(saved) &&
        isPlainObject(saved.words) &&
        Object.keys(saved.words).length > 0 &&
        isPlainObject(saved.rows) &&
        parseStrictNonNegInt(saved.seq) >= 0 &&
        saved.mine === true && // a state fetched without mine=1 lacks this character's used positions (#411)
        (!expectedEpoch || saved.epoch === expectedEpoch)
    );
}

function fetchMap(visitFn, options) {
    var opts = options || {};
    var maxPages = opts.maxPages > 0 ? opts.maxPages : DEFAULT_MAX_PAGES;
    var expectedEpoch = opts.epoch ? String(opts.epoch) : '';
    var saved = opts.savedState || null;
    var savedValid = savedStateUsable(saved, expectedEpoch);
    var state = {
        mine: true,
        epoch: expectedEpoch || (savedValid && saved.epoch ? String(saved.epoch) : ''),
        words: (savedValid && saved.words) || opts.words || null,
        protos: savedValid && isPlainObject(saved.protos) ? JSON.parse(JSON.stringify(saved.protos)) : (isPlainObject(opts.protos) ? JSON.parse(JSON.stringify(opts.protos)) : {}),
        towers: savedValid && isPlainObject(saved.towers) ? JSON.parse(JSON.stringify(saved.towers)) : (isPlainObject(opts.towers) ? JSON.parse(JSON.stringify(opts.towers)) : {}),
        rows: savedValid && isPlainObject(saved.rows) ? JSON.parse(JSON.stringify(saved.rows)) : (isPlainObject(opts.rows) ? JSON.parse(JSON.stringify(opts.rows)) : {}),
        spent: savedValid && isPlainObject(saved.spent) ? JSON.parse(JSON.stringify(saved.spent)) : (isPlainObject(opts.spent) ? JSON.parse(JSON.stringify(opts.spent)) : {}),
        towersUsed: savedValid && isPlainObject(saved.towersUsed) ? JSON.parse(JSON.stringify(saved.towersUsed)) : (isPlainObject(opts.towersUsed) ? JSON.parse(JSON.stringify(opts.towersUsed)) : {}),
        spentShared: savedValid && isPlainObject(saved.spentShared) ? JSON.parse(JSON.stringify(saved.spentShared)) : {},
        seq: savedValid && isFinite(Number(saved.seq)) ? Number(saved.seq) : (opts.since > 0 ? Number(opts.since) : 0)
    };
    var since = state.words && state.seq > 0 ? Math.max(0, state.seq - UPDATE_OVERLAP) : 0;

    if (!state.words) {
        var page = '';
        try {
            page = String(visitFn('crimbo26.php') || '');
        } catch (e) {
            return { ok: false, transient: true, error: 'crimbo26.php request failed: ' + e.message, seq: state.seq, rooms: [], state: null };
        }
        var live = extractPageVar(page, 'LIVE');
        var words = extractPageVar(page, 'WORDS');
        if (!live || !words) {
            return { ok: false, transient: true, error: 'crimbo26.php did not expose LIVE/WORDS JSON (maintenance or event closed)', seq: state.seq, rooms: [], state: null };
        }
        state.words = words;
        if (isPlainObject(live.towers)) state.towers = live.towers;
        if (isPlainObject(live.protos)) {
            var keys = Object.keys(live.protos);
            for (var i = 0; i < keys.length; i++) state.protos[keys[i]] = live.protos[keys[i]];
        }
        since = 0;
    }

    var startSeq = state.seq;
    var fullFetch = since === 0; // plan v5 1.14: only a whole-map fetch must carry `spent`
    var prevSeq = since;
    var finalSeq = 0;
    var pages = 0;
    for (;;) {
        if (pages >= maxPages) {
            return { ok: false, transient: false, error: 'pagination cap reached (' + maxPages + ' pages)', truncated: true, pages: pages, seq: state.seq, rooms: [], state: null };
        }
        pages += 1;
        var raw = '';
        try {
            raw = String(visitFn(updatesUrl(since)) || '');
        } catch (e) {
            return { ok: false, transient: true, error: 'updates request failed at since=' + since + ': ' + e.message, seq: state.seq, rooms: [], state: null };
        }
        var updates = null;
        try {
            updates = JSON.parse(raw);
        } catch (e) {
            return { ok: false, transient: true, error: 'updates response was not valid JSON at since=' + since, seq: state.seq, rooms: [], state: null };
        }
        if (!applyUpdates(state, updates)) {
            return { ok: false, transient: false, error: 'updates payload missing rooms/seq at since=' + since, seq: state.seq, rooms: [], state: null };
        }
        var nextSeq = Number(updates.seq);
        if (prevSeq > 0 && nextSeq < prevSeq) {
            return { ok: false, transient: false, error: 'sequence regressed from ' + prevSeq + ' to ' + nextSeq + ' at since=' + since, seq: state.seq, rooms: [], state: null };
        }
        if (updates.more && nextSeq <= since) {
            return { ok: false, transient: false, error: 'non-advancing seq (' + nextSeq + ') with more=true at since=' + since, seq: state.seq, rooms: [], state: null };
        }
        prevSeq = nextSeq;
        finalSeq = nextSeq;
        if (!updates.more) break;
        since = nextSeq;
    }
    if (startSeq > 0 && finalSeq < startSeq) {
        return { ok: false, transient: false, error: 'sequence regressed from ' + startSeq + ' to ' + finalSeq + ' on final page', seq: state.seq, rooms: [], state: null };
    }

    var decoded = [];
    var rowKeys = Object.keys(state.rows);
    for (var r = 0; r < rowKeys.length; r++) {
        var room = decodeRoom(state.rows[rowKeys[r]], state.words, state.protos, state.towers, state.spent, state.towersUsed);
        if (room) decoded.push(room);
    }
    decoded.sort(function (a, b) { return a.index - b.index; });
    return {
        ok: true,
        error: '',
        truncated: false,
        pages: pages,
        fullFetch: fullFetch,
        seq: state.seq,
        rooms: decoded,
        state: state
    };
}

function formatTsv(rooms) {
    var lines = [];
    for (var i = 0; i < rooms.length; i++) {
        var r = rooms[i];
        lines.push([
            r.pos,
            r.index,
            r.x,
            r.y,
            r.distance,
            r.element,
            r.letters,
            r.name,
            r.poiKey,
            r.poiTitle,
            r.spent ? 'true' : 'false',
            r.towerOpen ? 'true' : 'false',
            r.towerUsed ? 'true' : 'false'
        ].join('\t'));
    }
    return lines.join('\n') + (lines.length ? '\n' : '');
}

// Undug frontier dig spots (#824): neighbor coordinates reachable through an
// open unlocked room's 4-bit exit mask (row[1] >> 3: N=1, E=2, S=4, W=8) that
// are within [-666, 666] and not yet present in state.rows. Sorted farthest-first
// (tie-break by index ascending) and deduplicated.
function extractDigSpots(state, openRooms) {
    if (!state || !isPlainObject(state.rows) || !Array.isArray(openRooms)) return [];
    var dirs = [
        { bit: 1, dx: 0, dy: -1 }, // North
        { bit: 2, dx: 1, dy: 0 },  // East
        { bit: 4, dx: 0, dy: 1 },  // South
        { bit: 8, dx: -1, dy: 0 }  // West
    ];
    var seen = {};
    var spots = [];
    for (var i = 0; i < openRooms.length; i++) {
        var r = openRooms[i];
        if (!r) continue;
        var row = state.rows[String(r.index)];
        if (!Array.isArray(row) || row.length < 2) continue;
        var rawFlag = parseStrictNonNegInt(row[1]);
        if (rawFlag < 0) continue;
        var mask = (rawFlag >> 3) & 15;
        for (var d = 0; d < dirs.length; d++) {
            if ((mask & dirs[d].bit) === 0) continue;
            var nx = r.x + dirs[d].dx;
            var ny = r.y + dirs[d].dy;
            if (nx < -GRID_CENTRE || nx > GRID_CENTRE || ny < -GRID_CENTRE || ny > GRID_CENTRE) continue;
            var nIdx = (ny + GRID_CENTRE) * GRID_SIZE + (nx + GRID_CENTRE);
            var nKey = String(nIdx);
            if (state.rows[nKey] !== undefined || seen[nKey]) continue;
            seen[nKey] = true;
            spots.push({
                pos: nx + ',' + ny,
                index: nIdx,
                x: nx,
                y: ny,
                distance: Math.round(Math.sqrt(nx * nx + ny * ny) * 100) / 100,
                element: r.element || ''
            });
        }
    }
    spots.sort(function (a, b) {
        if (b.distance !== a.distance) return b.distance - a.distance;
        return a.index - b.index;
    });
    return spots;
}

function formatDigTsv(spots) {
    var lines = [];
    if (!Array.isArray(spots)) return '';
    for (var i = 0; i < spots.length; i++) {
        var s = spots[i];
        lines.push([s.pos, s.index, s.x, s.y, s.distance, s.element].join('\t'));
    }
    return lines.join('\n') + (lines.length ? '\n' : '');
}

function main(argString) {
    var k = require('kolmafia');
    if (Number(k.myId()) <= 0) {
        k.setProperty('_smm.crimbo.mapStatus', 'logged out');
        return;
    }
    var parts = String(argString || '').trim().split(/\s+/);
    var arg = (parts[0] || '').toLowerCase();
    var epoch = parts[1] ? parts[1] : (k.todayToString() + ':' + k.myAscensions() + ':' + k.myId());
    var statePath = 'smm-crimbo26-state-' + k.myId() + '.json';
    var savedState = null;
    if (arg === 'incremental') {
        try {
            var rawState = k.fileToBuffer(statePath);
            if (rawState) savedState = JSON.parse(String(rawState));
        } catch (e) {
            savedState = null;
        }
    }
    var hasSameDayCache = arg === 'incremental'
        && k.getProperty('_smm.crimbo.mapEpoch') === epoch
        && k.getProperty('_smm.crimbo.mapStatus') === 'ok';
    var visit = function (url) { return k.visitUrl(url, false); };
    var result = fetchMap(visit, {
        maxPages: DEFAULT_MAX_PAGES,
        epoch: epoch,
        savedState: savedState
    });
    // #430: a saved state the feed no longer agrees with (a regressed or stuck
    // sequence, a bad payload, the page cap) fails the same way on every later
    // incremental call, so the labyrinth had no map for the rest of the day.
    // Fetch the whole map once instead. If that fails for a passing reason the
    // last good file stays in use below, and the next call tries again.
    if (!result.ok && !result.transient && savedStateUsable(savedState, epoch)) {
        var incrementalError = result.error;
        k.print('smmCrimboMap: incremental refresh failed (' + incrementalError + '); fetching the whole map again', 'orange');
        result = fetchMap(visit, { maxPages: DEFAULT_MAX_PAGES, epoch: epoch, savedState: null });
        if (!result.ok) result.error += ' (full fetch after the incremental refresh failed: ' + incrementalError + ')';
    }
    if (!result.ok) {
        k.setProperty('_smm.crimbo.mapLastError', result.error);
        if (hasSameDayCache && result.transient) {
            k.print('smmCrimboMap: transient incremental refresh failure; preserving same-day cache: ' + result.error, 'orange');
        } else {
            k.setProperty('_smm.crimbo.mapStatus', 'error: ' + result.error);
            k.print('smmCrimboMap: ' + result.error, 'orange');
        }
        return;
    }
    var path = 'smm-crimbo26-map-' + k.myId() + '.txt';
    var ok = k.bufferToFile(formatTsv(result.rooms), path);
    if (!ok) {
        k.setProperty('_smm.crimbo.mapLastError', 'could not write ' + path);
        if (!hasSameDayCache) k.setProperty('_smm.crimbo.mapStatus', 'error: could not write ' + path);
        k.print('smmCrimboMap: could not write ' + path, 'orange');
        return;
    }
    var newSpent = result.state && result.state.newSpent ? Number(result.state.newSpent) : 0;
    var watch = feedWatchMessages(result.state, result.fullFetch);
    if (result.state) {
        delete result.state.newSpent;
        delete result.state.newKeys;
        delete result.state.sawSpent;
    }
    // plan v5 2.1: spentshared beside the map (a failed write only loses the log field)
    k.bufferToFile(formatSpentShared(result.state), 'smm-crimbo26-spentshared-' + k.myId() + '.txt');
    // #824: undug frontier dig spots beside the map for crimbo.shards (preserves map TSV unchanged)
    k.bufferToFile(formatDigTsv(extractDigSpots(result.state, result.rooms)), 'smm-crimbo26-digs-' + k.myId() + '.txt');
    var stateOk = k.bufferToFile(JSON.stringify(result.state), statePath);
    if (!stateOk) {
        k.setProperty('_smm.crimbo.mapLastError', 'could not write ' + statePath);
        k.setProperty('_smm.crimbo.mapStatus', 'error: could not write ' + statePath);
        k.print('smmCrimboMap: could not write ' + statePath, 'orange');
        return;
    }
    var revEpoch = k.getProperty('_smm.crimbo.mapRevEpoch');
    var prevRev = revEpoch === epoch ? parseInt(k.getProperty('_smm.crimbo.mapRev') || '0', 10) : 0;
    if (!isFinite(prevRev) || prevRev < 0) prevRev = 0;
    k.setProperty('_smm.crimbo.mapRevEpoch', epoch);
    k.setProperty('_smm.crimbo.mapRev', String(prevRev + 1));
    k.setProperty('_smm.crimbo.mapEpoch', epoch);
    k.setProperty('_smm.crimbo.mapSeq', String(result.seq));
    k.setProperty('_smm.crimbo.mapStatus', 'ok');
    k.setProperty('_smm.crimbo.mapLastError', '');
    k.setProperty('_smm.crimbo.mapNewSpent', String(newSpent));
    k.setProperty('_smm.crimbo.feedWatch', watch.join('; '));
    if (watch.length) k.print('smmCrimboMap: feed watch: ' + watch.join('; '), 'red');
    k.print('smmCrimboMap: cached ' + result.rooms.length + ' open rooms, ' + Object.keys(result.state.spent).length + ' used positions (seq ' + result.seq + ', rev ' + (prevRev + 1) + ', ' + result.pages + ' page(s))', 'blue');
}

if (typeof module !== 'undefined' && module.exports) {
    module.exports = {
        GRID_SIZE: GRID_SIZE,
        GRID_CENTRE: GRID_CENTRE,
        DEFAULT_MAX_PAGES: DEFAULT_MAX_PAGES,
        extractPageVar: extractPageVar,
        decodeCoord: decodeCoord,
        isLocked: isLocked,
        decodeRoom: decodeRoom,
        applyUpdates: applyUpdates,
        feedWatchMessages: feedWatchMessages,
        formatSpentShared: formatSpentShared,
        KNOWN_FEED_KEYS: KNOWN_FEED_KEYS,
        savedStateUsable: savedStateUsable,
        fetchMap: fetchMap,
        formatTsv: formatTsv,
        extractDigSpots: extractDigSpots,
        formatDigTsv: formatDigTsv,
        main: main
    };
}
