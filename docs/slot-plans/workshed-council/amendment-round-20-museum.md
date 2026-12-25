# Amendment round 20: Museum and Display Case

**Score: 9.4 / 10.** I would approve after one real correction. The Choir goods, the case and the box are kept safe from the scripts, and the collection figures still hold. But 6.4 states the Museum cost of opening the box as about 29 to 33 milestones, and the logs show that Meat is not what limits milestones.

## What I checked

- Round 19's dispositions are applied, including `keepItem` 99 in 3.4, 6.2 and 6.3 step 2.
- KoLmafia data: the IDs in 6.2 are right, the six accessories only change the avatar, and Hellish Leathers is the mask, harness, chaps and face-knife. The box and the case autosell for 0, so they cannot be autosold by mistake.
- Code: `dc refresh` (bare, it renews only stored and cased items, so never the box), `top10Item` and `dc iotmtop10` (they place owned copies, never buy), `smmMuseumKeep` and `smmMuseumPause` (the pause stops buying, not deposits, so `keepItem` 99 and 1 are needed), and the register (reads only; the seed's kind wins).
- Pricegun (snapshot 12-24 23:56) and the local session logs, read only: the spending step's close lines, 12-10 to 12-24.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,890 / 168,017 |
| Box sales 12-22 to 12-24 | 13, 56M to 59M | 13, 56.0M to 59.0M |
| Equipment sales a day, 12-22 to 12-24 | 5 to 7 | 3 to 11 a day; 5 to 7 averaged per piece |
| Case average / latest | 38.6M / 40M | 36.9M / 33M (12-25). No decision changes |
| Dearest milestone bought | 1.79M (12-23) | 1.38M (12-21), 1.79M (12-23), 0.38M (12-24) |
| Allowance left at the day's close | not stated | 2M to 35M on 14 of 15 days (12-10 to 12-24); 0 only on 12-17 |
| Meat at the day's open | not stated | about 261M (12-10) to about 601M (12-24) |

## Findings

1. **Major, section 6.4 ("What it costs"): the box's sale value is turned into milestones as if Meat were the limit.** 6.4 says 52.6 million buys "about 29 to 33 milestones at the marginal price of 1.79 million on 12-23", and "about 15 would come by themselves on the day of the sale". The logs say otherwise. The step ended 14 of the 15 days from 12-10 to 12-24 with 2 to 35 million of its allowance unspent. On 12-24 it spent 1.31 million, still had 17.7 million allowed, and skipped gaps only because too few copies were listed ("skipping partial portfolio gap"). In those 15 days Tquilla's Meat rose from about 261 million to about 601 million. So the step is limited by whole gaps it can buy at the price ceiling, not by Meat, and a sale would add no automatic milestones. Also, 1.79 million was one day's dearest gap. On 12-24 the dearest was 376,580 (`placePrice` 753,160), and at that price the same sum would be about 140 milestones. Neither figure is a marginal price. Purchases by hand that Sacha approves could already be paid from the Meat held, within the daily allowance left unspent. So under the plan's own rules, selling would gain the Museum little soon. This does not change the recommendation; it makes (a) stronger. But it is the figure Sacha is told to weigh, and "the largest single trade-off between the two goals" overstates it. The 700,000 line of 6.2 is policy and stays.
   *Fix:* replace the sentences from "about 29 to 33 milestones" to "Sacha approves." with: "In Museum terms the sale would add little soon. The spending step ended 14 of the 15 days from 12-10 to 12-24 with 2 to 35 million of its allowance unspent, and Tquilla's Meat rose from about 261 million to about 601 million, so the step is limited by whole gaps for sale at the price ceiling, not by Meat. A sale would add no milestones by itself. Purchases by hand could turn it into milestones (about 29 at the 1.79 million of 12-23, about 140 at the 0.38 million of 12-24), but only if that many gaps are for sale, and the Meat already held can pay for those today." Change "This is the largest single trade-off" to "This is the largest sale value in the plan, though its Museum value is small while Meat is not the limit". In section 1 item 7, keep "about 58.5 million of sale value".

## Not verified

- How many whole gaps are for sale at the price ceiling, so how many milestones purchases by hand could really buy. That needs the step's full candidate list.
- Whether ordinary days after the labyrinth will net as much. Crimbo sales may inflate 12-10 to 12-24, but Meat would still be far above what the step can spend.
- How the wiki shows ties, and whether the Manhabbadon and Sheolive bread are still held (no state capture after 12-05).
