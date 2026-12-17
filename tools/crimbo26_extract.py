#!/usr/bin/env python3
"""Endless Hell Labyrinth turns from KoLmafia session logs (Crimbo 2026).

The council plan's P0: the extractor that made the 16 Dec tables, so later
days can be measured the same way.

    tools/crimbo26_extract.py SESSION_LOG... [--rooms data/smm-crimbo26-rooms.txt]
        [--turns turns.tsv] [--summary]

Reads only the logs. Prints (or writes with --turns) one tab-separated row per
labyrinth turn: log line, kind (fight, vein, mound, dig, box, poi), position,
room, place word, monster, items (name:count, comma-separated), Meat. With
--summary it also prints, per place word, fights, room-item drops and the
rate, then gems by monster first letter and the pickaxes found.

What the log shows (16 Dec): a fight has a "[N] Endless Hell Labyrinth"
header, and later fights in the same room log no URL; a point of interest is
crimbo26.php?action=poi&pos=X,Y (digchoice for Road Closed) and has no turn
header; the room name is KoLmafia's lastAdventureTrail, which changes during
a fight, or after a point of interest's choice; vein gems are logged as
"You acquire Hell diamond (3)" without "an item:".
"""
import argparse
import collections
import html
import re
import sys

HEADER = re.compile(r"^\[(\d+)\] (.+)$")
TRAIL = re.compile(r"^Preference lastAdventureTrail changed from .* to (The \S+ \S+ \S+)\s*$")
ENCOUNTER = re.compile(r"^Encounter: (.+?)\s*$")
ACQUIRE = re.compile(r"^You acquire (?:an item: )?(.+?)(?: \(([\d,]+)\))?\s*$")
MEAT = re.compile(r"^You gain ([\d,]+) Meat")
URL = re.compile(r"crimbo26\.php\?action=(poi|digchoice|adventure)&pos=(-?\d+,-?\d+)")
POI_KIND = {"A Gem Vein": "vein", "A Meat Mound": "mound", "Road Closed": "dig", "A Cardboard Box": "box"}
LABYRINTH = "Endless Hell Labyrinth"


class Turn:
    def __init__(self, line, kind, pos, room):
        self.line, self.kind, self.pos, self.room = line, kind, pos, room
        self.monster = ""
        self.items = collections.Counter()
        self.meat = 0

    def place(self):
        words = self.room.split()
        return words[3] if len(words) == 4 and words[0] == "The" else ""

    def row(self):
        items = ",".join(f"{k}:{v}" for k, v in self.items.items())
        return [str(self.line), self.kind, self.pos, self.room, self.place(), self.monster, items, str(self.meat)]


HELL_GEMS = {"Hell " + g for g in ("diamond", "ruby", "sapphire", "emerald", "hematite", "amethyst")}

def extract(lines):
    turns = []
    room = ""
    pos = ""
    current = None
    for number, raw in enumerate(lines, 1):
        text = html.unescape(raw.rstrip("\n"))
        text = re.sub(r"^\d+: ", "", text)  # excerpts keep line numbers
        if not text.strip():
            # KoLmafia ends each adventure block with a blank line; what
            # follows (buys, uses, moods) belongs to no labyrinth turn
            current = None
            continue
        m = URL.search(text)
        if m:
            action, pos = m.groups()
            if action != "adventure":
                current = Turn(number, "poi" if action == "poi" else "dig", pos, room)
                turns.append(current)
            continue
        m = HEADER.match(text)
        if m:
            if m.group(2) == LABYRINTH:
                current = Turn(number, "fight", pos, room)
                turns.append(current)
            else:
                current = None
            continue
        if text.startswith("crimbo26.php?action=leave"):
            current = None
            continue
        m = TRAIL.match(text)
        if m:
            room = m.group(1)
            if current is not None:
                current.room = room
            continue
        if current is None:
            continue
        m = ENCOUNTER.match(text)
        if m:
            name = m.group(1)
            if current.kind in ("poi", "dig") and name in POI_KIND:
                current.kind = POI_KIND[name]
            elif current.kind == "fight":
                current.monster = name
            continue
        m = ACQUIRE.match(text)
        if m and not text.startswith(("You acquire an effect", "You acquire an intrinsic")):
            current.items[m.group(1)] += int((m.group(2) or "1").replace(",", ""))
            continue
        m = MEAT.match(text)
        if m:
            current.meat += int(m.group(1).replace(",", ""))
    return turns


def read_rooms(path):
    rooms = {}
    with open(path, encoding="utf-8") as f:
        for line in f:
            if line.startswith("#") or not line.strip():
                continue
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 2:
                rooms[parts[0]] = parts[1]
    return rooms


def summary(turns, rooms):
    out = []
    fights = collections.Counter()
    drops = collections.Counter()
    gems = collections.Counter()
    letters = collections.Counter()
    pickaxes = 0
    for t in turns:
        if t.kind != "fight":
            continue
        place = t.place()
        fights[place] += 1
        if rooms.get(place) and t.items.get(rooms[place]):
            drops[place] += 1
        letter = t.monster[:1].upper()
        letters[letter] += 1
        gems[letter] += sum(v for k, v in t.items.items() if k in HELL_GEMS)
        pickaxes += t.items.get("Crimbonium pickaxe", 0)
    out.append("place\tfights\tdrops\trate")
    for place in sorted(fights):
        rate = (drops[place] + 2) / (fights[place] + 12)
        out.append(f"{place or '?'}\t{fights[place]}\t{drops[place]}\t{rate:.3f}")
    out.append("letter\tfights\tgems")
    for letter in sorted(letters):
        out.append(f"{letter}\t{letters[letter]}\t{gems[letter]}")
    veins = [t for t in turns if t.kind == "vein"]
    out.append(f"fights\t{sum(fights.values())}\tveins\t{len(veins)}\tpickaxes\t{pickaxes}")
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("logs", nargs="+")
    parser.add_argument("--rooms", default="data/smm-crimbo26-rooms.txt")
    parser.add_argument("--turns", help="write the turn rows here instead of printing them")
    parser.add_argument("--summary", action="store_true")
    args = parser.parse_args(argv)
    turns = []
    for path in args.logs:
        with open(path, encoding="utf-8", errors="replace") as f:
            turns += extract(f)
    rows = ["\t".join(["line", "kind", "pos", "room", "place", "monster", "items", "meat"])]
    rows += ["\t".join(t.row()) for t in turns]
    if args.turns:
        with open(args.turns, "w", encoding="utf-8") as f:
            f.write("\n".join(rows) + "\n")
    elif not args.summary:
        print("\n".join(rows))
    if args.summary:
        print("\n".join(summary(turns, read_rooms(args.rooms))))
    return 0


if __name__ == "__main__":
    sys.exit(main())
