script "dc";
notify TQuilla;
since r26333;

import <smmUtils.ash>
import <smmRunReserve.ash>
import <smmSpend.ash>
import <smmIotmItems.ash>
string __dc_version = "1.0";

/**
gCLI display case utilities centered around maintaining top 10 collections while saving items in your inventory.

"dc help" in the gCLI for help.

Reads top 10 collections from Museum and caches that info for the day.


@author Sacha Mallais (TQuilla #2771003)
*/

int gkDCOvershootAmount = get_property("smm.dcOvershootAmount") == "" ? 11 : get_property("smm.dcOvershootAmount").to_int(); // amount to overshoot the next highest top 10 item




boolean dcTransferTestMode;
int [int,string] dcTestRankings;
int [item] dcTestShelf;
int [int,string] dcRankings(item it) { return dcTransferTestMode ? dcTestRankings : lookupCollection(it,false); }
int [item] dcShelfStock(string name) { return dcTransferTestMode ? dcTestShelf : shelfItems(name); }
string dcCasePage() { return dcTransferTestMode ? "" : rawDisplayCase(); }
void dcPrintTransferReceipt(int [item] receipt,boolean dryRun) {
 if (dryRun) print("Dry-run projected changes; no items moved.","blue");
 if (dcTransferTestMode) { foreach it, quantity in receipt print(quantity+" "+it); }
 else printReceipt(receipt);
}
int dcAcquireCost(item it) { return dcTransferTestMode ? 100 : acquireCost(it,false); }
record DCOwnedStock { int inventory; int closet; int storage; int displayed; boolean storageAllowed; boolean hasDisplay; };
DCOwnedStock dcTestStock;
int dcTestReserved;
string dcTestTransferAction;
DCOwnedStock dcReadStock(item it) {
 if (dcTransferTestMode) return dcTestStock;
 return new DCOwnedStock(item_amount(it),closet_amount(it),storage_amount(it),display_amount(it),can_interact(),have_display());
}
int dcLooseOwned(DCOwnedStock stock) { return max(0,stock.inventory)+max(0,stock.closet)+(stock.storageAllowed ? max(0,stock.storage) : 0); }
// A run reserve (data/smm-run-reserve.txt) is never displayed (Sacha, 2026-12-14),
// and smm.IR.keepItem.<id> replaces the default operating keep (#428): the same
// rule as the route's Museum step (smmMuseumKeep).
int dcSaveAmount(item it) { return dcTransferTestMode ? dcTestReserved : smmMuseumKeep(it); }
boolean dcMoveOwned(string operation,int quantity,item it) {
 if (quantity<1 || it==$item[none]) return false;
 if (dcTransferTestMode) {
  if (dcTestTransferAction=="") abort("Display Case transfer fixture needs an action callback");
  string action=dcTestTransferAction;
  return call boolean action(operation,quantity,it);
 }
 switch(operation) {
 case "storage": return take_storage(quantity,it);
 case "closet": return take_closet(quantity,it);
 case "deposit": return put_display(quantity,it);
 case "withdraw": return take_display(quantity,it);
 }
 return false;
}
int dcTransferDelta(item it,int delta,boolean dryRun) {
 if (it==$item[none] || delta==0) return 0;
 DCOwnedStock stock=dcReadStock(it);
 if (!stock.hasDisplay) return 0;
 int before=stock.displayed;
 delta=delta>0 ? min(delta,dcLooseOwned(stock)) : -min(-delta,max(0,before));
 if (dryRun || delta==0) return delta;
 if (delta<0) {
  boolean ok=dcMoveOwned("withdraw",-delta,it);
  return -min(-delta,max(0,before-dcReadStock(it).displayed));
 }
 int missing=max(0,delta-stock.inventory);
 if (missing>0 && stock.storageAllowed && stock.storage>0) {
  boolean ok=dcMoveOwned("storage",min(missing,stock.storage),it);
 }
 stock=dcReadStock(it); missing=max(0,delta-stock.inventory);
 if (missing>0 && stock.closet>0) {
  boolean ok=dcMoveOwned("closet",min(missing,stock.closet),it);
 }
 int available=min(delta,max(0,dcReadStock(it).inventory));
 if (available>0) { boolean ok=dcMoveOwned("deposit",available,it); }
 return min(delta,max(0,dcReadStock(it).displayed-before));
}

