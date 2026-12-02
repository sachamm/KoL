'use strict';

// Run from an authenticated KoLmafia session after `refresh all`.
// Only reads game state and writes a local JSON file; never uploads a snapshot.
var k = require('kolmafia');

function entity(value) {
    return { id: k.toInt(value), name: String(value) };
}

function counts(map, convert) {
    return Object.keys(map).map(function (name) {
        var row = entity(convert(name));
        row.quantity = Number(map[name]);
        return row;
    }).sort(function (a, b) { return a.id - b.id; });
}

function preferences() {
    var result = {};
    // Explicit gameplay fields only. Never export all preferences, cookies,
    // session hashes, saved credentials, scripts, account settings or raw HTML.
    var names = [
        'kingLiberated', 'lastAdventure', 'lastEncounter', 'currentML',
        'lastCouncilVisit', 'lastEmptiedStorage', 'knownAscensions',
        'banishedMonsters', 'banishedPhyla', 'trackedMonsters',
        'olfactedMonster', 'lastCopyableMonster', 'nextAdventure',
        '_freeRests', 'timesRested', '_cinchUsed', '_sweatOutSomeBoozeUsed',
        'sweat', '_chestXRayUsed', '_shatteringPunchUsed', '_gingerbreadMobHitUsed',
        '_monkeyPawWishesUsed', '_genieWishesUsed', '_clanFortuneBuffUsed',
        '_sourceTerminalEnhanceUses', '_sourceTerminalDigitizeUses',
        '_sourceTerminalExtrudes', '_backUpUses', '_snokebombUsed',
        '_feelHatredUsed', '_feelPrideUsed', '_feelEnvyUsed',
        '_saberForceUses', '_reflexHammerUsed', '_kgbTranquilizerDartUses',
        '_latteBanishUsed', '_latteRefillsUsed', '_photocopyUsed',
        '_cameraUsed', '_iceSculptureUsed', '_enamorangs',
        '_garboCompleted', '_neverendingPartyFreeTurns', '_snojoFreeFights',
        '_speakeasyFreeFights', '_witchessFights', '_machineTunnelsAdv',
        '_eldritchTentacleFought', '_sausageFights', '_shadowRiftCombats',
        'fullnessLimit', 'inebrietyLimit', 'spleenLimit'
    ];
    Object.keys(k.getAllProperties('', false)).forEach(function (name) {
        // Only KoLmafia-defined gameplay fields. Do not include arbitrary user
        // properties, scripts, connection settings, paths or authentication.
        if (!k.propertyHasDefault(name)) return;
        if (/password|token|cookie|session|hash|login|logout|script|server|proxy|directory|browser|chat|git|svn/i.test(name)) return;
        if (/^_|^quest[LMES][0-9A-Z]|^last[A-Z]|^knownAscensions$|^ascensionsToday$|^timesRested$|^kingLiberated$|^currentML$|^banished|^tracked|^olfacted|^sourceTerminal|^loveTunnel|^chateau|^campAway|^daycare|^snojo|^neverendingParty|^spacegate|^ginger|^horsery|^autumnaton|^mummery|^pastaThrall|^saber|^latte|^boomBox|^voter|^vote|^florist|^guzzlr|^coldMedicine|^workshed|^cinch|^sweat|^familiar|^telescope|^louvre|^manor|^desert|^hidden|^pyramid|^zeppelin|^copperhead|^middleChamber|^oilPeak|^twinPeak|^booPeak|^chasm|^shen|^quest|^warProgress$|^sidequest|^nuns|^flyeredML$|^poolSkill$|^skillLevel|^available|^has[A-Z]|^getaway|^owns[A-Z]|^total[A-Z]|^boots|^camel|^bird|^pokefam|^spaceJellyfish|^optimisticCandle|^garbage|^juneCleaver|^greyYou|^your[A-Z]|^locket|^clan[A-Z]|^current[A-Z]|^next[A-Z]|^permanent[A-Z]|^hardcore[A-Z]|^softcore[A-Z]|^banked[A-Z]|^pulls[A-Z]|^replica[A-Z]|^standard[A-Z]|^restricted[A-Z]|^spleenLimit$|^fullnessLimit$|^inebrietyLimit$/.test(name)) names.push(name);
    });
    names.filter(function (name, index) { return names.indexOf(name) === index; }).sort().forEach(function (name) {
        if (k.propertyExists(name)) result[name] = k.getProperty(name);
    });
    return result;
}

