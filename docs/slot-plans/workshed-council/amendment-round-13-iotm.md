# Amendment round 13: IoTM completionism

**Score: 9.9 / 10.** I approve, with two nits. The owned list and its exclusions are right. So are the completion rows for the Choir (opened, seven demons in the locket or on the refusal list, the Cenobite Tattoo) and recommendation (a). All twelve round 12 dispositions are in the plan.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has the same 16 entries. Six are numbered above the Time-Spinner (9104). The DNA lab (7382) and Mayo Clinic (8260) are older. No Item of the Year is a workshed. My brief says October 2016 for the Time-Spinner. The plan and the audit's range table both say September 2016 (the Dear Past Self Package). No workshed falls between the two months.
- **Other permanent progress.** I scanned `items.txt` around each workshed: TakerSpace 11687 to 11720, cabinet 10815 to 10835, cube, Asdon and train set. The only familiars and tattoos are the ones 6.1 already lists (parrot, pet rock, jolly roger kit, Finery). The Trainbot outfit is from Crimbo 2022, not the train set. The cabinet's ice gear is a quest item. `HellsBellChoirManager` and `defaults.txt` hold no lasting Choir setting except the bells. `smmTattooOutfits()` reads the client's `outfits.txt`, so Hellish Leathers (192, `cenotat.gif`) shows up by itself once the pieces are held and the Artist quest is done.
- **Locket, read-only.** The 12-24 `completion.read` file has 1,281 monsters in the locket and 203 copyable ones missing. The missing list includes all seven Choir demons (2547 to 2553). The 1-horned and 2-horned demons on the same list are Crimbo monsters, not Choir demons.
- **State, read-only.** Prefs: bells `0000000`, both demon counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`. The last ascension (11-21) reset that quest from finished. The logs from 12-17 to 12-24 show only the train set install and no use of the box. The Manhabbadon (12-06) and Sheolive bread (12-10) were each looked up for the diet but never consumed.
- **Museum.** museum.loathers.net shows no one with an opened Choir in their case, so 6.2's "visible sole #1" holds.
- **Prices (pricegun, read now).**

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs / older ones left out | 6 / 2 | 6 / 2 |
| Missing demons / wishable / `NOCOPY` | 7 / 6 / 0 | 7 / 6 / 0 |
| Box average; latest | 58.5M; 56–59M | 58.50M; 57.0–59.0M |
| Cenobite set, latest / averages | 5,900–7,600 / 11,100 | 5,895–7,563 / 11,038 |
| Pet rock, recent sales / average | 30,650 / 19,400 | 30,650–30,655 / 17,994 |

- **Round 12 dispositions.** These are in place: +75,000 to +144,000; +330%; the extra fights in 6.4; "about 225,000"; both HP figures; "62 after four"; "goods of about 6,500"; follow-up 1's wording and "up to two"; the Feel Envy route fix; `dc refresh <item name>`; "13 or 14 copies".

## Findings

1. **Nit: follow-up 6, the Choir row of `completion.read`.** The plan says the row "never uses the generic 'use it by hand' text". It then gives wording while #615 is open and for (b), (c) and (d), but none for (a). Today the generic text is "use it by hand; the run never opens a package" (`smmCompletion.ash` line 1542). So between the answer (a) and the opening, the row has no defined text.
   *Fix:* after "(d) to be sold after 2027-01-31", add: "Under (a), until it is opened, it says 'answer (a): open by hand on an evening before a morning at the keyboard, then the block (section 6.4)'."

2. **Nit: section 6.1, golden pet rock.** "The average (19,400)" is stale. Pricegun now gives 17,994, after another 100-Meat sale on 12-24. The cap still refuses a purchase at about 30,650, so the advice stands.
   *Fix:* "the average (about 18,000 on 12-25) is held down by 100-Meat sales on 12-15 and 12-24".

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both as untested, and the free vibrating fight tests them first.
- Whether an outfit tattoo needs the Artist quest finished in this ascension or only once. The wiki refuses automated fetches.
- Whether the Choir has a trophy. A live `completion.read` would show one.
- Whether the box and the two Choir foods are still held today. #641 checks this.