void printHelp() {
	print_html("<h3>dc [<i>options</i>] [<i>command</i>] <i>item</i></h3>");
	print_html("<br/><small>Replace <i>italicized words</i> with the appropriate argument. Arguments in [square brackets] are optional.</small>");
	print_html("Display case utilities centered around maintaining top 10 collections. With just an item, print a short summary of the disposition of the given item, including top 10 information. Ex: dc bone abacus");

	print_html("<h4>Options:</h4>");
	print_html("<br/><strong style=\"color:blue;\">--dry-run</strong>: Print out what the command WOULD do, but does NOT do it. Ex: dc --dry-run top10 bottle of rum; all transfer commands honor this option");
	print_html("Options always come before the command.");

	print_html("<h4>Item commands:</h4>");
	print_html("<br/><strong style=\"color:blue;\">list <i>item</i></strong>: Print more detailed information on the item, especially the top 10 information. Ex: dc list finger cymbals");
	print_html("<strong style=\"color:blue;\">addall <i>item</i></strong>: Add all items you own without regard for the other top 10 entries. Follows the item saving rules (see below). Ex: dc addall bar skin");
	print_html("<strong style=\"color:blue;\">top10 <i>item</i></strong>: Add items to make the top 10 -- will save items according to the item saving rules (see below), and will only put smm.dcOvershootAmount (default: 11) more than the next lowest rank if it can't make it to the next higher rank. Copies already in the case are kept; with smm.dcAllowRemoval=true (or smm.IR.museum=false) it also removes copies beyond that amount, and everything if it can't achieve rank #10.");
	print_html("• For example, if #1 is 200 and #2 is at 100 and you have 123 of that item, 'dc top10 myitem' will add enough to bring you to 111. If you instead had 500 of the same item, it would put in enough to bring you to 211 of that item in your display case.");
	print_html("<strong style=\"color:blue;\">rankup <i>[max-price-per-item]</i> <i>item</i></strong>: buy as many of item as needed to reach the next rank, and put them into the display case. Use --dry-run to get the cost of ranking up. The default max-price-per-item is the current mall cost of the item * 1.05.");
	print_html("<strong style=\"color:blue;\">iotm [<i>IotM</i>]</strong>: with no IotM lists IotMs in the database; with an IotM, print top 10 info for each item introduced by the IotM");
	print_html("<strong style=\"color:blue;\">snipemin <i>[max-number-to-buy]</i> <i>item</i></strong>: Buy any minimum-priced items on the mall (unimplemented)");
	print_html("<strong style=\"color:blue;\">snipe <i>max-price</i> <i>[max-number-to-buy]</i> <i>item</i></strong>: Buy any minimum-priced items on the mall (unimplemented)");

	print_html("<h4>Shelf commands:</h4>");
	print_html("<br/><strong style=\"color:blue;\">shelves</strong>: list shelves");
	print_html("<strong style=\"color:blue;\">shelf <i>name</i></strong>: list contents and amounts of the named shelf");
	print_html("<strong style=\"color:blue;\">addallshelf <i>name</i></strong>: run addall on each item of the named shelf");
	print_html("<strong style=\"color:blue;\">top10shelf <i>name</i></strong>: run top10 on each item of the named shelf");
	print_html("<strong style=\"color:blue;\">snipeminshelf <i>[max-number-to-buy]</i> <i>name</i></strong>: run snipemin on each item of the named shelf (unimplemented)");
	print_html("<br/>Shelf operations that make changes will print a receipt of operations done. They follow the item save rules (below).");

	print_html("<h4>Museum rankings:</h4>");
	print_html("<br/>Rankings are stored in data/smm-museum-ranks-<i>id</i>.txt and reused across days. An item never seen before is looked up when first needed; after that only 'refresh' renews it.");
	print_html("<strong style=\"color:blue;\">refresh [<i>n</i>]</strong>: renew the <i>n</i> stalest rankings (default: everything due). Covers the Display Case and every stored item; never-checked first, then oldest. Then lists owned items with no stored ranking, without looking them up.");
	print_html("<strong style=\"color:blue;\">refresh <i>item</i></strong>: renew one item now.");
	print_html("<strong style=\"color:blue;\">cache</strong>: how many rankings are stored, how old they are, and how many lookups were made today.");

    print_html("<br/><strong>target item</strong>: report the first-place target, reserves, and additional items needed; never moves or buys items.");
    print_html("<strong>top1 item</strong>: add owned items toward first place plus smm.dcOvershootAmount (default 11), respecting reserves; supports --dry-run and never buys or pulls shop stock.");
	print_html("<h4>Item saving rules:</h4>");
	print_html("<br/>If the item is not one or more of: equipment, gift, familiar hatchling, or skillbook then at least <i>smm.dcSaveAmount</i> (default 1) of the items will be saved from going into the display case.");
	print_html("Familiar hatchlings, skillbooks save 0 items in the inventory, gifts and equipment save 3 items in the inventory.");
	print_html("All commands (including 'addall') follow these rules.");

	print_html("<br/>All commands will raid Hagnk's and/or your closet (but not  your shop or clan) if required to achieve a top 10 spot or 'all' of an item.");

	print_html("<h4>Configuration:</h4>");
	print_html("<br/>dc recognizes these properties:");
	print_html("<strong style=\"color:blue;\">smm.dcOvershootAmount</strong>: the amount to overshoot. Use a very large number to put everything in the display case (still follows item saving rules, but see smm.dcSaveAmount)");
	print_html("<strong style=\"color:blue;\">smm.dcSaveAmount</strong>: the number of items to save from going into the display case. See above for details on the items saving rules");
	print_html("To see a property, use: get <i>property-name</i>");
	print_html("To set a property, use: set <i>property-name</i>=<i>property-value</i>");

	print_html("<h4>Example Usage</h4>");
	print_html("<br/>dc spider web");
	print_html("Summary of top 10 info for spider web.");
	print_html("<br/>dc --dry-run rankup spider web");
	print_html("Print the cost of ranking up to the next top 10 rank in spider web.");

	print_html("<br/>NB. If you don't care about top 10, use the built-in 'display' command: 'display put|take [x] <i>item</i>'");
	print_html("<br/><small>Version " + __dc_version + ". Copyright 2018-2022. Licensed under <a href=\"https://creativecommons.org/licenses/by-sa/4.0/\">CC BY-SA</a> version 4.0 or any later version. If this help looks poorly formatted, try 'clear; dc help' on the gCLI.</small>");
}