function main() {
    if (k.myId() <= 0 || !k.myName()) throw new Error('Log in before capturing game state.');
    if (k.currentRound() > 0 || k.handlingChoice()) throw new Error('Finish the current fight or choice before capture.');
    var started = new Date().toISOString();
    var before = { turns: k.myTurncount(), adventures: k.myAdventures(), meat: k.myMeat() };
    var equipment = {};
    k.Slot.all().forEach(function (slot) { equipment[String(slot)] = entity(k.equippedItem(slot)); });
    var stats = {};
    var permed = k.getPermedSkills();
    ['Muscle', 'Mysticality', 'Moxie'].forEach(function (name) {
        var stat = k.toStat(name);
        stats[name] = { base: k.myBasestat(stat), buffed: k.myBuffedstat(stat) };
    });
    var snapshot = {
        schemaVersion: 2,
        capturedAt: started,
        source: { client: 'KoLmafia', revision: k.getRevision(), gameDay: k.todayToString() },
        coverage: {
            freshness: 'Run refresh all immediately before capture. Values reflect KoLmafia knowledge, not an atomic server transaction.',
            preferences: 'KoLmafia-defined daily counters and selected gameplay namespaces; custom settings and credentials excluded. Counters reflect client knowledge.',
            restrictions: 'Current client isUnrestricted results, including the current session context; these are not a guarantee of legality in a future ascension or Standard year.',
            queues: 'Client-observed per-zone combat and noncombat queues, which are not reconstructable server history.',
            limitations: 'No exhaustive unlock, combat-history, ascension-history or Museum-rank capture. Server state not yet observed by this client may be unknown.'
        },
        character: {
            id: k.myId(), name: k.myName(), class: String(k.myClass()), path: String(k.myPath()),
            sign: String(k.mySign()), level: k.myLevel(), ascensions: k.myAscensions(),
            hardcore: k.inHardcore(), canInteract: k.canInteract(), daycount: k.myDaycount(),
            turns: before.turns, totalTurns: k.totalTurnsPlayed(), adventures: before.adventures,
            hp: k.myHp(), maxHp: k.myMaxhp(), mp: k.myMp(), maxMp: k.myMaxmp(),
            fullness: k.myFullness(), fullnessLimit: k.fullnessLimit(),
            inebriety: k.myInebriety(), inebrietyLimit: k.inebrietyLimit(),
            spleen: k.mySpleenUse(), spleenLimit: k.spleenLimit(),
            meat: before.meat, closetMeat: k.myClosetMeat(), storageMeat: k.myStorageMeat(), stats: stats
        },
        items: {
            inventory: counts(k.getInventory(), k.toItem), closet: counts(k.getCloset(), k.toItem),
            storage: counts(k.getStorage(), k.toItem), freePulls: counts(k.getFreePulls(), k.toItem),
            display: k.haveDisplay() ? counts(k.getDisplay(), k.toItem) : [],
            shop: k.haveShop() ? counts(k.getShop(), k.toItem) : []
        },
        equipment: equipment,
        effects: counts(k.myEffects(), k.toEffect),
        skills: k.Skill.all().filter(function (skill) { return k.haveSkill(skill); }).map(entity),
        permedSkills: Object.keys(permed).map(function (name) {
            return { id: k.toInt(k.toSkill(name)), name: name, hardcore: permed[name] };
        }),
        familiar: entity(k.myFamiliar()),
        familiars: k.Familiar.all().filter(function (familiar) { return k.haveFamiliar(familiar); }).map(function (familiar) {
            return { id: k.toInt(familiar), species: String(familiar), name: familiar.name,
                experience: familiar.experience, weight: k.familiarWeight(familiar),
                equipment: entity(k.familiarEquippedEquipment(familiar)) };
        }),
        campground: counts(k.getCampground(), k.toItem),
        workshed: entity(k.getWorkshed()),
        preferences: preferences(),
        restrictions: {
            items: k.Item.all().map(function (item) { var row = entity(item); row.unrestricted = k.isUnrestricted(item); return row; }),
            skills: k.Skill.all().map(function (skill) { var row = entity(skill); row.unrestricted = k.isUnrestricted(skill); return row; }),
            familiars: k.Familiar.all().map(function (familiar) { var row = entity(familiar); row.unrestricted = k.isUnrestricted(familiar); return row; })
        },
        locations: k.Location.all().map(function (location) {
            if (location.combatQueue === undefined || location.noncombatQueue === undefined) {
                throw new Error('This client does not expose encounter queues for ' + location);
            }
            var row = entity(location);
            row.combatQueue = String(location.combatQueue);
            row.noncombatQueue = String(location.noncombatQueue);
            row.turnsSpent = location.turnsSpent;
            row.lastNoncombatTurnsSpent = location.lastNoncombatTurnsSpent;
            return row;
        }),
        resources: {
            pullsRemaining: k.pullsRemaining(), freeRests: k.totalFreeRests(),
            freeCrafts: k.freeCrafts(), freeCooks: k.freeCooks(), freeMixes: k.freeMixes(), freeSmiths: k.freeSmiths(),
            stillUses: k.stillsAvailable(), pvpAttacks: k.pvpAttacksLeft(),
            soulsauce: k.mySoulsauce(), fury: k.myFury(), thunder: k.myThunder(), rain: k.myRain(), lightning: k.myLightning(),
            fuel: k.getFuel()
        }
    };
    var after = { turns: k.myTurncount(), adventures: k.myAdventures(), meat: k.myMeat() };
    if (JSON.stringify(before) !== JSON.stringify(after)) throw new Error('State changed during capture; no snapshot written.');
    snapshot.captureFinishedAt = new Date().toISOString();
    var filename = 'smm-game-state-' + k.myId() + '-' + k.todayToString() + '.json';
    if (!k.bufferToFile(JSON.stringify(snapshot, null, 2) + '\n', filename)) throw new Error('Could not write snapshot.');
    k.print('SNAPSHOT_SAVED ' + filename);
}

exports.main = main;
