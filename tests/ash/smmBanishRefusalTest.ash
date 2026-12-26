// The banish commands of resources.ash stop on a target no banish can hold
// (#607), and still take an ordinary one. Every refusal scenario ends in the
// abort it expects; the shell checks the text and the holds printed after it.
import <resources.ash>

string kNeeds = "smm-banish-refusal-needs.txt";
string kPrices = "smm-banish-refusal-prices.txt";
string kSkills = "smm-banish-refusal-skills.txt";
string kRewards = "smm-banish-refusal-rewards.txt";
string kEvents = "smm-banish-refusal-events.txt";

void main(string scenario) {
 monster tourist = $monster[angry tourist]; monster rift = $monster[shadow slab]; monster plain = $monster[fluffy bunny];
 // The owner's own hold is what an emptied plan would have released.
 smmRPLedgerTestMode = true;
 smmRPLedgerTestText = "doctor.xray,banish.refusal,2;doctor.xray,another.task,1";
 boolean ordinary = scenario == "ordinary" || scenario == "timeline-ordinary";
 try {
  if (scenario == "timeline" || scenario == "timeline-ordinary") {
   skill [string] skills; skills["snokebomb"] = $skill[Snokebomb];
   SmmBTReward [monster] rewards;
   foreach foe in $monsters[angry tourist, shadow slab, fluffy bunny] rewards[foe] = new SmmBTReward(1, 10, true);
   SmmBTTimedRequest [string] events;
   events["plain"] = new SmmBTTimedRequest(0, "snokebomb", plain, 0, 0, true, "");
   if (!ordinary) {
    events["tourist"] = new SmmBTTimedRequest(0, "snokebomb", tourist, 0, 0, true, "");
    events["rift"] = new SmmBTTimedRequest(1, "snokebomb", rift, 0, 0, true, "");
   }
   if (!map_to_file(skills, kSkills) || !map_to_file(rewards, kRewards) || !map_to_file(events, kEvents)) abort("Cannot write the timeline fixture.");
   smmBTTimeline(kSkills, kRewards, "-", kEvents, 5, "banish.refusal");
  } else {
   SmmRPBanishNeed [string] needs; SmmRPBanishPrice [skill] prices;
   prices[$skill[Snokebomb]] = new SmmRPBanishPrice(10, 0, true);
   // "mixed" holds one refused target beside an ordinary one.
   if (scenario != "mixed" && !ordinary) needs["tourist"] = new SmmRPBanishNeed(tourist, 20, 100, true);
   if (!ordinary) needs["rift"] = new SmmRPBanishNeed(rift, 20, 100, true);
   if (scenario == "mixed" || ordinary) needs["plain"] = new SmmRPBanishNeed(plain, 20, 100, true);
   if (!map_to_file(needs, kNeeds) || !map_to_file(prices, kPrices)) abort("Cannot write the plan fixture.");
   smmBanishPlan(kNeeds, kPrices, "banish.refusal", scenario != "plan");
  }
  print("BANISH_COMMAND_RETURNED");
 } finally {
  print("BANISH_HOLDS [" + smmRPLedgerTestText + "]");
 }
}