// prints a summary of the item and top 10 info -- used at the end of every operation
void dcPrintItemDetails(item anItem, int [int, string] top10List) {
	int equippedAmount = equipped_amount(anItem);
	int familiarEquippedAmount = familiar_equipped_amount(anItem); // familiars holding the equipment but NOT our current familiar, which will be caught by equippedAmount
	int itemAmount = item_amount(anItem);
	int storageAmount = storage_amount(anItem);
	int closetAmount = closet_amount(anItem);
	int displayAmount = dcReadStock(anItem).displayed;
	int shopAmount = shop_amount(anItem);
	int total = equippedAmount + familiarEquippedAmount + itemAmount + storageAmount + closetAmount + displayAmount + shopAmount;

	string top10RangeString;
	IntRange top_10_range;
	if (countTop10(top10List) > 0) { // count() would work, but use countTop10() for consistency
		string myRankString;
		string myNewRankString;
		IntRange top_10_range = collectionRange(top10List);
		foreach rank, name, num in top10List {
			if (isMe(name) && myRankString == "")
				myRankString = " (my rank now: " + rank;
			if (displayAmount >= num && myNewRankString == "")
				myNewRankString = ", will be: " + rank + ")";
		}

		if (myNewRankString == "")
			myNewRankString = ", will be: unranked)";
		if (myRankString == "")
			myRankString = " (my rank: unranked" + myNewRankString;
		else
			myRankString += myNewRankString;
		top10RangeString = "Top 10 range: " + top_10_range.bottom + "-" + top_10_range.top + myRankString;
	}

	print(equippedAmount + " equipped (+" + familiarEquippedAmount + " by familiars that are NOT your current familiar) and " + itemAmount
		+ " in inv (+" + storageAmount + " stored +" + closetAmount + " in closet +" + shopAmount + " in the shop) and "
		+ displayAmount + " in case, total available: " + total + ".");
	print(top10RangeString);
}

void dcPrintItemDetails(item anItem) {
	int [int, string] emptyList;
	dcPrintItemDetails(anItem, emptyList);
}



// returns the number of items to add to the display case that would increase our position one spot, WITHOUT overshooting.
// Shared first-place policy for dc and crafting. Museum groups tied collectors
// in one row, so use player IDs when finding the highest other collection.
int dcHighestOther(string page, int ourId) {
    if (!contains_text(to_lower_case(page), "</table>")) return -1;
    matcher rows = create_matcher("(?is)<tr\\b[^>]*>(.*?)</tr>", page);
    boolean sawLeader;
    while (find(rows)) {
        string row = group(rows, 1);
        matcher players = create_matcher("href\\s*=\\s*['\"]/player/([0-9]+)['\"]", row);
        if (!find(players)) continue;
        boolean hasOther = to_int(group(players, 1)) != ourId;
        while (find(players)) if (to_int(group(players, 1)) != ourId) hasOther = true;
        row = replace_all(create_matcher("(?is)<style\\b[^>]*>.*?</style>", row), "");
        matcher cells = create_matcher("(?is)<td\\b[^>]*>(.*?)</td>", row);
        string [int] values;
        int idx;
        while (find(cells)) {
            string text = entity_decode(replace_all(create_matcher("(?s)<[^>]*>", group(cells, 1)), ""));
            values[idx++] = replace_all(create_matcher("^\\s+|\\s+$", text), "");
        }
        if (idx < 3 || (!sawLeader && values[0] != "🥇" && values[0] != "#1")) return -1;
        string amount = replace_string(values[2], ",", "");
        if (!amount.is_integer() || to_int(amount) < 1) return -1;
        sawLeader = true;
        if (hasOther) return to_int(amount);
    }
    return sawLeader ? 0 : -1;
}

