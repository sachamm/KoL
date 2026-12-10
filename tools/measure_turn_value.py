#!/usr/bin/env python3
"""Measure what a paid turn earns from KoLmafia session logs.

Usage: python3 tools/measure_turn_value.py sessions/Tquilla_20261123.txt [more logs...]

For each log it counts the adventures in Barf Mountain (the turns garbo farms
with) and the Meat gained in them, and prints garbo's own marginal figures
from the same log. Items are tallied but not priced: the logs hold no
reliable prices. Reads only; never logs in. See docs/resource-ledger.md.
"""
import collections
import re
import sys

ZONE = "Barf Mountain"


def measure(path):
    turns = []
    cur = None
    marginal = []
    with open(path, encoding="utf-8", errors="replace") as handle:
        lines = handle.readlines()
    for line in lines:
        m = re.match(r"\[(\d+)\] (.+)", line)
        if m:
            if cur:
                turns.append(cur)
            cur = [int(m.group(1)), 0, collections.Counter()] if m.group(2).strip() == ZONE else None
            continue
        g = re.search(r"Marginal MPA: ([\d,.\-]+) \[raw\]", line)
        if g:
            marginal.append(float(g.group(1).replace(",", "")))
        if cur is None:
            continue
        g = re.match(r"You gain ([\d,]+) Meat", line)
        if g:
            cur[1] += int(g.group(1).replace(",", ""))
        a = re.match(r"You acquire (?:an item: )?(.+?)(?: \((\d+)\))?\s*$", line)
        if a and not a.group(1).startswith("an effect"):
            cur[2][a.group(1).strip()] += int(a.group(2) or 1)
    if cur:
        turns.append(cur)
    return turns, marginal


def main(paths):
    all_turns = 0
    all_meat = 0
    items = collections.Counter()
    print("log, turns, Meat, Meat per turn, last 100 turns, garbo marginal raw")
    for path in paths:
        turns, marginal = measure(path)
        numbers = sorted(set(t[0] for t in turns))  # free fights share a turn number
        meat = sum(t[1] for t in turns)
        tail = set(numbers[-100:])
        tail_meat = sum(t[1] for t in turns if t[0] in tail)
        for t in turns:
            items.update(t[2])
        all_turns += len(numbers)
        all_meat += meat
        print("%s, %d, %d, %d, %d, %s" % (
            path.replace("\\", "/").split("/")[-1], len(numbers), meat,
            round(meat / max(1, len(numbers))), round(tail_meat / max(1, len(tail))),
            " ".join("%.0f" % v for v in marginal) or "-"))
    if all_turns:
        print("total: %d turns, %d Meat, %d Meat per turn" % (all_turns, all_meat, round(all_meat / all_turns)))
        print("items per turn, most common:")
        for name, count in items.most_common(12):
            print("  %-34s %6d  %.2f" % (name, count, count / all_turns))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
