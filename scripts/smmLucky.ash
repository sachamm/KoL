import <smmIotmRouteCore.ash>

location smmLuckyDestination(location requested) {
 if (my_id()<1 || inRonin() || have_effect($effect[Lucky!])<1) return $location[none];
 boolean [location] reachable;
 reachable[$location[The Oasis]]=can_adventure($location[The Oasis]);
 // Explicit hydration work retains its setup; no speculative future Oasis
 // turns are booked when another location requested this adventure.
 if (requested==$location[The Oasis] && have_effect($effect[Ultrahydrated])<1 && reachable[requested]) return requested;
 float [location] values;
 foreach zone, prize in smmLuckyPrizes() {
  reachable[zone]=can_adventure(zone);
  if (reachable[zone]) values[zone]=smmIRRewardValue(prize,smmLuckyQuantity(zone));
 }
 return smmLuckyPick(values,reachable,requested,have_effect($effect[Ultrahydrated])>0);
}