record DCFirstPlacePlan {
    item result;
    int highestOther;
    int target;
    int displayed;
    int owned;
    int reserved;
    int needed;
};

DCFirstPlacePlan dcFirstPlacePlan(item it, int highestOther) {
    DCFirstPlacePlan plan;
    plan.result = it;
    plan.highestOther = highestOther;
    plan.target = -1;
    if (highestOther < 0 || !dcReadStock(it).hasDisplay || !is_displayable(it)) return plan;
    plan.target = highestOther + gkDCOvershootAmount;
    plan.displayed = dcReadStock(it).displayed;
    plan.owned = dcLooseOwned(dcReadStock(it));
    plan.reserved = dcSaveAmount(it);
    // dc's established policy keeps reserved items out and does not pull shop stock.
    int displayShortfall = max(0, plan.target - plan.displayed);
    plan.needed = displayShortfall > 0 ? max(0, displayShortfall + plan.reserved - plan.owned) : 0;
    return plan;
}

DCFirstPlacePlan dcFirstPlacePlan(item it) {
 if (dcTransferTestMode) return dcFirstPlacePlan(it,isValidTop10List(dcTestRankings) ? rank1Amount(dcTestRankings) : -1);
    int highestOther = -1;
    if (have_display() && is_displayable(it)) {
        string key = "_smm.DCFirstRivalFor" + to_int(it);
        string cached = get_property(key);
        if (cached.is_integer() && to_int(cached) >= 0)
            highestOther = to_int(cached);
        else {
            // A fresh page, once a day per item: first place needs today's rival
            // count, not the stored ranking. smmMuseumVisit spaces the requests.
            highestOther = dcHighestOther(smmMuseumVisit(to_int(it)), to_int(my_id()));
            if (highestOther >= 0) set_property(key, highestOther);
        }
    }
    return dcFirstPlacePlan(it, highestOther);
}

void dcPrintFirstPlacePlan(DCFirstPlacePlan plan) {
    // Stable, numeric-only interface for other scripts; target is -1 when unknown.
    print("DC_TARGET:" + to_int(plan.result) + ":" + plan.highestOther + ":" + plan.target
        + ":" + plan.displayed + ":" + plan.owned + ":" + plan.reserved + ":" + plan.needed);
}

int dcFillFirstPlace(item it, boolean dryRun) {
    DCFirstPlacePlan plan = dcFirstPlacePlan(it);
    dcPrintFirstPlacePlan(plan);
    if (plan.target < 0) return -1;
    int toMove = min(max(0, plan.target - plan.displayed), max(0, plan.owned - plan.reserved));
    print("dc top1: " + it + ", target " + plan.target + " (highest other " + plan.highestOther
        + " + " + gkDCOvershootAmount + "), reserve " + plan.reserved + ", "
        + (dryRun ? "would add " : "adding ") + toMove);
    if (dryRun || toMove == 0) return 0;
    if (dcTransferDelta(it,toMove,false)!=toMove) return -1;
    return toMove;
}

int neededToMoveUpOneRank(item anItem, int [int, string] top10List) {
	int invAmount = item_amount(anItem);
	int availableAmount = max(0,dcLooseOwned(dcReadStock(anItem))-dcSaveAmount(anItem));
	int displayAmount = dcReadStock(anItem).displayed;

	int goalAmount;
	int ourRank;
	int goalRank = 10;
	if (!in_top10(anItem, top10List)) {
		goalAmount = rank10Amount(top10List) + gkDCOvershootAmount;
	} else {
		// we're in the top 10 already, find our rank
		int lastRankAmt;
		for i from 10 to 1 by -1 {
			int rankAmt = amountAtRank(top10List, i);
			//print("amt at rank: " + i + ": " + rankAmt);
			if (rankAmt == displayAmount) { // we've found our current rank
				ourRank = i;
				goalRank = i - 1; // ... so our goal rank is one less than we're at now
			} else if (rankAmt < displayAmount) { // we already have more in the case than the rank we're looking at: likely cache not updated (ours or theirs)
				ourRank = i;
				goalRank = i - 1;
			} else if (rankAmt == lastRankAmt) {
				goalRank = i;
			}

			lastRankAmt = rankAmt;
		}

		// if we have enough in the case to reach rank #1, our goal rank might be 0
		if (goalRank < 1)
			goalRank = 1;

		goalAmount = amountAtRank(top10List, goalRank) + gkDCOvershootAmount;
		if (ourRank == 1 && goalRank == 1 && isMe(nameAtRank(top10List, 1))) // if we're the current top spot holder, we want 11 more than #2, not 11 more than our #1 spot
			goalAmount = amountAtRank(top10List, 2) + gkDCOvershootAmount;
	}

	// don't go higher than the next spot up, which can happen if they're closer than gkOvershootAmount
	if (goalRank > 1 && goalAmount > amountAtRank(top10List, goalRank - 1))
		goalAmount = max(amountAtRank(top10List, goalRank) + 1, amountAtRank(top10List, goalRank - 1) - 1);

	print("current rank: " + ourRank + ", goal rank: " + goalRank + ", goal amount: " + goalAmount);

	return goalAmount - displayAmount;
}


