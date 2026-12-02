'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const test = require('node:test');
const source = fs.readFileSync(require('node:path').join(__dirname, '../scripts/smmSnapshot.js'), 'utf8');

function fixture(overrides = {}) {
    const seen = [];
    const writes = [];
    const entities = new Map();
    function entity(name) {
        if (!entities.has(name)) entities.set(name, { id: entities.size + 1, name, toString() { return name; } });
        return entities.get(name);
    }
    const preferences = { questL13Final: 'finished', questInjected: 'secret', _chestXRayUsed: '2', _customSecret: 'secret', _sessionToken: 'secret', sourceTerminalEducate1: 'extract.edu', password: 'secret', sessionHash: 'secret', loginScript: 'secret' };
    const api = {
        myId: () => 2771003, myName: () => 'Tquilla', currentRound: () => 0, handlingChoice: () => false,
        myTurncount: () => 500, myAdventures: () => 100, myMeat: () => 10000,
        Slot: { all: () => [entity('hat')] }, Skill: { all: () => [entity('skill')] }, Familiar: { all: () => [entity('fam')] },
        Item: { all: () => [entity('widget')] },
        Location: { all: () => [Object.assign(entity('zone'), { combatQueue: 'monster; monster', noncombatQueue: 'choice', turnsSpent: 4, lastNoncombatTurnsSpent: 2 })] },
        isUnrestricted: () => false,
        equippedItem: () => entity('helmet'), toInt: value => value.id,
        toItem: entity, toEffect: entity, toSkill: entity, toStat: entity,
        myBasestat: () => 100, myBuffedstat: () => 200,
        getRevision: () => 29482, todayToString: () => '20261127', myClass: () => 'Accordion Thief', myPath: () => 'None',
        mySign: () => 'Blender', myLevel: () => 100, myAscensions: () => 231,
        inHardcore: () => false, canInteract: () => true, myDaycount: () => 4, totalTurnsPlayed: () => 100000,
        myHp: () => 100, myMaxhp: () => 100, myMp: () => 100, myMaxmp: () => 100,
        myFullness: () => 0, fullnessLimit: () => 15, myInebriety: () => 0, inebrietyLimit: () => 20,
        mySpleenUse: () => 0, spleenLimit: () => 15, myClosetMeat: () => 0, myStorageMeat: () => 0,
        getInventory: () => ({ widget: 3 }), getCloset: () => ({}), getStorage: () => ({}), getFreePulls: () => ({}),
        haveDisplay: () => true, getDisplay: () => ({ widget: 50 }), haveShop: () => true, getShop: () => ({}),
        myEffects: () => ({ buff: 10 }), haveSkill: () => true, getPermedSkills: () => ({ skill: true }),
        myFamiliar: () => entity('fam'), haveFamiliar: () => true, familiarWeight: () => 20,
        familiarEquippedEquipment: () => entity('none'), getCampground: () => ({}), getWorkshed: () => entity('none'),
        getAllProperties: () => preferences, propertyHasDefault: name => ['questL13Final', '_chestXRayUsed', '_sessionToken', 'sourceTerminalEducate1'].includes(name),
        pullsRemaining: () => -1, totalFreeRests: () => 5,
        freeCrafts: () => 2, freeCooks: () => 1, freeMixes: () => 1, freeSmiths: () => 0,
        stillsAvailable: () => 10, pvpAttacksLeft: () => 8,
        mySoulsauce: () => 0, myFury: () => 0, myThunder: () => 0, myRain: () => 0, myLightning: () => 0, getFuel: () => 3,
        propertyExists: name => Object.hasOwn(preferences, name),
        getProperty: name => { seen.push(name); return preferences[name]; },
        bufferToFile: (text, name) => { writes.push({ name, data: JSON.parse(text) }); return true; },
        print: () => {}, ...overrides
    };
    const context = { require: name => { assert.equal(name, 'kolmafia'); return api; }, exports: {} };
    vm.runInNewContext(source, context);
    return { main: context.exports.main, writes, seen };
}

test('captures item locations and permed skills without reading secret preferences', () => {
    const f = fixture(); f.main();
    assert.equal(f.writes.length, 1);
    const snapshot = f.writes[0].data;
    assert.equal(snapshot.items.inventory[0].quantity, 3);
    assert.equal(snapshot.items.display[0].quantity, 50);
    assert.equal(snapshot.permedSkills[0].hardcore, true);
    assert.equal(snapshot.preferences.questL13Final, 'finished');
    assert.deepEqual(f.seen, ['_chestXRayUsed', 'questL13Final', 'sourceTerminalEducate1']);
    assert.equal(snapshot.locations[0].combatQueue, 'monster; monster');
    assert.equal(snapshot.locations[0].noncombatQueue, 'choice');
    assert.equal(snapshot.restrictions.items[0].unrestricted, false);
    assert.equal(snapshot.resources.pullsRemaining, -1);
    assert.equal(JSON.stringify(snapshot).includes('secret'), false);
});

test('refuses logged-out and interrupted captures without writing', () => {
    for (const override of [{ myId: () => 0 }, { currentRound: () => 1 }, { handlingChoice: () => true }]) {
        const f = fixture(override);
        assert.throws(f.main);
        assert.equal(f.writes.length, 0);
    }
});

test('refuses a capture whose observed resources change', () => {
    let reads = 0;
    const f = fixture({ myMeat: () => ++reads });
    assert.throws(f.main, /State changed/);
    assert.equal(f.writes.length, 0);
});

test('does not report success if saving fails', () => {
    const f = fixture({ bufferToFile: () => false });
    assert.throws(f.main, /Could not write snapshot/);
});
