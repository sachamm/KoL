// The foods and drinks of the Hell's Bell Choir's demons (#646, workshed plan
// 3.4, Later visits): three foods and three drinks a day from any source.
// Shared by the Choir block (smmDailyChoir.ash) and the IoTM route, so both
// count into the same caps and both can record what a locket repeat dropped.
//
// KoLmafia marks these drops conditional and gives no sign of whether they come
// without the Choir, so the route values them only through rows of its
// conditional-drop file (docs/iotm-route.md). A row is written here, and only
// after a locket repeat has really dropped the item. It lasts 30 days, and a
// repeat that should have dropped the item for certain and did not takes it out.
//
// The rows hold only while none of the kind has dropped that day: with one or
// two of the three gone, their full rates would count goods the cap withholds.
// A repeat with the Choir installed, silent or not, counts toward the caps but
// shows nothing about a day without it, so it changes no row.

import <smmConditionalDrops.ash>

string kSmmChoirFoodDropsProp = "_smm.choir.foodDrops";
string kSmmChoirDrinkDropsProp = "_smm.choir.drinkDrops";
string kSmmChoirFoodCappedProp = "_smm.choir.foodCapped";   // "true" at the day's third drop
string kSmmChoirDrinkCappedProp = "_smm.choir.drinkCapped";
string kSmmChoirDropsProp = "smm.IR.conditionalDropsFile";
string kSmmChoirDropsFile = "smm-conditional-drops.txt";    // used while the setting is empty
int kSmmChoirDropCap = 3;

boolean [item] kSmmChoirFoods = $items[steak Tartarus, Sheolive bread, Discuit];
boolean [item] kSmmChoirDrinks = $items[Hades Bee's Knees, Manhabbadon, Vesperebus];

int smmChoirCountOf(int [item] gained, boolean [item] list) {
	int n = 0;
	foreach it, amount in gained if (list contains it) n += amount;
	return n;
}

// The settings a fight's foods and drinks change, from the day's counts before it.
string [string] smmChoirCapChanges(int foodsBefore, int drinksBefore, int [item] gained) {
	string [string] out;
	int foods = smmChoirCountOf(gained, kSmmChoirFoods);
	int drinks = smmChoirCountOf(gained, kSmmChoirDrinks);
	if (foods > 0) {
		out[kSmmChoirFoodDropsProp] = (foodsBefore + foods).to_string();
		if (foodsBefore + foods >= kSmmChoirDropCap) out[kSmmChoirFoodCappedProp] = "true";
	}
	if (drinks > 0) {
		out[kSmmChoirDrinkDropsProp] = (drinksBefore + drinks).to_string();
		if (drinksBefore + drinks >= kSmmChoirDropCap) out[kSmmChoirDrinkCappedProp] = "true";
	}
	return out;
}

// The demon's capped goods; empty for any other monster.
boolean [item] smmChoirCappedGoods(monster demon) {
	if (demon == $monster[abdominous demon]) return kSmmChoirFoods;
	if (demon == $monster[boozehound demon]) return kSmmChoirDrinks;
	boolean [item] none;
	return none;
}

// The rows after a locket repeat of demon, with `before` drops of the kind
// already counted that day and itemDrop worn. A missing item takes its row out,
// unless the cap was reached or its chance was under 100%, which explain it.
SmmCDModel [string] smmChoirModelRows(SmmCDModel [string] rows, monster demon, int before, int [item] gained, int itemDrop, int now, string day, string context) {
	SmmCDModel [string] out;
	foreach id, row in rows out[id] = row;
	boolean [item] goods = smmChoirCappedGoods(demon);
	boolean capped = before + smmChoirCountOf(gained, goods) >= kSmmChoirDropCap;
	foreach it in goods {
		string id = "choir." + demon.id + "." + it.to_int();
		SmmCDModel row;
		foreach i, drop in item_drops_array(demon) if (drop.drop == it) row.rate = drop.rate;
		if (gained[it] < 1) {
			if (!capped && row.rate * (1 + itemDrop / 100.0) >= 100) remove out[id];
			continue;
		}
		row.foe = demon; row.product = it; row.source = "locket"; row.item_bonus = true;
		row.conditions = (demon == $monster[abdominous demon] ? kSmmChoirFoodDropsProp : kSmmChoirDrinkDropsProp) + "=";
		row.measured = now; row.evidence = "dropped in the locket repeat of " + day; row.context = context; row.complete = true;
		out[id] = row;
	}
	return out;
}

// After a won locket fight in which the demon kept its own drops: counts the
// day's foods and drinks and records what the repeat showed.
void smmChoirRecordRepeat(monster demon, int [item] gained, int itemDrop, string day) {
	if (count(smmChoirCappedGoods(demon)) == 0) return;
	int foods = get_property(kSmmChoirFoodDropsProp).to_int();
	int drinks = get_property(kSmmChoirDrinkDropsProp).to_int();
	foreach name, value in smmChoirCapChanges(foods, drinks, gained) set_property(name, value);
	if (get_workshed() == $item[Hell's Bell Choir]) {
		print("The " + demon + "'s drops were counted, but with the Choir installed they do not show what drops without it.", "blue");
		return;
	}
	string file = get_property(kSmmChoirDropsProp);
	if (file == "") file = kSmmChoirDropsFile;
	SmmCDModel [string] rows;
	if (!file_to_map(file, rows) && length(file_to_buffer(file).to_string()) > 0) {
		print("The " + demon + "'s drops were not recorded: data/" + file + " could not be read.", "red");
		return;
	}
	int had = count(rows);
	rows = smmChoirModelRows(rows, demon, demon == $monster[abdominous demon] ? foods : drinks, gained, itemDrop, now_to_int() / 1000, day, smmCDContext());
	if (smmChoirCountOf(gained, smmChoirCappedGoods(demon)) == 0 && count(rows) == had) {
		print("The " + demon + " dropped none of its foods or drinks at +" + itemDrop + "% item drop; no row changed in data/" + file + ".", "blue");
		return;
	}
	if (!map_to_file(rows, file)) { print("The " + demon + "'s drops could not be written to data/" + file + ".", "red"); return; }
	print("Recorded the " + demon + "'s locket drops in data/" + file + "." + (get_property(kSmmChoirDropsProp) == "" ? " The route reads them once you run: set " + kSmmChoirDropsProp + " = " + file : ""), "blue");
}