// returns the number of items in the display case that would put us at the highest position
// in the Top 10 list that we can reach, trying to be gkDCOvershootAmount over the next highest
// (will be less if there aren't enough items)
int calcHighestGoalAmount(item anItem, int [int, string] top10List) {
    assert(isValidTop10List(top10List), "calcHighestGoalAmount: not a valid top 10 list");

	int displayAmount = dcReadStock(anItem).displayed;
	int availableAmount = max(0,dcLooseOwned(dcReadStock(anItem))-dcSaveAmount(anItem));

	int goalAmount = availableAmount + displayAmount;
	if (goalAmount < rank10Amount(top10List)) {
		print("goal amount of " + goalAmount + " isn't enough to beat #10 @ " + rank10Amount(top10List), "green");
		return 0;
	}

	int goalRank;
	foreach rank, name, num in top10List {
		if (num <= goalAmount && !isMe(name)) {
			goalRank = rank;
			print("goal rank: " + goalRank + ", beating " + name + "@" + num);
			break;
		}
	}

	// if goalRank is zero now, I'm not in the top 10 list, remove all items
	if (goalRank == 0)
		return 0;

	// if i'm already at the goal index, the goal index is one less, unless i'm #10
	if (isMe(nameAtRank(top10List, goalRank))) {
		// if we're #10, don't add or remove any
		if (goalRank == 10)
			goalAmount = displayAmount;
		else
			goalRank++;
	}
	if (goalAmount > amountAtRank(top10List, goalRank) + gkDCOvershootAmount)
		goalAmount = amountAtRank(top10List, goalRank) + gkDCOvershootAmount;
	return goalAmount;
}


// put the given item into the dc, only goes to gkDCOvershootAmount more than next highest on the Top 10 list
// puts 0 in if you don't have enough to get higher than the next tier
// removes items to enforce the above rules only when smm.dcAllowRemoval=true or smm.IR.museum=false
// follows the item saving rules (see help)
// returns the delta of items put in/taken out of the case
int top10Item(item anItem,int [int,string] top10List,boolean dryRun) {
 if (!isValidTop10List(top10List)) return 0;
 int displayed=dcReadStock(anItem).displayed;
 int goal=calcHighestGoalAmount(anItem,top10List);
 int delta=goal-displayed;
 if (delta<0 && get_property("smm.IR.museum")!="false" && get_property("smm.dcAllowRemoval")!="true") {
  print("dc: keeping the extra "+(-delta)+" "+anItem+" in the case; removal is disabled.","blue");
  return 0;
 }
 int moved=dcTransferDelta(anItem,delta,dryRun);
 print("dc: "+anItem+", case "+displayed+", goal "+goal+", "+(dryRun ? "would move " : "confirmed change ")+moved,"blue");
 return moved;
}
int top10Item(item anItem,int [int,string] top10List) { return top10Item(anItem,top10List,false); }

// Only owned, eligible loose stock enters the case; no native retrieval can
// buy a replacement when closet/storage sourcing is disabled or fails.
int addallItem(item anItem,int amountToSave,boolean dryRun) {
 DCOwnedStock stock=dcReadStock(anItem);
 int spare=max(0,dcLooseOwned(stock)-max(0,amountToSave));
 int moved=dcTransferDelta(anItem,spare,dryRun);
 print("dc: "+(dryRun ? "would add " : "confirmed deposit ")+moved+" "+anItem,"blue");
 return moved;
}
int addallItem(item anItem,int amountToSave) { return addallItem(anItem,amountToSave,false); }
int addallItem(item anItem,boolean dryRun) { return addallItem(anItem,dcSaveAmount(anItem),dryRun); }
int addallItem(item anItem) { return addallItem(anItem,false); }


void listIotM(item anIotM) {
	foreach idx, anItem in iotmItems()[anIotM] {
		dcPrintItemDetails(anItem, dcRankings(anItem));
		print("");
	}
}



// ---------------------------------------------------------------- Museum ranking rotation
// Rankings are kept in the Museum ranking store (smmUtils.ash) and reused
// across days; 'dc refresh' renews the stalest ones, one request a second.

