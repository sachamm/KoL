# Round 17: IoTM completionism

**Score: 10 / 10.** I would approve the plan as it is. Every permanent item I could find for the owned worksheds has a route, a cost and a point where Sacha decides. Both parts of my round 16 nit were fixed correctly. I found nothing new that needs a change.

## Checked

I read the whole plan, the parts of the source paper and snapshot that concern the Choir, tattoos, familiars and locket, and the dispositions. I checked them against the saved KoLmafia data and code, the saved Choir article, the faxbot lists, the 12-23 locket file, current preferences, stored Museum ranks, and the tattoo, fax, route and spending scripts. I read the round 16 IoTM paper after a first pass through the plan.

**Round 16's fixes**

- **Bells (follow-up 7):** I computed the MD5 order for Barf Mountain (zone 442) from KoLmafia's formula. The order is family, garbage, angry. So left bells 0001 replace the garbage tourist and 0010 the angry tourist, as the plan says.
- **Length of the block:** 30 to 35 fights is enough. Seven demons at a one-in-three share succeed about 92% to 97% of the time, and the most common tourist has a larger share.
- **Choice 1643** is now in the walk-away list (4.1) and in follow-up 7.

**Confirmed again**

- **Demons:** all seven are missing from the locket (205 missing on 12-23). Only the vibrating demon is `NOWISH`. OnlyFax lists it, and none of the three saved bot lists has the other six.
- **Fax order:** 122 missing monsters with a lower number are on a saved bot list by name. `completion.fax` also skips monsters that a reachable zone has, so "about 117" is reasonable. The demon will not come up by itself for months, so fetching it by hand is right.
- **Drops:** three equipment pieces at 10%, seven at 5%, foods and drinks at 30% and conditional. +234% makes the 30% drops certain. +900% makes three pieces certain and the other seven one in two.
- **Tattoos:** both outfits have the pieces that the plan names. `questM02Artist` is still `unstarted`, and the script claims outfit tattoos only when it is `finished`.
- **Pet rock:** hatchlings have a default keep of 0, so `smm.IR.keepItem.11703` = 1 is needed, as section 6.1 says.
- **Sunglasses table:** all eight rates in section 6.4 match my own calculation.

**A possible conflict that turned out to be safe**

The first wish may go ahead before the #579 list exists, although its ten equipment pieces are on that list. This is safe:

- The spending step considers only items with a stored rank, and none of the ten has one.
- The route's deposits need a stored rank or a hold, and a wish made by hand creates neither.
- Placing a piece would get its rank looked up at the daily close. Section 6.2 already makes placing wait for the list.

## Findings

None.

## The Choir decision

Handled correctly. The four options, the cost, the precedent, the date and the default are stated. The wishes and the fax are labelled untested, and there is a fallback if they are refused. Recommendation (c) is right: if they work, only a prepared Choir still needs the box.

## Not verified

- Whether the six demons can be wished for, whether they then drop anything without the Choir, and whether OnlyFax delivers the vibrating one. The plan treats all three as open.
- The exact number of fax candidates, because the reachable zones depend on live state.
- The Artist quest's real cost, the sunglasses drop rate (the article says only "very rarely"), and whether a garment lets you choose the piece.
- Current prices, and holdings after 12-05.
- Sections outside my subject (Asdon, train, cabinet and Display Case sums). I read them for conflicts with completionism but did not recompute them.
