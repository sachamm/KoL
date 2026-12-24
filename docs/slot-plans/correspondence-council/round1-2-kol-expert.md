# Round 1, reviewer 2: KoL game expert

**Score: 8.7 / 10.** The main decision (New-You by default, place the kits, buy nothing) is sound.

## Must fix

1. **Ascending advice ignores Hardcore and Standard (-0.3).** Section 5 says the first New-You message restores Self-Esteem and that banked kits "can be pulled". Hardcore has no pulls. KoLmafia dates New-You's items to 2017, so Standard excludes them. It dates the kit to 2024, so it leaves Standard at the turn of 2027. *Fix:* limit both statements to unrestricted runs, and kit pulls to Softcore.

2. **The quest policy allows for no deadline (-0.3).** The cached message template says to focus on the quest "today", and KoLmafia keeps its skill, monster and count in `_newYouQuest*` preferences, which reset daily. That suggests, but does not prove, a one-day quest. Policy 2 could spend paid turns on a quest that then vanishes. *Fix:* until persistence is observed, spend paid turns only if the quest can be finished that day.

3. **VIP facts are stated more firmly than this review can support (-0.2).** The cached New-You form, Affirmation Cookie, Self-Esteem and Correspondence pages are 403 errors. I could not verify the 1/7/14/21/30 thresholds, their rewards, "5 to 40 times", or "an unfinished quest is lost on ascension". The 14-point tattoo also supports the ownership inference and "at most 16 quests". *Fix:* label these "wiki, to be confirmed by the first message", which states the current total and next threshold.

4. **Delivery timing is generalised from Candles (-0.2).** Section 6 says every delivery arrives at first login, from whoever is selected then. Only the Candles page says login. The GameInform and Xi pages say rollover. *Fix:* say the timing varies or is unknown for New-You. "Switch before rollover" is safe either way.

5. **The best owned item-drop weapon is wrong (-0.2).** The plan says +10%. The capture holds a one-handed void shard at +13%, and it was wielded on 2026-12-21. The candle gain is therefore +12%, worth 108 a turn, and break-even is about 109 turns, not 88. *Fix:* correct section 5.

6. **Missed Pen Pal days are documented (-0.1).** Section 6 says only Candles are documented to pile up in normal play. The cached Pen Pal Messages page says "banked up to 5 days when you don't log in". *Fix:* add it.

## Optional polish

- State that a one-day Candles switch needs a second switch back before the next rollover.
- Name the installed c2t_apron script, which eats kits, in section 7.

## Checked and correct

- Candles contents and login backlog.
- Kit size, 12 adventures and the six possible effects.
- Pen Pal's 22 aftercore items; Xi's first two transmissions and seven recipes; the Video Game and Xiblaxian monsters are not copyable.
- `eudora` syntax and aliases. Reading the setting back works.
- Affirmation and cookie ranks (#7 to #10); about 950 kits would be #5.
- Garbo's two affirmation uses.