// Everything worth keeping current: what is in the Display Case, plus every
// item already in the store.
boolean [item] dcMuseumRotationItems() {
	boolean [item] rval;
	if (have_display())
		foreach it in get_display()
			rval[it] = true;
	smmMuseumStoreLoad();
	foreach id in smmMuseumStore
		if (id.to_item() != $item[none])
			rval[id.to_item()] = true;
	return rval;
}

// Never-checked items first, then the oldest. Items we hold no copy of count
// as 30 days fresher, so the ones we are actually collecting come round first.
int dcMuseumRotationKey(item it) {
	if (!smmMuseumStored(it)) return 0;
	boolean held = (have_display() && display_amount(it) > 0) || available_amount(it) > 0;
	return smmMuseumEntry(it).checked + (held ? 0 : 30 * 86400);
}

// Owned copies (inventory, closet, Hagnk's) of displayable items with no stored
// ranking that the rotation does not reach. Listed only, never looked up: a
// stored ranking lets smmSpend buy the item (#579).
int [item] dcUnrankedOwned(int [item] inventory, int [item] closet, int [item] storage, boolean [item] rotation) {
	int [item] held;
	foreach it, n in inventory held[it] += n;
	foreach it, n in closet held[it] += n;
	foreach it, n in storage held[it] += n;
	int [item] unranked;
	foreach it, n in held
		if (n > 0 && is_displayable(it) && !(rotation contains it) && !smmMuseumStored(it)) unranked[it] = n;
	return unranked;
}

// "copies item [id]", most copies first, perLine to a line: an old collection
// holds thousands of such items.
string [int] dcUnrankedLines(int [item] unranked, int perLine) {
	item [int] order;
	foreach it in unranked order[count(order)] = it;
	sort order by -unranked[value];
	string [int] lines;
	foreach i, it in order {
		string entry = unranked[it] + " " + it + " [" + it.to_int() + "]";
		if (i % perLine == 0) lines[count(lines)] = entry;
		else lines[count(lines) - 1] += ", " + entry;
	}
	return lines;
}

void dcPrintUnranked() {
	int [item] unranked = dcUnrankedOwned(get_inventory(), get_closet(), get_storage(), dcMuseumRotationItems());
	if (count(unranked) == 0) return;
	print("Owned, but no Museum ranking stored and not looked up: " + count(unranked) + " items, most copies first.", "blue");
	foreach i, line in dcUnrankedLines(unranked, 20) print(line);
	print("'dc refresh <item>' looks one up. Once it is stored, smmSpend may buy the item toward first place; set smm.IR.museumPause.<item ID>=buy first to prevent that (all or top10 also stop the route depositing it).");
}

// Renew up to limit of the stalest rankings (everything due when limit is 0).
// Returns the number renewed.
int dcMuseumRefresh(int limit) {
	if (limit < 1) limit = 1000000;
	item [int] queue;
	foreach it in dcMuseumRotationItems()
		queue[count(queue)] = it;
	int [item] keys;
	foreach i, it in queue
		keys[it] = dcMuseumRotationKey(it);
	sort queue by keys[value];

	// what is due: never looked up, or last looked up more than 20 hours ago
	int due;
	int neverChecked;
	foreach i, it in queue {
		if (!smmMuseumStored(it)) neverChecked++;
		else if (smmMuseumNow() - smmMuseumEntry(it).checked < 20 * 3600) continue;
		due++;
	}
	int planned = min(limit, due);
	print("Museum refresh: " + count(queue) + " items in rotation, " + due + " due (" + neverChecked + " never looked up). Renewing "
		+ planned + " now, about " + planned + " seconds. Lookups made today: " + smmMuseumLookupsUsed() + ".", "blue");

	int done;
	int failed;
	int failedInARow;
	foreach i, it in queue {
		if (done + failed >= limit) break;
		// already looked up in the last 20 hours: everything after it is at least as fresh
		if (smmMuseumStored(it) && smmMuseumNow() - smmMuseumEntry(it).checked < 20 * 3600) break;
		// smmMuseumFetch spaces requests a second apart itself.
		string before = smmMuseumStored(it) ? smmMuseumAgeDays(it) + " days old" : "new";
		string label = "[" + (done + failed + 1) + "/" + planned + "] " + it + " (" + before + "): ";
		if (smmMuseumFetch(it)) {
			done++; failedInARow = 0;
			SmmMuseumEntry entry = smmMuseumEntry(it);
			int [int, string] ranks = smmMuseumStoredList(it);
			if (entry.holders == 0)
				print(label + "nobody displays it");
			else
				print(label + entry.holders + " collector" + (entry.holders == 1 ? "" : "s") + ", #1 has " + rank1Amount(ranks)
					+ (countTop10(ranks) >= 10 ? ", #10 has " + rank10Amount(ranks) : "")
					+ "; " + (entry.my_rank > 0 ? "we are #" + entry.my_rank + " with " + entry.mine : "we are not listed"));
		} else {
			failed++; failedInARow++;
			print(label + "Museum page not understood; left as it was.", "orange");
			if (failedInARow >= 5) {
				print("Five lookups failed in a row; stopping.", "red");
				break;
			}
		}
	}
	if (due - done > 0)
		print((due - done) + " items still due; run 'dc refresh' again to renew them.");
	print("Renewed " + done + " Museum ranking" + (done == 1 ? "" : "s") + (failed > 0 ? ", " + failed + " failed" : "")
		+ ". Lookups made today: " + smmMuseumLookupsUsed() + ".", "blue");
	return done;
}

void dcMuseumCacheStatus() {
	int stored;
	int missing;
	int oldest;
	int [int] ages; // age in days => number of items
	foreach it in dcMuseumRotationItems() {
		if (!smmMuseumStored(it)) {
			missing++;
			continue;
		}
		stored++;
		int age = smmMuseumAgeDays(it);
		oldest = max(oldest, age);
		ages[age < 1 ? 0 : age <= 7 ? 7 : age <= 30 ? 30 : 31]++;
	}
	print("Museum rankings stored: " + stored + "; Display Case items never looked up: " + missing, "blue");
	print("Age: today " + ages[0] + ", 1-7 days " + ages[7] + ", 8-30 days " + ages[30] + ", older " + ages[31] + " (oldest " + oldest + " days)");
	print("Lookups made today: " + smmMuseumLookupsUsed() + ". A full 'dc refresh' of " + (stored + missing) + " items takes about " + (stored + missing) + " seconds.");
}



void dcCommand(string arguments) {
	//arguments = arguments.to_lower_case(); NO!
	string [] argv = split_string(arguments, " ");
	int [item] receipt;

	// PROCESS ARGS: help and version
	if (count(argv) == 1 && argv[0] == "version") {
		print("DisplayCase v" + __dc_version);
		return;
	} else if (argv[0] == "" || argv[0] == "help") {
		printHelp();
		return;
	}

	// Museum ranking store: no item argument needed
	if (argv[0] == "cache") {
		dcMuseumCacheStatus();
		return;
	}
	if (argv[0] == "refresh") {
		string what = cdr(argv).joinString(" ");
		if (what == "" || what.is_integer()) {
			dcMuseumRefresh(what == "" ? 0 : what.to_int());
			dcPrintUnranked();
			return;
		}
		item one = what.to_item();
		assert(one != $item[none], "bad item: " + what);
		if (!smmMuseumFetch(one))
			print("Museum ranking not understood for " + one + "; left as it was.", "orange");
		dcPrintItemDetails(one, lookupCollection(one, false));
		return;
	}

	// PROCESS ARGS: everything else
	boolean [string] kAcceptedOptions = {"--dry-run": true};
	boolean [string] kAcceptedCommands = {"target": true, "top1": true, "top10": true, "auto": true, "addall": true, "rankup": true,
		"iotm": true, "iotmtop10": true, "loc": true, "top10loc": true, "info": true, "list": true, "snipe": true, "snipemin": true, "shelf": true, "shelves": true, "top10shelf": true, "addallshelf": true};

	// options
	boolean dryRun = argv[0] == "--dry-run";
 if (dryRun && count(argv)<2) { printHelp(); return; }

	// command -- see kAcceptedCommands
	int workingIndex = dryRun ? 1 : 0;
	string command;
	if (kAcceptedCommands contains argv[workingIndex]) {
		command = argv[workingIndex];
	    workingIndex++;
	}

	// arguments (item or shelf name, possibly preceded by a number which will be the max price of an item or the max number to buy)
	string [] tempArgv = argv;
	while (workingIndex > 0) {
		tempArgv = cdr(tempArgv);
		workingIndex--;
	}

	string tempString = tempArgv.joinString(" "); // what's left will be nothing or ...
	item anItem = tempString.to_item(); // ... an optional number followed by an item or ...
	location aLocation = tempString.to_location(); // ... a location or ...
	string shelfName = tempString; // ... a shelf name

	// optional number argument will be the max price per item of rankup or the max number to buy of snipe and snipemin
	int numberArgument;
	if (tempArgv[0].is_integer() && command != "target" && command != "top1") {
		numberArgument = tempArgv[0].to_int();
		tempArgv = cdr(tempArgv);
		tempString = tempArgv.joinString(" ");

		assert(anItem == $item[none] || tempString.to_item() == $item[none], "ambiguous case! " + anItem + " and " + tempString.to_item() + " are both items");
		if (anItem == $item[none]) {
			anItem = tempString.to_item(); // an item or ...
			shelfName = tempString; // ... a shelf name
		}
	}

	assert(anItem != $item[none] || command=="iotm" || command.contains_text("shel") || command.contains_text("loc"), "bad item: " + tempArgv.joinString(" "));


	// DO IT
	int [int, string] top10List;
	string pageString;
	switch (command) {
        case "target":
            dcPrintFirstPlacePlan(dcFirstPlacePlan(anItem));
            return;
        case "top1":
            if (dcFillFirstPlace(anItem, dryRun) < 0 && !dryRun)
                abort("dc top1: rankings unavailable or transfer failed");
            return;
		case "top10":
		case "auto":
			top10List = dcRankings(anItem);
			top10Item(anItem, top10List,dryRun);
			break;

		// add all of the given item to the dc
		case "addall":
			addallItem(anItem,dryRun);
			break;

		// cost to get to the next top 10 rank
		case "rankup":
			top10List = dcRankings(anItem);
			if (!isValidTop10List(top10List)) {
				dcPrintItemDetails(anItem);
				return;
			}
			if (dryRun)
				printTop10List(top10List);
			int acquireCost = dcAcquireCost(anItem);
			int saveAmount = dcSaveAmount(anItem);
			int moveUpTotal = neededToMoveUpOneRank(anItem, top10List);
			int availableAmount = max(0,dcLooseOwned(dcReadStock(anItem))-saveAmount);
			int acquireAmount = max(0,moveUpTotal - availableAmount);
			int totalCost = acquireAmount * acquireCost;
			print(moveUpTotal + " to move up to the next rank, have " + availableAmount + " available, need to acquire " + acquireAmount + " more, acquire @ " + acquireCost  + ", total: ~" + totalCost);
			if (!dryRun) {
				if (acquireAmount>0) fullAcquire(anItem, max(0,moveUpTotal) + saveAmount, numberArgument);
				top10Item(anItem, top10List,dryRun);
			}
			break;

		// Item of the Month processing
		case "iotm":
			if (anItem == $item[none]) {
				foreach it in iotmItems()
					print(it + " @ " + historical_price(it));
    return;
   } else
				listIotM(anItem);
			break;

		case "iotmtop10":
			foreach idx, it in iotmItems()[anItem] {
				top10List = dcRankings(it);
				top10Item(it, top10List,dryRun);
				print("");
			}
			break;

		case "loc":
		case "top10loc":
			assert(aLocation != $location[none], "unknown location: " + shelfName); // WARNING "shelfName" is just the raw string

			int itemsInLocation = 0;
			foreach idx, m in get_monsters(aLocation) {
				foreach it in m.item_drops() {
					itemsInLocation++;
					top10List = dcRankings(it);

					if (command == "loc") {
						dcPrintItemDetails(it, top10List);

					} else if (command == "top10loc") {
						print("");
						int delta = top10Item(it, top10List,dryRun);
						if (delta != 0)
							receipt[it] = delta;
						dcPrintItemDetails(it, top10List);
					}
				}
			}

			print(itemsInLocation + " items in location " + aLocation);
			dcPrintTransferReceipt(receipt,dryRun);
			return;

		// print top 10 details of given item
		case "list":
		case "info":
			top10List = dcRankings(anItem);
			printTop10List(top10List);
			break;

		// list shelves
		case "shelves":
			pageString = dcCasePage();
			print("Shelves:");
			foreach shelfNumber, shelfName in shelves()
				print(shelfNumber + ": " + shelfName + " (" + shelfItemCount(pageString, shelfName) + " items)");
			return;

		// operate on a whole shelf
		case "shelf":
		case "top10shelf":
		case "addallshelf":
			pageString = dcCasePage();

			if (shelfName == "") shelfName = "Top 10";

			int itemsOnShelf = 0;
			foreach shelfItem, itemAmount in dcShelfStock(shelfName) {
				itemsOnShelf++;

				if (command == "shelf") {
					receipt[shelfItem] = itemAmount;

				} else if (command == "top10shelf") {
					print("");
					top10List = dcRankings(shelfItem);
					int delta = top10Item(shelfItem, top10List,dryRun);
					if (delta != 0)
						receipt[shelfItem] = delta;
					dcPrintItemDetails(shelfItem, top10List);

				} else { // addallshelf
					print("looking at: " + shelfItem);
					int delta = addallItem(shelfItem,dryRun);
					if (delta != 0)
						receipt[shelfItem] = delta;
					dcPrintItemDetails(shelfItem);
				}
			}
			print(itemsOnShelf + " items on the shelf");
			dcPrintTransferReceipt(receipt,dryRun);
			return;

		default:
			if (command != "")
				print("unknown command: " + command, "red");
	}

	// we want this after most commands
	if (anItem != $item[none]) {
		if (count(top10List) == 0 && command != "top10" && command != "auto" && command != "list" && command != "info")
			top10List = dcRankings(anItem);
		dcPrintItemDetails(anItem, top10List);
	}
}

void main(string arguments) { dcCommand(arguments); }
